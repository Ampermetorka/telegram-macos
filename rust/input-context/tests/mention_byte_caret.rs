#![forbid(unsafe_code)]

use telegram_input_context::*;

struct Letters;
impl Platform for Letters {
    fn is_letter(&self, c: char) -> bool {
        c.is_alphabetic()
    }
    fn is_alphanumeric(&self, c: char) -> bool {
        c.is_alphanumeric()
    }
    fn takes_the_underscore(&self, _: char) -> bool {
        false
    }
    fn is_one_glyph(&self, _: &str) -> bool {
        false
    }
}
#[test]
fn the_mention_range_stops_at_the_last_complete_letter() {
    let text = "😀 @Иван";
    let start = "😀 @".len();
    for at in start..=text.len() {
        let found = query_at(text, at..at, false, &Letters);
        if text.is_char_boundary(at) {
            assert_eq!(found, Some(Found { kinds: MENTION, range: start..at, query: None }));
        } else {
            assert!(found.is_none());
        }
    }
    let email = "я@Иван";
    assert!(query_at(email, email.len()..email.len(), false, &Letters).is_none());
}
