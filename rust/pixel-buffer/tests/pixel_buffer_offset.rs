#![forbid(unsafe_code)]

use telegram_pixel_buffer::*;

#[test]
fn a_subimage_begins_at_the_offset_and_skips_neighbor_pixels() {
    for offset in [0, 4, 12, 24] {
        let layout = Layout { width: 3, height: 4, bytes_per_row: 24, offset, format: Format::Bgra8, opaque: false };
        let data: Vec<u8> = (0..offset + 96).map(|i| (i * 13) as u8).collect();
        let mut expected = Vec::new();
        for row in 0..4 {
            for x in 0..3 {
                let i = offset + row * 24 + x * 4;
                expected.extend([data[i + 2], data[i + 1], data[i], data[i + 3]]);
            }
        }
        let mut out = vec![77; expected.len()];
        assert_eq!(layout.pixels_into(&data, &mut out[..47]), None);
        assert!(out.iter().all(|&b| b == 77));
        assert_eq!(layout.pixels_into(&data, &mut out), Some(48));
        assert_eq!(out, expected);
    }
}
