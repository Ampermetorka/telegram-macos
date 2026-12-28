#![forbid(unsafe_code)]

use telegram_installed_fonts::*;

#[test]
fn missing_glyphs_exhaust_the_requested_weight_before_falling_back() {
    let face = |families, styles| Face { families, styles, post_script: &[], true_type: true, has_outlines: true };
    let faces = [face(&["First"], &["Regular"]), face(&["First"], &["Bold"]), face(&["Second"], &["Bold"])];
    let catalog = Catalog::new(&faces).unwrap();
    for (mask, expected) in [(7, Some(1)), (5, Some(2)), (1, Some(0)), (0, None)] {
        let chosen = catalog
            .covering('界', &["First"], Style { bold: true, italic: false }, |i, c| c == '界' && mask & (1 << i) != 0);
        assert_eq!(chosen, expected);
    }
}
