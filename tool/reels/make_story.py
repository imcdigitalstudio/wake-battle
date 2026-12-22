"""Builds the "impossible order" story Reel for Pour Café from /tmp/story/story.mp4.
python3 make_story.py out.mp4"""
import math, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

GAME = '/home/user/pc/'
W, H, FPS, SR = 1080, 1920, 30, 44100
FB = GAME + 'assets/fonts/Inter-Black.otf'
FE = GAME + 'assets/fonts/Inter-ExtraBold.otf'
out = sys.argv[1]


def font(s, f=FB):
    return ImageFont.truetype(f, s)


# ---- the recording
ev = [l.split() for l in open('/tmp/story/story.txt')]
pours = [int(e[0]) / FPS for e in ev if e[1] == 'pour']
solved = next(int(e[0]) for e in ev if e[1] == 'solved') / FPS
won = next(int(e[0]) for e in ev if e[1] == 'win') / FPS
raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', '/tmp/story/story.mp4', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'], capture_output=True).stdout
game = np.frombuffer(raw, np.uint8).reshape(-1, 1920, 1080, 3)
GAME_LEN = len(game) / FPS

HOOK = 2.8
T_GAME = HOOK
T_TWIST = T_GAME + GAME_LEN
T_END = T_TWIST + 3.6
TOTAL = T_END + 3.2
LEFT_AT_SOLVE = 7  # seconds left on the clock when the last drink is served


def ease(x):
    x = max(0.0, min(1.0, x))
    return 1 - (1 - x) ** 3


def pop(x):
    x = max(0.0, min(1.0, x))
    return 1 + 0.18 * math.sin(x * math.pi) if x < 1 else 1.0


bg = Image.new('RGB', (W, H))
a = np.zeros((H, W, 3))
for c, (t0, t1) in enumerate([(70, 26), (40, 14), (22, 8)]):
    a[:, :, c] = np.linspace(t0, t1, H)[:, None]
BG = Image.fromarray(a.astype('uint8'))


def text(d, xy, s, size, fill='white', anchor='ma', stroke=7, f=FB):
    d.text(xy, s, font=font(size, f), fill=fill, anchor=anchor, stroke_width=stroke, stroke_fill=(48, 24, 10))


# ---- the order ticket
names = ['Matcha Latte', 'Strawberry Milk', 'Passionfruit Tea', 'Butterfly Pea Tea', 'Vanilla Latte', 'Caramel Macchiato', 'Cold Brew', 'Brown Sugar Boba', 'Berry Latte']
ids = ['matcha-latte', 'strawberry-milk', 'passionfruit-tea', 'butterfly-pea-tea', 'vanilla-latte', 'caramel-macchiato', 'cold-brew', 'brown-sugar-boba', 'berry-latte']
drinks = []
for i in ids:
    im = Image.open(f'{GAME}assets/drinks/{i}.png').convert('RGBA')
    im.thumbnail((190, 190), Image.LANCZOS)
    drinks.append(im)
TW, TH = 860, 1080
ticket = Image.new('RGBA', (TW, TH), (0, 0, 0, 0))
td = ImageDraw.Draw(ticket)
td.rounded_rectangle((0, 0, TW - 1, TH - 1), 30, fill=(255, 250, 238))
for x in range(0, TW, 40):  # torn paper edge at the bottom
    td.polygon([(x, TH - 1), (x + 20, TH - 22), (x + 40, TH - 1)], fill=(52, 28, 12))
