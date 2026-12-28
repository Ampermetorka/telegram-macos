#![forbid(unsafe_code)]

use telegram_chat_position::*;

#[test]
fn visible_height_counts_only_pixels_between_the_insets() {
    let lines = Lines {
        viewport_px: 40,
        top_px: 6,
        bottom_px: 31,
        rest_gap_px: 0,
        top_clearance_px: 0,
        scale: PixelScale::TWO,
    };
    for top in -10..=50 {
        for bottom in top..=50 {
            let count = (6..31).filter(|y| (top..bottom).contains(y)).count() as i64;
            assert_eq!(lines.visible_px(top, bottom), count);
            assert_eq!(lines.is_visible(top, bottom), count != 0);
        }
    }
    assert_eq!(lines.visible_px(i64::MIN, i64::MAX), 25);
    assert_eq!(lines.visible_px(i64::MIN, 7), 1);
    assert_eq!(lines.visible_px(30, i64::MAX), 1);
}
