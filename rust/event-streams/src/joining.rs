use crate::Kind;
use std::collections::HashSet;
use telegram_characters::canonical;

const MAX_IDS: usize = 200;

pub fn joined_field(kind: Kind) -> Option<&'static str> {
    match kind {
        Kind::Delete => Some("messageIds"),
        Kind::ChatListChange => Some("peerIds"),
        _ => None,
    }
}

pub fn joined_ids<'a>(
    waiting: impl IntoIterator<Item = &'a str>,
    incoming: impl IntoIterator<Item = &'a str>,
) -> Vec<&'a str> {
    let ids = waiting.into_iter().chain(incoming);
    let capacity = ids.size_hint().0.min(MAX_IDS);
    let mut seen = HashSet::with_capacity(capacity);
    let mut joined = Vec::with_capacity(capacity);
    joined.extend(ids.filter(|id| seen.insert(canonical(id))).take(MAX_IDS));
    joined
}
