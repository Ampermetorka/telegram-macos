#![forbid(unsafe_code)]

use telegram_frost_mask::*;

#[test]
fn erosion_uses_a_disk_and_zero_beyond_the_edge() {
    for (width, height) in [(1, 9), (8, 5), (11, 12), (21, 17)] {
        let input: Vec<u8> = (0..width * height).map(|i| (i * 71 + i / 3 + 5) as u8).collect();
        for radius in [0.5_f64, 1., 1.4, 1.5, 2., 2.25, 4.5] {
            let out = eroded(input.clone(), width, height, radius);
            let r = radius.floor() as isize;
            for i in 0..input.len() {
                let mut low = u8::MAX;
                for y in -r..=r {
                    for x in -r..=r {
                        if (x * x + y * y) as f64 > radius * radius {
                            continue;
                        }
                        let col = (i % width).wrapping_add_signed(x);
                        let row = (i / width).wrapping_add_signed(y);
                        low = low.min(if col < width && row < height { input[row * width + col] } else { 0 });
                    }
                }
                assert_eq!(out[i], low, "{width}x{height} pixel {i} radius {radius}");
            }
        }
    }
}
