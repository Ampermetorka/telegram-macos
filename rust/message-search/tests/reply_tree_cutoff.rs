#![forbid(unsafe_code)]

use telegram_message_search::*;

#[test]
fn truncation_preserves_the_prefix_and_the_number_of_direct_answers() {
    let row = |id, reply_to| Answer { id, reply_to, timestamp: 45 };
    let entries = [
        row("r", None),
        row("b", Some("r")),
        row("x", Some("y")),
        row("a", Some("r")),
        row("c", Some("a")),
        row("y", None),
        row("d", Some("b")),
    ];
    for limit in 1..=6 {
        let result = thread(&entries, "r", 8, limit).unwrap();
        let order: Vec<_> = result.nodes.iter().map(|n| n.message).collect();
        assert_eq!(order, &[0, 3, 1, 4, 6][..(limit as usize).min(5)]);
        assert_eq!(result.nodes[0].replies, 2);
        assert_eq!(result.truncated, limit < 5);
    }
    let shallow = thread(&entries, "r", 1, 10).unwrap();
    assert!(shallow.truncated);
    assert_eq!(shallow.nodes.len(), 3);
}
