#![forbid(unsafe_code)]

use telegram_news_rail::*;

#[test]
fn a_pending_switch_never_overwrites_the_last_placed_offset() {
    let mut tabs = Tabs::default();
    tabs.placed(1);
    tabs.will_switch(2, Some(124.5));
    assert_eq!(tabs.saved_offset(2), Some(0.));
    tabs.will_switch(3, Some(919.));
    assert!(tabs.waits(2));
    tabs.placed(3);
    tabs.will_switch(1, Some(75.25));
    assert_eq!(tabs.saved_offset(1), Some(124.5));
    assert_eq!(tabs.saved_offset(1), None);
    tabs.placed(1);
    tabs.will_switch(3, Some(42.));
    assert_eq!(tabs.saved_offset(3), Some(75.25));
    tabs.placed(3);
    tabs.will_switch(1, None);
    assert_eq!(tabs.saved_offset(1), Some(42.));
}
