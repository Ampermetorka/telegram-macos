#![forbid(unsafe_code)]

use telegram_studio_lookup::*;

#[test]
fn list_layers_preserve_sibling_order_and_the_record_depth_limit() {
    use Sample::*;
    let leaf = [("omitted", Bool)];
    let deep = [("third", Record(&leaf))];
    let list = [Record(&deep)];
    let middle = [("second", List(&list)), ("after", Int)];
    let rows = [Record(&middle)];
    let nested = [List(&rows)];
    let source = [("first", List(&nested)), ("last", Double)];
    assert_eq!(collect_keys(Record(&source)).unwrap(), ["first", "second", "third", "after", "last"]);
    assert_eq!(collect_keys(List(&rows)).unwrap(), ["second", "third", "omitted", "after"]);
}
