from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math
G='/mnt/attach/project-files/launch-away/'
C='/mnt/attach/project-files/sort-game/colored/'
W,H=1024,500
bg=Image.open(G+'assets/backgrounds/bg08_galaxy.jpg').convert('RGBA')
bg=bg.resize((W,int(bg.height*W/bg.width))).crop((0,300,W,300+H))
im=bg.copy()
def rk(name,h,ang,x,y,flame=False):
    r=Image.open(C+name).convert('RGBA'); r=r.resize((int(r.width*h/r.height),h),Image.LANCZOS)
    if flame:
        fl=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(fl)
        t=math.radians(-ang); dx,dy=math.sin(t),-math.cos(t)
        tx,ty=x-dx*h*0.55,y-dy*h*0.55
        for k,(rad,col) in enumerate([(h*0.28,(255,120,40,140)),(h*0.2,(255,180,70,210)),(h*0.12,(255,240,180,255))]):
            d.ellipse((tx-dx*k*8-rad,ty-dy*k*8-rad,tx-dx*k*8+rad,ty-dy*k*8+rad),fill=col)
        for k in range(5):
            ox,oy=tx-dx*(h*0.3+k*h*0.18),ty-dy*(h*0.3+k*h*0.18); rad=h*0.12+k*h*0.04
            d.ellipse((ox-rad,oy-rad,ox+rad,oy+rad),fill=(235,232,250,120-k*20))
        im.alpha_composite(fl.filter(ImageFilter.GaussianBlur(8)))
    r=r.rotate(ang,expand=True,resample=Image.BICUBIC)
    im.alpha_composite(r,(int(x-r.width/2),int(y-r.height/2)))
rk('rocket02_gold_red.png',230,-30,840,200,True)
rk('rocket10_neon_blue.png',150,25,700,390)
rk('rocket04_candy_green.png',120,-90,960,420)
rk('rocket01_classic_purple.png',100,150,975,80)
d=ImageDraw.Draw(im)
f1=ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Black.otf',86)
f2=ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf',38)
d.text((60,150),'Launch Away',font=f1,fill='white',stroke_width=5,stroke_fill=(20,14,60))
d.text((64,258),'Rocket Puzzle',font=f2,fill=(255,214,60),stroke_width=3,stroke_fill=(20,14,60))
d.rounded_rectangle((60,330,430,395),radius=32,fill=(255,197,61))
d.text((245,362),'500 brain levels',font=ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Black.otf',32),fill=(36,27,92),anchor='mm')
im.convert('RGB').save(G+'store/play_feature_graphic_1024x500.png')
print('ok')
