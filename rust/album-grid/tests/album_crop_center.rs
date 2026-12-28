#![forbid(unsafe_code)]

use telegram_album_grid::*;

#[test]
fn aspect_fill_covers_the_cell_and_splits_the_crop_equally() {
    for width in [24., 87.5, 192., 360.] {
        for height in [16., 90.25, 250.] {
            for aspect_ratio in [0.125, 0.75, 1., 16. / 9., 4., 8.] {
                let cell = Cell {
                    aspect_ratio,
                    frame: Frame { x: 33., y: 19., width, height },
                    corners: TOP_LEFT | BOTTOM_RIGHT,
                };
                let image = cell.image_frame();
                assert!(image.width >= width && image.height >= height);
                assert!(image.width == width || image.height == height);
                assert!((image.width / image.height - aspect_ratio).abs() < 1e-10);
                assert!((2. * image.x + image.width - width).abs() < 1e-10);
                assert!((2. * image.y + image.height - height).abs() < 1e-10);
            }
        }
    }
}
