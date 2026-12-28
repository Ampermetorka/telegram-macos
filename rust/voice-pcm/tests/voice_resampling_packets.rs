#![forbid(unsafe_code)]

use telegram_voice_pcm::*;

#[test]
fn fractional_rates_match_absolute_positions_across_every_split() {
    let source: Vec<i16> = (0..193).map(|i| (i * 33173 + 32768) as i16).collect();
    for (input, output) in [(44100i64, 16000i64), (16000, 44100), (44100, 48000)] {
        let mut expected = Vec::new();
        for pos in (0..(source.len() as i64 - 1) * output).step_by(input as usize) {
            let at = (pos / output) as usize;
            let part = pos % output;
            let value = i64::from(source[at]) * (output - part) + i64::from(source[at + 1]) * part;
            expected.push((value as f64 / output as f64).round() as i16);
        }
        for split in 0..=source.len() {
            let mut converter = LinearResampler::new(input, output);
            let mut actual = converter.resample(&source[..split]);
            assert!(converter.resample(&[]).is_empty());
            actual.extend(pcm16_samples(&converter.resample_bytes(&pcm16_bytes(&source[split..]))));
            assert_eq!(actual, expected, "{input} to {output} split at {split}");
        }
    }
}