td.text((TW / 2, 36), 'ORDER #127', font=font(60), fill=(70, 38, 18), anchor='ma')
td.text((TW / 2, 112), '9 drinks  ·  ready in 1 minute', font=font(34, FE), fill=(150, 96, 52), anchor='ma')
td.line((50, 170, TW - 50, 170), fill=(200, 170, 130), width=3)
for k, im in enumerate(drinks):
    cx, cy = 145 + (k % 3) * 285, 200 + (k // 3) * 280
    ticket.alpha_composite(im, (int(cx - im.width / 2), cy))
    td.text((cx, cy + 200), names[k], font=font(26, FE), fill=(80, 46, 22), anchor='ma')


def hook_frame(t):
    im = BG.copy().convert('RGBA')
    d = ImageDraw.Draw(im)
    s = pop(t / 0.35)
    f = int(78 * s)
    text(d, (W / 2, 120), 'A customer ordered', f)
    text(d, (W / 2, 215), '9 drinks in 1 minute.', f, fill=(255, 205, 90))
    k = ease((t - 0.15) / 0.45)
    tk = ticket.resize((int(TW * (0.85 + 0.15 * k)), int(TH * (0.85 + 0.15 * k))))
    tk.putalpha(tk.getchannel('A').point(lambda v: int(v * k)))
    im.alpha_composite(tk, (int((W - tk.width) / 2), int(380 + (1 - k) * 120)))
    if t > 1.3:
        s2 = pop((t - 1.3) / 0.3)
        d.rounded_rectangle((110, 1520, W - 110, 1700), 40, fill=(214, 59, 59))
        text(d, (W / 2, 1610), 'I had 2 empty cups.', int(70 * s2), anchor='mm', stroke=5, fill='white')
    return im.convert('RGB')


# ---- game play on a phone, with the clock
SC = 0.78
GW, GH = int(W * SC), int(H * SC)
GX, GY = (W - GW) // 2, H - GH - 40
mask = Image.new('L', (GW, GH), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, GW - 1, GH - 1), 50, fill=255)


def clock_value(gt):
    if gt >= solved:
        return LEFT_AT_SOLVE
    return 60 - (60 - LEFT_AT_SOLVE) * gt / solved


def game_frame(gt):
    im = BG.copy()
    fr = Image.fromarray(game[min(len(game) - 1, int(gt * FPS))]).resize((GW, GH), Image.BILINEAR)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((GX - 10, GY - 10, GX + GW + 10, GY + GH + 10), 58, fill=(18, 10, 5))
    im.paste(fr, (GX, GY), mask)
    v = clock_value(gt)
    secs = int(math.ceil(v))
    red = secs <= 15 and gt < solved
    beat = 1 + (0.08 * (1 - (v % 1)) if red else 0)
    col = (255, 80, 70) if red else ((120, 230, 120) if gt >= solved else 'white')
    d.rounded_rectangle((W / 2 - 230, 40, W / 2 + 230, 250), 46, fill=(0, 0, 0, 0), outline=None)
    text(d, (W / 2, 150), f'0:{secs:02d}', int(150 * beat), fill=col, anchor='mm', stroke=9)
    label = 'All 9 served!' if gt >= solved else '9 drinks. 60 seconds.'
    text(d, (W / 2, 268), label, 46, fill=(255, 220, 160), anchor='mm', stroke=5)
    return im


# ---- the twist
last = Image.fromarray(game[-1]).filter(ImageFilter.GaussianBlur(16))
last = Image.blend(last, Image.new('RGB', (W, H), (26, 14, 6)), 0.6)
coins = Image.open(GAME + 'assets/ui/coins-big.png').convert('RGBA')
coins.thumbnail((620, 520), Image.LANCZOS)


def twist_frame(t):
    im = last.copy().convert('RGBA')
    d = ImageDraw.Draw(im)
    s = pop(t / 0.35)
    text(d, (W / 2, 420), 'Every drink', int(96 * s))
    text(d, (W / 2, 535), 'was right.', int(96 * s), fill=(140, 235, 140))
    if t > 1.2:
        k = ease((t - 1.2) / 0.4)
        c = coins.resize((max(1, int(coins.width * (0.4 + 0.6 * k))), max(1, int(coins.height * (0.4 + 0.6 * k)))))
        im.alpha_composite(c, (int((W - c.width) / 2), int(1180 - c.height / 2)))
        s2 = pop((t - 1.2) / 0.35)
        text(d, (W / 2, 760), 'He left a', int(84 * s2))
        text(d, (W / 2, 862), '$100 tip.', int(120 * s2), fill=(255, 205, 90))
    return im.convert('RGB')


