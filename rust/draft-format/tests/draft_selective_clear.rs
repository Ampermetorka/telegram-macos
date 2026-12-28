#![forbid(unsafe_code)]

use telegram_draft_format::*;

#[test]
fn selective_clear_only_removes_the_selected_bold_units() {
    let text = "a😀яe\u{301}界";
    let len = text.encode_utf16().count() as isize;
    let mark = |kind| Mark { kind, start: 0, end: len, payload: 0 };
    let marks = [mark(Kind::Bold), mark(Kind::Italic)];
    let bounds: Vec<_> = (0..=text.len())
        .filter(|&i| text.is_char_boundary(i))
        .map(|i| text[..i].encode_utf16().count() as isize)
        .collect();
    for &a in &bounds {
        for &b in bounds.iter().filter(|&&b| b >= a) {
            let cleared = format(text, &marks, a..b, Command::Clear(Some(Kind::Bold)));
            assert_eq!(cleared.text, text);
            for unit in 0..len {
                let has = |kind| cleared.marks.iter().any(|m| m.kind == kind && (m.start..m.end).contains(&unit));
                assert!(has(Kind::Italic));
                assert_eq!(has(Kind::Bold), !(a..b).contains(&unit));
            }
        }
    }
}
