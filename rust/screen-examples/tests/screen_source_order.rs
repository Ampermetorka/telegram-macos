#![forbid(unsafe_code)]

use telegram_screen_examples::*;

#[test]
fn screen_uses_do_not_depend_on_the_order_of_the_other_sources() {
    let vocabulary = Vocabulary::new(["Text", "Button"], ["app"]);
    let sources = [
        "Text(\"ёж\")\nButton(\"first\")\nText(\"last\")",
        "Button(\"next\")\nText(\"😀\")",
    ];
    let describe = |scan: &Scan, i: usize| {
        scan.uses[scan.screens[i].uses.clone()]
            .iter()
            .map(|hit| {
                (
                    scan.keys[hit.key as usize].clone(),
                    hit.first.clone(),
                    hit.count,
                )
            })
            .collect::<Vec<_>>()
    };
    for order in [sources, [sources[1], sources[0]]] {
        let together = scan(&order, &vocabulary).unwrap();
        for (i, &source) in order.iter().enumerate() {
            let alone = scan(&[source], &vocabulary).unwrap();
            assert!(!alone.uses.is_empty());
            assert_eq!(describe(&together, i), describe(&alone, 0));
        }
    }
}
