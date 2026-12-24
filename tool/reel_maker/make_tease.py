"""Launch Away 'can you solve it' Reel from a frame-by-frame recording.
python3 make_tease.py <index 0-9> <dir with level_i.mp4 + log_i.txt> <out.mp4>"""
import json, math, os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

GAME = '/mnt/attach/project-files/launch-away/'
R = '/home/user/reels2/'
W, H, FPS, SR = 1080, 1920, 30, 44100
F_BLACK = '/usr/share/fonts/opentype/inter/Inter-Black.otf'
F_BOLD = '/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf'
HOOK_Y, SUB_Y = int(os.environ.get('HOOK_Y', 250)), int(os.environ.get('SUB_Y', 1560))

idx = int(sys.argv[1]); src = sys.argv[2]; out = sys.argv[3]
n = idx + 1
lines = json.load(open(GAME + 'tool/reels/lines.json'))['lines']

ev = []
for l in open(f'{src}/log_{idx}.txt'):
    m = re.search(r'REEL (\d+) (\w+)(.*)', l)
    if m: ev.append((int(m.group(1)) / 1000.0, m.group(2), m.group(3).split()))
start = next(e for e in ev if e[1] == 'start')
level = int(start[2][1])
T0 = start[0] + 0.25                       # video time where the Reel starts
rel = lambda t: t - T0
flies = [rel(e[0]) for e in ev if e[1] == 'fly']
bumps = [rel(e[0]) for e in ev if e[1] == 'bump']
tend = rel(next(e[0] for e in ev if e[1] == 'tease_end'))

def wav(path):
    w = wave.open(path); sr = w.getframerate()
    a = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    if w.getnchannels() == 2: a = a.reshape(-1, 2).mean(1)
    if sr != SR:
        x = np.linspace(0, len(a) - 1, int(len(a) * SR / sr)); a = np.interp(x, np.arange(len(a)), a)
    return a
vo = {k: wav(f'{R}voices/r{n}_{k}.wav') for k in ['hook', 'bump', 'bump2', 'end']}
vlen = {k: len(v) / SR for k, v in vo.items()}

t_hook = 0.3
t_b1 = bumps[0] + 0.45
t_b2 = bumps[1] + 0.45 if len(bumps) > 1 else None
t_end = tend + 0.2
ASK_LEN = max(3.6, vlen['end'] + 0.9)
GAME_LEN = t_end + ASK_LEN                 # gameplay part, last frame frozen if needed
END_LEN = 3.0
TOTAL = GAME_LEN + END_LEN

# ---- audio
mix = np.zeros(int(SR * (TOTAL + 1)), np.float32)
def add(a, t, g=1.0):
    i = int(t * SR); j = min(len(mix), i + len(a)); mix[i:j] += a[:j - i] * g
sfx = GAME + 'assets/sounds/'
whoosh, blast, tap, lose = (wav(sfx + f + '.wav') for f in ['whoosh', 'blast', 'tap', 'lose'])
for f in flies: add(whoosh, f, 0.4)
for b in bumps:
    add(tap, b - 0.16, 0.5); add(blast, b, 0.7)
add(lose, t_end - 0.1, 0.25)
voice_at = [('hook', t_hook), ('bump', t_b1), ('end', t_end)] + ([('bump2', t_b2)] if t_b2 else [])
for k, t in voice_at:
    i, j = int(t * SR), int((t + vlen[k]) * SR)
    mix[i:j] *= 0.6
    add(vo[k], t, 1.3)
