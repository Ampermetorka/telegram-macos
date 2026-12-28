#![forbid(unsafe_code)]

use telegram_agent_markup::*;

#[test]
fn nested_ranges_restore_their_source_indices() {
    let source = "a😀字bc🌍";
    let mut ranges = [0..8, 1..6, 1..3, 3..6, 6..8];
    for _ in 0..ranges.len() {
        let wire = encode(source, &ranges).unwrap();
        let (text, restored) = decode(&wire, ranges.len()).unwrap();
        assert_eq!(text, source);
        assert_eq!(restored, ranges);
        ranges.rotate_left(1);
    }
    assert!(encode(source, &[0..4, 3..6]).is_none());
}
