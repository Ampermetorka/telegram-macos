#![forbid(unsafe_code)]

use telegram_speech_features::*;

#[test]
fn five_bit_waveforms_ignore_only_the_unfinished_last_sample() {
    let data: Vec<u8> = (0..137).map(|i| (i * 179 + 31) as u8).collect();
    for size in 0..=data.len() {
        let bytes = &data[..size];
        let decoded = AudioWaveform::from_bitstream(bytes, 5);
        let mut expected = Vec::new();
        for i in 0..size * 8 / 5 {
            let mut sample = 0u16;
            for k in 0..5 {
                let bit = i * 5 + k;
                sample |= u16::from((bytes[bit / 8] >> (bit % 8)) & 1) << k;
            }
            expected.extend_from_slice(&sample.to_le_bytes());
        }
        assert_eq!(decoded.peak, 31);
        assert_eq!(decoded.samples, expected, "size {size}");
    }
}
