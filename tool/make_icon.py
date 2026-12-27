"""Draws the Spoonly app icon: a white spoon with a small spark, on a warm orange background."""
import sys
from PIL import Image, ImageDraw, ImageFilter
S = 1024
out = sys.argv[1] if len(sys.argv) > 1 else 'icon_1024.png'
img = Image.new('RGB', (S, S))
px = img.load()
a, b = (0xFF, 0x9A, 0x55), (0xF2, 0x4E, 0x2A)
for y in range(S):
    for x in range(S):
        t = (x + y) / (2 * S)
        px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
glow = Image.new('L', (S, S), 0)
ImageDraw.Draw(glow).ellipse((-240, -300, 600, 480), fill=70)
glow = glow.filter(ImageFilter.GaussianBlur(130))
img = Image.composite(Image.new('RGB', (S, S), (255, 255, 255)), img, glow)
W = 4 * S
art = Image.new('RGBA', (W, W), (0, 0, 0, 0))
d = ImageDraw.Draw(art)
cx = W // 2
# spoon head and handle, drawn upright then rotated
head_w, head_h = int(W * 0.28), int(W * 0.36)
top = int(W * 0.10)
d.ellipse((cx - head_w // 2, top, cx + head_w // 2, top + head_h), fill=(255, 255, 255, 255))
# inner dip of the spoon
inset = int(W * 0.035)
d.ellipse((cx - head_w // 2 + inset, top + inset, cx + head_w // 2 - inset, top + head_h - inset), fill=(255, 236, 226, 255))
neck = top + head_h - int(W * 0.05)
# tapered neck into a wide handle
d.polygon([(cx - int(W * 0.06), neck), (cx + int(W * 0.06), neck), (cx + int(W * 0.035), neck + int(W * 0.12)), (cx - int(W * 0.035), neck + int(W * 0.12))], fill=(255, 255, 255, 255))
hw = int(W * 0.075)
d.rounded_rectangle((cx - hw // 2, neck + int(W * 0.10), cx + hw // 2, int(W * 0.92)), radius=hw // 2, fill=(255, 255, 255, 255))
art = art.rotate(-35, resample=Image.BICUBIC, center=(cx, W // 2))
# spark (AI) at the top right
d = ImageDraw.Draw(art)
sx, sy, r = int(W * 0.80), int(W * 0.19), int(W * 0.08)
pts = [(sx, sy - r), (sx + r * 0.22, sy - r * 0.22), (sx + r, sy), (sx + r * 0.22, sy + r * 0.22), (sx, sy + r), (sx - r * 0.22, sy + r * 0.22), (sx - r, sy), (sx - r * 0.22, sy - r * 0.22)]
d.polygon(pts, fill=(255, 255, 255, 255))
r2 = int(r * 0.45); sx2, sy2 = int(W * 0.88), int(W * 0.35)
pts2 = [(sx2, sy2 - r2), (sx2 + r2 * 0.25, sy2 - r2 * 0.25), (sx2 + r2, sy2), (sx2 + r2 * 0.25, sy2 + r2 * 0.25), (sx2, sy2 + r2), (sx2 - r2 * 0.25, sy2 + r2 * 0.25), (sx2 - r2, sy2), (sx2 - r2 * 0.25, sy2 - r2 * 0.25)]
d.polygon(pts2, fill=(255, 255, 255, 230))
art = art.resize((S, S), Image.LANCZOS)
shadow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
shadow.putalpha(art.split()[3].point(lambda v: int(v * 0.30)))
shadow = shadow.filter(ImageFilter.GaussianBlur(26))
base = img.convert('RGBA')
base.alpha_composite(shadow, (12, 26))
base.alpha_composite(art)
base.convert('RGB').save(out)
print(out)
