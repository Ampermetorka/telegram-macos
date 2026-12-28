#![forbid(unsafe_code)]

use telegram_speech_routing::*;

#[test]
fn language_ties_and_a_reserved_winner_are_independent_of_input_order() {
    let pick = |p: &[(&str, f32)], previous| {
        Verdict { probabilities: p, speech_seconds: 12. }.language(None, previous).map(str::to_owned)
    };
    let mut scores = [("ru", 0.79), ("de", 0.79), ("en", 0.73)];
    for _ in 0..3 {
        assert_eq!(pick(&scores, None).as_deref(), Some("de"));
        assert_eq!(pick(&scores, Some("ru")), None);
        scores.rotate_left(1);
    }
    assert_eq!(pick(&[("de", 0.91), ("other", 0.93)], None), None);
    assert_eq!(pick(&[("ru", 0.98), ("en", f32::NAN)], None), None);
    assert_eq!(pick(&[], None), None);
}
