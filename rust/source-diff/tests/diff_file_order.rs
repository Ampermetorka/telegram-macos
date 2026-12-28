#![forbid(unsafe_code)]

use telegram_source_diff::*;

#[test]
fn file_order_cannot_change_the_combined_patch() {
    let mut old: [(&str, &[u8]); 3] = [("z.loom", b"last"), ("m.loom", "старый\n".as_bytes()), ("same", b"x")];
    let mut new: [(&str, &[u8]); 3] = [("same", b"x"), ("a.loom", b"first"), ("m.loom", "новый\n".as_bytes())];
    let reference = unified_ordered([
        ("a.loom", None, Some(new[1].1)),
        ("m.loom", Some(old[1].1), Some(new[2].1)),
        ("z.loom", Some(old[0].1), None),
    ]);
    assert!(reference.contains("новый"));
    assert!(!reference.contains("same"));
    for _ in 0..3 {
        for _ in 0..3 {
            assert_eq!(unified(&old, &new).unwrap(), reference);
            new.rotate_left(1);
        }
        old.rotate_right(1);
    }
}
