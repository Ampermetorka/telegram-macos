#![forbid(unsafe_code)]

use telegram_text_reveal::*;

#[test]
fn batch_order_does_not_change_a_frame() {
    let chars = [
        Character {
            width: 2.5,
            offset: 0.,
        },
        Character {
            width: 1.75,
            offset: 2.5,
        },
    ];
    let lines = [
        Line {
            left: 2.,
            bottom: 16.,
            visual_right: 6.25,
            content: Content::Characters(&chars),
        },
        Line {
            left: 0.,
            bottom: 34.,
            visual_right: 8.,
            content: Content::Unmeasured {
                length: 4,
                width: 8.,
            },
        },
        Line {
            left: 3.,
            bottom: 51.,
            visual_right: 7.25,
            content: Content::Characters(&chars),
        },
    ];
    let mut budgets: Vec<_> = (-1..24).chain([23]).collect();
    for pass in 0..3 {
        if pass == 1 {
            budgets.reverse();
        }
        if pass == 2 {
            budgets.rotate_left(7);
        }
        let frames = reveal(&lines, &budgets);
        assert_eq!(frames.len(), budgets.len());
        for (&b, f) in budgets.iter().zip(frames) {
            let single = reveal(&lines, &[b]).pop().unwrap();
            assert_eq!(
                (f.count, f.width, f.height),
                (single.count, single.width, single.height)
            );
        }
    }
}
