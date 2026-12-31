"""Draws the NPC speech window's own styles (art/talk): a speech bubble, a cinematic fade and a retro box. All drawn here, from nothing."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
out = Path(__file__).parent / 'addon/mistglass/art/talk'; out.mkdir(exist_ok=True)
S = 2; B = 30                                   # twice the size it's drawn at; B = room round it for the shadow (30 of 900 x 190)
W, H = 900 * S, 190 * S; b = B * S
rng = np.random.default_rng(7)

def grad(size, stops):
    w, h = size; y = np.linspace(0, 1, h); a = np.stack([np.interp(y, [s[0] for s in stops], [s[1][c] for s in stops]) for c in range(3)], 1)
    return np.repeat(a[:, None], w, 1)
def cartouche(w, h, inset, x0, y0):             # an ellipse at each end that runs into a straight, softly bowed box
    m = Image.new('L', (w * 2, h * 2), 0); d = ImageDraw.Draw(m); i = inset * 2; x0 *= 2; y0 *= 2; ww, hh = W * 2, H * 2
    e = int(hh * 0.62)
    d.ellipse((x0 + i, y0 + i, x0 + e * 2 - i, y0 + hh - i), 255); d.ellipse((x0 + ww - e * 2 + i, y0 + i, x0 + ww - i, y0 + hh - i), 255)
    d.rectangle((x0 + e, y0 + i, x0 + ww - e, y0 + hh - i), 255)
    d.rounded_rectangle((x0 + 26 + i, y0 + 60 + i, x0 + ww - 26 - i, y0 + hh - 60 - i), 60, 255)
    return m.resize((w, h), Image.LANCZOS)
def layer(im, mask, col, a=1.0): im.alpha_composite(Image.merge('RGBA', [Image.new('L', im.size, c) for c in col] + [mask.point(lambda v: int(v * a))]))

# speech bubble
size = (W + 2 * b, H + 2 * b); im = Image.new('RGBA', size)
m = cartouche(*size, 0, b, b)
sh = Image.new('L', size, 0); sh.paste(m, (0, 8)); layer(im, sh.filter(ImageFilter.GaussianBlur(16)), (20, 12, 4), 0.62)
layer(im, m, (104, 70, 38)); layer(im, cartouche(*size, 4, b, b), (214, 176, 112)); layer(im, cartouche(*size, 9, b, b), (120, 84, 48))
inner = cartouche(*size, 12, b, b)
g = grad(size, [(0, (255, 251, 238)), (0.35, (250, 242, 222)), (1, (229, 212, 178))])
n = np.array(Image.fromarray((rng.random((size[1] // 6, size[0] // 24)) * 255).astype('uint8')).resize(size, Image.BICUBIC)).astype(float) / 255 - 0.5
g = np.clip(g + n[..., None] * 9, 0, 255).astype('uint8'); paper = Image.fromarray(g).convert('RGBA'); paper.putalpha(inner); im.alpha_composite(paper)
edge = Image.fromarray(255 - np.array(inner.filter(ImageFilter.GaussianBlur(22)))); edge = Image.fromarray((np.array(edge).astype(float) * np.array(inner) / 255).astype('uint8')); layer(im, edge, (150, 104, 54), 0.75)
ring = np.array(cartouche(*size, 26, b, b)).astype(int) - np.array(cartouche(*size, 28, b, b)); layer(im, Image.fromarray(np.clip(ring, 0, 255).astype('uint8')), (176, 134, 76), 0.75)
im.save(out / 'bubble.png')
def ribbon(w, h):
    k = 4; r = Image.new('RGBA', (w * k, h * k)); d = ImageDraw.Draw(r); q = h * k // 2
    def shape(i): return [(q * 0.55 + i, i * 1.0), (w * k - q * 0.55 - i, i * 1.0), (w * k - i * 1.4, q), (w * k - q * 0.55 - i, h * k - i), (q * 0.55 + i, h * k - i), (i * 1.4, q)]
    d.polygon(shape(4), (62, 38, 20, 255)); d.polygon(shape(14), (222, 184, 116, 255)); d.polygon(shape(24), (84, 52, 30, 255))
    a = np.array(r).astype(float); yy = np.linspace(1.28, 0.78, h * k)[:, None, None]; mid = (a[..., 0:1] == 84); a[..., :3] = np.where(mid, a[..., :3] * yy, a[..., :3])
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8')).resize((w, h), Image.LANCZOS)
ribbon(360, 96).save(out / 'bubble_name.png')
def tri(col, line, w=64, h=48):
    k = 4; r = Image.new('RGBA', (w * k, h * k)); d = ImageDraw.Draw(r); p = [(10 * k, 8 * k), (w * k - 10 * k, 8 * k), (w * k / 2, h * k - 8 * k)]
    d.polygon(p, col); d.line(p + p[:2], line, 5 * k, 'curve'); return r.resize((w, h), Image.LANCZOS)
tri((198, 142, 66, 255), (92, 56, 26, 255)).save(out / 'bubble_next.png')

# cinematic: a dark fade, a thin line of light
x, y = np.linspace(0, 1, size[0]), np.linspace(0, 1, size[1])
fx = np.interp(x, [0, 0.05, 0.16, 0.66, 0.86, 1], [0, 0.45, 1, 0.94, 0.42, 0]); fy = np.interp(y, [0, 0.10, 0.30, 0.72, 0.90, 1], [0, 0.50, 1, 0.92, 0.40, 0])
sm = lambda v: v * v * (3 - 2 * v)
a = np.outer(sm(fy), sm(fx)); a = np.clip(a + (rng.random(a.shape) - 0.5) / 160, 0, 1) * (a > 0.004)
c = np.zeros((*a.shape, 4)); c[..., 0:3] = (6, 8, 13); c[..., 3] = a * 222; Image.fromarray(c.astype('uint8')).save(out / 'cinema.png')
lw = 1400; lx = np.linspace(0, 1, lw); la = np.interp(lx, [0, 0.03, 0.30, 1], [0, 1, 0.85, 0]); ly = np.exp(-((np.arange(24) - 11.5) / 1.5) ** 2) + 0.28 * np.exp(-((np.arange(24) - 11.5) / 5) ** 2)
c = np.zeros((24, lw, 4)); c[..., 0:3] = (255, 240, 208); c[..., 3] = np.clip(np.outer(ly, la), 0, 1) * 255; Image.fromarray(c.astype('uint8')).save(out / 'cinema_line.png')
tri((255, 248, 230, 235), (255, 248, 230, 235)).save(out / 'cinema_next.png')

# retro: big square pixels, each 3 of the 900 x 190
def pixels(w, h, top, low, cut=3, f=6):
    r = Image.new('RGBA', (w, h)); p = r.load()
    def inside(x, y, i):
        x0, y0, x1, y1 = i, i, w - 1 - i, h - 1 - i
        if not (x0 <= x <= x1 and y0 <= y <= y1): return False
        dx, dy = min(x - x0, x1 - x), min(y - y0, y1 - y); q = max(0, cut - i)
        return dx + dy >= q
    for yy in range(h):
        for xx in range(w):
            if inside(xx, yy, 3):
                t = int((yy - 3) / max(1, h - 7) * 11 + 0.5 * ((xx + yy) % 2)) / 11; t = min(1, t); p[xx, yy] = tuple(int(top[c] + (low[c] - top[c]) * t) for c in range(3)) + (246,)
            elif inside(xx, yy, 2): p[xx, yy] = (112, 124, 164, 255)
            elif inside(xx, yy, 1): p[xx, yy] = (248, 250, 255, 255)
            elif inside(xx, yy, 0): p[xx, yy] = (22, 24, 52, 255)
    return r.resize((w * f, h * f), Image.NEAREST)
pixels(300, 63, (74, 96, 206), (16, 18, 88)).save(out / 'retro.png')
pixels(80, 17, (92, 116, 222), (38, 46, 146)).save(out / 'retro_name.png')
r = Image.new('RGBA', (9, 7)); p = r.load()
for yy in range(5):
    for xx in range(yy, 9 - yy): p[xx, yy] = (22, 24, 52, 255) if xx in (yy, 8 - yy) or yy == 0 else (255, 255, 255, 255)
r.resize((54, 42), Image.NEAREST).save(out / 'retro_next.png')
for f in sorted(out.glob('*.png')): print(f.name, Image.open(f).size, f.stat().st_size // 1024, 'KB')
