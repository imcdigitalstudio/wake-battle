"""Builds one Pour Café Reel from the recorded game play.
python3 make_reel.py <index 0-9> <out.mp4>"""
import json, subprocess, sys, wave, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

GAME = '/home/user/pc/'
HERE = '/home/user/reels/'
W, H, SR = 1080, 1920, 44100
FB = GAME + 'assets/fonts/Inter-Black.otf'
FE = GAME + 'assets/fonts/Inter-ExtraBold.otf' if os.path.exists(GAME + 'assets/fonts/Inter-ExtraBold.otf') else FB
SCALE = 0.84
GW, GH = int(1080 * SCALE) // 2 * 2, int(1920 * SCALE) // 2 * 2
GX, GY = (W - GW) // 2, H - GH - 36

idx = int(sys.argv[1]); out = sys.argv[2]
cfg = json.load(open(HERE + 'lines.json'))['reels'][idx]
tmp = f'{HERE}tmp{idx}/'
os.makedirs(tmp, exist_ok=True)

# ---- timeline: frame numbers from the recording, 30 frames a second
RAW = f'/tmp/reels/reel{idx}.mp4'
ev = []
for l in open(f'/tmp/reels/reel{idx}.txt'):
    p = l.split()
    ev.append((int(p[0]) / 30.0, p[1], p[2:]))
seg0 = 0.0
t_stop = next(e[0] for e in ev if e[1] == 'stop')
G = t_stop + 2.4
taps = [(e[0], float(e[2][0]), float(e[2][1])) for e in ev if e[1] == 'tap']
pours = [e[0] for e in ev if e[1] == 'pour']
stop_t = t_stop
END = 3.6
TOTAL = G + END


def font(size, f=FB):
    return ImageFont.truetype(f, size)


def wrap(d, text, f, maxw):
    words, lines, cur = text.split(), [], ''
    for w in words:
        t = (cur + ' ' + w).strip()
        if d.textlength(t, font=f) <= maxw:
            cur = t
        else:
            lines.append(cur); cur = w
    lines.append(cur)
    return lines


def caption(text, path):
    im = Image.new('RGBA', (W, GY), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    f = font(66)
    lines = wrap(d, text, f, W - 120)
    if len(lines) > 2:
        f = font(56); lines = wrap(d, text, f, W - 100)
    lh = f.size * 1.18
    y = (GY - lh * len(lines)) / 2 + 6
    for ln in lines:
        d.text((W / 2, y), ln, font=f, fill='white', anchor='ma', stroke_width=7, stroke_fill=(58, 30, 14))
        y += lh
    im.save(path)


# ---- pictures
bg = Image.new('RGB', (W, H))
a = np.zeros((H, W, 3))
top, bot = np.array([74, 42, 22]), np.array([28, 15, 8])
for c in range(3):
    a[:, :, c] = np.linspace(top[c], bot[c], H)[:, None]
bg = Image.fromarray(a.astype('uint8'))
bg.save(tmp + 'bg.png')
mask = Image.new('L', (GW, GH), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, GW - 1, GH - 1), 46, fill=255)
mask.save(tmp + 'mask.png')
caption(cfg['cap'], tmp + 'cap1.png')
caption(cfg['cap2'], tmp + 'cap2.png')
ring = Image.new('RGBA', (170, 170), (0, 0, 0, 0))
rd = ImageDraw.Draw(ring)
rd.ellipse((8, 8, 162, 162), outline=(255, 255, 255, 235), width=11)
rd.ellipse((50, 50, 120, 120), fill=(255, 255, 255, 150))
ring.save(tmp + 'ring.png')

