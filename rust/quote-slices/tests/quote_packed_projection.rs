#![forbid(unsafe_code)]

use telegram_quote_slices::*;

#[test]
fn all_quote_sections_follow_their_declared_counts() {
    for starts_with_line_feed in [false, true] {
        let message = Message {
            utf16_length: 12,
            starts_with_line_feed,
            runs: &[[0, 6, 1], [6, 6, 0]],
            marks: &[[2, 4, 0]],
            links: &[[1, 3]],
            emojis: &[[8, 2]],
        };
        let answer = project(message).unwrap();
        let mut words = vec![
            12,
            u32::from(starts_with_line_feed),
            2,
            1,
            1,
            1,
            0,
            6,
            1,
            6,
            6,
            0,
            2,
            4,
            0,
            1,
            3,
            8,
            2,
        ];
        assert_eq!(project_words(&words).unwrap(), answer);
        for end in 0..words.len() {
            assert!(project_words(&words[..end]).is_err());
        }
        words.push(0);
        assert!(project_words(&words).is_err());
    }
}
