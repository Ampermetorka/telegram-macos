#![forbid(unsafe_code)]

use telegram_table_editing::*;

#[test]
fn deleting_columns_retains_the_original_owner_of_each_surviving_slot() {
    let cell = |id, colspan| Cell {
        id,
        blocks: std::sync::Arc::<[u8]>::from([id]),
        style: (),
        is_header: id < 4,
        colspan,
        rowspan: 1,
    };
    let table = Table {
        columns: vec![10., 20., 30., 40., 50.],
        rows: vec![
            Row { id: 10, height: None, cells: vec![cell(1, 1), cell(2, 3), cell(3, 1)] },
            Row { id: 11, height: None, cells: (4..=8).map(|i| cell(i, 1)).collect() },
        ],
    };
    for start in 0..5 {
        for end in start..5 {
            let mut changed = table.clone();
            changed.remove_columns(start, end);
            let mut kept: Vec<_> = (0..5).filter(|i| !(start..=end).contains(i)).map(|i| i as usize).collect();
            if kept.is_empty() {
                kept.push(0);
            }
            let map = TableMap::new(&changed);
            assert!(map.is_well_formed());
            assert_eq!(map.columns(), kept.len());
            for (i, &was) in kept.iter().enumerate() {
                assert_eq!(changed.columns[i], table.columns[was]);
                assert_eq!(map.anchor(0, i).unwrap().id, [1, 2, 2, 2, 3][was]);
                assert_eq!(map.anchor(1, i).unwrap().id, 4 + was as u8);
            }
        }
    }
}
