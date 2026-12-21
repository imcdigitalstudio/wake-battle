"""Store screenshots: headline on top, the real game screen below."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import sys, os, json
G='/mnt/attach/project-files/launch-away/store/'
FB='/usr/share/fonts/opentype/inter/Inter-Black.otf'
FX='/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf'
def frame(src, head, sub, size, out, top=(36,27,92), bot=(120,70,200)):
    W,H=size
    bg=Image.new('RGB',(W,H)); d=ImageDraw.Draw(bg)
    for y in range(H):
        t=y/H; d.line((0,y,W,y),fill=tuple(int(top[i]*(1-t)+bot[i]*t) for i in range(3)))
    bg=bg.convert('RGBA')
    sh=Image.open(src).convert('RGBA')
    head_h=int(H*0.20)
    avail_h=H-head_h-int(H*0.04)
    s=min(avail_h/sh.height,(W*0.86)/sh.width)
    sh=sh.resize((int(sh.width*s),int(sh.height*s)),Image.LANCZOS)
    r=int(sh.width*0.085)
    m=Image.new('L',sh.size,0); ImageDraw.Draw(m).rounded_rectangle((0,0,sh.width-1,sh.height-1),radius=r,fill=255); sh.putalpha(m)
    x=(W-sh.width)//2; y=head_h
    shadow=Image.new('RGBA',(W,H),(0,0,0,0)); ImageDraw.Draw(shadow).rounded_rectangle((x-6,y+14,x+sh.width+6,y+sh.height+20),radius=r,fill=(0,0,0,140))
    bg.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(W*0.02)))
    border=Image.new('RGBA',(W,H),(0,0,0,0)); ImageDraw.Draw(border).rounded_rectangle((x-int(W*0.012),y-int(W*0.012),x+sh.width+int(W*0.012),y+sh.height+int(W*0.012)),radius=r+int(W*0.012),fill=(20,16,48,255))
    bg.alpha_composite(border); bg.alpha_composite(sh,(x,y))
    d=ImageDraw.Draw(bg)
    f1=ImageFont.truetype(FB,int(W*0.085)); f2=ImageFont.truetype(FX,int(W*0.045))
    d.text((W/2,head_h*0.42),head,font=f1,fill='white',anchor='mm')
    d.text((W/2,head_h*0.75),sub,font=f2,fill=(255,214,60),anchor='mm')
    bg.convert('RGB').save(out)
if __name__=='__main__':
    spec=json.load(open(sys.argv[1]))
    for it in spec:
        for name,size in [('iphone_6.9',(1320,2868)),('iphone_6.5',(1284,2778)),('android_phone',(1080,2340))]:
            os.makedirs(G+'screenshots/'+name,exist_ok=True)
            frame(it['src'],it['head'],it['sub'],size,G+f"screenshots/{name}/{it['n']}.png")
        if it.get('ipad'):
            for name,size in [('ipad_13',(2064,2752))]:
                os.makedirs(G+'screenshots/'+name,exist_ok=True)
                frame(it['ipad'],it['head'],it['sub'],size,G+f"screenshots/{name}/{it['n']}.png")
    print('done')
