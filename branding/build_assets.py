#!/usr/bin/env python3
"""Restore the approved 28C branding exports; see branding/README.md."""
import argparse
from pathlib import Path, PurePosixPath
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent.parent
ARCHIVE = ROOT / "branding" / "assets-28c.zip"

def restore(root=ROOT, icons_only=False, android_only=False):
    root = Path(root).resolve()
    with ZipFile(ARCHIVE) as archive:
        entries = []
        seen = set()
        for item in archive.infolist():
            parts = PurePosixPath(item.filename).parts
            if len(parts) < 3 or parts[0] not in ("icons", "extra"):
                raise ValueError(item.filename)
            if ".." in parts or "\\" in item.filename: raise ValueError(item.filename)
            rel = Path(*parts[1:])
            if rel.parts[0] not in ("android", "ios", "web", "assets", "branding"): raise ValueError(item.filename)
            dest = (root / rel).resolve()
            if not dest.is_relative_to(root) or dest in seen: raise ValueError(item.filename)
            seen.add(dest)
            if android_only and (parts[0] != "icons" or rel.parts[0] != "android"): continue
            if icons_only and parts[0] != "icons": continue
            entries.append((item, dest))
        if not entries: raise ValueError("Archive has no matching exports")
        bad = archive.testzip()
        if bad: raise ValueError("Corrupt archive entry: " + bad)
        for item, dest in entries:
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(archive.read(item))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--icons-only", action="store_true")
    parser.add_argument("--android-only", action="store_true")
    args = parser.parse_args()
    restore(icons_only=args.icons_only, android_only=args.android_only)
    print("MILI_BRAND_ASSETS_DONE")

if __name__ == "__main__":
    main()