# End card: the last game picture, soft and dark, with the logo and the ask.
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', str(seg0 + G - 0.1), '-i', RAW, '-frames:v', '1', tmp + 'last.png'], check=True)
last = Image.open(tmp + 'last.png').convert('RGB').resize((W, H)).filter(ImageFilter.GaussianBlur(18))
card = Image.blend(last, Image.new('RGB', (W, H), (30, 16, 8)), 0.55).convert('RGBA')
logo = Image.open(GAME + 'assets/ui/logo.png').convert('RGBA')
logo.thumbnail((900, 700), Image.LANCZOS)
card.alpha_composite(logo, ((W - logo.width) // 2, 330))
d = ImageDraw.Draw(card)
d.text((W / 2, 330 + logo.height + 70), 'Can you finish it?', font=font(78), fill='white', anchor='ma', stroke_width=7, stroke_fill=(58, 30, 14))
d.rounded_rectangle((170, 1430, 910, 1560), 65, fill=(232, 160, 40))
d.text((W / 2, 1495), 'Play free', font=font(64), fill='white', anchor='mm', stroke_width=3, stroke_fill=(120, 60, 10))
d.text((W / 2, 1640), 'iPhone & Android  ·  1,000 levels', font=font(40, FE), fill=(255, 236, 205), anchor='ma')
card.convert('RGB').save(tmp + 'card.png')

# ---- sound
def wav(path):
    w = wave.open(path); sr = w.getframerate(); n = w.getnframes(); sw = w.getsampwidth()
    x = np.frombuffer(w.readframes(n), dtype={2: np.int16, 4: np.int32}[sw]).astype(np.float32) / (32768.0 if sw == 2 else 2**31)
    if w.getnchannels() == 2:
        x = x.reshape(-1, 2).mean(1)
    if sr != SR:
        x = np.interp(np.linspace(0, len(x) - 1, int(len(x) * SR / sr)), np.arange(len(x)), x)
    return x


def sfwav(path):
    import soundfile as sf
    x, sr = sf.read(path, dtype='float32')
    if x.ndim == 2:
        x = x.mean(1)
    return np.interp(np.linspace(0, len(x) - 1, int(len(x) * SR / sr)), np.arange(len(x)), x).astype(np.float32)


mix = np.zeros(int(SR * (TOTAL + 1)), np.float32)
voice = np.zeros_like(mix)


def add(buf, x, t, g):
    i = int(t * SR); j = min(len(buf), i + len(x))
    if i < len(buf):
        buf[i:j] += x[:j - i] * g


S = GAME + 'assets/sounds/'
tap, pour, win = wav(S + 'tap.wav'), wav(S + 'pour.wav'), wav(S + 'win.wav')
for t, _, _ in taps:
    add(mix, tap, t, 0.35)
for t in pours:
    add(mix, pour, t + 0.28, 0.55)
add(mix, win, G + 0.05, 0.3)
vo = {k: sfwav(f'{HERE}voices/r{idx}_{k}.wav') for k in ['hook', 'stop', 'end']}
add(voice, vo['hook'], 0.35, 1.0)
if stop_t + 0.25 + len(vo['stop']) / SR < G:
    add(voice, vo['stop'], stop_t + 0.25, 1.0)
add(voice, vo['end'], G + 0.35, 1.0)
env = np.convolve((np.abs(voice) > 0.01).astype(np.float32), np.ones(4000) / 4000, 'same')
mix = mix * (1 - 0.55 * np.clip(env * 3, 0, 1)) + voice
mix = mix[: int(SR * TOTAL)]
mix = np.clip(mix / max(1.0, np.abs(mix).max() / 0.95), -1, 1)
pcm = (mix * 32767).astype(np.int16)
with wave.open(tmp + 'audio.wav', 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())

# ---- video
inputs = ['-ss', f'{seg0:.3f}', '-t', f'{G:.3f}', '-i', RAW, '-loop', '1', '-t', f'{G:.3f}', '-i', tmp + 'bg.png', '-i', tmp + 'mask.png',
          '-i', tmp + 'cap1.png', '-i', tmp + 'cap2.png', '-i', tmp + 'ring.png', '-loop', '1', '-t', f'{END:.3f}', '-i', tmp + 'card.png', '-i', tmp + 'audio.wav']
f = [f'[0:v]fps=30,scale={GW}:{GH},format=rgba[g0]', '[2:v]format=gray[m]', '[g0][m]alphamerge[g]',
     f'[1:v]fps=30,format=rgba[b]', f'[b][g]overlay={GX}:{GY}[v0]',
     f"[v0][3:v]overlay=0:0:enable='lt(t,{stop_t + 0.2:.2f})'[v1]", f"[v1][4:v]overlay=0:0:enable='gte(t,{stop_t + 0.2:.2f})'[v2]"]
last = 'v2'
rings = [f'[5:v]split={len(taps)}' + ''.join(f'[r{k}]' for k in range(len(taps)))]
for k, (t, x, y) in enumerate(taps):
    px, py = GX + x * 3 * SCALE - 85, GY + y * 3 * SCALE - 85
    f.append(f"[{last}][r{k}]overlay={px:.0f}:{py:.0f}:enable='between(t,{t:.2f},{t + 0.35:.2f})'[t{k}]")
    last = f't{k}'
f = f[:5] + rings + f[5:]
f.append(f'[{last}]format=yuv420p,setsar=1[game]')
f.append('[6:v]fps=30,format=yuv420p,setsar=1[end]')
f.append('[game][end]concat=n=2:v=1:a=0[vout]')
subprocess.run(['ffmpeg', '-v', 'error', '-y', *inputs, '-filter_complex', ';'.join(f), '-map', '[vout]', '-map', '7:a',
                '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-pix_fmt', 'yuv420p', '-r', '30', '-c:a', 'aac', '-b:a', '160k',
                '-movflags', '+faststart', '-shortest', out], check=True)
print(out, round(TOTAL, 1), 's')
