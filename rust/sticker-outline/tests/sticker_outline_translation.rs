#![forbid(unsafe_code)]

use telegram_sticker_outline::*;

#[test]
fn a_translated_rectangle_keeps_four_corners_across_scanline_blocks() {
    for side in [15, 16, 17, 31, 32, 33, 65] {
        for left in 0..=side - 5 {
            let mut bitmap = vec![0; side * side * 4];
            for y in 2..6 {
                for x in left..left + 5 {
                    bitmap[(y * side + x) * 4 + 3] = 255;
                }
            }
            let points = trace(&bitmap, side).unwrap();
            assert_eq!(points.len(), 4);
            for (p, (x, y)) in points.iter().zip([(left + 5, 2), (left + 5, 6), (left, 6), (left, 2)]) {
                assert!((p.x * side as f64 - x as f64).abs() < 1e-10);
                assert!((p.y * side as f64 - y as f64).abs() < 1e-10);
            }
        }
    }
}
