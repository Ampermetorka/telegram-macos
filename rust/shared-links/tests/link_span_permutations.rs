#![forbid(unsafe_code)]

use telegram_shared_links::*;

#[test]
fn byte_spans_do_not_depend_on_the_previous_range() {
    let text = "а👩‍💻e\u{301}🌐z";
    let len = text.encode_utf16().count() as i64;
    let mut offsets = vec![None; len as usize + 1];
    for (i, _) in text.char_indices().chain([(text.len(), '\0')]) {
        offsets[text[..i].encode_utf16().count()] = Some(i);
    }
    let mut pairs: Vec<_> = (-1..=len).flat_map(|a| (a..=len + 1).map(move |b| (a, b))).collect();
    for _ in 0..4 {
        let mut spans = vec![Span::None; pairs.len()];
        assert!(byte_ranges(text, &pairs, &mut spans));
        for (&(a, b), span) in pairs.iter().zip(spans) {
            let expected = if a < 0 || a >= b || b > len {
                Span::None
            } else {
                match (offsets[a as usize], offsets[b as usize]) {
                    (Some(x), Some(y)) => Span::Bytes(x, y),
                    _ => Span::Surrogate,
                }
            };
            assert_eq!(span, expected, "{a}..{b}");
        }
        pairs.reverse();
        pairs.rotate_left(7);
    }
}
