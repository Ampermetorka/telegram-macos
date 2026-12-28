#![forbid(unsafe_code)]

use telegram_draft_edits::*;

#[test]
fn replacement_places_the_caret_after_the_inserted_utf16_units() {
    let text = "a😀я字🌐";
    let ends: Vec<_> = text.char_indices().map(|(i, _)| i).chain([text.len()]).collect();
    let offset = |i| text[..i].encode_utf16().count();
    for &start in &ends {
        for &end in ends.iter().filter(|&&e| e >= start) {
            for part in ["", "x", "🦊ё"] {
                let edit = replace_selection(
                    text,
                    &[],
                    offset(start) as isize..offset(end) as isize,
                    part,
                    Replacement::Characters,
                );
                let caret = offset(start) + part.encode_utf16().count();
                assert_eq!(edit.text, format!("{}{}{}", &text[..start], part, &text[end..]));
                assert_eq!(edit.selection, caret..caret);
            }
        }
    }
}
