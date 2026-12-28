#![forbid(unsafe_code)]

use telegram_preview_ranges::*;

#[test]
fn surviving_ranges_cover_exactly_the_retained_characters() {
    for bits in 1..256 {
        let deleted = |i: i64| bits & (1 << i) != 0;
        let cuts: Vec<_> = (0..8).filter(|&i| deleted(i)).map(|i| i..i + 1).collect();
        let mut text = "abcdefgh".to_owned();
        let edits = PreviewEdits::remove(&cuts, &mut text).unwrap();
        for start in 0..=8 {
            for end in start..=8 {
                let actual: String =
                    edits.remaining(start..end).iter().map(|r| &text[r.start as usize..r.end as usize]).collect();
                let expected: String =
                    (start..end).filter(|&i| !deleted(i)).map(|i| char::from(b'a' + i as u8)).collect();
                assert_eq!(actual, expected, "mask {bits} at {start}..{end}");
            }
        }
    }
}
