#![forbid(unsafe_code)]

use telegram_drop_target::*;

#[test]
fn a_change_of_origin_preserves_the_drop_geometry() {
    let layout = |dy: f64, selected: usize| {
        let bounds = Rect { x: 0., y: dy, width: 200., height: 240. };
        let rows: Vec<_> = (0..5)
            .map(|i| {
                let y = dy + 48. * f64::from(i);
                Row {
                    frame: Rect { x: 0., y, width: 200., height: 48. },
                    parts: vec![Rect { x: 20., y: y + 6., width: 36., height: 36. }],
                }
            })
            .collect();
        landing(&rows, bounds, (38., dy + 24. + 48. * selected as f64), false, Some(selected)).unwrap()
    };
    for selected in [0, 2, 4] {
        let original = layout(0., selected);
        for dy in [-96., 37.5, 220.] {
            let moved = layout(dy, selected);
            assert_eq!(moved.scales.len(), original.scales.len());
            assert!(moved.scales.iter().zip(&original.scales).all(|(a, b)| (a - b).abs() < 1e-10));
            assert_eq!(moved.offsets.len(), original.offsets.len());
            assert!(moved.offsets.iter().zip(&original.offsets).all(|(a, b)| (a - b).abs() < 1e-10));
            for (a, b) in moved.backdrops.iter().zip(&original.backdrops) {
                if b.height > 0. {
                    assert!((a.y - b.y - dy).abs() < 1e-8);
                    assert!((a.height - b.height).abs() < 1e-8);
                }
            }
        }
    }
}
