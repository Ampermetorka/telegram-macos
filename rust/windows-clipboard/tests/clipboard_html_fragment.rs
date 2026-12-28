#![forbid(unsafe_code)]

use telegram_windows_clipboard::*;

#[test]
fn fragment_offsets_count_utf8_bytes_and_skip_embedded_nulls() {
    for repeats in [1, 17, 512] {
        let html = "<b>你好😀\0я</b>".repeat(repeats);
        let data = encode_html(&html);
        let head = std::str::from_utf8(&data[..105]).unwrap();
        let number = |key: &str| head.lines().find_map(|s| s.strip_prefix(key)).unwrap().parse::<usize>().unwrap();
        let a = number("StartFragment:");
        let b = number("EndFragment:");
        let wanted = html.replace('\0', "");
        assert_eq!(number("EndHTML:"), data.len());
        assert_eq!(&data[a..b], wanted.as_bytes());
        assert_eq!(decode_html(&data), Some(wanted.as_str()));
    }
}
