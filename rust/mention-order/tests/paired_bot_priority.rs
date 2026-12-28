#![forbid(unsafe_code)]

use telegram_mention_order::*;

#[test]
fn the_paired_bot_appears_once_even_at_the_recent_score_boundary() {
    let bot = Candidate {
        id: 1,
        kind: Kind::InlineBot,
        username: Some("ArtBot"),
        name_matches: false,
        has_raw_title: true,
        deleted: false,
    };
    let member = Candidate { id: 2, kind: Kind::User, ..bot };
    let account = Candidate { id: 3, ..member };
    let recent = [(bot, 1.), (Candidate { id: 4, ..bot }, 0.14), (Candidate { id: 5, ..bot }, 0.139)];
    for channel in [false, true] {
        let hits = mentions(&[bot, member, account], &recent, Some(bot), "ar", 3, channel).unwrap();
        let mut wanted = vec![Source::Paired, Source::Recent(1)];
        if !channel {
            wanted.push(Source::Member(1));
        }
        assert_eq!(hits, wanted);
    }
}
