#![forbid(unsafe_code)]

use telegram_news_changes::*;

#[test]
fn merging_read_state_is_stable_across_another_restore() {
    use viewed::{Mark, State::*, encode, restore};
    let stored = "s\tcafé\nr\tsecond\ns\tthird";
    let updates = [
        Mark {
            identity: "cafe\u{301}",
            state: Read,
        },
        Mark {
            identity: "second",
            state: Skimmed,
        },
        Mark {
            identity: "last",
            state: Read,
        },
    ];
    let expected = [
        Mark {
            identity: "café",
            state: Read,
        },
        Mark {
            identity: "second",
            state: Read,
        },
        Mark {
            identity: "third",
            state: Skimmed,
        },
        updates[2],
    ];
    let merged = restore(stored.as_bytes(), &updates).unwrap();
    assert_eq!(merged, expected);
    let bytes = encode(&merged);
    assert_eq!(restore(bytes.as_bytes(), &updates).unwrap(), expected);
}
