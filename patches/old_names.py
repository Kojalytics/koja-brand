#!/usr/bin/env python3
"""Usage: old_names.py <app-id>   (run in the app's repo, after visible_rename.pl; rebrand.sh calls it)

The apps shipped as WordKoja, FilmKoja … before they got their kojalytics.com names. Some of those
names are stored: in customers' files (fonts, colour profiles, devices) and in their settings
(shortcut sets, presets). The code writes the new name; these rules make it read the earlier one too.
Texts with an earlier name are listed in <app-id>.keep, or the next run would rename them.

Each rule is (file, text as the rename leaves it, text with the rule). A rule already applied is
skipped; a rule whose text is gone stops the run, so that an update can't drop it unnoticed.
"""
import sys
from pathlib import Path

RULES = {
    "cadcraft": [
        # Drawings name the built-in font and the plot device.
        ("crates/fonts/src/lib.rs",
         'pub const BUILTIN_FONT: &str = "Koja CAD Stroke";\n',
         'pub const BUILTIN_FONT: &str = "Koja CAD Stroke";\n'
         "/// Its name in drawings saved while the app was named CADKoja.\n"
         'pub const EARLIER_BUILTIN_FONT: &str = "CADKoja Stroke";\n'),
        ("crates/fonts/src/lib.rs",
         "if n.is_empty() || n.eq_ignore_ascii_case(BUILTIN_FONT) {",
         "if n.is_empty() || n.eq_ignore_ascii_case(BUILTIN_FONT) || n.eq_ignore_ascii_case(EARLIER_BUILTIN_FONT) {"),
        ("crates/fonts/src/ttf.rs",
         "k == crate::BUILTIN_FONT.to_ascii_lowercase() || k == \"txt\"",
         "k == crate::BUILTIN_FONT.to_ascii_lowercase() || k == crate::EARLIER_BUILTIN_FONT.to_ascii_lowercase() || k == \"txt\""),
        ("crates/engine/src/cmd/plotters.rs",
         "BUILTIN.iter().find(|(b, _, _)| b.eq_ignore_ascii_case(n)) {",
         "BUILTIN.iter().find(|(b, _, _)| b.eq_ignore_ascii_case(n) || "
         'b.replacen("Koja CAD", "CADKoja", 1).eq_ignore_ascii_case(n)) {'),
        # The test looks its font up by the name it registered it under.
        ("crates/fonts/src/craft_fonts.rs", '"Koja CAD Static Test"', '"CADCraft Static Test"'),
    ],
    "deckcraft": [
        # The default theme, by name in every presentation made with it.
        ("crates/pptx/src/read/theme.rs",
         'name: root.attr("name").unwrap_or("Theme").to_string(), ..Default::default() };',
         'name: root.attr("name").map_or("Theme", |n| match n { "DeckKoja" => "Koja Present", n => n }).to_string(), '
         "..Default::default() };"),
    ],
    "designcraft": [
        ("crates/color/src/cms/mod.rs",
         "        GENERIC_CMYK => Ok(CmykSpace::Generic(generic())),",
         '        GENERIC_CMYK | "DesignKoja Generic CMYK (SWOP-like)" => Ok(CmykSpace::Generic(generic())),'),
    ],
    "filmcraft": [
        # The creator field of DPX images. The rename passes byte strings over; this one also has to
        # fill its range exactly, or exporting a DPX sequence stops with an internal error.
        ("crates/export/src/raster.rs",
         'hd[160..169].copy_from_slice(b"FilmKoja");',
         'hd[160..170].copy_from_slice(b"Koja Video");'),
        ("crates/engine/src/shortcuts.rs",
         "            Ok(f) => {\n                self.preset = f.name.clone();",
         "            Ok(mut f) => {\n"
         '                if f.name == "FilmKoja Default" {\n'
         "                    f.name = DEFAULT_PRESET.into();\n"
         "                }\n"
         "                self.preset = f.name.clone();"),
        # Projects name the renderer.
        ("crates/project/src/lib.rs",
         "pub struct ProjectSettings {\n    pub renderer: String,",
         'pub struct ProjectSettings {\n    #[serde(deserialize_with = "renderer_name")]\n    pub renderer: String,'),
        ("crates/project/src/lib.rs",
         "fn title_safe_default() -> (f64, f64) {",
         "/// The renderer's name; projects saved while the app was named FilmKoja say so in it.\n"
         "fn renderer_name<'de, D: serde::Deserializer<'de>>(d: D) -> Result<String, D::Error> {\n"
         '    String::deserialize(d).map(|name| name.replace("FilmKoja", "Koja Video"))\n'
         "}\n"
         "fn title_safe_default() -> (f64, f64) {"),
    ],
    "lightcraft": [
        # The writing app in exported videos (byte strings, which the rename passes over).
        ("crates/codecs/src/video.rs", 'b"LightKoja video\\0"', 'b"Koja RAW video\\0"'),
        ("crates/codecs/src/video.rs", 'el(0x4D80, b"LightKoja")', 'el(0x4D80, b"Koja RAW")'),
        ("crates/codecs/src/video.rs", 'el(0x5741, b"LightKoja")', 'el(0x5741, b"Koja RAW")'),
        # `open -a` finds an app by its file name.
        ("apps/lightcraft/src/editors.rs",
         "found.map_or_else(|| PHOTOCRAFT.to_string(), ",
         'found.map_or_else(|| "PhotoKoja".to_string(), '),
    ],
    "photocraft": [
        ("crates/cms/src/builtin.rs",
         "alias.or_else(|| Builtin::ALL.into_iter().find(|b| b.description().eq_ignore_ascii_case(s)))",
         "alias.or_else(|| {\n"
         "            // Descriptions saved while the app was named PhotoKoja are accepted too.\n"
         "            Builtin::ALL.into_iter().find(|b| {\n"
         "                let d = b.description();\n"
         '                d.eq_ignore_ascii_case(s) || d.replace("Koja Photo", "PhotoKoja").eq_ignore_ascii_case(s)\n'
         "            })\n"
         "        })"),
    ],
    "vectorcraft": [
        # The Software field of exported TIFF images (a byte string, which the rename passes over).
        ("crates/render/src/encode/tiff.rs",
         '(305, Values::Ascii(b"VectorKoja\\0".to_vec())),',
         '(305, Values::Ascii(b"Koja Vector\\0".to_vec())),'),
        ("crates/ui-egui/src/shortcut_editor.rs",
         '&[("Illustrator Defaults", "Classic Defaults")];',
         '&[("Illustrator Defaults", "Classic Defaults"), ("VectorKoja Defaults", "Koja Vector Defaults")];'),
        ("crates/pdf/src/presets.rs",
         'if name.eq_ignore_ascii_case("default") {',
         'if name.eq_ignore_ascii_case("default") || name.eq_ignore_ascii_case("VectorKoja Default") {'),
        ("crates/color/src/cms/mod.rs",
         '&[("Adobe RGB (1998) compatible", WIDE_GAMUT_RGB)];',
         '&[("Adobe RGB (1998) compatible", WIDE_GAMUT_RGB), ("VectorKoja Generic CMYK (SWOP-like)", GENERIC_CMYK)];'),
    ],
}

