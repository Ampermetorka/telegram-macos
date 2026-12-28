#![forbid(unsafe_code)]

use telegram_png_writer::*;

#[test]
fn compressed_and_stored_pngs_have_complete_chunk_boundaries() {
    for (w, h) in [(1u32, 33u32), (257, 3), (1025, 17)] {
        for compressed in [false, true] {
            let pixels = vec![255; (w * h * 4) as usize];
            let png = encode(w.into(), h.into(), &pixels, compressed).unwrap();
            assert_eq!(&png[..8], b"\x89PNG\r\n\x1a\n");
            let mut rest = &png[8..];
            let mut image_bytes = 0;
            let mut header = false;
            loop {
                let n = u32::from_be_bytes(rest[..4].try_into().unwrap()) as usize;
                match &rest[4..8] {
                    b"IHDR" => {
                        assert!(!header);
                        assert_eq!(n, 13);
                        assert_eq!(rest[8..12], w.to_be_bytes());
                        assert_eq!(rest[12..16], h.to_be_bytes());
                        header = true;
                    }
                    b"IDAT" => {
                        assert!(header);
                        image_bytes += n;
                    }
                    b"IEND" => {
                        assert_eq!(n, 0);
                        assert!(image_bytes > 0);
                        assert_eq!(rest.len(), 12);
                        break;
                    }
                    _ => {}
                }
                rest = &rest[n + 12..];
            }
        }
    }
}
