#![forbid(unsafe_code)]

use telegram_characters::*;

#[test]
fn composed_and_decomposed_hangul_are_one_equal_cluster() {
    for offset in 0..11172u32 {
        let syllable = char::from_u32(0xac00 + offset).unwrap().to_string();
        let mut jamo = String::new();
        jamo.push(char::from_u32(0x1100 + offset / 588).unwrap());
        jamo.push(char::from_u32(0x1161 + offset / 28 % 21).unwrap());
        if offset % 28 != 0 {
            jamo.push(char::from_u32(0x11a7 + offset % 28).unwrap());
        }
        assert!(is_same(&syllable, &jamo), "{syllable}");
        assert_eq!(cluster_end(&format!("{jamo}a"), 0), jamo.len());
        assert_eq!(composed(&jamo), syllable);
    }
}
