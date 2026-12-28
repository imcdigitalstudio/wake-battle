"""Makes the 10 Spoonly Reels from recorded app frames.

Run from the project folder after:
  flutter test --tags reels test/reel_frames_test.dart
Output: reels/reel01_gummies.mp4 ... (1080x1920, 30 fps, effect sounds only, no music, no voice).
"""
import os, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H, FPS = 1080, 1920, 30
FR = 'build/reel_frames'
OUT = 'reels'
BLACK = 'assets/fonts/Inter-Black.otf'
SEMI = 'assets/fonts/Inter-SemiBold.otf'
YEL = (255, 214, 10)

# (clip, badge, color, badge time, captions [(time, text with [highlight])])
OR, RD, GR = (255, 106, 61), (229, 72, 77), (31, 163, 91)
REELS = [
    ('bowl', '563 KCAL', OR, 3.0, [(0, 'How many calories in a [rice bowl]?'), (1.4, 'Just take a [photo]'), (3.0, '[563] calories, 43 g protein'), (5.0, 'Free AI, right on your [iPhone]')]),
    ('burger', '1,040 KCAL', RD, 4.4, [(0, 'Burger, fries and a coke'), (2.0, 'Guess the [calories]'), (4.4, '[1,040] calories'), (6.2, 'That is half a [day] for most people')]),
    ('pizza', '974 KCAL', RD, 4.4, [(0, '3 slices of [pizza]'), (2.0, 'How bad can it [be]?'), (4.4, '[974] calories'), (6.2, 'Just type it. Spoonly [counts] it')]),
    ('latte', '620 KCAL', OR, 4.4, [(0, 'Your [morning] coffee break'), (2.0, 'Latte + muffin = ?'), (4.4, '[620] calories'), (6.2, 'As much as a [full lunch]')]),
    ('salad', '578 KCAL', OR, 4.4, [(0, 'A salad is always [healthy]?'), (2.0, 'Caesar with chicken'), (4.4, '[578] calories'), (6.2, 'Most of it is the [dressing]')]),
    ('breakfast', '427 KCAL', GR, 4.4, [(0, 'A good [breakfast]'), (2.0, 'Eggs, toast, avocado'), (4.4, '[427] calories, 19 g protein'), (6.2, 'Count it in [2 seconds]')]),
    ('fix', '460 KCAL', GR, 3.3, [(0, 'Ate less than [that]?'), (1.6, 'Just [tell it]'), (3.3, 'Fixed: now [460] calories'), (5.0, 'No weighing, [no searching]')]),
    ('home', 'ON TRACK', GR, 2.6, [(0, 'How many calories are [left] today?'), (2.6, '[168] left. Easy dinner.'), (4.4, 'Protein, carbs and fat [too]')]),
    ('progress', 'YOUR CHART', GR, 2.6, [(0, 'See your [progress]'), (2.6, 'Your weight, [week by week]'), (4.4, 'Calories for the last [7 days]')]),
    ('plan', 'YOUR PLAN', OR, 2.6, [(0, 'How many calories should [you] eat?'), (2.6, 'Spoonly works it out [for you]'), (4.4, 'From your [goal] and your body')]),
]
END_SECS = 2.6

def font(path, size):
    return ImageFont.truetype(path, size)

def wrap(draw, words, f, maxw):
    lines, cur = [], []
    for w in words:
        test = cur + [w]
        if cur and draw.textlength(' '.join(''.join(x for x, _ in w2) for w2 in test), font=f) > maxw:
            lines.append(cur); cur = [w]
        else:
            cur = test
    if cur:
        lines.append(cur)
    return lines

