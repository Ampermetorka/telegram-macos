#![forbid(unsafe_code)]

use telegram_h264_units::*;

#[test]
fn parameter_sets_are_skipped_and_escaped_payloads_stay_whole() {
    let units: &[&[u8]] = &[
        &[0x09, 1],
        &[0x67, 2],
        &[0x68, 3],
        &[0x65, 0, 0, 3, 1, 7],
        &[0x41, 9],
    ];
    for mask in 0..32 {
        let mut bytes = Vec::new();
        for (i, payload) in units.iter().enumerate() {
            if mask & (1 << i) != 0 {
                bytes.push(0);
            }
            bytes.extend_from_slice(&[0, 0, 1]);
            bytes.extend_from_slice(payload);
        }
        assert_eq!(
            sample(&bytes),
            [0, 0, 0, 6, 0x65, 0, 0, 3, 1, 7, 0, 0, 0, 2, 0x41, 9]
        );
    }
}
