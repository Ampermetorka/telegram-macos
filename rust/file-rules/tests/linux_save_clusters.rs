#![forbid(unsafe_code)]

use telegram_file_rules::*;

#[test]
fn compound_suffix_survives_the_last_complete_cluster() {
    let extensions = ["gz", "tar.gz"];
    for cluster in ["я", "e\u{301}", "😀", "字"] {
        let count = (255 - ".tar.gz".len()) / cluster.len();
        for length in [count - 1, count, count + 1, count + 30] {
            let input = format!("{}.tar.gz", cluster.repeat(length));
            let saved = suggested_name(Rules::Linux, &input, &extensions).unwrap();
            assert_eq!(saved, format!("{}.tar.gz", cluster.repeat(length.min(count))));
            assert_eq!(suggested_name(Rules::Linux, &saved, &extensions), Some(saved));
        }
    }
}
