import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ART='/mnt/project-files/cafe-sort/art'
OUT=sys.argv[1]
def flood_cut(path, size=None, thr=236, blur=1.0):
    im=Image.open(path).convert('RGB'); w,h=im.size
    g=im.convert('L')
    mask=g.point(lambda v:255 if v>=thr else 0)
    for xy in [(0,0),(w-1,0),(0,h-1),(w-1,h-1),(w//2,0),(w//2,h-1),(0,h//2),(w-1,h//2)]:
        if mask.getpixel(xy)==255: ImageDraw.floodfill(mask,xy,128)
    alpha=mask.point(lambda v:0 if v==128 else 255).filter(ImageFilter.GaussianBlur(blur))
    rgba=im.copy(); rgba.putalpha(alpha)
    bb=alpha.point(lambda v:255 if v>40 else 0).getbbox()
    rgba=rgba.crop((max(bb[0]-4,0),max(bb[1]-4,0),min(bb[2]+4,w),min(bb[3]+4,h)))
    if size: rgba.thumbnail((size,size),Image.LANCZOS)
    return rgba
def glass_cut(path,size=None,k=3.0):
    a=np.asarray(Image.open(path).convert('RGB')).astype(float)
    d=255-a.min(axis=2); al=np.clip(d*k,0,255)/255
    rgb=np.clip((a-(1-al[...,None])*255)/np.maximum(al[...,None],0.01),0,255)
    im=Image.fromarray(np.dstack([rgb,al*255]).astype(np.uint8),'RGBA')
    bb=Image.fromarray((al*255).astype(np.uint8)).point(lambda v:255 if v>60 else 0).getbbox()
    im=im.crop(bb)
    if size: im.thumbnail((size,size),Image.LANCZOS)
    return im
def save(im,rel):
    p=os.path.join(OUT,rel); os.makedirs(os.path.dirname(p),exist_ok=True); im.save(p,optimize=True)
drinks=['matcha-latte','strawberry-milk','passionfruit-tea','butterfly-pea-tea','vanilla-latte','caramel-macchiato','cold-brew','brown-sugar-boba','berry-latte']
for n in drinks: save(flood_cut(f'{ART}/drinks/{n}.png',360),f'drinks/{n}.png')
ui=['btn-undo','btn-hint','btn-add-cup','coin','btn-settings','btn-shop','btn-daily','coins-small','coins-big','coins-chest','badge-no-ads','trophy','three-stars','confetti','padlock','shelf']
for n in ui:
    sz=900 if n in ('shelf',) else (600 if n in ('three-stars','confetti') else 256)
    save(flood_cut(f'{ART}/ui/{n}.png',sz),f'ui/{n}.png')
save(flood_cut(f'{ART}/special/key.png',200),'ui/key.png')
save(glass_cut(f'{ART}/special/frozen-cup.png',420,2.2),'ui/frozen.png')
# logo
save(flood_cut(f'{ART}/logo/pour-cafe-logo-v1.png',1100,thr=240),'ui/logo.png')
# backgrounds: remove the small Gemini star at bottom right by copying a patch from its left
for i in range(1,11):
    im=Image.open(f'{ART}/backgrounds/bg{i:02d}.png').convert('RGB')
    w,h=im.size
    x0,y0,x1,y1=int(w*0.80),int(h*0.895),int(w*0.885),int(h*0.95)
    patch=im.crop((x0-(x1-x0),y0,x0,y1))
    m=Image.new('L',patch.size,0); ImageDraw.Draw(m).ellipse((6,6,patch.size[0]-6,patch.size[1]-6),fill=255); m=m.filter(ImageFilter.GaussianBlur(6))
    im.paste(patch,(x0,y0),m)
    im=im.resize((720,1280),Image.LANCZOS)
    p=os.path.join(OUT,f'backgrounds/bg{i:02d}.jpg'); os.makedirs(os.path.dirname(p),exist_ok=True)
    im.save(p,quality=84,optimize=True)
print('ok')
