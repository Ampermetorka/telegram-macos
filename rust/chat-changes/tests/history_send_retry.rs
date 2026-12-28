#![forbid(unsafe_code)]

use telegram_chat_changes::*;

#[test]
fn retry_and_acknowledgment_do_not_append_a_second_row() {
    use HistoryRowDelivery::{Failed, Sending, Sent};
    let row =
        |delivery| HistoryChangeRow { direction: HistoryRowDirection::Outgoing, delivery, ..HistoryChangeRow::new(4) };
    let view = HistoryChangeViewport::new([4].into(), Some(4), true, true);
    for (a, b) in [(Sending, Failed), (Failed, Sending), (Sending, Sent)] {
        let changes = HistoryChangeClassifier::classify(&[row(a)], &[row(b)], &view);
        assert_eq!(changes.common_count, 1);
        assert!(changes.arrivals.is_empty());
        assert!(!changes.has_live_edge_arrivals());
        if b == Failed {
            assert!(changes.events.contains(&HistoryChangeEvent::OwnSendFailed(vec![4])));
        }
        if b == Sent {
            assert!(changes.events.contains(&HistoryChangeEvent::OwnSendCompleted(vec![4])));
        }
    }
}
