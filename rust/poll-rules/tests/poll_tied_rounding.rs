#![forbid(unsafe_code)]

use telegram_poll_rules::*;

#[test]
fn order_does_not_decide_who_gets_a_rounding_point() {
    for a in 0..=15 {
        for b in 0..=15 {
            for c in 0..=15 {
                let total = a + b + c;
                if total == 0 {
                    continue;
                }
                let shown = nice_percent(&[a, b, c], total);
                assert_eq!(nice_percent(&[c, a, b], total), [shown[2], shown[0], shown[1]]);
                assert_eq!(nice_percent(&[b, a, c], total), [shown[1], shown[0], shown[2]]);
                for (votes, percent) in [a, b, c].into_iter().zip(shown) {
                    let scaled = i64::from(100 * votes);
                    assert!((percent * i64::from(total) - scaled).abs() < i64::from(total));
                }
            }
        }
    }
}
