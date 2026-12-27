"""Draws the LabelLight app icon: a white food label with a green check on a fresh green background."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter
S = 1024
out = sys.argv[1] if len(sys.argv) > 1 else 'icon_1024.png'
img = Image.new('RGB', (S, S))
px = img.load()
for y in range(S):
    for x in range(S):
        t = (x + y) / (2 * S)
        r = int(0x22 + (0x0A - 0x22) * t); g = int(0xC9 + (0x86 - 0xC9) * t); b = int(0x6A + (0x41 - 0x6A) * t)
        px[x, y] = (r, g, b)
# soft light in the top-left
glow = Image.new('L', (S, S), 0)
ImageDraw.Draw(glow).ellipse((-200, -260, 620, 520), fill=90)
glow = glow.filter(ImageFilter.GaussianBlur(120))
img = Image.composite(Image.new('RGB', (S, S), (255, 255, 255)), img, glow)
# label tag, drawn big then rotated
W = 4 * S
tag = Image.new('RGBA', (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(tag)
cx, cy = W // 2, W // 2
w, h = int(W * 0.46), int(W * 0.58)
x0, y0 = cx - w // 2, cy - h // 2 + int(W * 0.03)
# tag body with a pointed top
d.rounded_rectangle((x0, y0, x0 + w, y0 + h), radius=int(W * 0.07), fill=(255, 255, 255, 255))
# hole
hr = int(W * 0.035)
d.ellipse((cx - hr, y0 + int(h * 0.11) - hr, cx + hr, y0 + int(h * 0.11) + hr), fill=(0, 0, 0, 0))
# lines of "ingredients"
lc = (214, 226, 218, 255)
for i, frac in enumerate([0.62, 0.48, 0.56]):
    ly = y0 + int(h * (0.74 + i * 0.075))
    d.rounded_rectangle((x0 + int(w * 0.16), ly, x0 + int(w * (0.16 + frac)), ly + int(W * 0.018)), radius=int(W * 0.01), fill=lc)
# green check circle
cr = int(W * 0.12)
ccx, ccy = cx, y0 + int(h * 0.43)
d.ellipse((ccx - cr, ccy - cr, ccx + cr, ccy + cr), fill=(18, 161, 80, 255))
lw = int(W * 0.03)
pts = [(ccx - cr * 0.45, ccy + cr * 0.02), (ccx - cr * 0.1, ccy + cr * 0.38), (ccx + cr * 0.5, ccy - cr * 0.35)]
d.line(pts, fill=(255, 255, 255, 255), width=lw, joint='curve')
for p in (pts[0], pts[2]):
    d.ellipse((p[0] - lw / 2, p[1] - lw / 2, p[0] + lw / 2, p[1] + lw / 2), fill=(255, 255, 255, 255))
tag = tag.rotate(-12, resample=Image.BICUBIC, center=(cx, cy)).resize((S, S), Image.LANCZOS)
shadow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
sh = tag.split()[3].point(lambda a: int(a * 0.35))
shadow.putalpha(sh)
shadow = shadow.filter(ImageFilter.GaussianBlur(28))
base = img.convert('RGBA')
base.alpha_composite(shadow, (14, 30))
base.alpha_composite(tag)
base.convert('RGB').save(out)
print(out)
