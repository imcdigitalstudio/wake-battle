"""Makes the game's sound effects from simple math, so they are free to use."""
import sys, wave
import numpy as np
SR = 44100
out = sys.argv[1]
rng = np.random.default_rng(5)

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

def mix(parts, dur):
    x = np.zeros(int(SR * dur))
    for st, s in parts:
        i = int(SR * st); x[i:i+len(s)] += s[:len(x) - i]
    return x

# pick: soft lift
n = int(SR * 0.08); t = np.arange(n) / SR
save('pick', np.sin(2*np.pi*(500 + 900*t/0.08)*t) * env(n, 0.002, 0.03), 0.45)
# drop: clink of a bottle or tub set down
n = int(SR * 0.25); t = np.arange(n) / SR
clink = sum(np.sin(2*np.pi*f*t) * env(n, 0.001, r) for f, r in [(1850, 0.06), (2950, 0.04), (4100, 0.03)])
thud = np.sin(2*np.pi*160*t) * env(n, 0.001, 0.03) * 1.2
save('drop', clink * 0.6 + thud, 0.6)
# place: satisfying restock thunk + click
n = int(SR * 0.3); t = np.arange(n) / SR
save('place', np.sin(2*np.pi*(220 - 80*t/0.3)*t) * env(n, 0.001, 0.05) + lowpass(rng.standard_normal(n), 4) * env(n, 0.001, 0.008) * 0.6 + np.sin(2*np.pi*2400*t) * env(n, 0.001, 0.02) * 0.3, 0.7)
# pop: bubbly pop for a set of 3
n = int(SR * 0.3); t = np.arange(n) / SR
pop = np.sin(2*np.pi*(380 + 1400*t/0.05)*t) * env(n, 0.001, 0.045)
save('pop', mix([(0, pop), (0.06, tone(1319, 0.25, 0.1)), (0.11, tone(1760, 0.3, 0.12))], 0.5), 0.7)
# combo: rising chime
save('combo', mix([(i * 0.07, tone(f, 0.4, 0.18)) for i, f in enumerate([988, 1319, 1568, 1976])], 0.8), 0.6)
# win: happy notes
save('win', mix([(i * 0.11, tone(f, 0.8, 0.32)) for i, f in enumerate([523, 659, 784, 1047, 1319, 1568])], 1.5), 0.7)
# lose: soft falling notes
save('lose', mix([(i * 0.16, tone(f, 0.6, 0.25)) for i, f in enumerate([659, 587, 523, 392])], 1.3), 0.55)
# nope
n = int(SR * 0.18); t = np.arange(n) / SR
save('nope', np.sin(2*np.pi*(200 - 60*t/0.18)*t) * env(n, 0.003, 0.06), 0.55)
# button
n = int(SR * 0.07); t = np.arange(n) / SR
save('button', np.sin(2*np.pi*(700 - 300*t/0.07)*t) * env(n, 0.001, 0.02), 0.5)
# coin
save('coin', mix([(0, tone(1568, 0.08, 0.05)), (0.055, tone(2093, 0.25, 0.12))], 0.35), 0.45)
# tick: clock tick
n = int(SR * 0.05); t = np.arange(n) / SR
save('tick', np.sin(2*np.pi*3000*t) * env(n, 0.0005, 0.006), 0.4)
# ASMR landing sounds, one per kind of food
n = int(SR * 0.35); t = np.arange(n) / SR
metal = sum(a * np.sin(2*np.pi*f*t) * env(n, 0.0005, r) for f, r, a in [(2630, 0.09, 1), (4170, 0.06, 0.6), (6020, 0.04, 0.35), (1180, 0.05, 0.4)])
save('place_can', metal + lowpass(rng.standard_normal(n), 3) * env(n, 0.0005, 0.004) * 0.8, 0.55)
glass = sum(a * np.sin(2*np.pi*f*t) * env(n, 0.0005, r) for f, r, a in [(1720, 0.12, 1), (3460, 0.08, 0.5), (5210, 0.05, 0.25)])
save('place_glass', glass + np.sin(2*np.pi*140*t) * env(n, 0.001, 0.03) * 0.8, 0.55)
soft = np.sin(2*np.pi*(180 - 60*t/0.35)*t) * env(n, 0.001, 0.035) + lowpass(rng.standard_normal(n), 8) * env(n, 0.0008, 0.012) * 0.9
save('place_soft', soft, 0.65)
fruit = np.sin(2*np.pi*(120 + 40*np.exp(-t/0.02))*t) * env(n, 0.002, 0.05) + lowpass(rng.standard_normal(n), 14) * env(n, 0.001, 0.02) * 0.6
save('place_fruit', fruit, 0.7)
print('sounds ok')
