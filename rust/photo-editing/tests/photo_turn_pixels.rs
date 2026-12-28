#![forbid(unsafe_code)]

use telegram_photo_editing::*;

#[test]
fn inverse_turns_and_double_mirrors_recover_every_channel() {
    for (w, h) in [(1, 9), (3, 7), (8, 5), (16, 17)] {
        let original: Vec<u8> = (0..4 * w * h).map(|i| (i * 31 + i / 7) as u8).collect();
        let pixels =
            |w, h, turn, mirror, input: &[u8]| PhotoCut::new(w, h, turn, mirror, None).unwrap().pixels(input).unwrap();
        let right = pixels(w, h, Some(Turn::Right), false, &original);
        assert_eq!(pixels(h, w, Some(Turn::Left), false, &right), original);
        for (turn, mirror) in [(Some(Turn::Down), false), (None, true)] {
            let once = pixels(w, h, turn, mirror, &original);
            assert_eq!(pixels(w, h, turn, mirror, &once), original);
        }
    }
}
