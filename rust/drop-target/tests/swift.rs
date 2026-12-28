use telegram_drop_target::{Landing, Rect, Row, landing};

fn answer(case: &str) -> Option<Landing> {
    let mut words = case.split(' ').map(|word| word.parse::<f64>().unwrap());
    let mut next = || words.next().unwrap();
    let horizontal = next() == 1.0;
    let hovered = next();
    let point = (next(), next());
    let rect = |next: &mut dyn FnMut() -> f64| Rect { x: next(), y: next(), width: next(), height: next() };
    let bounds = rect(&mut next);
    let count = next() as usize;
    let rows: Vec<Row> = (0..count)
        .map(|_| {
            let frame = rect(&mut next);
            let parts = next() as usize;
            Row { frame, parts: (0..parts).map(|_| rect(&mut next)).collect() }
        })
        .collect();
    landing(&rows, bounds, point, horizontal, (hovered >= 0.0).then_some(hovered as usize))
}

#[test]
fn matches_swift() {
    for line in include_str!("swift.txt").lines() {
        let (case, expected) = line.split_once('|').unwrap();
        let result = answer(case).unwrap();
        let backdrops = result.backdrops.iter().flat_map(|r| [r.x, r.y, r.width, r.height]);
        let values = result.scales.iter().copied().chain(result.offsets.iter().copied()).chain(backdrops);
        let written: String = values.map(|value| format!("{:x} ", value.to_bits())).collect();
        assert_eq!(written, expected, "{case}");
    }
}

#[test]
fn refuses_what_is_not_a_place() {
    let bounds = Rect { x: 0.0, y: 0.0, width: 72.0, height: 300.0 };
    for bad in [f64::NAN, f64::INFINITY, 2e6] {
        assert_eq!(landing(&[], bounds, (bad, 0.0), false, None), None);
        let row = Row { frame: Rect { y: bad, ..bounds }, parts: Vec::new() };
        assert_eq!(landing(&[row], bounds, (0.0, 0.0), false, None), None);
    }
    assert_eq!(landing(&[], Rect { width: 3.0, ..bounds }, (0.0, 0.0), false, None), None);
    assert_eq!(landing(&[], Rect { height: -10.0, ..bounds }, (0.0, 0.0), true, None), None);
}

#[test]
fn ordered_highlights_match_a_full_search_in_reversed_storage() {
    let bounds = Rect { x: 0.0, y: 0.0, width: 900.0, height: 900.0 };
    for horizontal in [false, true] {
        let mut rows: Vec<_> = (0..16)
            .map(|index| {
                let at = 9.0 + index as f64 * 51.0;
                let (x, y) = if horizontal { (at, 40.0) } else { (40.0, at) };
                let frame = Rect { x, y, width: 40.0, height: 40.0 };
                Row { frame, parts: vec![Rect { x: x + 3.0, y: y + 3.0, width: 34.0, height: 34.0 }] }
            })
            .collect();
        for i in 0..rows.len() {
            let frame = rows[i].frame;
            let point = (frame.x + 19.0, frame.y + 21.0);
            let normal = landing(&rows, bounds, point, horizontal, Some(i)).unwrap();
            rows.reverse();
            let reversed = landing(&rows, bounds, point, horizontal, Some(rows.len() - 1 - i)).unwrap();
            assert!(normal.backdrops.iter().eq(reversed.backdrops.iter().rev()));
            rows.reverse();
        }
    }
}
