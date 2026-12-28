#![forbid(unsafe_code)]

use telegram_encodings::*;

#[test]
fn a_surrogate_pair_survives_either_byte_order_at_each_alignment() {
    for order in [Order::Big, Order::Little] {
        let bytes = |s: &str| {
            s.encode_utf16()
                .flat_map(|unit| match order {
                    Order::Big => unit.to_be_bytes(),
                    Order::Little => unit.to_le_bytes(),
                })
                .collect::<Vec<_>>()
        };
        for prefix in 0..130 {
            let start = "я".repeat(prefix);
            let text = format!("{start}🚲e\u{301}🌍");
            let input = bytes(&text);
            assert_eq!(utf16(&input, order).unwrap(), text.as_bytes());
            assert!(utf16(&input[..prefix * 2 + 2], order).is_none());
        }
    }
}
