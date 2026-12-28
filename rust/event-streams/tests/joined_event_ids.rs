#![forbid(unsafe_code)]

use telegram_event_streams::joined_ids;

#[test]
fn overlapping_delete_batches_keep_the_first_two_hundred_unique_ids() {
    let ids: Vec<_> = (0..220).map(|id| id.to_string()).collect();
    let joined = joined_ids(["é", "e\u{301}", "0"], ids.iter().map(String::as_str));
    assert_eq!(joined.len(), 200);
    assert_eq!(&joined[..3], ["é", "0", "1"]);
    assert_eq!(joined.last(), Some(&"198"));
}
