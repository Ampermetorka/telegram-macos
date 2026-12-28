#![forbid(unsafe_code)]

use telegram_editor_geometry::*;

#[test]
fn containing_button_wins_over_zero_distance_at_a_shared_edge() {
    let frames: Vec<_> =
        (0..11).map(|i| Frame { x: (i % 4) as f64 * 7.5, y: (i / 4) as f64 * 6.5, width: 7.5, height: 5. }).collect();
    for row in -2..45 {
        for col in -2..70 {
            let x = f64::from(col) / 2.;
            let y = f64::from(row) / 2.;
            let expected = frames
                .iter()
                .position(|f| (f.x..f.x + f.width).contains(&x) && (f.y..f.y + f.height).contains(&y))
                .or_else(|| {
                    (0..frames.len()).min_by_key(|&i| {
                        let f = &frames[i];
                        let dx = x - x.clamp(f.x, f.x + f.width);
                        let dy = y - y.clamp(f.y, f.y + f.height);
                        (4. * (dx * dx + dy * dy)) as u32
                    })
                });
            assert_eq!(nearest_index(x, y, &frames), expected, "{x} {y}");
        }
    }
}
