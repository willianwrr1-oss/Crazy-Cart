"""Atlas de folhagem da Floresta Amazônica (8 células, 4 x 2) -> assets/folhas.bin (PNG com outro nome, lido direto pelo jogo).
0 ramo de folhas largas | 1 ramo de folhas miúdas | 2 folha de palmeira | 3 folhas grandes do chão da mata"""
import math, random, io, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
K = 512; SS = 3; N = K * SS
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
def leaf(d, x, y, a, L, W, c, vein=True, tip=1.0):
    """folha com nervura, metade clara e metade escura"""
    ca, sa = math.cos(a), math.sin(a); n = 14; up, lo = [], []
    for i in range(n + 1):
        t = i / n; w = W * math.sin(math.pi * t ** .78) ** .9 * (1 - .25 * t * tip); bend = math.sin(t * 2.2) * L * .05
        up.append((x + ca * L * t - sa * (w + bend), y + sa * L * t + ca * (w + bend))); lo.append((x + ca * L * t - sa * (-w + bend), y + sa * L * t + ca * (-w + bend)))
    mid = [((u[0] + l[0]) / 2, (u[1] + l[1]) / 2) for u, l in zip(up, lo)]
    d.polygon(up + mid[::-1], fill=mix(c, (210, 225, 130), .16) + (255,)); d.polygon(lo + mid[::-1], fill=mix(c, (10, 24, 8), .2) + (255,))
    if vein:
        d.line(mid, fill=mix(c, (200, 215, 140), .38) + (255,), width=max(1, int(W * .1)))
        for i in range(3, n - 2, 2):
            for s in (up, lo): d.line([mid[i], ((mid[i][0] + s[i + 1][0] * 2) / 3, (mid[i][1] + s[i + 1][1] * 2) / 3)], fill=mix(c, (190, 205, 130), .22) + (255,), width=max(1, int(W * .04)))
def cell(f, seed):
    im = Image.new('RGBA', (N, N), (0, 0, 0, 0)); f(ImageDraw.Draw(im), random.Random(seed)); im = im.resize((K, K), Image.LANCZOS); a = np.asarray(im).astype(float)
    # cor sangrada para fora do recorte: sem borda preta nos mipmaps
    al = a[..., 3]; out = a[..., :3].copy(); todo = al < 6; pm = Image.fromarray(np.dstack([a[..., :3] * al[..., None] / 255, al]).astype('uint8'), 'RGBA')
    for r in (3, 9, 27, 81):
        b = np.stack([np.asarray(ch.filter(ImageFilter.BoxBlur(r))).astype(float) for ch in pm.split()], -1); ok = todo & (b[..., 3] > 12); out[ok] = np.clip(b[..., :3][ok] * 255 / b[..., 3][ok][:, None], 0, 255); todo &= ~ok
    out[todo] = (52, 84, 34); return np.dstack([out, al]).astype('uint8')
def tuft(nt, L, W, n, c1, c2, gap):
    def f(d, r):
        tw = []
        for k in range(nt):
            a = 6.283 * k / nt + r.uniform(-.25, .25); R = N * r.uniform(.30, .40); tw.append((r.random(), a, R))
        for layer in range(3):
            for q, a, R in tw:
                a2 = a + layer * .33; R2 = R * (1.0, .8, .5)[layer]; c0 = mix(c1, c2, (.0, .4, .8)[layer]); px = lambda t: (N / 2 + math.cos(a2 + .25 * t) * R2 * t, N / 2 + math.sin(a2 + .25 * t) * R2 * t)
                d.line([px(t / 10) for t in range(11)], fill=(74, 58, 34, 255), width=int(N * .006))
                for i in range(n):
                    t = .12 + .88 * i / (n - 1); x, y = px(t); s = 1 if i % 2 else -1; aa = a2 + .25 + s * r.uniform(.5, 1.1) * (1 - t * .5)
                    if r.random() < gap: continue
                    leaf(d, x, y, aa, L * N * r.uniform(.75, 1.15), W * N * r.uniform(.8, 1.1), mix(mix(c0, c2, r.uniform(-.2, .35)), (150, 120, 40), .5 if r.random() < .025 else 0))
    return f
def palm(d, r):
    st = [(N * (.5 + .05 * math.sin(t * 2.4)), N * (.985 - .8 * t)) for t in np.linspace(0, 1, 40)]
    for s in (-1, 1):
        for i in range(2, 39):
            t = i / 39; L = N * .44 * math.sin(math.pi * (t * .86 + .12)) ** .7; a = -math.pi / 2 + s * (1.25 - t * .65 + r.uniform(-.06, .06)); leaf(d, *st[i], a, L, N * .0125, mix((44, 78, 28), (104, 142, 52), r.uniform(.1, .8)), vein=False)
    d.line(st, fill=(122, 138, 66, 255), width=int(N * .011))
def ground(d, r):
    for k, (a, L) in enumerate([(-2.75, .44), (-.4, .44), (-2.35, .54), (-.8, .54), (-2.0, .66), (-1.15, .68), (-1.75, .74), (-1.38, .78), (-1.57, .6)]):
        x, y = N * .5, N * .985; x2, y2 = x + math.cos(a) * N * L * .42, y + math.sin(a) * N * L * .42; d.line([(x, y), (x2, y2)], fill=(88, 112, 52, 255), width=int(N * .01)); leaf(d, x2, y2, a + r.uniform(-.1, .1), N * L * .66, N * .085, mix((34, 72, 28), (98, 142, 54), r.uniform(.1, .85)))
