#![forbid(unsafe_code)]

use telegram_video_trim::*;

#[test]
fn the_playhead_round_trips_inside_the_track_and_clamps_outside() {
    let mut timeline = Timeline::default();
    for width in [65.5, 320., 511.75] {
        timeline.width = width;
        for duration in [0.125, 7.25, 3600.] {
            timeline.update(duration, 0., duration, 0.);
            for tick in 0..=512 {
                let t = duration * f64::from(tick) / 512.;
                assert!((timeline.value(timeline.x(t)) - t).abs() < 1e-8);
            }
            assert_eq!(timeline.value(-20.), 0.);
            assert_eq!(timeline.value(width + 20.), duration);
        }
    }
}