# ---- the ending
logo = Image.open(GAME + 'assets/ui/logo.png').convert('RGBA')
logo.thumbnail((920, 720), Image.LANCZOS)


def end_frame(t):
    im = BG.copy().convert('RGBA')
    k = ease(t / 0.5)
    lg = logo.resize((int(logo.width * (0.8 + 0.2 * k)), int(logo.height * (0.8 + 0.2 * k))))
    im.alpha_composite(lg, (int((W - lg.width) / 2), int(430 - lg.height / 2 + 200)))
    d = ImageDraw.Draw(im)
    if t > 0.5:
        s = pop((t - 0.5) / 0.35)
        text(d, (W / 2, 1060), 'Can you beat it?', int(96 * s), fill='white')
        text(d, (W / 2, 1200), '60 seconds. 9 drinks.', 50, fill=(255, 220, 160), stroke=5)
    return im.convert('RGB')


# ---- sound
def wav(path):
    w = wave.open(path); sr = w.getframerate(); sw = w.getsampwidth()
    x = np.frombuffer(w.readframes(w.getnframes()), dtype={2: np.int16, 4: np.int32}[sw]).astype(np.float32) / (32768.0 if sw == 2 else 2**31)
    if w.getnchannels() == 2:
        x = x.reshape(-1, 2).mean(1)
    if sr != SR:
        x = np.interp(np.linspace(0, len(x) - 1, int(len(x) * SR / sr)), np.arange(len(x)), x)
    return x.astype(np.float32)


S = GAME + 'assets/sounds/'
snd = {n: wav(S + n + '.wav') for n in ['tap', 'pour', 'serve', 'win', 'coin', 'button', 'nope']}
mix = np.zeros(int(SR * (TOTAL + 1)), np.float32)


def add(n, t, g):
    x = snd[n]; i = int(t * SR); j = min(len(mix), i + len(x))
    mix[i:j] += x[:j - i] * g


add('serve', 0.02, 0.8)
add('button', 1.3, 0.7)
for p in pours:
    add('pour', T_GAME + p + 0.1, 0.5)
# Clock ticks: one each shown second, faster as time runs out.
last_sec = 61
for f in range(int(solved * FPS)):
    gt = f / FPS
    sec = int(math.ceil(clock_value(gt)))
    if sec != last_sec:
        add('tap', T_GAME + gt, 0.22 if sec > 15 else 0.4)
        last_sec = sec
add('win', T_GAME + solved + 0.05, 0.7)
add('serve', T_TWIST + 0.02, 0.6)
add('coin', T_TWIST + 1.2, 0.9)
add('coin', T_TWIST + 1.35, 0.6)
add('win', T_END + 0.5, 0.45)
mix = mix[: int(SR * TOTAL)]
mix = np.clip(mix / max(1.0, np.abs(mix).max() / 0.95), -1, 1)
with wave.open('/tmp/story/audio.wav', 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix * 32767).astype(np.int16).tobytes())

# ---- write the video
p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-i', '/tmp/story/audio.wav',
                      '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', '-shortest', out], stdin=subprocess.PIPE)
for f in range(int(TOTAL * FPS)):
    t = f / FPS
    if t < T_GAME:
        im = hook_frame(t)
    elif t < T_TWIST:
        im = game_frame(t - T_GAME)
    elif t < T_END:
        im = twist_frame(t - T_TWIST)
    else:
        im = end_frame(t - T_END)
    p.stdin.write(im.tobytes())
p.stdin.close(); p.wait()
print(out, round(TOTAL, 1), 's')
