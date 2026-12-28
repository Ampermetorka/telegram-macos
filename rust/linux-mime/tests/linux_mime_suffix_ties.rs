#![forbid(unsafe_code)]

use telegram_linux_mime::*;

#[test]
fn the_longer_suffix_wins_and_case_sensitive_rules_stay_local() {
    let gzip = "50:application/gzip:*.gz\n";
    let tar = "50:application/x-compressed-tar:*.tar.gz\n";
    for pair in [[gzip, tar], [tar, gzip]] {
        let rules = format!("{}80:application/x-upper:*.GZ:cs\n", pair.concat());
        let database = Database::load(&[Directory { globs: rules.as_bytes(), ..Default::default() }]).unwrap();
        assert_eq!(database.mime_type("запись.TAR.gz"), Some("application/x-compressed-tar"));
        assert_eq!(database.mime_type("notes.gz"), Some("application/gzip"));
        assert_eq!(database.mime_type("notes.GZ"), Some("application/x-upper"));
        assert_eq!(database.mime_type("notes.gz.txt"), None);
    }
}
