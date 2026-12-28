#![forbid(unsafe_code)]

use telegram_caption_wire::*;

#[test]
fn exactly_one_second_of_samples_keeps_the_wire_boundaries() {
    let samples = [-0.0f32, 0.125, -2., 1.5, f32::INFINITY, f32::NEG_INFINITY, f32::NAN];
    let expected = [-0.0f32, 0.125, -1., 1., 0., 0., 0.];
    let mut data: Vec<_> =
        samples.into_iter().cycle().take(MAXIMUM_APPEND_SAMPLES).flat_map(f32::to_le_bytes).collect();
    let result = decode_samples(&data).unwrap();
    assert_eq!(result.len(), MAXIMUM_APPEND_SAMPLES);
    for (sample, answer) in result.iter().zip(expected.into_iter().cycle()) {
        assert_eq!(sample.to_bits(), answer.to_bits());
    }
    for _ in 0..4 {
        data.push(0);
        assert!(decode_samples(&data).is_none());
    }
}
