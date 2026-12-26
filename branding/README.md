# MILI 28C branding assets

The Android launcher resources are curated exports from the 28C kit's 06-Android/res directory. The iOS icons use the approved 28C master. assets/image/brand_mark.png is the approved kit mark.

branding/assets-28c.zip snapshots the checked-in icon and supporting assets. build_assets.py restores those exports; it does not redraw artwork or read icon-config.json.

Restore overwrites matching files. Review or back up local changes before running it from the repository root with Python 3:

    python branding/build_assets.py
    python branding/build_assets.py --icons-only
    python branding/build_assets.py --android-only

The default restores all archived entries. --icons-only restores the icons group; --android-only restores only Android icon resources. The curated in-app brand mark is not regenerated.

Run python branding/test_branding.py to validate the snapshot, Android kit digest, iOS icon dimensions and restore filters. Tests use temporary directories for restore checks.

When updating artwork, update the relevant exports and snapshot together, then run the tests. The GitHub workflow validates assets with read-only permissions; it does not auto-commit or move main.
