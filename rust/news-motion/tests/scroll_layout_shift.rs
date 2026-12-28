#![forbid(unsafe_code)]

use telegram_news_motion::*;

#[test]
fn inserting_content_does_not_create_scroll_momentum() {
    let mut plain = ScrollSpeed::default();
    let mut shifted = ScrollSpeed::default();
    let mut origin = 0.;
    for i in 0..50 {
        let now = i as f64 / 64.;
        let offset = i as f64 * 12.;
        let delta = if i % 3 == 0 { 512. } else { -32. };
        shifted.shift(delta);
        origin += delta;
        plain.sample(offset, now);
        shifted.sample(offset + origin, now);
        assert_eq!(plain.velocity(now), shifted.velocity(now));
        assert_eq!(plain.has_momentum(now), shifted.has_momentum(now));
    }
    assert!(shifted.has_momentum(49. / 64.));
    assert_eq!(shifted.velocity(1.), 0.);
}
