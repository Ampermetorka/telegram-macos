#![forbid(unsafe_code)]

use telegram_currency_format::*;

#[test]
fn every_decimal_boundary_preserves_the_prefix_and_group_width() {
    for separator in [",", "\u{202f}", "٬", ""] {
        let values = (0..=19)
            .flat_map(|i| {
                let v = 10u64.pow(i);
                [v - 1, v, v + 1]
            })
            .chain([u64::MAX]);
        for value in values {
            let mut output = String::from("Всего ");
            append_grouped_unsigned_integer(value, separator, &mut output);
            let digits = value.to_string();
            let groups: Vec<_> = digits.as_bytes().rchunks(3).rev().map(|b| std::str::from_utf8(b).unwrap()).collect();
            assert_eq!(output, format!("Всего {}", groups.join(separator)));
        }
    }
}
