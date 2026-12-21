import numpy as np, wave, os
SR=44100
O='/mnt/attach/project-files/launch-away/assets/sounds/'
os.makedirs(O,exist_ok=True)
rng=np.random.default_rng(3)
def save(n,x):
    x=x/ (np.abs(x).max()+1e-9)*0.85
    x=(x*32767).astype(np.int16)
    with wave.open(O+n,'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(x.tobytes())
def lp(x,a):  # one-pole lowpass with varying coeff
    y=np.zeros_like(x); s=0.0
    a=np.broadcast_to(a,x.shape)
    for i in range(len(x)):
        s+= a[i]*(x[i]-s); y[i]=s
    return y
def env(n,att,rel):
    t=np.arange(n)/SR; e=np.minimum(1,t/att)*np.exp(-np.maximum(0,t-att)/rel); return e
# whoosh: rocket fly, noise with rising filter + rumble
n=int(SR*0.85); t=np.arange(n)/SR
noise=rng.standard_normal(n)
a=0.02+0.35*(t/t[-1])**1.5
w=lp(noise,a)-lp(lp(noise,a),0.02)
rum=lp(rng.standard_normal(n),0.01)*3
e=np.minimum(1,t/0.08)*np.clip(1-(t-0.45)/0.4,0,1)
save('whoosh.wav',(w*1.0+rum*0.6)*e)
# blast: bump, low thump + noise crack
n=int(SR*0.6); t=np.arange(n)/SR
thump=np.sin(2*np.pi*(90*np.exp(-t*6))*t)*np.exp(-t*9)
crack=lp(rng.standard_normal(n),0.25)*np.exp(-t*22)
boom=lp(rng.standard_normal(n),0.03)*np.exp(-t*5)*4
save('blast.wav',thump*1.0+crack*0.8+boom*0.6)
# tap: short soft click
n=int(SR*0.06); t=np.arange(n)/SR
save('tap.wav',np.sin(2*np.pi*1400*t)*np.exp(-t*90)+0.3*lp(rng.standard_normal(n),0.5)*np.exp(-t*200))
# win: rising chime
n=int(SR*1.2); t=np.arange(n)/SR; x=np.zeros(n)
for i,f in enumerate([523.25,659.25,783.99,1046.5]):
    st=int(i*0.11*SR); tt=t[:n-st]
    x[st:]+= (np.sin(2*np.pi*f*tt)+0.3*np.sin(2*np.pi*2*f*tt))*np.exp(-tt*4)
save('win.wav',x)
# lose: soft falling tones
n=int(SR*0.9); t=np.arange(n)/SR; x=np.zeros(n)
for i,f in enumerate([392.0,329.63,261.63]):
    st=int(i*0.16*SR); tt=t[:n-st]
    x[st:]+= np.sin(2*np.pi*f*tt)*np.exp(-tt*5)
save('lose.wav',x)
# button
n=int(SR*0.08); t=np.arange(n)/SR
save('button.wav',np.sin(2*np.pi*(700+600*t/t[-1])*t)*np.exp(-t*50))
print(os.listdir(O))
