"""App icons for Android and iPhone from the icon picture (Gemini mark removed)."""
import json, os, sys
from PIL import Image, ImageDraw, ImageFilter
src, root, store = sys.argv[1], sys.argv[2], sys.argv[3]
im = Image.open(src).convert('RGB')
# Cover the small star in the corner with the plain colour next to it.
patch = im.crop((800, 850, 860, 960)).resize((110, 110))
m = Image.new('L', (110, 110), 0)
ImageDraw.Draw(m).ellipse((8, 8, 102, 102), fill=255)
m = m.filter(ImageFilter.GaussianBlur(8))
im.paste(patch, (849, 849), m)
os.makedirs(store, exist_ok=True)
im.save(f'{store}/icon_1024.png')
im.resize((512, 512), Image.LANCZOS).save(f'{store}/play_icon_512.png')
for d, s in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    im.resize((s, s), Image.LANCZOS).save(f'{root}/android/app/src/main/res/mipmap-{d}/ic_launcher.png')
ios = f'{root}/ios/Runner/Assets.xcassets/AppIcon.appiconset'
meta = json.load(open(f'{ios}/Contents.json'))
for e in meta['images']:
    if 'filename' not in e:
        continue
    px = round(float(e['size'].split('x')[0]) * int(e['scale'][0]))
    im.resize((px, px), Image.LANCZOS).save(f'{ios}/{e["filename"]}')
print('icons ok')
