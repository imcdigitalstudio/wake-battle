"""Makes the game's sound effects from simple math, so they are free to use."""
import sys, wave
import numpy as np
SR = 44100
out = sys.argv[1]
rng = np.random.default_rng(7)

def env(n, a=0.005, r=0.2):
    t = np.arange(n) / SR
    e = np.minimum(t / a, 1.0) * np.exp(-t / r)
    return e

def tone(f, dur, r=0.25, a=0.004, harm=(1, 0.35, 0.12)):
    n = int(SR * dur); t = np.arange(n) / SR
    s = sum(w * np.sin(2 * np.pi * f * (k + 1) * t) for k, w in enumerate(harm))
    return s * env(n, a, r)

def save(name, s, vol=0.8):
    s = s / (np.abs(s).max() + 1e-9) * vol
    pcm = (s * 32767).astype(np.int16)
    with wave.open(f'{out}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())

def lowpass(x, k):
    return np.convolve(x, np.ones(k) / k, mode='same')

# tap: soft glass tick
n = int(SR * 0.09); t = np.arange(n) / SR
save('tap', (np.sin(2*np.pi*2400*t) * 0.6 + np.sin(2*np.pi*3700*t) * 0.3) * env(n, 0.001, 0.018), 0.55)

# pour: gentle liquid sound with small bubbles
dur = 0.75; n = int(SR * dur); t = np.arange(n) / SR
noise = lowpass(rng.standard_normal(n), 18) * 0.5
bub = np.zeros(n)
for _ in range(14):
    st = rng.integers(0, n - 4000); f = rng.uniform(500, 1100)
    m = np.arange(3500) / SR
    bub[st:st+3500] += np.sin(2*np.pi*(f + 900*m/0.08)*m) * np.exp(-m/0.025) * 0.6
shape = np.minimum(t / 0.06, 1) * np.minimum((dur - t) / 0.18, 1)
save('pour', (noise + bub) * shape, 0.5)

# serve: bright two-note chime
s = np.concatenate([tone(1047, 0.12, 0.15), np.zeros(0)])
s2 = tone(1568, 0.5, 0.25)
x = np.zeros(int(SR * 0.6)); x[:len(s)] += s; x[int(SR*0.09):int(SR*0.09)+len(s2)] += s2
save('serve', x, 0.7)

# win: happy rising notes
notes = [523, 659, 784, 1047, 1319]
x = np.zeros(int(SR * 1.3))
for i, f in enumerate(notes):
    s = tone(f, 0.7, 0.3); st = int(SR * 0.1 * i); x[st:st+len(s)] += s * (0.8 if i < 4 else 1)
save('win', x, 0.75)

# nope: soft low bump
n = int(SR * 0.18); t = np.arange(n) / SR
save('nope', np.sin(2*np.pi*(180 - 60*t/0.18)*t) * env(n, 0.003, 0.06), 0.6)

# button: short pop
n = int(SR * 0.07); t = np.arange(n) / SR
save('button', np.sin(2*np.pi*(700 + 900*t/0.07)*t) * env(n, 0.002, 0.03), 0.5)

# melt: sparkly falling shimmer
x = np.zeros(int(SR * 0.9))
for i in range(10):
    f = 2600 - i * 150 + rng.uniform(-60, 60)
    s = tone(f, 0.3, 0.08, harm=(1, 0.2)); st = int(SR * 0.05 * i); x[st:st+len(s)] += s * 0.7
save('melt', x, 0.55)

# unlock: click then chime
n = int(SR * 0.05); t = np.arange(n) / SR
click = rng.standard_normal(n) * env(n, 0.0005, 0.006)
x = np.zeros(int(SR * 0.7)); x[:n] += click * 0.8
s = tone(880, 0.5, 0.2); x[int(SR*0.08):int(SR*0.08)+len(s)] += s * 0.6
s = tone(1320, 0.45, 0.2); x[int(SR*0.16):int(SR*0.16)+len(s)] += s * 0.6
save('unlock', x, 0.7)

# coin: classic two-tone
x = np.zeros(int(SR * 0.4)); a = tone(988, 0.08, 0.05); b = tone(1319, 0.32, 0.12)
x[:len(a)] += a; x[int(SR*0.07):int(SR*0.07)+len(b)] += b
save('coin', x, 0.6)
print('ok')
