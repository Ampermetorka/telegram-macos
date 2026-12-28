#![forbid(unsafe_code)]

use telegram_notification_store::*;

#[test]
fn a_restarted_server_can_reuse_a_banner_but_not_its_ticket() {
    let mut store = Store::default();
    let key = Key::new(Some(9), "chat:42");
    store.post(key.clone(), &[Action::Reply]).unwrap();
    let old = store.pending()[0];
    store.server_lost();
    store.post(key, &[Action::Reply]).unwrap();
    let new = store.pending()[0];
    assert_ne!(new, old);
    assert!(store.acknowledge(old, 7).events.is_empty());
    assert_eq!(store.pending(), [new]);
    assert_eq!(store.acknowledge(new, 7).events, [Event::Delivered(new)]);
    assert_eq!(store.replied(7, "да").events, [Event::Response(new, Response::Replied("да".into()))]);
}