def caption_img(text, appear):
    """Big white caption, highlighted words in yellow. appear: 0..1 for a pop-in."""
    words, hl, cur = [], False, []
    for ch in text + ' ':
        if ch == '[':
            hl = True
        elif ch == ']':
            hl = False
        elif ch == ' ':
            if cur:
                words.append(cur); cur = []
        else:
            if cur and cur[-1][1] == hl:
                cur[-1] = (cur[-1][0] + ch, hl)
            else:
                cur.append((ch, hl))
    im = Image.new('RGBA', (W, 420), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    f = font(BLACK, 82)
    lines = wrap(d, words, f, W - 120)
    if len(lines) > 2:
        f = font(BLACK, 68); lines = wrap(d, words, f, W - 100)
    lh = int(f.size * 1.18)
    y = (420 - lh * len(lines)) // 2
    for line in lines:
        tw = d.textlength(' '.join(''.join(x for x, _ in w2) for w2 in line), font=f)
        x = (W - tw) / 2
        for word in line:
            for t, h in word:
                for dx, dy in ((0, 5), (3, 3)):
                    d.text((x + dx, y + dy), t, font=f, fill=(0, 0, 0, 120))
                d.text((x, y), t, font=f, fill=YEL + (255,) if h else (255, 255, 255, 255))
                x += d.textlength(t, font=f)
            x += d.textlength(' ', font=f)
        y += lh
    if appear < 1:
        s = 0.86 + 0.14 * appear
        im2 = im.resize((int(W * s), int(420 * s)), Image.LANCZOS)
        a = im2.split()[3].point(lambda v: int(v * min(1, appear * 1.6)))
        im2.putalpha(a)
        out = Image.new('RGBA', (W, 420), (0, 0, 0, 0))
        out.alpha_composite(im2, ((W - im2.width) // 2, (420 - im2.height) // 2))
        return out
    return im

def background():
    bg = Image.new('RGB', (W, H))
    a = np.linspace(0, 1, H)[:, None]
    top = np.array([40, 26, 22]); bot = np.array([14, 12, 14])
    arr = (top * (1 - a) + bot * a)[:, None, :].repeat(W, axis=1).reshape(H, W, 3)
    bg = Image.fromarray(arr.astype(np.uint8))
    glow = Image.new('L', (W, H), 0)
    ImageDraw.Draw(glow).ellipse((-200, 300, W + 200, H + 200), fill=70)
    glow = glow.filter(ImageFilter.GaussianBlur(160))
    return Image.composite(Image.new('RGB', (W, H), (200, 80, 40)), bg, glow)

BG = None
PH_H = 1330
def phone(frame, zoom):
    fw = int(frame.width * PH_H / frame.height)
    fh = PH_H
    fw2, fh2 = int(fw * zoom), int(fh * zoom)
    fr = frame.resize((fw2, fh2), Image.LANCZOS)
    r = int(fw2 * 0.11)
    pad = 16
    ph = Image.new('RGBA', (fw2 + pad * 2, fh2 + pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(ph)
    d.rounded_rectangle((0, 0, ph.width - 1, ph.height - 1), r + pad, fill=(18, 22, 20, 255))
    m = Image.new('L', (fw2, fh2), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, fw2 - 1, fh2 - 1), r, fill=255)
    ph.paste(fr, (pad, pad), m)
    return ph

def badge(text, color, t):
    """Verdict sticker that pops in: t seconds since it appeared."""
    f = font(BLACK, 64)
    d0 = ImageDraw.Draw(Image.new('RGB', (1, 1)))
    tw = d0.textlength(text, font=f)
    im = Image.new('RGBA', (int(tw + 90), 120), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, im.width - 1, 119), 60, fill=color + (255,))
    d.text((45, 18), text, font=f, fill=(255, 255, 255, 255))
    if t < 0.25:
        s = 0.3 + 0.9 * (t / 0.25)
    elif t < 0.4:
        s = 1.2 - 0.2 * ((t - 0.25) / 0.15)
    else:
        s = 1.0
    im = im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)
    return im.rotate(6, resample=Image.BICUBIC, expand=True)

def end_card(t):
    im = Image.new('RGB', (W, H))
    a = np.linspace(0, 1, H)[:, None]
    top = np.array([255, 138, 76]); bot = np.array([240, 74, 38])
    arr = (top * (1 - a) + bot * a)[:, None, :].repeat(W, axis=1).reshape(H, W, 3)
    im = Image.fromarray(arr.astype(np.uint8))
    icon = Image.open('store/icon_1024.png').convert('RGB')
    s = min(1, t / 0.35)
    size = int(380 * (0.7 + 0.3 * s))
    ic = icon.resize((size, size), Image.LANCZOS)
    m = Image.new('L', (size, size), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, size - 1, size - 1), int(size * 0.22), fill=255)
    sh = Image.new('L', (W, H), 0)
    ImageDraw.Draw(sh).rounded_rectangle(((W - size) // 2, 520 + 24, (W + size) // 2, 520 + size + 24), int(size * 0.22), fill=120)
    im = Image.composite(Image.new('RGB', (W, H), (110, 30, 10)), im, sh.filter(ImageFilter.GaussianBlur(30)))
    im.paste(ic, ((W - size) // 2, 520 + (380 - size) // 2), m)
    d = ImageDraw.Draw(im)
    def c(txt, f, y, fill):
        d.text(((W - d.textlength(txt, font=f)) / 2, y), txt, font=f, fill=fill)
    c('Spoonly', font(BLACK, 120), 980, (255, 255, 255))
    c('Snap food, count calories', font(SEMI, 60), 1130, (255, 236, 226))
    if t > 0.5:
        f = font(BLACK, 54)
        txt = 'Free on the App Store'
        tw = d.textlength(txt, font=f)
        d.rounded_rectangle(((W - tw) / 2 - 50, 1300, (W + tw) / 2 + 50, 1410), 55, fill=(255, 255, 255))
        d.text(((W - tw) / 2, 1322), txt, font=f, fill=(232, 80, 31))
    return im

# ---------- sounds ----------
SR = 44100
def tone(f, secs, decay):
    t = np.arange(int(SR * secs)) / SR
    return np.sin(2 * np.pi * f * t) * np.exp(-t * decay)
rng = np.random.default_rng(7)
def sfx():
    beep = np.concatenate([tone(1760, 0.09, 25) * 0.6, np.zeros(int(SR * 0.04)), tone(2350, 0.12, 22) * 0.6])
    t = np.arange(int(SR * 0.18)) / SR
    pop = np.sin(2 * np.pi * (300 + 900 * np.exp(-t * 30)) * t) * np.exp(-t * 18)
    n = int(SR * 0.5); t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    k = np.ones(40) / 40
    wh = np.convolve(noise, k, mode='same') * np.sin(np.pi * t / t[-1]) * 0.5
    chime = np.zeros(int(SR * 1.2))
    for i, f in enumerate([659.25, 783.99, 1046.5]):
        st = int(i * 0.1 * SR); c = tone(f, 1.2 - i * 0.1, 3.5) * 0.45
        chime[st:st + len(c)] += c[:len(chime) - st]
    tick = tone(2600, 0.03, 120) * 0.35
    return {'beep': beep, 'pop': pop, 'whoosh': wh, 'chime': chime, 'tick': tick}

def mix(events, secs, path):
    S = sfx()
    out = np.zeros(int(SR * secs) + SR)
    for name, at, vol in events:
        x = S[name] * vol
        i = int(at * SR)
        out[i:i + len(x)] += x[:len(out) - i]
    out = out / max(1e-9, np.abs(out).max()) * 0.8
    with wave.open(path, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((out * 32767).astype(np.int16).tobytes())

def make(idx, clip, verdict, color, vat, caps):
    global BG
    if BG is None:
        BG = background()
    frames = sorted(os.listdir(f'{FR}/{clip}'))
    clip_secs = len(frames) / FPS
    total = clip_secs + END_SECS
    os.makedirs(OUT, exist_ok=True)
    vid = f'{OUT}/.tmp_{clip}.mp4'
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS),
                          '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-pix_fmt', 'yuv420p', vid], stdin=subprocess.PIPE)
    cache = {}
    n = int(total * FPS)
    small = font(SEMI, 30)
    for i in range(n):
        t = i / FPS
        if t < clip_secs:
            fr = Image.open(f'{FR}/{clip}/{frames[min(i, len(frames) - 1)]}').convert('RGB')
            zoom = 1.0 + (0.035 * min(1, max(0, (t - vat) / 0.4)) if t > vat else 0)
            img = BG.copy().convert('RGBA')
            ph = phone(fr, zoom)
            img.alpha_composite(ph, ((W - ph.width) // 2, 470 + (PH_H + 32 - ph.height) // 2))
            cur = None
            for ct, txt in caps:
                if t >= ct:
                    cur = (ct, txt)
            if cur:
                key = (cur[1], round(min(1, (t - cur[0]) / 0.22), 2))
                if key not in cache:
                    cache[key] = caption_img(cur[1], key[1])
                img.alpha_composite(cache[key], (0, 40))
            if t >= vat:
                b = badge(verdict, color, t - vat)
                img.alpha_composite(b, (W - b.width - 40, 520 - b.height // 2 + 20))
            d = ImageDraw.Draw(img)
            note = 'Example data. Calories are estimates.'
            d.text(((W - d.textlength(note, font=small)) / 2, H - 70), note, font=small, fill=(235, 215, 205, 255))
            img = img.convert('RGB')
        else:
            img = end_card(t - clip_secs)
        p.stdin.write(img.tobytes())
    p.stdin.close(); p.wait()
    ev = [('beep', max(0.2, vat - 0.5), 0.8), ('pop', vat, 1.0), ('whoosh', min(clip_secs - 0.6, vat + 2.0), 0.5), ('chime', clip_secs + 0.1, 0.9)]
    for ct, _ in caps[1:]:
        ev.append(('tick', ct, 0.6))
    wav = f'{OUT}/.tmp_{clip}.wav'
    mix(ev, total, wav)
    out = f'{OUT}/reel{idx:02d}_{clip}.mp4'
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', vid, '-i', wav, '-c:v', 'copy', '-c:a', 'aac', '-b:a', '160k', '-shortest', out], check=True)
    os.remove(vid); os.remove(wav)
    print(out, f'{total:.1f}s')

if __name__ == '__main__':
    pick = sys.argv[1:] or None
    for i, (clip, v, c, at, caps) in enumerate(REELS, 1):
        if pick and clip not in pick:
            continue
        make(i, clip, v, c, at, caps)
