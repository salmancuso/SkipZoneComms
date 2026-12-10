"""One-off builder for the iOS 27 header + search results creative assets (2026-12-09)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

M = Path(sys.argv[1]); OUT_H = Path(sys.argv[2]); OUT_S = Path(sys.argv[3])
FONT_B = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
FONT_M = "/usr/share/fonts/truetype/google-fonts/Poppins-Medium.ttf"
rng = np.random.default_rng(7)

def grain(im, sigma):
    a = np.asarray(im).astype(np.float32)
    n = rng.normal(0, sigma, a.shape[:2])[..., None]
    return Image.fromarray(np.clip(a + n, 0, 255).astype(np.uint8))

# ---- Header 3840x1646, sphere centered ----
src = Image.open(M / "header/sphereHeader.png").convert("RGB")
W, H = src.size
cx, top, bot = 1007, 104, 680
band = src.crop((0, top, W, bot))
ext = cx + W // 2 - W          # extra width on the right so a W-wide window can center on cx
canvas = Image.new("RGB", (W + ext, bot - top))
canvas.paste(band, (0, 0))
edge = band.crop((W - 24, 0, W, band.height)).resize((ext, band.height), Image.Resampling.BILINEAR).filter(ImageFilter.GaussianBlur(18))
canvas.paste(edge, (W, 0))
mask = Image.linear_gradient("L").rotate(90).resize((60, band.height))
seam = canvas.crop((W - 30, 0, W + 30, band.height)).filter(ImageFilter.GaussianBlur(10))
canvas.paste(seam, (W - 30, 0), mask)
header = canvas.crop((cx - W // 2, 0, cx - W // 2 + W, band.height)).resize((3840, 1646), Image.Resampling.LANCZOS)
header = grain(header.filter(ImageFilter.UnsharpMask(radius=3, percent=35, threshold=2)), 2.2)
OUT_H.parent.mkdir(parents=True, exist_ok=True)
header.save(OUT_H, "PNG", optimize=True)

# ---- Search 2880x1920 (3:2) ----
SW, SH = 2880, 1920
bg = Image.open(M / "screenshots/backgrounds/WaveformBackground.png").convert("RGB")
bg = bg.crop((0, 40, 1152, 808)).resize((SW, SH), Image.Resampling.LANCZOS).filter(ImageFilter.GaussianBlur(1.2))
bg = grain(bg, 2.5).convert("RGBA")
phones = ["IMG_7845.png", "IMG_7887.png", "IMG_7891.png"]
ph_h = 1300; ph_w = round(ph_h * 1206 / 2622); bez, gap = 18, 110
total = 3 * (ph_w + 2 * bez) + 2 * gap
x0, y0 = (SW - total) // 2, 500
r_screen = round(ph_w * 0.12)
for i, name in enumerate(phones):
    shot = Image.open(M / "screenshots/final/iphone-6.3" / name).convert("RGB").resize((ph_w, ph_h), Image.Resampling.LANCZOS)
    x = x0 + i * (ph_w + 2 * bez + gap); y = y0 - (40 if i == 1 else 0)
    ow, oh = ph_w + 2 * bez, ph_h + 2 * bez
    glow = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    ImageDraw.Draw(glow).rounded_rectangle((x - 10, y - 10, x + ow + 10, y + oh + 10), r_screen + bez + 10, fill=(46, 196, 230, 70))
    bg = Image.alpha_composite(bg, glow.filter(ImageFilter.GaussianBlur(40)))
    body = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    ImageDraw.Draw(body).rounded_rectangle((x, y, x + ow, y + oh), r_screen + bez, fill=(10, 12, 16, 255), outline=(95, 110, 135, 255), width=4)
    bg = Image.alpha_composite(bg, body)
    m = Image.new("L", (ph_w, ph_h), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, ph_w - 1, ph_h - 1), r_screen, fill=255)
    bg.paste(shot, (x + bez, y + bez), m)
d = ImageDraw.Draw(bg)
f1, f2 = ImageFont.truetype(FONT_B, 124), ImageFont.truetype(FONT_M, 64)
for text, font, fill, yy in [("Talk through the skip zone.", f1, (255, 255, 255, 255), 120),
                             ("RADE digital voice for HF radio", f2, (255, 138, 31, 255), 290)]:
    w = d.textlength(text, font=font); d.text(((SW - w) / 2, yy), text, font=font, fill=fill)
OUT_S.parent.mkdir(parents=True, exist_ok=True)
bg.convert("RGB").save(OUT_S, "PNG", optimize=True)
print("ok", header.size, bg.size)
