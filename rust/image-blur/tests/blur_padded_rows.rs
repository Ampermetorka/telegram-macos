#![forbid(unsafe_code)]

use telegram_image_blur::*;

#[test]
fn padding_does_not_contribute_to_the_blur_or_change() {
    for (width, height) in [(1, 9), (3, 7), (15, 17), (33, 4)] {
        let bytes = width * 4;
        let stride = bytes + 12;
        for radius in [1., 4., 11.] {
            let plan = Plan::new(radius, 2).unwrap();
            let mut packed: Vec<_> = (0..height * bytes).map(|i| (i * 31) as u8).collect();
            let mut padded = vec![173; height * stride];
            for (a, b) in packed.chunks(bytes).zip(padded.chunks_mut(stride)) {
                b[..bytes].copy_from_slice(a);
            }
            assert!(plan.apply(&mut packed, width, height, bytes));
            assert!(plan.apply(&mut padded, width, height, stride));
            for (a, b) in packed.chunks(bytes).zip(padded.chunks(stride)) {
                assert_eq!(a, &b[..bytes]);
                assert!(b[bytes..].iter().all(|&x| x == 173));
            }
        }
    }
}
