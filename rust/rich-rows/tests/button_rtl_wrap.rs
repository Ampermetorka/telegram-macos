#![forbid(unsafe_code)]

use telegram_rich_rows::*;

#[test]
fn each_rtl_row_mirrors_its_own_width() {
    for count in 0..=24 {
        for width in [3., 43.25, 287., 466.5] {
            let inset = 5.75;
            let left = justified_buttons(count, width, inset, false);
            let right = justified_buttons(count, width, inset, true);
            assert_eq!(left.height, right.height);
            assert_eq!(left.frames.len(), count);
            assert_eq!(right.frames.len(), count);
            for (a, b) in left.frames.iter().zip(right.frames) {
                assert_eq!((a.width, a.height, a.y), (b.width, b.height, b.y));
                assert!((a.x + b.x + a.width - width - 2. * inset).abs() < 1e-8);
                assert!(a.width >= 0.);
            }
        }
    }
}
