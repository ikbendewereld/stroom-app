"""Tekent het app-icoon van Stroom en schrijft alle formaten voor macOS."""
import json, math, os, sys
from PIL import Image, ImageDraw

INK = (31, 26, 46, 255)
CREAM = (243, 233, 210, 255)
COLORS = [(255, 107, 87), (255, 193, 69), (31, 181, 168), (184, 161, 255)]
S = 1024

def draw():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m, r = 100, 185  # marge en hoekstraal volgens het macOS-raster
    # harde schaduw
    d.rounded_rectangle([m + 22, m + 30, S - m + 22, S - m + 30], r, fill=INK)
    d.rounded_rectangle([m, m, S - m, S - m], r, fill=CREAM, outline=INK, width=26)
    # zon met strepen
    cx, cy, rad = S // 2, 455, 245
    sun = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sun)
    band = (2 * rad) // len(COLORS)
    for i, c in enumerate(COLORS):
        top = cy - rad + i * band
        sd.rectangle([cx - rad, top, cx + rad, top + band + 1], fill=c + (255,))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=255)
    img.paste(sun, (0, 0), mask)
    d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], outline=INK, width=24)
    # golven (de 'stroom')
    for k, y in enumerate([770, 838]):
        pts = []
        for x in range(m + 120, S - m - 119, 2):
            pts.append((x, y + 22 * math.sin((x - m) / 58.0 + k * 1.4)))
        for (x, yy) in pts:
            d.ellipse([x - 15, yy - 15, x + 15, yy + 15], fill=INK)
    return img

def main(out_dir):
    base = draw()
    images = []
    for size in (16, 32, 128, 256, 512):
        for scale in (1, 2):
            px = size * scale
            name = f"icon_{size}x{size}{'@2x' if scale == 2 else ''}.png"
            base.resize((px, px), Image.LANCZOS).save(os.path.join(out_dir, name))
            images.append({"idiom": "mac", "size": f"{size}x{size}", "scale": f"{scale}x", "filename": name})
    with open(os.path.join(out_dir, "Contents.json"), "w") as f:
        json.dump({"images": images, "info": {"version": 1, "author": "xcode"}}, f, indent=2)

if __name__ == "__main__":
    main(sys.argv[1])
