"""Sintetiza todos os sons e músicas (assets/audio/*.ogg). Uso: python3 tools/make_audio.py  (numpy, scipy, ffmpeg)."""
import numpy as np, subprocess, os, sys, wave
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve
SR = 44100; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/audio'); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7); TAU = 2 * np.pi
def T(d): return np.arange(int(d * SR)) / SR
def nz(n): return rng.uniform(-1, 1, int(n))
def lp(x, f, o=2): return sosfilt(butter(o, min(f, SR * .45), 'low', fs=SR, output='sos'), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, 'high', fs=SR, output='sos'), x)
def bp(x, a, b, o=2): return sosfilt(butter(o, [a, min(b, SR * .45)], 'band', fs=SR, output='sos'), x)
def sweep(f): return np.cumsum(f) / SR * TAU
def env(n, a=.005, r=.05):
    e = np.ones(n); A = min(n, int(a * SR)); Rn = min(n, int(r * SR)); e[:A] = np.linspace(0, 1, A); e[n - Rn:] *= np.linspace(1, 0, Rn); return e
def saw(ph): return 2 * ((ph / TAU) % 1) - 1
def sq(ph, w=.5): return np.where((ph / TAU) % 1 < w, 1., -1.)
def write(name, x, q=4, ch=1, peak=.9):
    x = np.asarray(x, float); x = x / max(1e-9, np.abs(x).max()) * peak
    p = '/tmp/_cc.wav'; w = wave.open(p, 'wb'); w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', str(q), f'{OUT}/{name}.ogg'], check=True)
def mix(*xs):
    n = max(len(x) for x in xs); o = np.zeros(n)
    for x in xs: o[:len(x)] += x
    return o
def at(x, t): return np.concatenate([np.zeros(int(t * SR)), x])
def rev(x, d=.35, wet=.25, tail=True):
    n = int(d * 2 * SR); ir = nz(n) * np.exp(-np.arange(n) / (d * .35 * SR)); ir = lp(ir, 5200); ir /= np.sqrt((ir ** 2).sum()); y = fftconvolve(x, ir)
    return mix(x, y * wet) if tail else (mix(x, y * wet))[:len(x)]

# ---- motores: laço perfeito de 1 s, cada carro com cilindrada, cadência e timbre próprios
def engine(name, base, cyl, harm, rough, bright, sub=.5, whine=0, odd=0):
    n = SR; t = np.arange(n) / n; x = np.zeros(n)
    for h in range(1, harm):
        f = base * h; 
        if f * 1.0 > 9000: break
        a = 1 / h ** bright * (1.0 if h % cyl == 0 else .38 + .2 * ((h * 7919) % 5) / 5) * (1 if h % 2 or not odd else .35)
        x += a * np.sin(TAU * f * t + (h * h * 1.7) % TAU)
    x += sub * np.sin(TAU * base * t)
    N = np.fft.rfft(rng.normal(size=n)); fr = np.fft.rfftfreq(n, 1 / SR); N *= np.exp(-((np.log(fr + 1) - np.log(900)) / .9) ** 2); noise = np.fft.irfft(N, n); noise /= np.abs(noise).max()
    pulse = .5 + .5 * np.sin(TAU * base * cyl / 2 * t); x = x / np.abs(x).max() + rough * noise * pulse
    if whine: x += whine * np.sin(TAU * base * 11 * t + .6 * np.sin(TAU * base * t)) + whine * .5 * np.sin(TAU * base * 16 * t)
    x = np.tanh(x * 1.7); X = np.fft.rfft(x); X[fr < 45] = 0; X *= 1 / (1 + (fr / 5200) ** 4) ** .5; write('motor_' + name, np.fft.irfft(X, n), 4, peak=.75)
engine('0', 62, 4, 60, .35, 1.0); engine('1', 104, 2, 40, .25, .9, .3, odd=1); engine('2', 56, 3, 60, .55, .85); engine('3', 40, 8, 90, .5, 1.05, .8)
engine('4', 46, 6, 90, .6, .8, .7); engine('5', 118, 5, 46, .2, .75, .2); engine('6', 88, 3, 24, .12, 1.5, .5, whine=.35); engine('7', 74, 6, 70, .3, .8, .5, whine=.08)

