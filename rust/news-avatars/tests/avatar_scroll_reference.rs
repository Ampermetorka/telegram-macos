#![forbid(unsafe_code)]

use telegram_news_avatars::*;

#[test]
fn scrolling_and_resuming_match_a_fresh_list_of_pinned_avatars() {
    let mut rows: Vec<_> = (0..60)
        .map(|i| Row {
            height: 64.,
            channel: Some(i / 4),
            gallery_top: 0.,
            gallery_height: 58.,
            gallery_offset: 0.,
        })
        .collect();
    let mut feed = FeedRuns::default();
    feed.rebuild(rows.clone(), 0., 8., 365.);
    for step in (0..64).chain((0..64).rev()) {
        if step == 32 {
            feed.suspend();
        }
        let top = step as f64 * 47.5;
        let index = step % rows.len();
        let delta = if step % 2 == 0 { 21. } else { 0. };
        rows[index].gallery_offset = delta;
        let updated = feed.scroll(top, 8., 365., &[(index, delta)]);
        let full = rebuild(&rows, top, 8., 365.);
        assert_eq!(updated.pinned, full.pinned, "step {step}");
        rows[index].gallery_offset = 0.;
    }
}
