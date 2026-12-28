#![forbid(unsafe_code)]

use telegram_emoji_glyphs::*;

#[test]
fn skipping_a_glyph_does_not_advance_the_next_sequence() {
    let mut names = [
        "u1F600",
        "u1F44D.3",
        "u1F469_u1F4BB",
        "skip",
        "u1F642",
        "u1F44D.5",
        "u2764",
    ];
    for _ in 0..names.len() {
        for skip in [true, false] {
            let all = sequences(&names, skip);
            assert_eq!(all.ends.len(), names.len());
            assert!(!all.text.is_empty());
            let mut start = 0;
            for (name, end) in names.into_iter().zip(all.ends) {
                assert_eq!(&all.text[start..end], sequences(&[name], skip).text);
                start = end;
            }
            assert_eq!(start, all.text.len());
        }
        names.rotate_left(1);
    }
}
