#![forbid(unsafe_code)]

use telegram_message_parts::*;

#[test]
fn every_piece_decodes_on_its_own_and_rejoins_the_draft() {
    let draft = "abc🌍字я😃xy😀".repeat(12);
    for limit in 4..=36 {
        let result = split(&draft, &[], &[], limit);
        let mut joined = String::new();
        for part in result.parts {
            let units = &result.text[part.text];
            assert!(!units.is_empty() && units.len() <= limit);
            joined.push_str(&String::from_utf16(units).unwrap());
        }
        assert_eq!(joined, draft, "limit {limit}");
    }
}
