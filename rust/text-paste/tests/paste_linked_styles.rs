#![forbid(unsafe_code)]

use telegram_text_paste::*;

#[test]
fn one_link_spans_two_fragments_without_shifting_neighboring_styles() {
    let url = "https://example.org/link";
    let link = |text, id| Run { text, link: Some(url), attachment: Some(id), ..Run::default() };
    for newline in ["\r\n", "\n", "\u{2028}"] {
        let result = paste(&[
            Run { text: newline, ..Run::default() },
            Run { text: "😀", bold: true, ..Run::default() },
            link("по", 3),
            link("езд", 7),
            Run { text: "!", italic: true, ..Run::default() },
            Run { text: newline, ..Run::default() },
        ]);
        assert_eq!(result.text, "😀поезд!");
        assert_eq!(result.attachments, [3, 7]);
        assert_eq!(result.styles, [(0..2, Style::Bold), (7..8, Style::Italic), (2..7, Style::Url(url))]);
    }
}
