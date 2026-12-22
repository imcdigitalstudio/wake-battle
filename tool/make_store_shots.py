"""Store screenshots: a real game picture with a short line of text on top."""
import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
raw, out, fonts, art = sys.argv[1:5]
scenes = [
    ('pouring', 'Pour the drinks.\nSort the colours!'),
    ('served', 'Serve 9 yummy\ncafé drinks'),
    ('level_150', '1,000 fun levels'),
    ('level_40', 'Mystery, frozen and\nlocked cups'),
    ('win', 'Win stars and coins'),
    ('shop', 'Collect cute cups'),
]
sizes = {'iphone_6.9': ((1290, 2796), 'phone'), 'iphone_6.5': ((1242, 2688), 'phone'), 'ipad_13': ((2048, 2732), 'tablet'), 'android_phone': ((1080, 1920), 'android')}
font = os.path.join(fonts, 'Inter-Black.otf')

def frame(shot, size, text):
    W, H = size
    bg = Image.new('RGB', size)
    d = ImageDraw.Draw(bg)
    for y in range(H):
        t = y / H
        c = tuple(int(a + (b - a) * t) for a, b in zip((255, 236, 210), (224, 162, 31)))
        d.line([(0, y), (W, y)], fill=c)
    top = int(H * 0.17)
    fs = int(W * (0.075 if W < 1500 else 0.06))
    f = ImageFont.truetype(font, fs)
    lines = text.split('\n')
    y = int(top * 0.5) - len(lines) * fs * 0.6
    for line in lines:
        w = d.textlength(line, font=f)
        d.text(((W - w) / 2, y), line, font=f, fill=(62, 35, 22))
        y += fs * 1.15
    im = Image.open(shot).convert('RGB')
    avail_h = H - top - int(H * 0.03)
    scale = min(avail_h / im.height, W * 0.86 / im.width)
    im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
    x = (W - im.width) // 2
    r = int(W * 0.05)
    mask = Image.new('L', im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width, im.height), r, fill=255)
    shadow = Image.new('L', (im.width + 80, im.height + 80), 0)
    ImageDraw.Draw(shadow).rounded_rectangle((40, 50, im.width + 40, im.height + 40), r, fill=120)
    shadow = shadow.filter(ImageFilter.GaussianBlur(24))
    bg.paste((90, 50, 20), (x - 40, top - 40), shadow)
    bg.paste(im, (x, top), mask)
    return bg

for name, (size, kind) in sizes.items():
    os.makedirs(f'{out}/{name}', exist_ok=True)
    for i, (scene, text) in enumerate(scenes, 1):
        frame(f'{raw}/{kind}_{scene}.png', size, text).save(f'{out}/{name}/{i}_{scene}.png')

# Play Store feature graphic, 1024 x 500
bg = Image.open(os.path.join(art, 'backgrounds/bg01.png')).convert('RGB')
bg = bg.resize((1024, int(1024 * bg.height / bg.width))).crop((0, 300, 1024, 800)).filter(ImageFilter.GaussianBlur(3))
veil = Image.new('RGB', bg.size, (255, 244, 226))
bg = Image.blend(bg, veil, 0.25)
logo = Image.open(os.path.join(sys.argv[5])).convert('RGBA')
logo.thumbnail((900, 430), Image.LANCZOS)
bg.paste(logo, ((1024 - logo.width) // 2, (500 - logo.height) // 2), logo)
bg.save(f'{out}/../play_feature_graphic.png')
print('store shots ok')
