#![forbid(unsafe_code)]

use telegram_sound_speed::*;

#[test]
fn gain_clips_without_wrapping_or_touching_an_unpaired_byte() {
    let source: Vec<_> = (i16::MIN..=i16::MAX).flat_map(i16::to_le_bytes).chain([123]).collect();
    for (gain, factor) in [(0., 0), (1., 1), (2., 2), (4., 4), (8., 4), (f32::NAN, 0)] {
        let mut bytes = source.clone();
        apply_gain(&mut bytes, gain);
        assert_eq!(bytes.last(), Some(&123));
        for (sample, actual) in (i16::MIN..=i16::MAX).zip(bytes.chunks_exact(2)) {
            let expected = (i32::from(sample) * factor).clamp(-32768, 32767) as i16;
            assert_eq!(actual, expected.to_le_bytes(), "{sample} at {gain}");
        }
    }
}
