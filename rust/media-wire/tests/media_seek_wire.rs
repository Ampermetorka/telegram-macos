#![forbid(unsafe_code)]

use telegram_media_wire::*;

#[test]
fn a_seek_preserves_frame_order_and_requires_the_complete_list() {
    let oversized =
        Command::Seek { stream: 42, value: 2100, timescale: 600, released: vec![3; MAXIMUM_RELEASED_FRAMES + 1] };
    assert!(command(Kind::Seek, &oversized.data().unwrap()).is_none());
    for released in [vec![], vec![3], vec![8, 2, 5, 1], (1..=MAXIMUM_RELEASED_FRAMES as i64).rev().collect()] {
        let seek = Command::Seek { stream: 42, value: 2100, timescale: 600, released };
        let mut bytes = seek.data().unwrap();
        assert_eq!(command(Kind::Seek, &bytes).unwrap(), seek);
        for n in 0..bytes.len() {
            assert!(command(Kind::Seek, &bytes[..n]).is_none());
        }
        bytes.push(0);
        assert!(command(Kind::Seek, &bytes).is_none());
    }
}
