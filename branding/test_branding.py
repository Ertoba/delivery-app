import json
import struct
# Deterministic checks for the curated 28C branding exports.
import hashlib
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from zipfile import ZipFile
import build_assets as branding
def canonical(name, data): return data.replace(b"\r\n", b"\n") if name.endswith((".xml", ".json", ".svg")) else data

class BrandingTest(unittest.TestCase):
    def test_approved_sources(self):
        self.assertEqual(hashlib.sha256((branding.ROOT / "branding/mili-mark.svg").read_bytes()).hexdigest(), "b57ab6728beaf127200cfa35982a76de811fbddb68253ab164d5ac0fa91608c3")
        self.assertEqual(hashlib.sha256((branding.ROOT / "branding/ios-icon-28c.png").read_bytes()).hexdigest(), "17e49a7b1683be579d76ca7ccf14b535757e96bda944c9280ff23de60ff05a9d")
        self.assertEqual(hashlib.sha256((branding.ROOT / "assets/image/brand_mark.png").read_bytes()).hexdigest(), "8d8389571cba87fb3fde2f66f7c37c1cc2670c88bc4d510a20e515501258888e")

    def test_ios_manifest_dimensions(self):
        icons = branding.ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
        images = [x for x in json.loads((icons / "Contents.json").read_text(encoding="utf-8"))["images"] if "filename" in x]
        self.assertEqual(len(images), 19)
        for x in images:
            png = (icons / x["filename"]).read_bytes()
            self.assertEqual(png[:8], bytes([137, 80, 78, 71, 13, 10, 26, 10]))
            size = round(float(x["size"].split("x")[0]) * int(x["scale"][:-1]))
            self.assertEqual(struct.unpack(">IIBB", png[16:26]), (size, size, 8, 2), x["filename"])

    def test_archive_matches_checkout(self):
        with ZipFile(branding.ARCHIVE) as archive:
            self.assertIsNone(archive.testzip())
            names = archive.namelist()
            self.assertEqual(len(names), 62)
            self.assertEqual(len(names), len(set(names)))
            for name in names:
                self.assertEqual(canonical(name, archive.read(name)), canonical(name, (branding.ROOT / name.split("/", 1)[1]).read_bytes()), name)
            android = sorted(n for n in names if n.startswith("icons/android/"))
            self.assertEqual(len(android), 25)
            digest = hashlib.sha256()
            for name in android:
                digest.update(name.encode() + b"\0" + archive.read(name))
            self.assertEqual(digest.hexdigest(), "2ebe2cfe287a45faa68cbe245722836f30f9f4f2400ec608ed2c06d1f3ac150f")

    def test_restore_filters(self):
        with ZipFile(branding.ARCHIVE) as archive:
            names = archive.namelist()
            for options, prefix in (({}, None), ({"icons_only": True}, "icons/"), ({"android_only": True}, "icons/android/")):
                with tempfile.TemporaryDirectory() as directory:
                    root = Path(directory)
                    branding.restore(root, **options)
                    wanted = [n for n in names if prefix is None or n.startswith(prefix)]
                    expected = {n.split("/", 1)[1]: archive.read(n) for n in wanted}
                    actual = {p.relative_to(root).as_posix(): p.read_bytes() for p in root.rglob("*") if p.is_file()}
                    self.assertEqual(actual, expected)

    def test_rejects_traversal_before_writing(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory) / "out"
            evil = Path(directory) / "evil.zip"
            with ZipFile(evil, "w") as archive:
                archive.writestr("icons/android/safe.png", b"ok")
                archive.writestr("icons/android/../../escape", b"no")
            with patch.object(branding, "ARCHIVE", evil):
                with self.assertRaises(ValueError):
                    branding.restore(root)
            self.assertFalse(root.exists())

    def test_notification_vector(self):
        import xml.etree.ElementTree as ET
        ns = "{http://schemas.android.com/apk/res/android}"
        svg = ET.parse(branding.ROOT / "branding/mili-mark.svg").getroot()
        vector = ET.parse(branding.ROOT / "android/app/src/main/res/drawable/mili_notification_icon.xml").getroot()
        self.assertEqual(vector.tag, "vector")
        self.assertEqual((vector.get(ns + "width"), vector.get(ns + "height")), ("24dp", "24dp"))
        self.assertEqual((vector.get(ns + "viewportWidth"), vector.get(ns + "viewportHeight")), ("1024", "1024"))
        self.assertEqual(len(vector), 2)
        self.assertEqual([p.get("d") for p in svg if p.tag.endswith("path")], [p.get(ns + "pathData") for p in vector])
        self.assertTrue(all(p.get(ns + "fillColor") == "#FFFFFFFF" and p.get(ns + "fillType") == "evenOdd" for p in vector))
if __name__ == "__main__":
    unittest.main()