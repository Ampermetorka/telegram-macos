#![forbid(unsafe_code)]

use telegram_broadcast_timeline::*;

#[test]
fn the_live_position_stays_in_the_window_and_in_its_part() {
    for edge in -2200..=2200 {
        for delay in [-1, 0, 999, 1000, 1234, 3999, 4000, 8000] {
            let at = live_sync_position_ms(edge, delay, 4000);
            assert_eq!(edge - at, delay.clamp(1000, 4000));
            let part = part_timestamp(at);
            assert_eq!(part % PART_DURATION_MS, 0);
            assert!((part..part + PART_DURATION_MS).contains(&at));
        }
    }
}
