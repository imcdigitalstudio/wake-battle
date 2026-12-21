"""Builds one Launch Away Reel from the gameplay recording.
python3 make_reel.py <index 0-9> <out.mp4>"""
import json, math, os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

R = '/home/user/reels/'
GAME = '/mnt/attach/project-files/launch-away/'
W, H, FPS = 1080, 1920, 30
F_BLACK = '/usr/share/fonts/opentype/inter/Inter-Black.otf'
F_BOLD = '/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf'
SR = 44100

idx = int(sys.argv[1]); out = sys.argv[2]
lines = json.load(open(GAME + 'tool/reels/lines.json'))['lines']
n = idx + 1

# ---- timeline
rec0 = None; ev = []
for l in open(R + 'timeline.txt'):
    if l.startswith('RECORD'):
        rec0 = int(l.split()[1])
    m = re.search(r'REEL (\d+) (\w+)(.*)', l)
    if m and '--- os log' not in l:
        ev.append(((int(m.group(1)) - rec0) / 1000.0, m.group(2), m.group(3).split()))
# keep the os log copy only (it is the one that exists)
starts = [e for e in ev if e[1] == 'start']
seen = set(); uniq = []
for e in ev:
    k = (round(e[0], 2), e[1])
    if k not in seen:
        seen.add(k); uniq.append(e)
ev = sorted(uniq)
starts = [e for e in ev if e[1] == 'start']
st = starts[idx][0]
nxt = starts[idx + 1][0] if idx + 1 < len(starts) else st + 30
seg = [e for e in ev if st <= e[0] < nxt]
bump = next(e[0] for e in seg if e[1] == 'bump') - st
win = next(e[0] for e in seg if e[1] == 'win') - st
card = next(e[0] for e in seg if e[1] == 'card') - st
flies = [e[0] - st for e in seg if e[1] == 'fly']
level = int(starts[idx][2][1]); count = int(starts[idx][2][2])
PRE = 0.15
GAME_LEN = card + 1.5 + PRE
END_LEN = 3.4
TOTAL = GAME_LEN + END_LEN

# ---- voices
def wav(path):
    w = wave.open(path); sr = w.getframerate()
    a = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16 if w.getsampwidth() == 2 else np.int32).astype(np.float32)
    a /= 32768.0 if w.getsampwidth() == 2 else 2**31
    if w.getnchannels() == 2: a = a.reshape(-1, 2).mean(1)
    if sr != SR:
        x = np.linspace(0, len(a) - 1, int(len(a) * SR / sr)); a = np.interp(x, np.arange(len(a)), a)
    return a
vo = {k: wav(f'{R}voices/r{n}_{k}.wav') for k in ['hook', 'mid', 'bump', 'end']}
vlen = {k: len(v) / SR for k, v in vo.items()}
t_hook = 0.2
t_mid = max(t_hook + vlen['hook'] + 0.35, 3.0)
t_bump = PRE + bump + 0.25
if t_mid + vlen['mid'] > t_bump - 0.2:
    t_mid = None  # no room, skip the middle line
t_end = GAME_LEN + 0.35
voice_at = [('hook', t_hook), ('bump', t_bump), ('end', t_end)] + ([('mid', t_mid)] if t_mid else [])

# ---- audio track
mix = np.zeros(int(SR * (TOTAL + 1)), np.float32)
def add(a, t, g=1.0):
    i = int(t * SR); j = min(len(mix), i + len(a)); mix[i:j] += a[:j - i] * g
sfx = GAME + 'assets/sounds/'
whoosh, blast, winsnd, tap = wav(sfx + 'whoosh.wav'), wav(sfx + 'blast.wav'), wav(sfx + 'win.wav'), wav(sfx + 'tap.wav')
for f in flies:
    add(whoosh, PRE + f, 0.35)
add(tap, PRE + bump - 0.16, 0.5)
add(blast, PRE + bump, 0.75)
add(winsnd, PRE + win, 0.6)
add(winsnd, GAME_LEN + 0.1, 0.35)
for k, t in voice_at:
    # duck effects under the voice
    i, j = int(t * SR), int((t + vlen[k]) * SR)
    mix[i:j] *= 0.55
    add(vo[k], t, 1.25)
