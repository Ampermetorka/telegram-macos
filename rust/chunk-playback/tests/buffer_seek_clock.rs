#![forbid(unsafe_code)]

use telegram_chunk_playback::*;

#[test]
fn scheduled_start_applies_only_before_playback_resumes() {
    let unused = || panic!("unexpected clock read");
    for started in [false, true] {
        for deadline in [None, Some(12.)] {
            assert!(should_buffer(1.999, 2., started, deadline, unused));
        }
    }
    for duration in [2., 2.001, 60.] {
        assert!(!should_buffer(duration, 2., true, Some(12.), unused));
        assert!(!should_buffer(duration, 2., false, None, unused));
        for now in [11.999, 12., 12.001] {
            assert_eq!(should_buffer(duration, 2., false, Some(12.), || now), now < 12.);
        }
    }
}
