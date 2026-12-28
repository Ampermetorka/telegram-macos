#![forbid(unsafe_code)]

use telegram_folder_badges::*;

#[test]
fn one_folder_cannot_change_the_next_folders_badge() {
    let peers: Vec<_> = (0..8)
        .map(|i| Peer {
            unread: Some(Unread {
                tag: Tag::Contact,
                group: Group::Root,
                muted: i % 2 == 0,
                in_totals: true,
            }),
            owner: (i == 1).then_some(0),
            secret_chats: if i == 0 { &[1] } else { &[] },
        })
        .collect();
    let folders: Vec<_> = (0..18)
        .map(|i| Folder {
            categories: [i % 2 == 0; 5],
            exclude_archived: false,
            exclude_muted: i % 3 == 0,
            included: if i % 4 == 0 { &[0, 2, 3, 4, 5] } else { &[0] },
            pinned: if i % 3 == 1 { &[2] } else { &[] },
            excluded: if i % 4 == 1 { &[3] } else { &[] },
        })
        .collect();
    let separate: Vec<_> = folders
        .iter()
        .flat_map(|f| corrections(&peers, std::slice::from_ref(f)))
        .collect();
    assert!(separate.windows(2).any(|p| p[0] != p[1]));
    assert_eq!(corrections(&peers, &folders), separate);
}
