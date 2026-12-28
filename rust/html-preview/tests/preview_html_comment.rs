#![forbid(unsafe_code)]

use telegram_html_preview::*;

#[test]
fn only_visible_elements_can_supply_the_widget_class() {
    for prefix in ["<!-- <div class='widget'>hidden</div> -->", "<style>.note { content: 'hidden' }</style>"] {
        for (class, widget) in [("card", false), ("card widget", true)] {
            let html = format!("{prefix}<div class='{class}'>Фото &amp; <b>текст</b></div>");
            let output = summarize(html.as_bytes());
            assert_eq!(output.text, "Фото & текст");
            assert_eq!(output.widget, widget);
        }
    }
}
