#![forbid(unsafe_code)]

use telegram_isolated_payload::*;

#[test]
fn optional_text_keeps_its_presence_and_does_not_consume_the_next_field() {
    for value in [None, Some(""), Some("да😀")] {
        let mut out = Writer(Vec::new());
        out.integer(-23);
        out.optional(value, |w, s| w.text(s)).unwrap();
        out.flag(true);
        let read = |data: &[u8], limit| {
            let mut input = Reader(data);
            let id = input.integer()?;
            let text = input.optional(|r| r.text(limit))?.map(str::to_owned);
            let flag = input.flag()?;
            input.end((id, text, flag))
        };
        let len = value.unwrap_or_default().len();
        assert_eq!(read(&out.0, len), Some((-23, value.map(str::to_owned), true)));
        if len > 0 {
            assert!(read(&out.0, len - 1).is_none());
        }
        for cut in 0..out.0.len() {
            assert!(read(&out.0[..cut], len).is_none());
        }
    }
}
