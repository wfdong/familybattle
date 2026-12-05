"""Verify campaign files and write the image manifest. Pass the V1.0 asset directory."""
import csv
import json
from pathlib import Path
import struct
import subprocess
import sys

root = Path(sys.argv[1])
panels = json.loads((root / "source/campaign.json").read_text(encoding="utf-8"))
assert len(panels) == 8
choices = {
    "iphone": ((1206, 2622), 8),
    "ipad": ((2064, 2752), 8),
    "iphone_medium": ((1206, 2622), 1),
}
files = []
gallery = {
    "air-hockey-active", "championship", "computer-active", "computer-difficulty",
    "cup-full", "family-active", "family-setup", "fishing-bite", "fishing-catch",
    "home-free", "home-full", "iap-review", "quick-cup-preview", "quick-cup-setup",
    "tournament-standings",
}
for name, (dimensions, count) in choices.items():
    shots = sorted((root / name).glob("*.png"))
    expected = [f"{index:02d}-{panel['slug']}.png" for index, panel in enumerate(panels[:count], 1)]
    assert [shot.name for shot in shots] == expected, (name, expected)
    for shot in shots:
        data = shot.read_bytes()
        assert data[:8] == b"\x89PNG\r\n\x1a\n", shot
        assert struct.unpack(">II", data[16:24]) == dimensions, shot
        assert data[24:26] == bytes([8, 2]), f"Expected opaque RGB/8: {shot}"
        profile = subprocess.check_output(["sips", "-g", "profile", str(shot)], text=True)
        assert "sRGB" in profile, shot
        files.append(("campaign", shot))

    source = root / "raw_captures" / name
    expected_captures = {"home-free"} if name == "iphone_medium" else gallery
    capture_dimensions = (1320, 2868) if name == "iphone" else dimensions
    raws = sorted(source.glob("*.png"))
    assert {path.stem for path in raws} == expected_captures, source
    for raw in raws:
        with raw.open("rb") as capture:
            header = capture.read(24)
        assert header[:8] == b"\x89PNG\r\n\x1a\n", raw
        assert struct.unpack(">II", header[16:24]) == capture_dimensions, raw

for name in ("contact-iphone.png", "contact-ipad.png"):
    path = root / name
    assert path.is_file(), path
    files.append(("contact-sheet", path))

def rgba_pixels(path):
    return subprocess.check_output(
        ["ffmpeg", "-v", "error", "-i", str(path), "-frames:v", "1", "-pix_fmt", "rgba", "-f", "rawvideo", "-"]
    )


review = root / "iap_review/unlock-full-game-xcode-local.png"
original = root / "raw_captures/iphone/iap-review.png"
header = review.read_bytes()[:26]
assert struct.unpack(">II", header[16:24]) == (1320, 2868), review
assert header[24:26] == bytes([8, 2]), f"Expected opaque RGB/8: {review}"
assert rgba_pixels(review) == rgba_pixels(original), f"Review capture pixels were changed: {review}"
files.append(("review-xcode-local", review))
files.extend(("unmodified-capture", path) for path in sorted((root / "raw_captures").rglob("*.png")))
with (root / "image-manifest.csv").open("w", encoding="utf-8", newline="") as out:
    writer = csv.writer(out, lineterminator="\n")
    writer.writerow(["kind", "path", "width_px", "height_px", "bytes"])
    for kind, file in files:
        header = file.read_bytes()[:24]
        assert header[:8] == b"\x89PNG\r\n\x1a\n", file
        writer.writerow([kind, file.relative_to(root), *struct.unpack(">II", header[16:24]), file.stat().st_size])
print(f"Verified {sum(count for _, count in choices.values())} campaign PNGs and indexed {len(files)} images.")
