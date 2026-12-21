from PIL import Image, ImageDraw, ImageFilter
import numpy as np, glob, os
D='/mnt/attach/project-files/sort-game/shop/'
O='/mnt/attach/project-files/sort-game/cut/'
os.makedirs(O,exist_ok=True)
for f in sorted(glob.glob(D+'rocket*.png')):
    im=Image.open(f).convert('RGB')
    w,h=im.size
    m=im.copy()
    for c in [(0,0),(w-1,0),(0,h-1),(w-1,h-1),(w//2,2),(w//2,h-3),(2,h//2),(w-3,h//2)]:
        ImageDraw.floodfill(m,c,(255,0,255),thresh=14)
    a=np.array(m); mask=~((a[:,:,0]==255)&(a[:,:,1]==0)&(a[:,:,2]==255))
    mi=Image.fromarray((mask*255).astype('uint8')).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))
    rgba=im.convert('RGBA'); rgba.putalpha(mi)
    bb=mi.point(lambda v:255 if v>40 else 0).getbbox()
    rgba=rgba.crop(bb)
    n=os.path.basename(f)
    rgba.save(O+n); print(n,bb,rgba.size)