mix = np.tanh(mix * 1.1) * 0.9
aud = R + f'tmp_a{n}.wav'
with wave.open(aud, 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix[:int(SR * TOTAL)] * 32767).astype(np.int16).tobytes())

# ---- caption frames (transparent overlay)
def words_timing(text, t0, dur):
    ws = text.split(); tot = sum(len(w) + 2 for w in ws); out = []; t = t0
    for w in ws:
        d = dur * (len(w) + 2) / tot; out.append((w, t, t + d)); t += d
    return out
caps = []  # (kind, text, t0, t1, words)
caps.append(('hook', lines[f'r{n}_hook'], 0.0, max(2.7, t_hook + vlen['hook'] + 0.25), words_timing(lines[f'r{n}_hook'], t_hook, vlen['hook'])))
if t_mid:
    caps.append(('sub', lines[f'r{n}_mid'], t_mid, t_mid + vlen['mid'] + 0.3, words_timing(lines[f'r{n}_mid'], t_mid, vlen['mid'])))
caps.append(('sub', lines[f'r{n}_bump'], t_bump, t_bump + vlen['bump'] + 0.4, words_timing(lines[f'r{n}_bump'], t_bump, vlen['bump'])))

fh = ImageFont.truetype(F_BLACK, 84)
fs = ImageFont.truetype(F_BLACK, 64)

def wrap(draw, ws, font, maxw):
    rows, cur = [], []
    for w in ws:
        test = ' '.join([x[0] for x in cur + [w]])
        if cur and draw.textlength(test, font=font) > maxw:
            rows.append(cur); cur = [w]
        else:
            cur.append(w)
    if cur: rows.append(cur)
    return rows

def draw_caption(img, kind, words, t):
    d = ImageDraw.Draw(img)
    font = fh if kind == 'hook' else fs
    rows = wrap(d, words, font, 900)
    lh = font.size * 1.18
    y0 = (430 if kind == 'hook' else 1655) - len(rows) * lh / 2
    if True:
        bw = max(d.textlength(' '.join(x[0] for x in r), font=font) for r in rows) + 80
        box = Image.new('RGBA', img.size, (0, 0, 0, 0)); bd = ImageDraw.Draw(box)
        pad_top = 34 if kind == 'hook' else 18
        bd.rounded_rectangle((W / 2 - bw / 2, y0 - pad_top, W / 2 + bw / 2, y0 + len(rows) * lh + 14), radius=40, fill=(20, 14, 60, 170 if kind == 'hook' else 150))
        img.alpha_composite(box)
    for ri, r in enumerate(rows):
        widths = [d.textlength(x[0], font=font) for x in r]
        sp = d.textlength(' ', font=font)
        x = W / 2 - (sum(widths) + sp * (len(r) - 1)) / 2
        y = y0 + ri * lh
        for (w, a, b), ww in zip(r, widths):
            if kind != 'hook' and t < a - 0.02:
                x += ww + sp; continue  # word not said yet
            on = a <= t < b + 0.05
            col = (255, 214, 60) if on else (255, 255, 255)
            k = 1.0
            if kind != 'hook':
                p = min(1, (t - a) / 0.12); k = 0.7 + 0.3 * (1 - (1 - p) ** 3) + (0.08 if on else 0)
            fsz = int(font.size * k)
            f2 = ImageFont.truetype(font.path, fsz)
            cx, cy = x + ww / 2, y + font.size / 2
            d.text((cx, cy), w, font=f2, fill=col, anchor='mm', stroke_width=max(6, fsz // 11), stroke_fill=(15, 10, 40))
            x += ww + sp

# ---- end card frames
bg = Image.open(GAME + 'assets/backgrounds/bg01_night.jpg').convert('RGBA').resize((W, H))
icon = Image.open(GAME + 'store/icon_1024.png').convert('RGBA').resize((420, 420), Image.LANCZOS)
m = Image.new('L', icon.size, 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, 420, 420), radius=92, fill=255); icon.putalpha(m)
ft = ImageFont.truetype(F_BLACK, 104); fsub = ImageFont.truetype(F_BOLD, 50); fpill = ImageFont.truetype(F_BLACK, 46)
def end_frame(t):
    img = bg.copy(); d = ImageDraw.Draw(img)
    p = min(1, t / 0.45); s = 0.6 + 0.4 * (1 + 2.2 * (p - 1) ** 3 + 1.2 * (p - 1) ** 2) if p < 1 else 1.0
    s *= 1 + 0.025 * math.sin(t * 5)
    ic = icon.resize((int(420 * s), int(420 * s)), Image.LANCZOS)
    sh = Image.new('RGBA', img.size, (0, 0, 0, 0)); ImageDraw.Draw(sh).rounded_rectangle((W / 2 - 200, 560 - 190, W / 2 + 200, 560 + 230), radius=90, fill=(0, 0, 0, 110))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(30)))
    img.alpha_composite(ic, (int(W / 2 - ic.width / 2), int(560 - ic.height / 2)))
    a = min(1, max(0, (t - 0.25) / 0.3))
    if a > 0:
        d.text((W / 2, 900), 'Launch Away', font=ft, fill=(255, 255, 255, int(255 * a)), anchor='mm', stroke_width=6, stroke_fill=(20, 14, 60))
        d.text((W / 2, 1000), 'Rocket Puzzle', font=fsub, fill=(230, 225, 255, int(255 * a)), anchor='mm')
    b = min(1, max(0, (t - 0.6) / 0.3))
    if b > 0:
        txt = 'FREE on iPhone & Android'
        tw = d.textlength(txt, font=fpill)
        d.rounded_rectangle((W / 2 - tw / 2 - 50, 1150, W / 2 + tw / 2 + 50, 1260), radius=55, fill=(255, 197, 61, int(255 * b)))
        d.text((W / 2, 1205), txt, font=fpill, fill=(36, 27, 92, int(255 * b)), anchor='mm')
        d.text((W / 2, 1360), 'Search "Launch Away"', font=fsub, fill=(255, 255, 255, int(255 * b)), anchor='mm', stroke_width=3, stroke_fill=(20, 14, 60))
    return img.convert('RGB')