# Binary files that name the app where customers read it: (file, name in it, new name of the same length).
BINARY = {
    "photocraft": [
        # The profile name in CMYK files ("Koja Photo Coated CMYK …"), as crates/cms/src/synth.rs writes it.
        ("crates/cms/profiles/photocraft-coated-cmyk.icc", "PhotoCraft Coated CMYK", "Koja Photo Coated CMYK"),
    ],
}

app = sys.argv[1]
for name, before, after in BINARY.get(app, []):
    path, old, new = Path(name), before.encode("utf-16-be"), after.encode("utf-16-be")
    data = path.read_bytes()
    if new in data:
        continue
    if old not in data or len(old) != len(new):
        sys.exit(f"error: patches/old_names.py: {app}: {name} does not name {before!r}")
    path.write_bytes(data.replace(old, new))
    print(f"{name}: {after}")
done = 0
for name, before, after in RULES.get(app, []):
    path = Path(name)
    text = path.read_text(encoding="utf-8") if path.is_file() else ""
    if after in text:
        continue
    if before not in text:
        sys.exit(f"error: patches/old_names.py: {app}: {name} no longer has\n  {before.strip()}\n"
                 "Keep the earlier name readable there by hand and update the rule.")
    path.write_text(text.replace(before, after), encoding="utf-8")
    done += 1
print(f"earlier names stay readable: {len(RULES.get(app, []))} rules, {done} newly applied")
