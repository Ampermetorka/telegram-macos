use telegram_models::{Error, Limits, NoResources, read};

#[test]
fn corners_with_the_same_values_share_the_first_vertex() {
    let mut seed = 1u32;
    let mut below = |limit: usize| {
        seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
        (seed >> 16) as usize % limit
    };
    for number in 0..200 {
        let (points, places) = (3 + below(6), 1 + below(40));
        let mut text = String::from("vn 0 0 1\nvn 0 1 0\n");
        for index in 0..points {
            text += &format!("v {index} {} 0\n", index * index);
        }
        for index in 0..places {
            text += &format!("vt {} 1\n", index / 2);
        }
        let mut seen: Vec<[usize; 3]> = Vec::new();
        let mut expected = Vec::new();
        for _ in 0..1 + below(300) {
            let first = below(points);
            text += "f";
            for step in 0..3 {
                let (point, place, normal) = ((first + step) % points, below(places), below(2));
                text += &format!(" {}/{}/{}", point + 1, place + 1, normal + 1);
                let key = [point, place / 2, normal];
                expected.push(seen.iter().position(|known| *known == key).unwrap_or(seen.len()) as u32);
                if expected.last() == Some(&(seen.len() as u32)) {
                    seen.push(key);
                }
            }
            text += "\n";
        }
        let model = read(text.as_bytes(), "obj", Limits::STANDARD, &NoResources).unwrap();
        let mesh = &model.meshes[0];
        assert_eq!(mesh.indices, expected, "model {number}");
        let positions = seen.iter().flat_map(|key| [key[0] as f32, (key[0] * key[0]) as f32, 0.0]);
        assert!(mesh.positions.iter().copied().eq(positions), "model {number}");
        let texcoords = seen.iter().flat_map(|key| [key[1] as f32, 0.0]);
        assert!(mesh.texcoords.iter().copied().eq(texcoords), "model {number}");
        let normals = seen.iter().flat_map(|key| if key[2] == 0 { [0.0, 0.0, 1.0] } else { [0.0, 1.0, 0.0] });
        assert!(mesh.normals.iter().copied().eq(normals), "model {number}");
    }
}

#[test]
fn unusual_corners_are_read_as_before() {
    let head = "v 0 0 0\nv 1 0 0\nv 0 1 0\nvt 0 0\nvt 1 1\nvn 0 0 1\n";
    let read = |face: &str| read(format!("{head}{face}").as_bytes(), "obj", Limits::STANDARD, &NoResources);
    let plain = read("f 1/1/1 2/2/1 3/1/1\n").unwrap();
    for face in [
        "f  1/1/1\t2/2/1  3/1/1",
        "f 1/1/1 2/2/1 3/1/1#note",
        "f 1/1/1 2/2/1 \\\r\n3/1/1",
        "f +1/1/1 2/+2/1 3/1/1",
        "f -3/-2/-1 2/2/1 -1/1/1",
        "f 0000000001/1/1 2/0000000002/1 3/1/0000000001",
    ] {
        assert_eq!(read(face).as_ref(), Ok(&plain), "{face}");
    }
    let bare = read("f 1 2 3").unwrap();
    for face in ["f 1/ 2/ 3/", "f 1// 2// 3//", "f 1/0/0 2/x/0 3/0/x", "f 1/// 2/ 3", "f 1/9999999999999999999 2 3"] {
        assert_eq!(read(face).unwrap().meshes[0].indices, bare.meshes[0].indices, "{face}");
    }
    for face in ["f 0 1 2", "f x 1 2", "f 1x 2 3", "f /1 2 3", "f 1 2 9999999999", "f 1.5 2 3", "f 1 2 -4"] {
        assert_eq!(read(face), Err(Error::Malformed), "{face}");
    }
}

#[test]
fn both_byte_orders_give_the_same_model() {
    let mut seed = 7u32;
    let mut below = |limit: usize| {
        seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
        (seed >> 16) as usize % limit
    };
    let mut refused = 0;
    for number in 0..2000 {
        let (points, faces) = (3 + below(6), 1 + below(30));
        let kind = ["int", "uint"][below(2)];
        let name = ["face", "face", "tristrips"][below(3)];
        let damage = below(3) == 0;
        let head = |order| {
            format!(
                "ply\nformat binary_{order}_endian 1.0\nelement vertex {points}\nproperty float x\nproperty float y\nproperty float z\nelement {name} {faces}\nproperty list uchar {kind} vertex_indices\nend_header\n"
            )
            .into_bytes()
        };
        let mut files = [head("little"), head("big")];
        for index in 0..points {
            for value in [index as f32, (index * index) as f32, 0.0] {
                files[0].extend(value.to_le_bytes());
                files[1].extend(value.to_be_bytes());
            }
        }
        for _ in 0..faces {
            let count = [3, 3, 3, 3, 4, 2][below(6)];
            files.iter_mut().for_each(|file| file.push(count));
            for _ in 0..count {
                let index = if damage && below(20) == 0 { below(20) as i32 - 10 } else { below(points) as i32 };
                files[0].extend(index.to_le_bytes());
                files[1].extend(index.to_be_bytes());
            }
        }
        if number % 5 == 0 {
            let end = files[0].len() - 1 - below(40);
            files[0].truncate(end);
            files[1].truncate(end - "little".len() + "big".len());
        }
        let limits = Limits { max_triangles: if below(8) == 0 { below(20) } else { 1000 }, ..Limits::STANDARD };
        let [little, big] = files.map(|file| read(&file, "ply", limits, &NoResources));
        refused += usize::from(little.is_err());
        assert_eq!(little, big, "model {number}");
    }
    assert!((200..1500).contains(&refused), "{refused}");
}
