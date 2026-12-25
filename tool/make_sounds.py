"""Makes the game's sound effects from simple math, so they are free to use."""
import sys, wave
import numpy as np
SR = 44100
out = sys.argv[1]
rng = np.random.default_rng(11)

def env(n, a=0.005, r=0.2):
    t = np.arange(n) / SR
    return np.minimum(t / a, 1.0) * np.exp(-t / r)

def tone(f, dur, r=0.25, a=0.004, harm=(1, 0.35, 0.12)):
    n = int(SR * dur); t = np.arange(n) / SR
    return sum(w * np.sin(2 * np.pi * f * (k + 1) * t) for k, w in enumerate(harm)) * env(n, a, r)

def lowpass(x, k):
    return np.convolve(x, np.ones(k) / k, mode='same')

def save(name, s, vol=0.8):
    s = s / (np.abs(s).max() + 1e-9) * vol
    with wave.open(f'{out}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((s * 32767).astype(np.int16).tobytes())

def noise(dur, k=1):
    return lowpass(rng.standard_normal(int(SR * dur)), k)

# wood: crack + splinters
n = int(SR * 0.35); t = np.arange(n) / SR
crack = noise(0.35, 3) * env(n, 0.001, 0.05)
knock = np.sin(2*np.pi*190*t) * env(n, 0.001, 0.07) * 0.9
spl = np.zeros(n)
for _ in range(8):
    st = rng.integers(0, n // 2); m = np.arange(1500) / SR
    spl[st:st+1500] += rng.standard_normal(1500) * np.exp(-m/0.01) * 0.5
save('wood', crack + knock + spl, 0.8)

# ice: bright shatter with glassy rings
n = int(SR * 0.6); t = np.arange(n) / SR
sh = (noise(0.6, 1) - lowpass(noise(0.6, 1), 6)) * env(n, 0.001, 0.08)
rings = sum(np.sin(2*np.pi*f*t) * env(n, 0.002, rng.uniform(0.08, 0.25)) * 0.25 for f in rng.uniform(2200, 5200, 7))
save('ice', sh + rings, 0.7)

# stone: low crunch and rumble
n = int(SR * 0.5); t = np.arange(n) / SR
save('stone', noise(0.5, 12) * env(n, 0.002, 0.12) + np.sin(2*np.pi*(90 - 40*t)*t) * env(n, 0.002, 0.15), 0.85)

# bump: soft thud
n = int(SR * 0.25); t = np.arange(n) / SR
save('bump', np.sin(2*np.pi*(120 - 70*t/0.25)*t) * env(n, 0.002, 0.07) + noise(0.25, 30) * env(n, 0.001, 0.03) * 0.5, 0.75)

# coin: two quick bright notes
x = np.zeros(int(SR * 0.35)); a = tone(1568, 0.08, 0.05); b = tone(2093, 0.25, 0.12)
x[:len(a)] += a; x[int(SR*0.055):int(SR*0.055)+len(b)] += b
save('coin', x, 0.45)

# gem: sparkle up
x = np.zeros(int(SR * 0.7))
for i, f in enumerate([1319, 1760, 2349, 2637, 3136]):
    s = tone(f, 0.35, 0.15, harm=(1, 0.2)); st = int(SR * 0.05 * i); x[st:st+len(s)] += s
save('gem', x, 0.5)

# launch: rising whoosh
dur = 0.6; n = int(SR * dur); t = np.arange(n) / SR
w = noise(dur, 6) * np.sin(np.pi * t / dur) ** 1.5
save('launch', w + np.sin(2*np.pi*(200 + 500*t)*t) * np.sin(np.pi*t/dur) * 0.25, 0.6)

# perfect: chime chord
x = np.zeros(int(SR * 1.0))
for i, f in enumerate([784, 988, 1175, 1568]):
    s = tone(f, 0.8, 0.3); st = int(SR * 0.04 * i); x[st:st+len(s)] += s
save('perfect', x, 0.6)

# land: snow thump
n = int(SR * 0.3); t = np.arange(n) / SR
save('land', noise(0.3, 40) * env(n, 0.002, 0.07) + np.sin(2*np.pi*70*t) * env(n, 0.002, 0.08), 0.7)

# win: happy rising notes
x = np.zeros(int(SR * 1.5))
for i, f in enumerate([523, 659, 784, 1047, 1319, 1568]):
    s = tone(f, 0.8, 0.32); st = int(SR * 0.11 * i); x[st:st+len(s)] += s
save('win', x, 0.7)

# button: short pop
n = int(SR * 0.07); t = np.arange(n) / SR
save('button', np.sin(2*np.pi*(700 - 300*t/0.07)*t) * env(n, 0.001, 0.02), 0.5)

# upgrade: quick rising blips
x = np.zeros(int(SR * 0.45))
for i, f in enumerate([660, 880, 1175]):
    s = tone(f, 0.2, 0.08); st = int(SR * 0.07 * i); x[st:st+len(s)] += s
save('upgrade', x, 0.55)

# whoosh: wind for the boost
dur = 0.5; n = int(SR * dur); t = np.arange(n) / SR
save('whoosh', noise(dur, 9) * np.sin(np.pi * t / dur), 0.5)
print('sounds ok')
