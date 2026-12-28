#![forbid(unsafe_code)]

use telegram_news_anchors::*;

#[test]
fn draining_the_queue_starts_a_new_scroll_decision() {
    let mut waiting = Waiting::default();
    let unused = || panic!("unexpected scroll query");
    assert!(!waiting.holds(Scroll::Keep, || false, unused));
    assert!(waiting.holds(Scroll::Keep, || true, || true));
    for i in 1..=4 {
        waiting.add(i, 10. + i as f64);
        assert!(waiting.holds(Scroll::Keep, unused, unused));
        assert!(!waiting.holds(Scroll::Bottom(31), unused, unused));
    }
    assert_eq!(waiting.take(), [1, 2, 3, 4]);
    assert!(waiting.is_empty());
    assert!(!waiting.holds(Scroll::Keep, || true, || false));
    waiting.add(5, 100.);
    assert!(waiting.is_touched(None, 100.));
    assert_eq!(waiting.take(), [5]);
}
