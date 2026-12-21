from PIL import Image, ImageFilter
import numpy as np, glob, os, sys
O='/mnt/attach/project-files/sort-game/cut/'
OUT='/mnt/attach/project-files/sort-game/colored/'
os.makedirs(OUT,exist_ok=True)
SEAM={'rocket01_classic':.205,'rocket02_gold':.195,'rocket03_shuttle':.15,'rocket04_candy':.20,'rocket05_silver':.175,
      'rocket06_firered':.19,'rocket07_ice':.20,'rocket08_rainbow':.18,'rocket09_wood':.20,'rocket10_neon':.18}
COLS={'red':(255,60,75),'blue':(40,125,255),'green':(30,200,110),'yellow':(255,195,20),'purple':(155,80,255),'orange':(255,120,30)}
def masks(a,name):
    H,W=a.shape[:2]; al=a[:,:,3]>128
    lum=(0.299*a[:,:,0]+0.587*a[:,:,1]+0.114*a[:,:,2])
    cx=(np.where(al.any(0))[0].min()+np.where(al.any(0))[0].max())/2
    s=SEAM[name]; lo,hi=int(H*(s-0.025)),int(H*(s+0.025))
    strip=lum[lo:hi,int(cx-W*0.12):int(cx+W*0.12)]
    stal=al[lo:hi,int(cx-W*0.12):int(cx+W*0.12)]
    rowm=np.array([strip[i][stal[i]].mean() if stal[i].any() else 999 for i in range(hi-lo)])
    seam=lo+int(np.argmin(rowm))
    yy,xx=np.mgrid[0:H,0:W]
    nose=al&(yy<seam)
    ys=np.arange(int(H*.30),int(H*.60)); hw=np.array([al[y].sum()/2 for y in ys])
    C=np.polyfit(ys,hw**2,2)
    hwe=np.sqrt(np.clip(np.polyval(C,np.arange(H)),0,None))
    fin=al&(yy>H*0.5)&(np.abs(xx-cx)>hwe[yy]+W*0.012)&(np.abs(xx-cx)>W*0.17)
    return nose,fin,seam
def recolor(a,m,col):
    out=a.copy(); c=np.array(col)/255.
    lum=(0.299*a[:,:,0]+0.587*a[:,:,1]+0.114*a[:,:,2])/255.
    v=lum[m]; p2,p98=np.percentile(v,2),np.percentile(v,98)
    L=np.clip((lum-p2)/max(p98-p2,1e-3),0,1)
    k=0.70 if col==COLS['yellow'] else 0.58
    dark=c*k; light=c+(1-c)*0.45
    new=dark[None,None,:]*(1-L[...,None])+light[None,None,:]*L[...,None]
    hl=np.clip((L-0.93)/0.07,0,1)[...,None]
    new=new*(1-hl)+1.0*hl
    # soft mask
    mm=Image.fromarray((m*255).astype('uint8')).filter(ImageFilter.GaussianBlur(1.0))
    w=(np.array(mm)/255.)[...,None]
    out[:,:,:3]=(a[:,:,:3]/255.*(1-w)+new*w)*255
    return out
if __name__=='__main__':
    for f in sorted(glob.glob(O+'rocket*.png')):
        name=os.path.basename(f)[:-4]
        a=np.array(Image.open(f).convert('RGBA')).astype(float)
        nose,fin,seam=masks(a,name)
        m=nose|fin
        for cn,col in COLS.items():
            o=recolor(a,m,col)
            Image.fromarray(o.clip(0,255).astype('uint8')).save(f'{OUT}{name}_{cn}.png')
        print(name,'seam',seam,round(seam/a.shape[0],3),'fin px',fin.sum())