def conifer(d, r):
    """ramo de pinheiro visto de cima: haste com raminhos cheios de agulhas"""
    st = lambda t: (N * (.5 + .03 * math.sin(t * 3)), N * (.985 - .84 * t)); d.line([st(t / 20) for t in range(21)], fill=(84, 62, 40, 255), width=int(N * .012))
    for i in range(17):
        t = .04 + .94 * i / 16; x, y = st(t)
        for s in (-1, 1):
            a = -math.pi / 2 + s * (1.0 - .35 * t); L = N * (.42 * (1 - t) ** .75 + .05) * r.uniform(.85, 1.08); d.line([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L)], fill=(84, 66, 42, 255), width=int(N * .005)); n = int(L / N * 95) + 5
            for k in range(n):
                q = (k + .5) / n; px, py = x + math.cos(a) * L * q, y + math.sin(a) * L * q; c = mix((18, 44, 26), (88, 128, 66), min(1, max(0, .15 + q * .55 + r.uniform(-.2, .25))))
                for s2 in (-1, 1): b = a + s2 * r.uniform(.5, .85); l = N * .042 * (1.1 - q * .35); d.line([(px, py), (px + math.cos(b) * l, py + math.sin(b) * l)], fill=c + (255,), width=int(N * .0062))
def fern(d, r):
    """fronde de samambaia, duas vezes dividida"""
    st = lambda t: (N * (.5 + .04 * math.sin(t * 2.6)), N * (.985 - .95 * t))
    for i in range(2, 27):
        t = i / 27; x, y = st(t); L = N * .36 * ((1 - t) ** .55) * min(1, .55 + t * 3)
        for s in (-1, 1):
            a = -math.pi / 2 + s * (1.32 - t * .5); m = max(4, int(L / N * 40)); c = mix((38, 78, 28), (126, 164, 62), min(1, t * .6 + r.uniform(.05, .4)))
            for k in range(m):
                q = (k + .3) / m; px, py = x + math.cos(a) * L * q, y + math.sin(a) * L * q + N * .03 * q * q; l = N * .036 * (1 - q * .7)
                for s2 in (-1, 1): leaf(d, px, py, a + s2 * 1.15, l, l * .27, c, vein=False)
            d.line([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L + N * .03)], fill=mix(c, (60, 70, 20), .4) + (255,), width=int(N * .003))
    d.line([st(t / 30) for t in range(31)], fill=(104, 92, 44, 255), width=int(N * .009))
def bloom(d, r):
    """galho de cerejeira em flor"""
    fl = []
    for k in range(13):
        a = 6.283 * k / 13 + r.uniform(-.2, .2); R = N * r.uniform(.26, .41); d.line([(N / 2, N / 2), (N / 2 + math.cos(a) * R, N / 2 + math.sin(a) * R)], fill=(70, 48, 44, 255), width=int(N * .006))
        for j in range(15): q = r.uniform(.05, 1.05); fl.append((N / 2 + math.cos(a) * R * q + r.gauss(0, N * .03), N / 2 + math.sin(a) * R * q + r.gauss(0, N * .03)))
    r.shuffle(fl)
    for j, (x, y) in enumerate(fl):
        z = N * r.uniform(.022, .034); c = mix((206, 112, 146), (255, 226, 236), min(1, j / len(fl) * .7 + r.uniform(0, .35))); b = r.uniform(0, 6.28)
        for k in range(5): u = b + k * 1.2566; d.ellipse([x + math.cos(u) * z * .62 - z * .52, y + math.sin(u) * z * .62 - z * .52, x + math.cos(u) * z * .62 + z * .52, y + math.sin(u) * z * .62 + z * .52], fill=mix(c, (255, 255, 255), .12 * (k % 2)) + (255,))
        d.ellipse([x - z * .22, y - z * .22, x + z * .22, y + z * .22], fill=(226, 120, 120, 255))
# 4 ramo de pinheiro | 5 samambaia | 6 cerejeira | 7 folhas claras, para tingir de qualquer cor
c = [cell(tuft(13, .1, .023, 14, (26, 48, 18), (96, 130, 48), .04), 3), cell(tuft(17, .058, .0125, 24, (30, 54, 22), (112, 142, 60), .05), 8), cell(palm, 5), cell(ground, 6), cell(conifer, 4), cell(fern, 7), cell(bloom, 9), cell(tuft(15, .075, .019, 17, (96, 96, 104), (226, 226, 236), .05), 12)]
im = Image.fromarray(np.vstack([np.hstack(c[:4]), np.hstack(c[4:])]), 'RGBA'); b = io.BytesIO(); im.save(b, 'PNG', optimize=True)
open(os.path.join(os.path.dirname(__file__), '../assets/folhas.bin'), 'wb').write(b.getvalue()); print(len(b.getvalue()) // 1024, 'KB')
bg = Image.new('RGBA', im.size, (150, 180, 200, 255)); bg.alpha_composite(im); bg.convert('RGB').save('/tmp/re/folhas.png')
