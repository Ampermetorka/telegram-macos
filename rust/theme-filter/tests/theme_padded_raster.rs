#![forbid(unsafe_code)]

use telegram_theme_filter::*;

#[test]
fn packed_and_padded_rows_match_without_final_padding() {
    let filter = ContentFilter::new(0.35, Some(0x146aad));
    let (width, height) = (19, 7);
    let bytes = 4 * width;
    let input: Vec<u8> = (0..bytes * height).map(|i| (i * 71 + 33) as u8).collect();
    let mut packed = input.clone();
    filter.apply_bgra(&mut packed, width, height, bytes);
    assert_ne!(packed, input);
    for padding in [1, 3, 7, 16] {
        let stride = bytes + padding;
        let mut image = vec![0xa5; stride * height - padding];
        for (src, dst) in input.chunks(bytes).zip(image.chunks_mut(stride)) {
            dst[..bytes].copy_from_slice(src);
        }
        filter.apply_bgra(&mut image, width, height, stride);
        for (i, row) in image.chunks(stride).enumerate() {
            assert_eq!(&row[..bytes], &packed[i * bytes..(i + 1) * bytes]);
            assert!(row[bytes..].iter().all(|&b| b == 0xa5));
            for x in 0..width {
                assert_eq!(row[4 * x + 3], input[i * bytes + 4 * x + 3]);
            }
        }
    }
}
