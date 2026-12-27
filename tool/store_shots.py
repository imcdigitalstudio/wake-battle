"""Makes App Store screenshots: a headline on top, the real app screen below."""
import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
SHOTS = 'build/shots'
OUT = 'store/screenshots'
FONT = 'assets/fonts/Inter-Black.otf'
FONT2 = 'assets/fonts/Inter-SemiBold.otf'
items = [
    ('07_result_gummies', 'Is it halal?', 'Know in seconds'),
    ('08_result_0000000000079', 'See the reason', 'for every ingredient'),
    ('05_home', 'Scan any snack', 'barcode, photo or text'),
    ('12_photo_check', 'No barcode?', 'Just snap the label'),
    ('09_result_0000000000031', 'Is it healthy?', 'Sugar, salt and calories'),
    ('10_result_0000000000116', 'Halal mark found', 'Shop with peace of mind'),
]
def make(tag, W, H):
    os.makedirs(f'{OUT}/{tag}', exist_ok=True)
    for i, (name, l1, l2) in enumerate(items, 1):
        bg = Image.new('RGB', (W, H))
        d = ImageDraw.Draw(bg)
        for y in range(H):
            t = y / H
            d.line([(0, y), (W, y)], fill=(int(0x1D + (0x0A - 0x1D) * t), int(0xBF + (0x7A - 0xBF) * t), int(0x63 + (0x3B - 0x63) * t)))
        f1 = ImageFont.truetype(FONT, int(W * 0.095)); f2 = ImageFont.truetype(FONT2, int(W * 0.05))
        def center(txt, f, y, fill):
            w = d.textlength(txt, font=f); d.text(((W - w) / 2, y), txt, font=f, fill=fill)
        center(l1, f1, int(H * 0.055), 'white')
        center(l2, f2, int(H * 0.055) + int(W * 0.125), (225, 255, 235))
        shot = Image.open(f'{SHOTS}/{tag}_{name}.png').convert('RGB')
        sw = int(W * 0.80); sh = int(shot.height * sw / shot.width)
        shot = shot.resize((sw, sh), Image.LANCZOS)
        r = int(sw * 0.09)
        mask = Image.new('L', (sw, sh), 0); ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw, sh), r, fill=255)
        x = (W - sw) // 2; y = int(H * 0.215)
        shadow = Image.new('L', (W, H), 0); ImageDraw.Draw(shadow).rounded_rectangle((x, y + 20, x + sw, y + sh + 20), r, fill=110)
        shadow = shadow.filter(ImageFilter.GaussianBlur(40))
        bg = Image.composite(Image.new('RGB', (W, H), (0, 60, 30)), bg, shadow)
        frame = Image.new('RGB', (sw + 28, sh + 28), (20, 33, 26))
        fm = Image.new('L', frame.size, 0); ImageDraw.Draw(fm).rounded_rectangle((0, 0, frame.width, frame.height), r + 14, fill=255)
        bg.paste(frame, (x - 14, y - 14), fm)
        bg.paste(shot, (x, y), mask)
        bg.save(f'{OUT}/{tag}/{i:02d}_{name.split("_")[1]}.png')
make('63', 1206, 2622)
make('69', 1320, 2868)
pw = Image.open(f'{SHOTS}/69_04_paywall.png').convert('RGB'); os.makedirs(OUT, exist_ok=True)
pw.save(f'{OUT}/subscription_review.png')
print('ok')
