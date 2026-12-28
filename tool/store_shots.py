"""Makes App Store screenshots: a headline on top, the real app screen below."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
SHOTS = 'build/shots'
OUT = 'store/screenshots'
FONT = 'assets/fonts/Inter-ExtraBold.otf'
FONT2 = 'assets/fonts/Inter-SemiBold.otf'
items = [
    ('snap', 'Snap your food', 'AI counts it in seconds'),
    ('meal', 'See the calories', 'and protein, carbs and fat'),
    ('home', 'Know what is left', 'for today, at a glance'),
    ('fix', 'Fix it in words', '"it was half a cup of rice"'),
    ('progress', 'Track progress', 'weight and calories, week by week'),
    ('recipes', 'Healthy recipes', 'with calories counted'),
    ('plan', 'Your own plan', 'made from your goal'),
    ('describe', 'No photo? Type it', 'we count it for you'),
]
TOP, BOT = (0xFF, 0xFF, 0xFF), (0xF1, 0xF1, 0xF4)
def make(tag, W, H):
    os.makedirs(f'{OUT}/{tag}', exist_ok=True)
    for i, (name, l1, l2) in enumerate(items, 1):
        bg = Image.new('RGB', (W, H))
        d = ImageDraw.Draw(bg)
        for y in range(H):
            t = y / H
            d.line([(0, y), (W, y)], fill=tuple(int(TOP[k] + (BOT[k] - TOP[k]) * t) for k in range(3)))
        f1 = ImageFont.truetype(FONT, int(W * 0.095)); f2 = ImageFont.truetype(FONT2, int(W * 0.05))
        def center(txt, f, y, fill):
            w = d.textlength(txt, font=f); d.text(((W - w) / 2, y), txt, font=f, fill=fill)
        center(l1, f1, int(H * 0.055), (17, 17, 20))
        center(l2, f2, int(H * 0.055) + int(W * 0.125), (120, 120, 130))
        shot = Image.open(f'{SHOTS}/{tag}_{name}.png').convert('RGB')
        sw = int(W * 0.80); sh = int(shot.height * sw / shot.width)
        shot = shot.resize((sw, sh), Image.LANCZOS)
        r = int(sw * 0.09)
        mask = Image.new('L', (sw, sh), 0); ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw, sh), r, fill=255)
        x = (W - sw) // 2; y = int(H * 0.215)
        shadow = Image.new('L', (W, H), 0); ImageDraw.Draw(shadow).rounded_rectangle((x, y + 20, x + sw, y + sh + 20), r, fill=110)
        shadow = shadow.filter(ImageFilter.GaussianBlur(40))
        bg = Image.composite(Image.new('RGB', (W, H), (190, 190, 198)), bg, shadow)
        frame = Image.new('RGB', (sw + 28, sh + 28), (23, 23, 28))
        fm = Image.new('L', frame.size, 0); ImageDraw.Draw(fm).rounded_rectangle((0, 0, frame.width, frame.height), r + 14, fill=255)
        bg.paste(frame, (x - 14, y - 14), fm)
        bg.paste(shot, (x, y), mask)
        bg.save(f'{OUT}/{tag}/{i:02d}_{name}.png')
make('63', 1206, 2622)
make('69', 1320, 2868)
Image.open(f'{SHOTS}/69_paywall.png').convert('RGB').save(f'{OUT}/subscription_review.png')
print('ok')