# ---- efeitos
def chirp(a, b, d, w='sin', p=1.0):
    t = T(d); f = a + (b - a) * (t / d) ** p; ph = sweep(f); return {'sin': np.sin, 'saw': saw, 'sq': sq}[w](ph)
def note(f, d, w='sin', a=.004, k=6): t = T(d); return {'sin': np.sin(TAU * f * t), 'bell': np.sin(TAU * f * t + 1.6 * np.exp(-t * 9) * np.sin(TAU * f * 3.01 * t)), 'sq': lp(sq(TAU * f * t), f * 5), 'saw': lp(saw(TAU * f * t), f * 6)}[w] * np.exp(-t * k / d) * env(len(t), a, .02)
t = T(.42)
write('moeda', rev(mix(note(1318.5, .10, 'bell', k=2) * .7, at(note(1975.5, .36, 'bell', k=6), .06), at(note(3951, .25, 'sin', k=8) * .25, .06)), .15, .12))
write('caixa', rev(mix(*[at(note(f, .22, 'bell') * .6, i * .035) for i, f in enumerate((784, 988, 1175, 1568, 1976))], hp(nz(.25 * SR), 5000) * np.exp(-T(.25) * 18) * .25), .25, .2))
write('roleta', note(1175, .06, 'sq', k=5)); write('item', rev(mix(note(880, .12, 'bell'), at(note(1318, .3, 'bell'), .08)), .2, .2))
t = T(1.3); write('turbo', mix(bp(nz(len(t)), 300, 3800) * np.exp(-t * 2.6) * env(len(t), .03, .3), lp(saw(sweep(70 + 260 * np.exp(-t * 1.5))), 1600) * np.exp(-t * 2.8) * .7, np.sin(sweep(500 + 1400 * t / 1.3)) * np.exp(-t * 4) * .15))
t = T(2.2); write('mega', mix(bp(nz(len(t)), 200, 5200) * np.exp(-t * 1.3) * env(len(t), .04, .5), lp(saw(sweep(55 + 320 * np.minimum(1, t * 1.6))), 2400) * np.exp(-t * 1.4) * .8, lp(sq(sweep(110 + 640 * np.minimum(1, t * 1.6))), 3000) * np.exp(-t * 1.8) * .3))
t = T(.6); write('faixa', mix(chirp(300, 1500, .6, 'saw', .6) * np.exp(-t * 6) * .35, bp(nz(len(t)), 700, 6000) * np.exp(-t * 7) * .8, chirp(150, 700, .6, 'sin', .5) * np.exp(-t * 5)))
t = T(.5); write('mini1', mix(bp(nz(len(t)), 600, 5000) * np.exp(-t * 8), chirp(400, 1100, .5) * np.exp(-t * 8) * .6)); write('mini2', mix(bp(nz(len(t)), 500, 6000) * np.exp(-t * 6), chirp(500, 1700, .5) * np.exp(-t * 6) * .7, chirp(250, 850, .5, 'sq') * np.exp(-t * 8) * .2))
for i, f in enumerate((660, 880, 1175)): write(f'faisca{i + 1}', mix(note(f, .16, 'bell'), at(note(f * 1.5, .2, 'bell') * .7, .05), hp(nz(.12 * SR), 6000) * np.exp(-T(.12) * 30) * .4))
t = T(.45); write('tiro', mix(chirp(900, 160, .45, 'sq', .5) * np.exp(-t * 8) * .4, chirp(420, 70, .45, 'sin', .5) * np.exp(-t * 6), bp(nz(len(t)), 800, 4000) * np.exp(-t * 16) * .5))
t = T(.55); write('busca', mix(np.sin(sweep(600 + 260 * np.sign(np.sin(TAU * 16 * t)))) * np.exp(-t * 4) * .5, chirp(200, 900, .55, 'saw') * np.exp(-t * 6) * .3, bp(nz(len(t)), 800, 5000) * np.exp(-t * 12) * .4))
t = T(1.4); write('azul', mix(np.sin(sweep(700 + 500 * np.sin(TAU * 3.2 * t))) * env(len(t), .02, .5) * .5, lp(saw(sweep(180 + 120 * np.sin(TAU * 3.2 * t))), 1500) * env(len(t), .02, .5) * .5))
write('ricochete', mix(note(2100, .12, 'bell', k=7), note(3170, .1, 'sin', k=8) * .5)); write('polpa', mix(chirp(500, 260, .16) * np.exp(-T(.16) * 9), lp(nz(.1 * SR), 1200) * np.exp(-T(.1) * 30) * .5))
t = T(.55); write('oleo', mix(np.sin(sweep(170 + 90 * np.sin(TAU * 9 * t) * np.exp(-t * 3))) * np.exp(-t * 6), bp(nz(len(t)), 350, 1600) * np.exp(-t * 9) * .7))
t = T(.95); write('rodar', mix(np.sin(sweep(900 * np.exp(-t * 1.7) + 120 * np.sin(TAU * 11 * t))) * np.exp(-t * 2.4) * .7, bp(nz(len(t)), 900, 3000) * np.exp(-t * 4) * .5))
t = T(.35); write('acerto', mix(lp(nz(len(t)), 2500) * np.exp(-t * 18), np.sin(sweep(190 * np.exp(-t * 9) + 45)) * np.exp(-t * 9) * 1.2, note(740, .2, 'sq') * .2))
t = T(2.0); write('explosao', np.tanh(2.2 * mix(lp(nz(len(t)), 900) * np.exp(-t * 3) * 1.4, np.sin(sweep(130 * np.exp(-t * 5) + 32)) * np.exp(-t * 2.6) * 1.5, hp(nz(len(t)), 2000) * np.exp(-t * 14) * .7, bp(nz(len(t)), 100, 500) * np.exp(-t * 1.6) * .8)))
t = T(1.5); crack = hp(nz(len(t)), 1500) * (np.exp(-t * 26) + .6 * np.exp(-((t - .12) / .02) ** 2) + .4 * np.exp(-((t - .21) / .03) ** 2)); write('raio', np.tanh(1.6 * mix(crack, lp(nz(len(t)), 420) * np.exp(-t * 2.2) * 1.8, saw(sweep(2400 * np.exp(-t * 14) + 80)) * np.exp(-t * 9) * .5)))
write('encolhe', chirp(1200, 260, .5, 'sq', .7) * np.exp(-T(.5) * 4) * .5)
t = T(.8); write('escudo', rev(mix(*[np.sin(TAU * f * t) * np.exp(-t * 4) * .3 for f in (523, 784, 1047, 1568)], chirp(300, 1400, .8) * np.exp(-t * 5) * .3), .4, .3)); write('bloqueio', rev(mix(note(1047, .5, 'bell'), note(1480, .5, 'bell') * .7, hp(nz(.2 * SR), 4000) * np.exp(-T(.2) * 25) * .5), .3, .25))
t = T(.8); write('ima', np.sin(sweep(220 + 180 * t / .8 + 40 * np.sin(TAU * 14 * t))) * env(len(t), .03, .3) * .7 + lp(sq(sweep(110 + 90 * t / .8)), 900) * env(len(t), .03, .3) * .3)
def loop(x, f=.12):
    n = int(f * SR); w = np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = y[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return y
t = T(1.3); sk = mix(bp(nz(len(t)), 850, 1500, 3) * 1.2, bp(nz(len(t)), 2300, 3600, 3) * .5, np.sin(sweep(1040 + 45 * np.sin(TAU * 7 * t) + 30 * lp(nz(len(t)), 30) * 8)) * .16); write('derrapa', loop(sk), peak=.7)
t = T(1.6); write('terra', loop(mix(lp(nz(len(t)), 700) * (1 + .8 * lp(nz(len(t)), 26) * 12), bp(nz(len(t)), 1500, 4500) * .12)), peak=.7); write('vento', loop(bp(nz(3 * SR), 250, 1500) * 1.0), 3, peak=.6); write('chuva', loop(mix(hp(nz(3 * SR), 2500) * .6, bp(nz(3 * SR), 400, 1500) * .4)), 3, peak=.5)
t = T(.4); write('freio', bp(nz(len(t)), 1100, 2400, 3) * env(len(t), .02, .2))
t = T(.45); write('muro', np.tanh(1.8 * mix(lp(nz(len(t)), 1500) * np.exp(-t * 15), np.sin(sweep(120 * np.exp(-t * 8) + 50)) * np.exp(-t * 10) * 1.3, note(310, .3, 'bell', k=9) * .4))); write('raspa', bp(nz(.25 * SR), 1500, 5500) * env(int(.25 * SR), .01, .1) * (1 + np.sign(np.sin(TAU * 44 * T(.25)))) * .5)
t = T(.3); write('batida', mix(lp(nz(len(t)), 1900) * np.exp(-t * 22), np.sin(sweep(170 * np.exp(-t * 10) + 60)) * np.exp(-t * 14) * 1.2)); write('caixote', mix(lp(nz(.5 * SR), 2600) * np.exp(-T(.5) * 13), *[at(note(f, .12, 'sq', k=9) * .3, d) for f, d in ((420, 0), (290, .05), (350, .11), (230, .17))]))
write('salto', mix(chirp(180, 520, .3, 'sin', .6) * np.exp(-T(.3) * 7), bp(nz(.3 * SR), 500, 2500) * np.exp(-T(.3) * 12) * .4)); t = T(.35); write('pouso', mix(np.sin(sweep(110 * np.exp(-t * 9) + 40)) * np.exp(-t * 11) * 1.3, lp(nz(len(t)), 1100) * np.exp(-t * 20)))
for nm, f, d in (('conta', 523.25, .32), ('vai', 1046.5, .9)): t = T(d); write(nm, rev(mix(lp(sq(TAU * f * t), 3500) * .4, np.sin(TAU * f * t), np.sin(TAU * f * 2 * t) * .3) * np.exp(-t * (3 if d < .5 else 2.4)) * env(len(t), .004, .05), .2, .15))
def brass(f, d): t = T(d); return lp(saw(TAU * f * t) + saw(TAU * f * 1.004 * t), 700 + 2600) * env(len(t), .02, .08) * .5
def jingle(seq, w=brass): return rev(mix(*[at(w(f, d) * (g if (g := 1) else 1), a) for f, a, d in seq]), .4, .2)
n = lambda s: 440 * 2 ** ((s - 69) / 12)
write('volta', jingle([(n(72), 0, .14), (n(76), .12, .14), (n(79), .24, .35)])); write('ultima', jingle([(n(m), i * .11, .13) for i, m in enumerate((72, 72, 76, 79, 76, 79))] + [(n(84), .66, .5), (n(79), .66, .5)]))
write('chegada', jingle([(n(67), 0, .15), (n(72), .13, .15), (n(76), .26, .15), (n(79), .39, .5), (n(72), .39, .5), (n(84), .39, .5)]))
write('vitoria', jingle([(n(m), a, d) for m, a, d in ((72, 0, .18), (72, .18, .1), (72, .3, .1), (76, .42, .3), (72, .42, .3), (74, .74, .18), (77, .92, .18), (79, 1.12, 1.2), (72, 1.12, 1.2), (76, 1.12, 1.2), (84, 1.42, .9), (60, 1.12, 1.2))]), 5)
write('derrota', jingle([(n(m), a, d) for m, a, d in ((67, 0, .28), (66, .3, .28), (65, .6, .28), (64, .9, .9), (60, .9, .9), (55, .9, .9))]))
write('desbloqueio', rev(mix(*[at(note(n(m), .5, 'bell') * .5, i * .07) for i, m in enumerate((72, 76, 79, 84, 88, 91, 96))]), .5, .3)); write('compra', rev(mix(note(1568, .12, 'bell'), at(note(2093, .4, 'bell'), .08), at(hp(nz(.12 * SR), 5000) * np.exp(-T(.12) * 25) * .4, .02)), .2, .15))
write('toque', mix(note(740, .06, 'sin', k=5), hp(nz(.02 * SR), 4000) * .15)); write('volta_menu', note(494, .08, 'sin', k=5)); write('erro', mix(note(196, .22, 'sq', k=3), note(185, .22, 'sq', k=3))); write('passa', mix(note(988, .09, 'bell'), at(note(1318, .16, 'bell'), .05)))
t = T(4); cr = sum(bp(nz(len(t)), f, f * 1.7) * (1 + .7 * np.sin(TAU * r * t + p)) for f, r, p in ((420, .7, 0), (750, 1.1, 2), (1300, .9, 4), (2100, 1.6, 1))); write('torcida', loop(cr, .4), 3, peak=.6)

# ---------------------------------------------------------------- músicas
S = {'maj': [0, 2, 4, 5, 7, 9, 11], 'min': [0, 2, 3, 5, 7, 8, 10], 'dor': [0, 2, 3, 5, 7, 9, 10], 'mix': [0, 2, 4, 5, 7, 9, 10], 'phr': [0, 1, 4, 5, 7, 8, 10], 'lyd': [0, 2, 4, 6, 7, 9, 11]}
def pluck(f, d, b=.5, dist=0):
    N = int(SR / f); buf = lp(nz(N), 2000 + 9000 * b); n = int(d * SR); reps = n // N + 2; out = np.zeros(reps * N); cur = buf - buf.mean(); dec = .994 if f < 300 else .985
    for i in range(reps): out[i * N:(i + 1) * N] = cur; cur = dec * (.5 * cur + .5 * np.roll(cur, 1))
    y = out[:n]; y = np.tanh(y * dist) if dist else y; return y / (np.abs(y).max() + 1e-9) * env(n, .001, .04)
def I(kind, f, d):
    t = T(d); e = env(len(t), .006, .05)
    if kind == 'steel': return (np.sin(TAU * f * t) + .5 * np.sin(TAU * 2 * f * t) * np.exp(-t * 6) + .3 * np.sin(TAU * 3.01 * f * t) * np.exp(-t * 10)) * np.exp(-t * 4.5) * e * .7
    if kind == 'marimba': return (np.sin(TAU * f * t) + .4 * np.sin(TAU * 3.9 * f * t) * np.exp(-t * 22)) * np.exp(-t * 8) * e
    if kind == 'bell': return np.sin(TAU * f * t + 2.2 * np.exp(-t * 5) * np.sin(TAU * f * 3.5 * t)) * np.exp(-t * 3.2) * e * .8
    if kind == 'lead': v = 1 + .004 * np.sin(TAU * 5.6 * t) * np.minimum(1, t * 5); return lp(sq(TAU * f * t * v, .32) + .5 * saw(TAU * f * 1.006 * t * v), min(9000, f * 7)) * env(len(t), .008, .07) * np.exp(-t * .9) * .45
    if kind == 'synth': return lp(saw(TAU * f * t) + saw(TAU * f * 1.008 * t) + saw(TAU * f * .993 * t), min(8000, f * 6)) * env(len(t), .01, .08) * np.exp(-t * 1.2) * .3
    if kind == 'organ': return sum(np.sin(TAU * f * h * t) * a for h, a in ((1, .6), (2, .5), (3, .25), (4, .3), (6, .12))) * env(len(t), .015, .04) * (1 + .12 * np.sin(TAU * 6 * t)) * .5
    if kind == 'brass': return lp(saw(TAU * f * t) + saw(TAU * f * 1.005 * t), min(5500, f * 5)) * env(len(t), .03, .08) * .4
    if kind == 'flute': return (np.sin(TAU * f * t * (1 + .003 * np.sin(TAU * 5 * t))) + .18 * np.sin(TAU * 2 * f * t) + .05 * bp(nz(len(t)), 2000, 6000)) * env(len(t), .04, .08) * .8
    if kind == 'banjo': return pluck(f, d, .9) * np.exp(-t * 3)
    if kind == 'guitar': return pluck(f, d, .6)
    if kind == 'power': return lp(np.tanh(3 * (pluck(f, d, .8) + pluck(f * 1.4983, d, .8) * .8)), 4200) * env(len(t), .003, .04) * .7
    if kind == 'sitar': x = pluck(f, d, 1.0); return np.tanh(x * 2.4) * .6 + .15 * np.sin(TAU * f * 2 * t) * np.exp(-t * 3)
def bassn(f, d, k):
    t = T(d); e = env(len(t), .004, .03)
    if k == 'sub': return (np.sin(TAU * f * t) + .3 * np.sin(TAU * 2 * f * t)) * e * np.exp(-t * 1.5)
    if k == 'pluck': return lp(pluck(f, d, .3), 1400) * 1.1 + np.sin(TAU * f * t) * np.exp(-t * 5) * .4
    return lp(saw(TAU * f * t) + .5 * sq(TAU * f * .5 * t), 260 + 900 * np.exp(-.0) ) * e * np.exp(-t * 2.2) * .8
def kick(p=1): t = T(.28); return np.sin(sweep(48 + 130 * np.exp(-t * 32))) * np.exp(-t * 11) * p + hp(nz(len(t)), 3000) * np.exp(-t * 200) * .3
def snare(): t = T(.22); return bp(nz(len(t)), 900, 8000) * np.exp(-t * 18) * .8 + np.sin(TAU * 190 * t) * np.exp(-t * 24) * .5
def hat(o=0): t = T(.22 if o else .05); return hp(nz(len(t)), 7500) * np.exp(-t * (14 if o else 70)) * .35
def clap(): t = T(.2); return bp(nz(len(t)), 900, 3800) * (np.exp(-t * 24) + .6 * np.exp(-((t - .012) / .004) ** 2)) * .8
def tom(f): t = T(.3); return np.sin(sweep(f * (.8 + .7 * np.exp(-t * 16)))) * np.exp(-t * 9)
def shaker(): t = T(.07); return bp(nz(len(t)), 5000, 11000) * np.sin(np.pi * t / .07) * .22
def bongo(f): t = T(.16); return np.sin(TAU * f * t * (1 + .2 * np.exp(-t * 40))) * np.exp(-t * 20) * .7

def song(name, bpm, root, scale, prog, lead, chordk, bass, beat, seed, bars=8, swing=0., b3=False, sub=None, octv=0):
    """Forma A A' B A'': motivo sorteado por semente, encaixado nos acordes."""
    r = np.random.default_rng(seed); sc = S[scale]; st = 60 / bpm / 4; per = 12 if b3 else 16; total = bars * 4; n = int(total * per * st * SR); L = np.zeros(n + SR * 2); Rr = np.zeros(n + SR * 2)
    def put(x, step, vol, pan=0.):
        s = step + (swing if step % 2 == 1 else 0); a = int(s * st * SR); x = x[:len(L) - a]; L[a:a + len(x)] += x * vol * (1 - max(0, pan)); Rr[a:a + len(x)] += x * vol * (1 + min(0, pan))
    deg = lambda d: root + 12 * (d // 7) + sc[d % 7]
    rh = [[0, 3, 6, 8, 11, 14], [0, 2, 4, 7, 10, 12], [0, 4, 6, 8, 12, 14], [0, 3, 6, 10, 12], [2, 4, 6, 8, 11, 12, 14]] if not b3 else [[0, 2, 4, 6, 8, 10], [0, 4, 6, 10], [0, 3, 4, 6, 8]]
    motifs = {}
    for sec in 'AB':
        ms = []
        for q in range(2):
            rr = rh[r.integers(len(rh))]; m = []; cur = int(r.integers(0, 3)) * 2 + (2 if sec == 'B' else 0)
            for i, s in enumerate(rr): m.append((s, cur, (rr[i + 1] if i + 1 < len(rr) else per) - s)); cur = int(np.clip(cur + r.choice([-2, -1, -1, 1, 1, 2, 3, -3]), 0 if sec == 'A' else 2, 9))
            ms.append(m)
        motifs[sec] = ms
    form = ['A', 'A', 'B', 'A']; cache = {}
    def play(kind, midi, d):
        k = (kind, round(midi, 2), round(d, 3)); 
        if k not in cache: cache[k] = I(kind, 440 * 2 ** ((midi - 69) / 12), d)
        return cache[k]
    for bar in range(total):
        sec = form[bar // bars]; pr = prog[sec] if isinstance(prog, dict) else prog; c = pr[bar % len(pr)]; b0 = bar * per; tones = [c, c + 2, c + 4]; last = bar % bars == bars - 1
        # baixo
        pat = {'oct': [(i, (0 if i % 4 < 2 else 1)) for i in range(0, per, 2)], 'root': [(0, 0), (6, 0), (8, 0), (14, 1)], 'walk': [(i, k) for k, i in enumerate(range(0, per, 4))], 'waltz': [(0, 0)], 'gallop': [(i + j, 0) for i in range(0, per, 4) for j in (0, 2, 3)], 'syn': [(0, 0), (3, 0), (6, 1), (10, 0), (12, 0), (14, 1)]}[bass[0]]
        for s, o in pat:
            if s >= per: continue
            m = deg(c) - 24 + (12 * o if bass[0] != 'walk' else [0, 4, 7, 9][o % 4] - (1 if scale in ('min', 'dor', 'phr') and o == 1 else 0)); key = ('b', m, bass[0]); d = st * (1.8 if bass[0] != 'waltz' else 5)
            if key not in cache: cache[key] = bassn(440 * 2 ** ((m - 69) / 12), d, bass[1])
            put(cache[key], b0 + s, .5)
        # harmonia
        kind, cp = chordk; cps = {'off': [2, 6, 10, 14], 'pad': [0], 'stab': [0, 3, 6, 11], 'arp': list(range(0, per, 2)), 'strum': [0, 4, 6, 10, 12, 14], 'waltz': [4, 8]}[cp]
        for i, s in enumerate(cps):
            if s >= per: continue
            if cp == 'arp': put(play(kind, deg(tones[[0, 1, 2, 1][i % 4]] + 7 * (i % 8 >= 4)) + octv, st * 3), b0 + s, .16, .5 if i % 2 else -.5)
            else:
                for q, tn in enumerate(tones): put(play(kind, deg(tn), st * (per * .98 if cp == 'pad' else 1.7)), b0 + s, .10 if cp == 'pad' else .13, (-.5, 0, .5)[q])
        # melodia
        if not (bar < 2 and sec == 'A' and bar // bars == 0):
            m = motifs[sec][bar % 2]; lk = lead if sec == 'A' or sub is None else sub
            for i, (s, dg, ln) in enumerate(m):
                if last and s > per // 2: continue
                g = c + dg if i % 3 == 0 else dg + pr[0]
                if s % 4 == 0: g = min((c + k + 7 * o for k in (0, 2, 4) for o in (0, 1)), key=lambda z: abs(z - g))
                put(play(lk, deg(g) + 12, max(.12, ln * st * .95)), b0 + s, .30, .12); 
                put(play(lk, deg(g) + 12, max(.12, ln * st * .95)), b0 + s + 3, .06, -.6)
        # bateria
        K, H = beat
        for s in range(per):
            if s in K.get('k', []): put(kick(), b0 + s, .62)
            if s in K.get('s', []): put(snare(), b0 + s, .42)
            if s in K.get('c', []): put(clap(), b0 + s, .34, .15)
            if s in K.get('b', []): put(bongo(330 if s % 3 else 247), b0 + s, .24, .4)
            if s in K.get('t', []): put(tom(90 + 14 * (s % 5)), b0 + s, .42, -.3)
            if H == 'eight' and s % 2 == 0: put(hat(s % 8 == 6), b0 + s, .30, .3)
            if H == 'six' : put(hat(), b0 + s, .30 if s % 4 == 2 else .16, .3)
            if H == 'shake': put(shaker(), b0 + s, .8 if s % 2 == 0 else .45, -.35)
        if last:
            for i, s in enumerate(range(per - 4, per)): put(tom(200 - 28 * i), b0 + s, .4, -.4 + .25 * i)
        if bar % bars == 0: t = T(1.4); put(hp(nz(len(t)), 5000) * np.exp(-t * 3.4), b0, .18, .2)
    X = np.stack([L, Rr], 1); X[:SR * 2] += X[n:n + SR * 2]; X = X[:n]                         # o rabo volta ao início: laço sem emenda
    X = np.stack([hp(np.concatenate([X[-SR:, i], X[:, i]]), 32)[SR:] for i in (0, 1)], 1); X /= np.sqrt((X ** 2).mean()); write('mus_' + name, np.tanh(X * .20 * 1.9), 3, 2, .82); print(name, round(n / SR, 1), 's', flush=True)

four = lambda **k: {'k': [0, 4, 8, 12], 's': [4, 12], **k}
song('menu', 126, 62, 'mix', {'A': [0, 3, 4, 3], 'B': [5, 3, 0, 4]}, 'lead', ('synth', 'stab'), ('syn', 'saw'), (four(c=[4, 12]), 'eight'), 21, sub='brass')
song('praia', 118, 60, 'maj', {'A': [0, 4, 5, 3], 'B': [3, 4, 0, 5]}, 'steel', ('guitar', 'off'), ('root', 'pluck'), ({'k': [0, 8], 'c': [4, 12], 'b': [3, 6, 7, 11, 14]}, 'shake'), 5, sub='marimba')
song('cidade', 112, 57, 'dor', {'A': [0, 0, 3, 3], 'B': [5, 4, 3, 4]}, 'brass', ('organ', 'stab'), ('syn', 'pluck'), ({'k': [0, 3, 8, 10], 's': [4, 12]}, 'six'), 9, sub='lead', swing=.12)
song('deserto', 132, 62, 'phr', {'A': [0, 0, 1, 0], 'B': [3, 1, 0, 1]}, 'sitar', ('synth', 'pad'), ('gallop', 'pluck'), ({'k': [0, 6, 8], 'b': [2, 3, 5, 7, 10, 11, 13, 15], 't': [4, 12]}, 'shake'), 13, sub='flute')
song('montanha', 142, 57, 'min', {'A': [0, 5, 2, 6], 'B': [3, 4, 0, 6]}, 'lead', ('power', 'strum'), ('oct', 'saw'), (four(k=[0, 6, 8, 10]), 'eight'), 17)
song('floresta', 120, 62, 'dor', {'A': [0, 3, 0, 6], 'B': [5, 3, 4, 0]}, 'flute', ('banjo', 'arp'), ('root', 'pluck'), ({'k': [0, 8, 11], 't': [4, 14], 'b': [2, 6, 10, 13]}, 'shake'), 23, sub='marimba')
song('neve', 128, 65, 'lyd', {'A': [0, 1, 0, 4], 'B': [5, 1, 3, 4]}, 'bell', ('synth', 'pad'), ('oct', 'sub'), ({'k': [0, 8], 's': [4, 12]}, 'shake'), 29, sub='flute')
song('vulcao', 150, 52, 'phr', {'A': [0, 0, 1, 1], 'B': [5, 3, 1, 0]}, 'brass', ('power', 'strum'), ('gallop', 'saw'), ({'k': [0, 3, 6, 8, 11], 's': [4, 12], 't': [14, 15]}, 'six'), 31, sub='lead')
song('parque', 172, 60, 'maj', {'A': [0, 3, 4, 0], 'B': [5, 1, 4, 0]}, 'organ', ('organ', 'waltz'), ('waltz', 'pluck'), ({'k': [0], 'c': [4, 8]}, 'shake'), 37, b3=True, sub='bell', bars=12)
song('porto', 134, 57, 'min', {'A': [0, 3, 6, 2], 'B': [5, 3, 4, 4]}, 'brass', ('guitar', 'off'), ('walk', 'pluck'), (four(), 'eight'), 41, sub='organ')
song('futuro', 124, 57, 'min', {'A': [0, 5, 2, 6], 'B': [3, 5, 6, 4]}, 'synth', ('lead', 'arp'), ('oct', 'saw'), (four(c=[4, 12]), 'six'), 43, sub='bell')
song('noite', 164, 55, 'min', {'A': [0, 0, 5, 6], 'B': [3, 5, 0, 4]}, 'lead', ('synth', 'pad'), ('syn', 'saw'), ({'k': [0, 10], 's': [4, 12], 'c': [15]}, 'six'), 47, sub='synth', bars=12)
song('rural', 138, 62, 'maj', {'A': [0, 0, 3, 4], 'B': [5, 3, 0, 4]}, 'banjo', ('guitar', 'off'), ('walk', 'pluck'), ({'k': [0, 8], 's': [4, 12]}, 'shake'), 53, sub='flute')
song('podio', 120, 60, 'maj', {'A': [0, 3, 4, 0], 'B': [5, 3, 0, 4]}, 'brass', ('brass', 'stab'), ('root', 'saw'), (four(c=[4, 12]), 'eight'), 59, bars=4)

# ---- motores dos carros da 1.6.0 (no fim, para não mudar os sons que já existem). Só estes: python3 tools/make_audio.py motores16
def motores16():
    global rng; rng = np.random.default_rng(16)
    engine('8', 50, 4, 70, .6, .95, .7); engine('9', 82, 6, 60, .4, .8, .4, odd=1); engine('10', 96, 5, 40, .2, 1.1, .4, whine=.28); engine('11', 58, 8, 90, .5, .75, .6, whine=.10)
motores16()
def caveira16():
    t = T(1.1); w = np.sin(sweep(330 + 120 * np.sin(TAU * 7 * t) + 260 * t)) * env(len(t), .03, .45) * .5
    write('caveira', mix(w, lp(saw(sweep(95 + 40 * np.sin(TAU * 9 * t))), 900) * env(len(t), .02, .4) * .55, bp(nz(len(t)), 500, 2600) * np.exp(-t * 5) * .35))
caveira16()
