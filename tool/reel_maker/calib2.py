import subprocess, numpy as np, re, json
R='/home/user/reels/'
w,h=66,143; FPS=20
raw=subprocess.run(['ffmpeg','-v','error','-i',R+'gameplay.mov','-vf',f'fps={FPS},scale={w}:{h}','-f','rawvideo','-pix_fmt','rgb24','-'],capture_output=True).stdout
fr=np.frombuffer(raw,np.uint8).reshape(-1,h,w,3).astype(int)
reg=fr[:,int(h*0.43):int(h*0.53),int(w*0.32):int(w*0.68)]
white=((reg>225).all(-1)).mean((1,2))
card=white>0.5
bright=fr.mean((1,2,3))
first=next(i for i in range(len(bright)) if bright[i]>60)/FPS
rise=[i/FPS for i in range(1,len(card)) if card[i] and not card[i-1]]
fall=[i/FPS for i in range(1,len(card)) if not card[i] and card[i-1]]
rec0=None; ev=[]
for l in open(R+'timeline.txt'):
    if l.startswith('RECORD'): rec0=int(l.split()[1])
    m=re.search(r'REEL (\d+) (\w+)(.*)',l)
    if m: ev.append(((int(m.group(1))-rec0)/1000,m.group(2),m.group(3).split()))
ev=sorted(set((round(a,3),b,tuple(c)) for a,b,c in ev))
starts=[e for e in ev if e[1]=='start']; cards=[e[0] for e in ev if e[1]=='card']
print('first',first); print('rise',rise); print('fall',fall)
diffs=[]
for c in cards:
    for r in rise:
        if abs(r-c)<15: diffs.append(round(r-c,1))
from collections import Counter
off0=Counter(diffs).most_common(1)[0][0] if diffs else 0.0
print('off0',off0)
levels=[]
for i,s in enumerate(starts):
    lc=[c for c in cards if c>s[0]]
    if not lc: break
    lc=lc[0]
    # the card appears this long after the level started, in log time
    approx=(levels[-1]['off'] if levels else off0)+lc
    near=[r for r in rise if abs(r-approx)<2]
    if not near: continue
    vc=min(near,key=lambda r:abs(r-approx))
    levels.append(dict(i=i,log_start=s[0],log_card=lc,vid_card=vc,off=vc-lc,level=int(s[2][1]),count=int(s[2][2])))
for L in levels: print(L)
json.dump(levels,open(R+'levels_map.json','w'))
