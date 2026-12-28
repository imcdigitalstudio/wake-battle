"""Copies a browser picture into the app as a recipe or demo photo (max 1000 px, JPEG)."""
import sys
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB')
w, h = im.size
s = min(1, 1000 / max(w, h))
im = im.resize((int(w * s), int(h * s)), Image.LANCZOS)
im.save(out, quality=84, optimize=True)
print(out, im.size)
