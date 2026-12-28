#![forbid(unsafe_code)]

use portable_sound_queue::*;

#[derive(Default)]
struct Sink {
    retired: Vec<u32>,
    copies: Vec<(u32, usize, usize, usize)>,
}
impl Output for Sink {
    type Token = u32;
    fn copy(&mut self, s: CopySpan<u32>) {
        self.copies
            .push((s.token, s.source_frame, s.destination_frame, s.frames));
    }
    fn retire(&mut self, token: u32) {
        self.retired.push(token);
    }
}
#[test]
fn closing_after_a_short_read_retires_each_token_once() {
    let mut sink = Sink::default();
    let mut queue = Queue::new(48000).unwrap();
    for i in 0..3 {
        assert!(queue.append(i, 480, f64::from(i) * 0.01));
    }
    queue.render(600, 1., 1., || 0., &mut sink);
    assert_eq!(sink.copies, [(0, 0, 0, 480), (1, 0, 480, 120)]);
    queue.close(&mut sink);
    queue.close(&mut sink);
    assert_eq!(sink.retired, [0, 1, 2]);
    assert_eq!(queue.chunk_count(), 0);
    assert!(!queue.is_open());
}
