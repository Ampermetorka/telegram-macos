#![forbid(unsafe_code)]

use telegram_display_layout::*;

#[test]
fn snap_to_the_nearest_pixel_before_converting_to_points() {
    let monitor = |identifier, left, right, scale, is_primary| Monitor {
        identifier,
        bounds: Rect { left, top: -100, right, bottom: 400 },
        work_area: None,
        scale,
        refresh_rate: 60.0,
        is_primary,
    };
    let layout = Layout::new(&[monitor("left", -820, -20, 1.25, false), monitor("main", 1, 801, 2., true)]).unwrap();
    for x in -30..10 {
        for y in [-120, -100, 0, 399, 420] {
            let edge = if x < -10 { x.min(-21) } else { x.max(1) };
            let top = y.clamp(-100, 399);
            let point = layout.frame_of(Rect { left: edge, top, right: edge, bottom: top }).unwrap();
            assert_eq!(layout.location(x, y), Some((point.x, point.y)), "{x} {y}");
        }
    }
}
