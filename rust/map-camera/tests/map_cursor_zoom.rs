#![forbid(unsafe_code)]

use telegram_map_camera::*;

#[test]
fn zoom_preserves_the_coordinate_under_the_pointer() {
    let size = Size { width: 640., height: 420. };
    for longitude in [-179.98, 0., 179.98] {
        let camera = Camera::around(Coordinate::new(30., longitude).unwrap(), 1., size);
        for point in [Point { x: 37.5, y: 91.25 }, Point { x: 320., y: 210. }, Point { x: 612., y: 390. }] {
            let place = camera.coordinate(point, size).unwrap();
            for step in [0.5, 1., 2.] {
                let projected = camera.zoomed(step, point, size).point(place, size);
                assert!((projected.x - point.x).abs() < 1e-6);
                assert!((projected.y - point.y).abs() < 1e-6);
            }
        }
    }
}
