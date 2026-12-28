use std::cmp::Reverse;

pub fn nice_percent(votes: &[i32], total: i32) -> Vec<i64> {
    let mut result = vec![0; votes.len()];
    if total <= 0 {
        return result;
    }
    let total = i64::from(total);
    let mut left = 100;
    for (&vote, percent) in votes.iter().zip(&mut result) {
        *percent = i64::from(vote) * 100 / total;
        left -= *percent;
    }
    if left > 0 && left as u64 <= votes.len() as u64 {
        let mut items = Vec::with_capacity(votes.len());
        for (index, (&vote, &percent)) in votes.iter().zip(&result).enumerate() {
            let remainder = i64::from(vote) * 100 - percent * total;
            items.push((Reverse(remainder), percent, index));
        }
        items.sort_unstable();
        for tied in items.chunk_by(|a, b| (a.0, a.1) == (b.0, b.1)) {
            if tied[0].0 == Reverse(0) {
                break;
            }
            if tied.len() as i64 <= left {
                left -= tied.len() as i64;
                for &(_, _, place) in tied {
                    result[place] += 1;
                }
            }
        }
    }
    result
}
