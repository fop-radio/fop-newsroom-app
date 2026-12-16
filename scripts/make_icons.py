#!/usr/bin/env python3
"""Build the FOP Newsroom app icon from the station logo in the CMS.

Usage: python make_icons.py https://cms.example.com

Same logo as the listener app, plus a navy "NEWSROOM" band, so staff can tell
the two apps apart on their phones.

Writes:
  assets/icon/icon.png             1024x1024 on white (iOS, web, legacy Android)
  assets/icon/icon_foreground.png  1024x1024 inside Android's adaptive-icon safe zone
Exits non-zero if no logo is set, so the build keeps Flutter's default icon.
"""
import io
import json
import pathlib
import sys
import urllib.request

from PIL import Image, ImageDraw, ImageFont

NAVY = (0, 14, 91, 255)
ORANGE = (250, 123, 0, 255)

base = sys.argv[1].rstrip("/") if len(sys.argv) > 1 else ""
if not base:
    sys.exit("CMS base URL missing")

with urllib.request.urlopen(f"{base}/items/app_global_config?fields=station_logo", timeout=20) as r:
    logo_id = (json.load(r).get("data") or {}).get("station_logo")
if not logo_id:
    sys.exit("No station_logo set in the CMS; keeping the default icon.")
if isinstance(logo_id, dict):
    logo_id = logo_id.get("id")

with urllib.request.urlopen(f"{base}/assets/{logo_id}?format=png&width=1024&height=1024&fit=inside", timeout=30) as r:
    logo = Image.open(io.BytesIO(r.read())).convert("RGBA")
bbox = logo.getchannel("A").getbbox()
if bbox:
    logo = logo.crop(bbox)


def font(px):
    for path in (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
    ):
        try:
            return ImageFont.truetype(path, px)
        except OSError:
            continue
    return ImageFont.load_default(size=px)


def compose(bg, box):
    """Logo above a NEWSROOM band, all inside a centred square of `box` x 1024 px."""
    size = 1024
    canvas = Image.new("RGBA", (size, size), bg)
    side = int(size * box)
    left = top = (size - side) // 2

    band_h = int(side * 0.24)
    gap = int(side * 0.05)
    logo_area = side - band_h - gap
    w, h = logo.size
    ratio = min(side / w, logo_area / h)
    img = logo.resize((max(1, int(w * ratio)), max(1, int(h * ratio))), Image.LANCZOS)
    canvas.alpha_composite(img, (left + (side - img.width) // 2, top + (logo_area - img.height) // 2))

    d = ImageDraw.Draw(canvas)
    y0 = top + side - band_h
    d.rounded_rectangle((left, y0, left + side, top + side), radius=band_h // 3, fill=NAVY)
    text = "NEWSROOM"
    px = int(band_h * 0.62)
    f = font(px)
    while d.textlength(text, font=f) > side * 0.86 and px > 10:
        px -= 2
        f = font(px)
    tb = d.textbbox((0, 0), text, font=f)
    tx = left + (side - (tb[2] - tb[0])) // 2 - tb[0]
    ty = y0 + (band_h - (tb[3] - tb[1])) // 2 - tb[1]
    d.text((tx, ty), text, font=f, fill=ORANGE)
    return canvas


out = pathlib.Path("assets/icon")
out.mkdir(parents=True, exist_ok=True)
compose((255, 255, 255, 255), 0.84).convert("RGB").save(out / "icon.png")
# Adaptive icons are cropped to a circle/squircle: keep everything within ~62%.
compose((255, 255, 255, 0), 0.62).save(out / "icon_foreground.png")
print(f"Newsroom icons written from logo {logo_id}")
