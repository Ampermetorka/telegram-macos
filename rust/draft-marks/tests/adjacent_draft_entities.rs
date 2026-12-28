#![forbid(unsafe_code)]

use telegram_draft_marks::*;

#[test]
fn adjacent_entities_keep_distinct_destinations_in_either_order() {
    for kind in [Kind::Url, Kind::Mention, Kind::Date, Kind::Quote, Kind::Animated] {
        for payload in [7, 8] {
            let a = Mark { kind, start: 0, end: 2, payload: 7 };
            let b = Mark { kind, start: 2, end: 6, payload };
            for (mut left, right) in [(a, b), (b, a)] {
                let original = left;
                let joins = payload == 7 && !matches!(kind, Kind::Quote | Kind::Animated);
                assert_eq!(left.merge(&right, |_, _| panic!()), joins);
                if joins {
                    assert_eq!((left.start, left.end), (0, 6));
                } else {
                    assert_eq!(left, original);
                }
            }
        }
    }
}
