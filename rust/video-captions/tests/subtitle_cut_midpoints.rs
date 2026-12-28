#![forbid(unsafe_code)]

use video_captions::*;

#[test]
fn adjacent_cuts_partition_every_word_once() {
    let sample = 1. / f64::from(SAMPLE_RATE);
    let words: Vec<_> = (-20..=20)
        .map(|i| {
            let mid = 3. + f64::from(i) * sample / 4.;
            CaptionWord {
                text: "word",
                start: mid - sample,
                end: mid + sample,
            }
        })
        .collect();
    for step in -15..=15 {
        let cut = 3. + f64::from(step) * sample / 2.;
        let first = kept(&words, None, Some(cut));
        let next = kept(&words, Some(cut), None);
        let all: Vec<_> = first.chain(next).map(|w| w.start).collect();
        assert_eq!(all, words.iter().map(|w| w.start).collect::<Vec<_>>());
    }
    assert!(std::ptr::eq(
        kept(&words[20..], Some(3.), None).next().unwrap(),
        &words[20]
    ));
}
