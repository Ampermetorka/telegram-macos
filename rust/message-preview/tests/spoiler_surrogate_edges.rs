#![forbid(unsafe_code)]

use telegram_message_preview::*;

#[test]
fn no_spoiler_boundary_leaves_a_lone_surrogate() {
    let source = "a🌍я🚲😀b";
    let original: Vec<_> = source.encode_utf16().collect();
    for a in 0..original.len() {
        for b in a + 1..=original.len() {
            let span = a as i64..b as i64;
            let masked = conceal(source, std::slice::from_ref(&span));
            assert_eq!(masked.len(), original.len());
            assert!(String::from_utf16(&masked).is_ok());
            assert!(masked[a..b].iter().all(|c| (0x2801..=0x28ff).contains(c)));
            for i in 0..original.len() {
                if i + 1 < a || i > b {
                    assert_eq!(masked[i], original[i]);
                }
            }
        }
    }
}
