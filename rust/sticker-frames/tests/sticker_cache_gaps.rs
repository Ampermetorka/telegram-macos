#![forbid(unsafe_code)]

use telegram_sticker_frames::*;

#[test]
fn a_missing_or_refused_frame_breaks_the_reuse_chain() {
    for failed in [None, Some(&b"bad"[..])] {
        let mut cache = Reuse::new(true);
        let mut calls = 0;
        let mut read = |frame, previous, stored: Option<&[u8]>| {
            cache.read(frame, previous, stored, |bytes| {
                calls += 1;
                (bytes == b"ok").then_some(7)
            })
        };
        assert_eq!(read(1, None, Some(b"ok")), Some(Frame::Decoded(7)));
        assert_eq!(read(2, Some(1), Some(b"ok")), Some(Frame::SameAsPrevious));
        assert_eq!(read(3, Some(2), failed), None);
        assert_eq!(read(4, Some(2), Some(b"ok")), Some(Frame::Decoded(7)));
        assert_eq!(read(5, Some(4), Some(b"ok")), Some(Frame::SameAsPrevious));
        assert_eq!(calls, 2 + usize::from(failed.is_some()));
    }
}
