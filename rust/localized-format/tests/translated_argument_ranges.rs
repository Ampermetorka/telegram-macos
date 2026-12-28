#![forbid(unsafe_code)]

use telegram_localized_format::*;

#[test]
fn translated_slots_select_the_original_argument_after_reordering() {
    let args = ["👩‍💻", "Иван", "e\u{301}"];
    for [a, b, c] in [[1, 2, 3], [1, 3, 2], [2, 1, 3], [2, 3, 1], [3, 1, 2], [3, 2, 1]] {
        let value = format(&format!("📌 %{a}$@ • %{b}$@ / %{c}$@"), &args);
        let units: Vec<_> = value.text.encode_utf16().collect();
        assert_eq!(value.inserted.len(), 3);
        for (slot, index) in value.inserted.iter().zip([a, b, c]) {
            assert_eq!(slot.argument, Some(index - 1));
            assert_eq!(String::from_utf16(&units[slot.utf16.clone()]).unwrap(), args[index - 1]);
        }
        assert_eq!(value.range_of(&args, "é"), value.range_of(&args, args[2]));
    }
}
