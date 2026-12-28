#![forbid(unsafe_code)]

use telegram_text_runs::*;

#[test]
fn timestamp_fields_roll_over_only_at_valid_boundaries() {
    let parse = |s: &str| entities::parse_timecode(&s.encode_utf16().collect::<Vec<_>>());
    for minute in 0..60 {
        for second in 0..60 {
            let short = format!("{minute:02}:{second:02}");
            let value = minute * 60 + second;
            assert_eq!(parse(&short), Some(value));
            assert_eq!(parse(&format!("47:{short}")), Some(47 * 3600 + value));
        }
    }
    for bad in ["00:60", "01:60:00", "48:00:00", "0:0:0:0", "0::01", "0:01:", "0:１"] {
        assert_eq!(parse(bad), None, "{bad}");
    }
}
