#![forbid(unsafe_code)]

use xkb_rules::*;

#[test]
fn a_repeated_language_keeps_its_physical_group_number() {
    let mut xml = String::from("<xkbConfigRegistry><layoutList>");
    for (name, code) in [("us", "eng"), ("ru", "rus"), ("gb", "eng"), ("xx", "und")] {
        xml.push_str(&format!("<layout><configItem><name>{name}</name><languageList><iso639Id>{code}</iso639Id></languageList></configItem></layout>"));
    }
    xml.push_str("</layoutList></xkbConfigRegistry>");
    let registry = Registry::parse(xml.as_bytes()).unwrap();
    let expected = [Some("en"), None, Some("ru"), Some("en"), None, Some("ru")];
    for group in -1..=6 {
        let (languages, active) = registry.resolve("us,,ru,gb,xx,ru", ",,missing,,,", group);
        assert_eq!(languages, ["en", "ru"]);
        assert_eq!(active, expected.get(group as usize).copied().flatten());
    }
}
