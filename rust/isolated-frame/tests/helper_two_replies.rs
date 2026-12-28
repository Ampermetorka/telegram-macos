#![forbid(unsafe_code)]

use telegram_isolated_frame::*;

#[test]
fn two_adjacent_replies_survive_each_possible_read_boundary() {
    let frame = |request_id, payload| {
        Frame::<()>::new(
            Header { kind: Kind::Reply, generation: 1, request_id, operation: 2, detail: 0, payload_bytes: 0 },
            payload,
        )
    };
    let frames = [frame(8, vec![4; 19]), frame(9, vec![1, 2, 3])];
    let data: Vec<_> = frames.iter().flat_map(|f| f.encoded().unwrap()).collect();
    for cut in 0..=data.len() {
        let mut decoder = Decoder::<()>::new();
        let mut admissions = Vec::new();
        let mut received = Vec::new();
        for chunk in [&data[..cut], &data[cut..]] {
            decoder.append(chunk.to_vec());
            while let Some(value) = decoder
                .next_frame(|h| {
                    admissions.push(h.request_id);
                    Ok::<_, ()>(())
                })
                .unwrap()
            {
                received.push(value);
            }
        }
        decoder.finish().unwrap();
        assert_eq!(received, frames);
        assert_eq!(admissions, [8, 9]);
    }
}