mix = np.tanh(mix * 1.1) * 0.9
aud = f'/tmp/tease_a{n}.wav'
with wave.open(aud, 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((mix[:int(SR * TOTAL)] * 32767).astype(np.int16).tobytes())

# ---- captions
def words_timing(text, t0, dur):
    ws = text.split(); tot = sum(len(w) + 2 for w in ws); res = []; t = t0
    for w in ws:
        d = dur * (len(w) + 2) / tot; res.append((w, t, t + d)); t += d
    return res
caps = [('hook', 0.0, max(3.0, t_hook + vlen['hook'] + 0.4), words_timing(lines[f'r{n}_hook'], t_hook, vlen['hook'])),
        ('sub', t_b1, t_b1 + vlen['bump'] + 0.5, words_timing(lines[f'r{n}_bump'], t_b1, vlen['bump']))]
if t_b2:
    caps.append(('sub', t_b2, min(t_end - 0.1, t_b2 + vlen['bump2'] + 0.6), words_timing(lines[f'r{n}_bump2'], t_b2, vlen['bump2'])))
caps.append(('sub', t_end + 0.9, GAME_LEN, words_timing(lines[f'r{n}_end'], t_end, vlen['end'])))

fh = ImageFont.truetype(F_BLACK, 78)
fs = ImageFont.truetype(F_BLACK, 60)
fask = ImageFont.truetype(F_BLACK, 112)
fask2 = ImageFont.truetype(F_BOLD, 50)

def wrap(d, ws, font, maxw):
    rows, cur = [], []
    for w in ws:
        test = ' '.join(x[0] for x in cur + [w])
        if cur and d.textlength(test, font=font) > maxw: rows.append(cur); cur = [w]
        else: cur.append(w)
    if cur: rows.append(cur)
    return rows

def draw_caption(img, kind, words, t):
    d = ImageDraw.Draw(img)
    font = fh if kind == 'hook' else fs
    rows = wrap(d, words, font, 920)
    lh = font.size * 1.2
    y0 = (HOOK_Y if kind == 'hook' else SUB_Y) - len(rows) * lh / 2
    bw = max(d.textlength(' '.join(x[0] for x in r), font=font) for r in rows) + 80
    box = Image.new('RGBA', img.size, (0, 0, 0, 0)); bd = ImageDraw.Draw(box)
    bd.rounded_rectangle((W / 2 - bw / 2, y0 - 26, W / 2 + bw / 2, y0 + len(rows) * lh + 10), radius=38,
                         fill=(20, 14, 60, 240 if kind == "hook" else 175))
    img.alpha_composite(box)
    for ri, r in enumerate(rows):
        widths = [d.textlength(x[0], font=font) for x in r]
        sp = d.textlength(' ', font=font)
        x = W / 2 - (sum(widths) + sp * (len(r) - 1)) / 2
        y = y0 + ri * lh
        for (w, a, b), ww in zip(r, widths):
            if kind != 'hook' and t < a - 0.02:
                x += ww + sp; continue
            on = a <= t < b + 0.05
            col = (255, 214, 60) if on else (255, 255, 255)
            k = 1.0
            if kind != 'hook':
                p = min(1, (t - a) / 0.12); k = 0.75 + 0.25 * (1 - (1 - p) ** 3) + (0.06 if on else 0)
            f2 = ImageFont.truetype(font.path, int(font.size * k))
            d.text((x + ww / 2, y + font.size / 2), w, font=f2, fill=col, anchor='mm', stroke_width=max(5, f2.size // 11), stroke_fill=(15, 10, 40))
            x += ww + sp

def draw_ask(img, t):
    """Big 'CAN YOU SOLVE IT?' in the middle while the board waits."""
    a = t - t_end
    if a < 0: return
    p = min(1, a / 0.35)
    s = 0.5 + 0.5 * (1 - (1 - p) ** 3) + 0.03 * math.sin(a * 6) * (p == 1)
    layer = Image.new('RGBA', (W, 420), (0, 0, 0, 0)); d = ImageDraw.Draw(layer)
    d.rounded_rectangle((60, 40, W - 60, 380), radius=60, fill=(20, 14, 60, int(215 * p)))
    d.text((W / 2, 150), 'CAN YOU', font=fask, fill=(255, 255, 255, int(255 * p)), anchor='mm', stroke_width=7, stroke_fill=(15, 10, 40))
    d.text((W / 2, 270), 'SOLVE IT?', font=fask, fill=(255, 214, 60, int(255 * p)), anchor='mm', stroke_width=7, stroke_fill=(15, 10, 40))
    if a > 0.6:
        q = min(1, (a - 0.6) / 0.3)
        d.text((W / 2, 350), 'Comment your next move', font=fask2, fill=(230, 225, 255, int(255 * q)), anchor='mm')
    layer = layer.resize((int(W * s), int(420 * s)), Image.LANCZOS)
    img.alpha_composite(layer, (int(W / 2 - layer.width / 2), int(860 - layer.height / 2)))

# ---- end card
bg = Image.open(GAME + 'assets/backgrounds/bg01_night.jpg').convert('RGBA').resize((W, H))
icon = Image.open(GAME + 'store/icon_1024.png').convert('RGBA').resize((400, 400), Image.LANCZOS)
m = Image.new('L', icon.size, 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, 400, 400), radius=88, fill=255); icon.putalpha(m)
ft = ImageFont.truetype(F_BLACK, 104); fsub = ImageFont.truetype(F_BOLD, 50); fpill = ImageFont.truetype(F_BLACK, 46)
def end_frame(t):
    img = bg.copy(); d = ImageDraw.Draw(img)
    p = min(1, t / 0.45); s = (0.6 + 0.4 * (1 - (1 - p) ** 3)) * (1 + 0.02 * math.sin(t * 5))
    ic = icon.resize((int(400 * s), int(400 * s)), Image.LANCZOS)
    img.alpha_composite(ic, (int(W / 2 - ic.width / 2), int(560 - ic.height / 2)))
    a = min(1, max(0, (t - 0.25) / 0.3))
    if a > 0:
        d.text((W / 2, 890), 'Launch Away', font=ft, fill=(255, 255, 255, int(255 * a)), anchor='mm', stroke_width=6, stroke_fill=(20, 14, 60))
        d.text((W / 2, 990), 'Rocket Puzzle', font=fsub, fill=(230, 225, 255, int(255 * a)), anchor='mm')
    b = min(1, max(0, (t - 0.55) / 0.3))
    if b > 0:
        txt = 'FREE on iPhone & Android'; tw = d.textlength(txt, font=fpill)
        d.rounded_rectangle((W / 2 - tw / 2 - 50, 1140, W / 2 + tw / 2 + 50, 1250), radius=55, fill=(255, 197, 61, int(255 * b)))
        d.text((W / 2, 1195), txt, font=fpill, fill=(36, 27, 92, int(255 * b)), anchor='mm')
        d.text((W / 2, 1350), f'Download and solve level {level}', font=fsub, fill=(255, 255, 255, int(255 * b)), anchor='mm', stroke_width=3, stroke_fill=(20, 14, 60))
    return img.convert('RGB')

fr = f'/tmp/tease_c{n}/'; os.makedirs(fr, exist_ok=True)
for f in os.listdir(fr): os.remove(fr + f)
for i in range(int(GAME_LEN * FPS)):
    t = i / FPS
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    for kind, a, b, ws in caps:
        if a <= t < b: draw_caption(img, kind, ws, t)
    draw_ask(img, t)
    img.save(f'{fr}c{i:05d}.png')
ef = f'/tmp/tease_e{n}/'; os.makedirs(ef, exist_ok=True)
for i in range(int(END_LEN * FPS)):
    end_frame(i / FPS).save(f'{ef}e{i:05d}.jpg', quality=92)

vid = f'{src}/level_{idx}.mp4'
dur = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', vid]))
pad = max(0, T0 + GAME_LEN - dur + 0.2)
fc = (f"[0:v]tpad=stop_mode=clone:stop_duration={pad:.2f},trim=start={T0:.3f}:duration={GAME_LEN:.3f},setpts=PTS-STARTPTS,fps={FPS},format=rgba[g];"
      f"[g][1:v]overlay=0:0:format=auto[gc];"
      f"[2:v]fps={FPS},format=yuv420p[e];[gc]format=yuv420p[gy];[gy][e]concat=n=2:v=1:a=0[v]")
subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', vid, '-framerate', str(FPS), '-i', f'{fr}c%05d.png',
                '-framerate', str(FPS), '-i', f'{ef}e%05d.jpg', '-i', aud, '-filter_complex', fc,
                '-map', '[v]', '-map', '3:a', '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-pix_fmt', 'yuv420p',
                '-r', str(FPS), '-c:a', 'aac', '-b:a', '160k', '-af', 'loudnorm=I=-14:TP=-1.5', '-shortest', '-movflags', '+faststart', out], check=True)
print(out, 'level', level, 'len', round(TOTAL, 1), 'flies', len(flies), 'bumps', len(bumps))
