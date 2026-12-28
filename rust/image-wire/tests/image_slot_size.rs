#![forbid(unsafe_code)]

use telegram_image_wire::*;

#[test]
fn the_slot_budget_counts_four_bytes_per_visible_pixel() {
    let limit = 4 * 1024 * 1024;
    let data = vec![7; limit + 4];
    for pattern in [false, true] {
        for (w, h) in [(1024, 1024), (2048, 512), (128, 8192)] {
            let slot = SvgSlot::new(&data[..limit], w, h, pattern).unwrap();
            assert_eq!((slot.width, slot.height, slot.pattern), (w, h, pattern));
            for len in [limit - 1, limit + 1] {
                assert!(SvgSlot::new(&data[..len], w, h, pattern).is_none());
            }
        }
        assert!(SvgSlot::new(&data[..limit], 16384, 64, pattern).is_none());
        assert!(SvgSlot::new(&data, 1024, 1025, pattern).is_none());
    }
}
