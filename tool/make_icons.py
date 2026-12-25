"""App icons for Android and iPhone from a square crop of the title picture.
usage: make_icons.py SRC LEFT TOP SIZE ROOT STORE_DIR"""
import json, os, sys
from PIL import Image
src, l, t, s, root, store = sys.argv[1], *map(int, sys.argv[2:5]), sys.argv[5], sys.argv[6]
im = Image.open(src).convert('RGB').crop((l, t, l + s, t + s)).resize((1024, 1024), Image.LANCZOS)
os.makedirs(store, exist_ok=True)
im.save(f'{store}/icon_1024.png')
im.resize((512, 512), Image.LANCZOS).save(f'{store}/play_icon_512.png')
for d, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    im.resize((px, px), Image.LANCZOS).save(f'{root}/android/app/src/main/res/mipmap-{d}/ic_launcher.png')
ios = f'{root}/ios/Runner/Assets.xcassets/AppIcon.appiconset'
meta = json.load(open(f'{ios}/Contents.json'))
for e in meta['images']:
    if 'filename' not in e:
        continue
    px = round(float(e['size'].split('x')[0]) * int(e['scale'][0]))
    im.resize((px, px), Image.LANCZOS).save(f'{ios}/{e["filename"]}')
print('icons ok')
