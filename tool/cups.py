import json, sys
import numpy as np
from PIL import Image, ImageDraw
SRC='/mnt/project-files/cafe-sort/art/cups'
OUT=sys.argv[1]  # assets dir
PREV=sys.argv[2]
# per cup: (body column max as fraction of crop width or None, interior top frac, interior bottom frac, inset frac)
P = {
 1:(None,0.035,0.90,0.045),
 2:(None,0.03,0.93,0.045),
 3:(0.80,0.08,0.93,0.05),
 4:(None,0.035,0.91,0.05),
 5:(None,0.04,0.80,0.06),
 6:(None,0.035,0.88,0.05),
 7:(None,0.035,0.90,0.05),
 8:(None,0.035,0.62,0.05),
 9:(None,0.05,0.95,0.05),
 10:(0.80,0.06,0.92,0.04),
}
shapes={}
sheet=Image.new('RGB',(10*220,420),(250,170,90))
for i in range(1,11):
    im=Image.open(f'{SRC}/cup{i:02d}.png').convert('RGB')
    a=np.asarray(im).astype(int)
    d=255-a.min(axis=2)
    m=d>25
    rows=np.where(m.sum(axis=1)>3)[0]; cols=np.where(m.sum(axis=0)>3)[0]
    y0,y1,x0,x1=rows.min(),rows.max(),cols.min(),cols.max()
    # find glass base: last row where silhouette is wide and strong (shadow is faint): use d>60
    strong=d>45
    srows=np.where(strong.sum(axis=1)>6)[0]
    y1=min(y1,srows.max()+2)
    pad=6
    y0-=pad; x0-=pad; y1+=pad; x1+=pad
    crop=a[y0:y1+1,x0:x1+1]
    cd=(255-crop.min(axis=2)).astype(float)
    alpha=np.clip(cd*3.2,0,255)
    # colour: unmultiply white so glass edges keep their tint
    al=alpha/255.0
    rgb=np.where(al[...,None]>0.01,(crop-(1-al[...,None])*255)/np.maximum(al[...,None],0.01),0)
    rgb=np.clip(rgb,0,255)
    out=np.dstack([rgb,alpha]).astype(np.uint8)
    img=Image.fromarray(out,'RGBA')
    H,W=out.shape[0],out.shape[1]
    bodymax,ti,bi,ins=P[i]
    xmaxb=int(W*bodymax) if bodymax else W
    pts_l=[];pts_r=[]
    cm=(cd>25)
    for y in range(int(H*ti),int(H*bi)+1,4):
        row=np.where(cm[y,:xmaxb])[0]
        if len(row)<2: continue
        l,r=row.min(),row.max()
        w=r-l
        inset=max(W*ins,4)
        if r-l<2*inset+4: continue
        pts_l.append(((l+inset)/W,y/H)); pts_r.append(((r-inset)/W,y/H))
    poly=pts_l+pts_r[::-1]
    # smaller asset
    th=420
    img=img.resize((round(W*th/H),th),Image.LANCZOS)
    img.save(f'{OUT}/cup{i:02d}.png',optimize=True)
    shapes[i]={'aspect':W/H,'poly':[[round(x,4),round(y,4)] for x,y in poly]}
    # preview
    pv=Image.new('RGBA',img.size,(250,170,90,255))
    dr=ImageDraw.Draw(pv)
    dr.polygon([(x*img.size[0],y*img.size[1]) for x,y in poly],fill=(90,170,80,255))
    pv=Image.alpha_composite(pv,img)
    pv.thumbnail((210,400))
    sheet.paste(pv.convert('RGB'),((i-1)*220+5,10))
sheet.save(PREV)
json.dump(shapes,open(f'{OUT}/../cup_shapes.json','w'))
print('ok')
