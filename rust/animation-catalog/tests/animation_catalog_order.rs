#![forbid(unsafe_code)]

use telegram_animation_catalog::*;

#[test]
fn the_latest_usable_download_wins_without_moving_the_slot() {
    let entry = |ext: &str, id, size| {
        format!(
            r#"{{"name":"waves","ext":"{ext}","messageId":{id},"size":{size},"remote":true,"sha256":"{}"}}"#,
            "ab".repeat(32)
        )
    };
    let entries = [
        entry("tgs", 1, 100),
        entry("webm", 2, 500),
        entry("tgs", 3, 2097152),
        entry("tgs", 4, 2097153),
    ];
    let text = format!(
        r#"{{"version":1,"channelId":9,"username":"news","entries":[{}]}}"#,
        entries.join(",")
    );
    let catalog = read(text.as_bytes()).unwrap();
    let keys: Vec<_> = catalog
        .downloads
        .iter()
        .map(|(key, d)| (key.as_str(), d.message_id))
        .collect();
    assert_eq!(keys, [("waves.tgs", 3), ("waves.webm", 2)]);
}
