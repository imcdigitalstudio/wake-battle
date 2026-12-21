from PIL import Image, ImageDraw, ImageFilter
import numpy as np, json, os, math, random
P='/mnt/attach/project-files/launch-away/'
S=1024
# sky gradient navy -> purple
y=np.linspace(0,1,S)[:,None]
top=np.array([22,26,72]); bot=np.array([110,70,190])
g=(top*(1-y)+bot*y)[:,:,None].repeat(S,axis=1) if False else None
arr=np.zeros((S,S,3))
for c in range(3): arr[:,:,c]=top[c]*(1-y)+bot[c]*y
icon=Image.fromarray(arr.astype('uint8')).convert('RGBA')
d=ImageDraw.Draw(icon)
random.seed(4)
for i in range(40):
    x,yy=random.randint(0,S),random.randint(0,S); r=random.choice([2,3,4])
    d.ellipse((x-r,yy-r,x+r,yy+r),fill=(255,255,255,random.randint(120,230)))
# planet with ring top-left
pl=Image.new('RGBA',(S,S),(0,0,0,0)); pd=ImageDraw.Draw(pl)
pd.ellipse((90,110,290,310),fill=(70,190,180,255)); pd.ellipse((110,125,250,200),fill=(110,215,200,255))
pd.ellipse((40,185,340,240),outline=(150,235,220,255),width=14)
icon.alpha_composite(pl)
# clouds bottom
cl=Image.new('RGBA',(S,S),(0,0,0,0)); cd=ImageDraw.Draw(cl)
for (cx,cy,r) in [(80,1000,170),(300,1040,190),(560,1060,200),(820,1010,190),(1000,960,150),(200,960,120)]:
    cd.ellipse((cx-r,cy-r,cx+r,cy+r),fill=(225,210,245,255))
cl=cl.filter(ImageFilter.GaussianBlur(3)); icon.alpha_composite(cl)
# rocket
r=Image.open(P+'assets/rockets/r01_classic_red.png').convert('RGBA')
r=Image.open('/mnt/attach/project-files/sort-game/colored/rocket01_classic_red.png').convert('RGBA')
h=640; r=r.resize((int(r.width*h/r.height),h),Image.LANCZOS)
ang=-35
rr=r.rotate(ang,expand=True,resample=Image.BICUBIC)
cx,cy=560,470
# flame + glow behind tail
fl=Image.new('RGBA',(S,S),(0,0,0,0)); fd=ImageDraw.Draw(fl)
t=math.radians(35)
dirx,diry=math.sin(t),-math.cos(t)  # rocket points up-right
tx,ty=cx-dirx*330,cy-diry*330
for k,(rad,col) in enumerate([(150,(255,120,40,140)),(105,(255,170,60,200)),(70,(255,225,120,240)),(40,(255,250,220,255))]):
    ox,oy=tx-dirx*k*18,ty-diry*k*18
    fd.ellipse((ox-rad,oy-rad,ox+rad,oy+rad),fill=col)
fl=fl.filter(ImageFilter.GaussianBlur(22))
icon.alpha_composite(fl)
# smoke puffs
sm=Image.new('RGBA',(S,S),(0,0,0,0)); sd=ImageDraw.Draw(sm)
for k in range(6):
    ox,oy=tx-dirx*(150+k*70),ty-diry*(150+k*70); rad=60+k*18
    sd.ellipse((ox-rad,oy-rad,ox+rad,oy+rad),fill=(240,236,250,150-k*15))
sm=sm.filter(ImageFilter.GaussianBlur(10)); icon.alpha_composite(sm)
icon.alpha_composite(rr,(int(cx-rr.width/2),int(cy-rr.height/2)))
icon=icon.convert('RGB')
os.makedirs(P+'store',exist_ok=True)
icon.save(P+'store/icon_1024.png')
# iOS
ai=P+'ios/Runner/Assets.xcassets/AppIcon.appiconset/'
for im in json.load(open(ai+'Contents.json'))['images']:
    sz=float(im['size'].split('x')[0])*int(im['scale'][0])
    icon.resize((int(round(sz)),int(round(sz))),Image.LANCZOS).save(ai+im['filename'])
# Android legacy round-cornered
for dname,sz in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    m=Image.new('L',(sz*4,sz*4),0); ImageDraw.Draw(m).rounded_rectangle((0,0,sz*4,sz*4),radius=sz*4*0.22,fill=255)
    m=m.resize((sz,sz),Image.LANCZOS)
    a=icon.resize((sz,sz),Image.LANCZOS).convert('RGBA'); a.putalpha(m)
    a.save(P+f'android/app/src/main/res/mipmap-{dname}/ic_launcher.png')
# Play store 512
icon.resize((512,512),Image.LANCZOS).save(P+'store/play_icon_512.png')
print('ok')
