#![forbid(unsafe_code)]

use telegram_news_reader_plan::*;

#[test]
fn oldest_unpinned_entries_leave_first_even_when_stamps_tie() {
    for bits in 0u32..256 {
        let kept = |i: usize| bits & (1 << i) != 0;
        let entries: Vec<_> = (0..8)
            .map(|i| cache_stamp((i % 3) as u64, kept(i)).unwrap())
            .collect();
        for limit in 0..=9 {
            let count = bits.count_ones() as usize;
            let mut reference: Vec<_> = (0..8).filter(|&i| !kept(i)).collect();
            reference.sort_by_key(|&i| (i % 3, i));
            reference.truncate(8usize.saturating_sub(limit.max(count)));
            let mut actual = [99; 8];
            let n = eviction_indices(&entries, limit, count, &mut actual).unwrap();
            assert_eq!(&actual[..n], reference);
            assert!(actual[n..].iter().all(|&x| x == 99));
        }
    }
}