# ---- render
fr = R + f'tmp_f{n}/'
os.makedirs(fr, exist_ok=True)
for f in os.listdir(fr): os.remove(fr + f)
nf = int(GAME_LEN * FPS)
for i in range(nf):
    t = i / FPS
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for kind, text, a, b, ws in caps:
        if a <= t < b: draw_caption(img, kind, ws, t)
    img.save(f'{fr}c{i:05d}.png')
endf = R + f'tmp_e{n}/'; os.makedirs(endf, exist_ok=True)
for i in range(int(END_LEN * FPS)):
    end_frame(i / FPS).save(f'{endf}e{i:05d}.jpg', quality=92)

# gameplay: cut the status bar and the home bar, fit to 1920 tall over a blurred copy
_maps = json.load(open(R + 'levels_map.json'))
_m = [L['off'] for L in _maps if L['i'] == idx]
OFF = _m[0] if _m else float(np.median([L['off'] for L in _maps]))
ss = st + OFF - PRE
crop = 'crop=1320:2868-150-70:0:150'
fc = (f"[0:v]trim=start={ss:.3f}:duration={GAME_LEN:.3f},setpts=PTS-STARTPTS,fps={FPS},{crop},split[a][b];"
      f"[a]scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},gblur=sigma=40,eq=brightness=-0.08[bg];"
      f"[b]scale=-2:{H}[fg];[bg][fg]overlay=(W-w)/2:0[g];"
      f"[g][1:v]overlay=0:0:format=auto[gc];"
      f"[2:v]fps={FPS},format=yuv420p[e];[gc]format=yuv420p[gy];[gy][e]concat=n=2:v=1:a=0[v]")
cmd = ['ffmpeg', '-v', 'error', '-y', '-i', R + 'gameplay.mov',
       '-framerate', str(FPS), '-i', f'{fr}c%05d.png',
       '-framerate', str(FPS), '-i', f'{endf}e%05d.jpg',
       '-i', aud, '-filter_complex', fc, '-map', '[v]', '-map', '3:a',
       '-c:v', 'libx264', '-preset', 'medium', '-crf', '20', '-pix_fmt', 'yuv420p', '-r', str(FPS),
       '-c:a', 'aac', '-b:a', '160k', '-shortest', '-movflags', '+faststart', out]
subprocess.run(cmd, check=True)
print(out, 'level', level, 'rockets', count, 'len', round(TOTAL, 1), 'flies', len(flies))
