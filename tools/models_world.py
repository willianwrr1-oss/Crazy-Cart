"""Cenário, obstáculos, itens e largada do Crazy Cart (cores por vértice; alfa = brilho próprio)."""
from kit3d import *
import random
def both(*ps):
    o = []
    for p in ps: o += [p, p.mir()]
    return o
def ring(n, f): return [f().tr(rot=(0, 0, 360 * i / n)) for i in range(n)]
def E(name, ps, ao=.95, dist=3, **k): emit(name, ps, ao=ao, dist=dist, **k)

# ---- vegetação e pedras
def palm(name, h, bend, seed):
    rnd = random.Random(seed); pts = [(bend * (t / 7) ** 1.7, 0, h * t / 7) for t in range(8)]
    ps = [tube(pts, [.32 - .02 * i for i in range(8)], m=8, col='#8a6238').grad('#b98a55')]
    for i in range(1, 7): ps.append(torus(.31 - .02 * i, .035, pts[i], n=10, m=4, col='#7a5530'))
    top = Vector(pts[-1])
    for i in range(10):
        a = 36 * i + rnd.uniform(-8, 8); L = rnd.uniform(2.9, 3.7); dr = rnd.uniform(.9, 1.7); bm = bmesh.new(); rows = []
        for t in range(8):
            u = t / 7; w = .55 * math.sin(math.pi * min(1, u * .92 + .10)) ** .7; z = .75 * math.sin(u * 2.2) - dr * u * u; x = L * u
            rows.append([bm.verts.new((x, -w, z - w * .55)), bm.verts.new((x, 0, z)), bm.verts.new((x, w, z - w * .55))])
        for A, B in zip(rows, rows[1:]):
            for j in (0, 1): bm.faces.new((A[j], B[j], B[j + 1], A[j + 1]))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.03); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        ps.append(P(bm, col='#2f9e44' if i % 2 else '#46b84f', ang=70).tr(top, (0, 0, a)))
    ps += [ball(.2, top + Vector((math.cos(a) * .28, math.sin(a) * .28, -.2)), u=10, v=7, col='#6b4423') for a in (0, 2.1, 4.2)]
    E(name, ps)
palm('palm_a', 7.5, 1.6, 1); palm('palm_b', 6, .7, 5)
def leafy(name, h, r, c1, c2, trunk, seed, n=5):
    rnd = random.Random(seed); ps = [tube([(0, 0, 0), (.1, 0, h * .35), (0, .08, h * .7)], [.34, .24, .16], m=8, col=trunk)]
    for i in range(n):
        a = 6.283 * i / max(1, n - 1); q = 0 if i == n - 1 else r * .55; rr = r * rnd.uniform(.62, .8) * (1.15 if i == n - 1 else 1)
        ps.append(ico(rr, (math.cos(a) * q, math.sin(a) * q, h * .72 + (r * .55 if i == n - 1 else rnd.uniform(-.2, .25) * r)), sub=2, col=c1, ang=180).noise(rr * .17, 1.1, seed + i).grad(c2))
    E(name, ps, dist=2.5)
leafy('oak_a', 6, 2.5, '#2b7a35', '#63c152', '#6a4a30', 2); leafy('oak_b', 5, 2.0, '#3a8b34', '#8ad056', '#6e4f33', 7, 4); leafy('oak_c', 6.4, 2.3, '#c2571d', '#f3a72f', '#5e402a', 11)
def pine(name, h, r, c1, c2, snow=False):
    ps = [cyl(.26, h * .3, (0, 0, h * .15), n=8, col='#5c4028')]; n = 5
    for i in range(n):
        t = i / n; rr = r * (1 - t * .78); z = h * (.22 + t * .68); hh = h * .30
        prof = [(0.01, -hh * .06), (rr * .98, -hh * .22), (rr * .55, hh * .28), (rr * .10, hh * .86), (0.005, hh * .95)]
        p = lathe(prof, 11, col=c1, ang=50).grad(c2)
        for v in p.bm.verts:
            a = math.atan2(v.co.y, v.co.x)
            if v.co.z < 0: v.co.z += math.sin(a * 5 + i) * hh * .09; 
        ps.append(p.tr((0, 0, z), (0, 0, i * 33)))
        if snow: ps.append(lathe([(0.01, hh * .05), (rr * .66, hh * .10), (rr * .5, hh * .36), (rr * .09, hh * .90), (.004, hh * .99)], 11, col='#f4faff', ang=60).tr((0, 0, z + .03), (0, 0, i * 33)))
    E(name, ps, dist=2)
pine('pine_a', 8, 2.3, '#174d34', '#2f8a52'); pine('pine_b', 6, 1.8, '#1e5a35', '#4aa25a'); pine('pine_snow', 7.5, 2.2, '#1d5244', '#357a66', True)
def rock(name, r, c1, c2, seed, sc=(1, .8, .7), sub=2, extra=()):
    E(name, [ico(r, (0, 0, r * .3), sub=sub, sc=sc, col=c1, ang=28).noise(r * .34, .9 / r, seed).grad(c2), *extra], dist=r)
rock('rock_gray', 1.4, '#6d7480', '#a9b0b8', 3); rock('rock_sand', 1.6, '#a8602f', '#e3a25a', 8); rock('rock_lava', 1.5, '#231d22', '#54424a', 12)
rock('rock_snow', 1.5, '#7b8ea3', '#ffffff', 21); rock('mesa', 7, '#a04a26', '#e08a48', 31, (1, .85, 1.5), 3)
def cactus(name, h):
    arm = lambda s, z, l: tube([(0, 0, z), (s * .7, 0, z + .05), (s * .95, 0, z + .35), (s * .95, 0, z + l)], .22, m=10, col='#3d8f47').grad('#6cc05e')
    E(name, [tube([(0, 0, 0), (0, 0, h * .5), (0, 0, h - .2), (0, 0, h)], [.34, .36, .3, .1], m=12, col='#38863f').grad('#74c763'), arm(1, h * .4, 1.3), arm(-1, h * .55, 1.0), ball(.13, (0, 0, h + .03), u=10, v=6, col='#ff5fa2'), ball(.11, (.95, 0, h * .4 + 1.3), u=10, v=6, col='#ff5fa2')], dist=1.5)
cactus('cactus', 4.2)
E('deadtree', [tube([(0, 0, 0), (.1, 0, 2), (-.1, .1, 4)], [.3, .2, .1], m=7, col='#2b2224'), *[tube([(0, 0, z), (x, y, z + 1), (x * 1.5, y * 1.7, z + 2)], [.12, .08, .02], m=5, col='#3a2d2e') for z, x, y in ((1.8, .8, .2), (2.3, -.7, .5), (2.8, .2, -.8), (3.2, -.5, -.4))]])
E('mushroom', [tube([(0, 0, 0), (.1, 0, 1.4), (0, 0, 2.6)], [.55, .38, .45], m=12, col='#f2e6cf'), lathe([(.4, 2.4), (1.5, 2.3), (1.75, 2.55), (1.4, 3.3), (.7, 3.8), (0.02, 3.95)], 20, col='#d6343f', ang=80), *[ball(.2, (math.cos(a) * q, math.sin(a) * q, z), sc=(1, 1, .5), u=10, v=6, col='#ffffff') for a, q, z in ((0, 1.2, 3.42), (1.3, 1.1, 3.5), (2.5, 1.25, 3.38), (3.8, 1.15, 3.46), (5, 1.2, 3.42), (1, .45, 3.88))]])
E('crystal', [cyl(.5 * s, 3 * s, (x, y, 1.2 * s), (rx, ry, 0), r2=.02, n=6, ang=10, em=.25, col='#58c7ff').grad('#d8f6ff') for x, y, s, rx, ry in ((0, 0, 1.3, 4, 0), (.7, .2, .8, 0, 24), (-.6, .3, .9, -10, -22), (.1, -.7, .7, 26, 4))])
E('lavaspike', [cyl(.7 * s, 3.4 * s, (x, y, 1.3 * s), (rx, ry, 0), r2=.05, n=6, ang=10, col='#ff5a14', em=.0).grad('#241b20') for x, y, s, rx, ry in ((0, 0, 1.4, 4, 0), (.9, .2, .9, 0, 24), (-.8, .3, 1.0, -10, -22))])
E('sunflower', [q for x, y, h in ((0, 0, 2), (.6, .4, 1.7), (-.5, .5, 1.8), (.2, -.6, 1.6)) for q in (cyl(.04, h, (x, y, h / 2), n=5, col='#4d8f35'), cyl(.36, .05, (x, y - .05, h), (70, 0, 0), n=14, col='#ffc926'), cyl(.17, .08, (x, y - .08, h), (70, 0, 0), n=10, col='#5b3516'))])
E('grass', [plate([(-.09, 0), (.09, 0), (.02, h)], .01, 0, (x, y, 0), (90 + rx, 0, a), col='#3e9440', ang=5) for x, y, h, rx, a in [(random.Random(i).uniform(-.5, .5), random.Random(i + 50).uniform(-.5, .5), random.Random(i + 9).uniform(.45, .9), random.Random(i + 70).uniform(-22, 22), i * 47) for i in range(12)]], ao=0)

# ---- construções
WIN = ['#ffe9a8', '#9fe8ff', '#ffd27a']
def building(name, w, d, h, wall, trim, seed, lit=.35, neon=None):
    rnd = random.Random(seed); ps = [box((w, d, h), (0, 0, h / 2), bev=.12, seg=1, col=wall), box((w + .5, d + .5, .5), (0, 0, h), bev=.08, seg=1, col=trim), box((w + .3, d + .3, 3.2), (0, 0, 1.6), bev=.08, seg=1, col=trim),
        box((w * .4, d * .4, 1.8), (w * .1, 0, h + 1), bev=.08, seg=1, col='#8b93a0'), cyl(.7, 1.6, (-w * .28, d * .2, h + 1), n=12, col='#b5553a')]
    nx = max(2, int(w / 2.2)); nz = int((h - 4) / 2.6)
    for f in range(4):
        W = w if f % 2 == 0 else d; Dp = d if f % 2 == 0 else w; nn = max(2, int(W / 2.2))
        for i in range(nn):
            for k in range(nz):
                on = rnd.random() < lit
                ps.append(box((1.25, .12, 1.6), ((i - (nn - 1) / 2) * W / nn, -Dp / 2 - .02, 5 + k * 2.6), bev=0, col=rnd.choice(WIN) if on else '#3c5a7c', em=.75 if on else 0).tr(rot=(0, 0, 90 * f)))
    if neon: ps += [box((w + .56, d + .56, .16), (0, 0, z), col=neon, em=1) for z in (3.4, h - .5)]
    E(name, ps, dist=1.2, ground=False, ao=.6)
building('bld_a', 11, 10, 24, '#e8b48a', '#f6ead6', 1); building('bld_b', 9, 9, 34, '#6f95c4', '#dbe7f4', 2); building('bld_c', 13, 9, 16, '#d9675b', '#f4e2c9', 3); building('bld_d', 10, 10, 28, '#7dbfa6', '#eef7ee', 4)
building('bld_n1', 11, 10, 30, '#28304f', '#1b2138', 5, .6, '#ff3df0'); building('bld_n2', 9, 9, 40, '#2c2850', '#191735', 6, .6, '#22e6ff'); building('bld_n3', 13, 10, 20, '#35274d', '#1c1530', 7, .6, '#ffd23d')
E('lamp', [cyl(.13, 7, (0, 0, 3.5), n=8, r2=.08, col='#4b5563'), cyl(.3, .5, (0, 0, .25), n=10, col='#374151'), tube([(0, 0, 6.9), (0, .7, 7.3), (0, 1.9, 7.35)], .07, m=6, col='#4b5563'), box((.34, .9, .14), (0, 2.1, 7.3), bev=.04, col='#4b5563'), box((.26, .75, .05), (0, 2.1, 7.21), col='#fff3c4', em=1)])
E('floodlight', [*both(tube([(.8, 0, 0), (.35, 0, 13)], .12, m=6, col='#8892a0')), *[tube([(-.8 + z * .036, 0, z), (.8 - z * .036, 0, z + 1.6)], .05, m=4, col='#8892a0') for z in np.arange(0, 12, 1.7)], box((4.4, .4, 2.6), (0, 0, 14), (14, 0, 0), bev=.08, col='#4b5563'), *[cyl(.42, .16, (x, -.28 + (z - 14) * -.2, z), (104, 0, 0), n=14, col='#fffbe0', em=1) for x in (-1.6, -.55, .55, 1.6) for z in (13.4, 14.5)]])
CR = ['#ff5a5f', '#ffd23f', '#3ec1d3', '#ffffff', '#ff9a3c', '#7bd34f', '#9b6bff']
def stand():
    rnd = random.Random(4); ps = []
    for i in range(6):
        ps.append(box((18, 1.3, .8 + i * .8), (0, i * 1.3, (.8 + i * .8) / 2), col='#c9d1db' if i % 2 else '#aab4c2'))
        for k in range(21):
            if rnd.random() < .82:
                x = -8.7 + k * .87 + rnd.uniform(-.1, .1); z = .8 + i * .8; c = rnd.choice(CR)
                ps += [box((.46, .34, .75), (x, i * 1.3, z + .38), bev=.1, seg=1, taper=.8, col=c), ico(.2, (x, i * 1.3, z + .92), sub=1, ang=180, col=rnd.choice(['#f1c9a5', '#8d5a3b', '#d9a066', '#5c3a26']))]
    ps += [box((18.6, 8.4, .25), (0, 3.4, 9), (6, 0, 0), bev=.08, seg=1, col='#ff4d5a'), *[cyl(.14, 9, (x, 7.2, 4.5), n=8, col='#e5e9ef') for x in (-8.8, -3, 3, 8.8)], box((18.2, .15, .9), (0, -.75, .5), bev=.04, seg=1, col='#1f4bd8'), *[box((1.4, .06, .5), (x, -.85, .5), col='#ffd23f') for x in np.arange(-7.5, 8, 3)]]
    E('stand', ps, dist=2)
stand()
E('barn', [box((9, 12, 5), (0, 0, 2.5), bev=.08, seg=1, col='#c0392f'), plate([(-5.1, 0), (5.1, 0), (3.6, 2.7), (0, 4.3), (-3.6, 2.7)], 12.8, .06, (0, 0, 5), (90, 0, 0), col='#59626f'), box((3.6, .2, 3.6), (0, -6.05, 1.8), col='#f4ede0'), *[box((.22, .1, 4.7), (0, -6.2, 1.8), (0, a, 0), col='#c0392f') for a in (44, -44)], box((1.5, .2, 1.5), (0, -6.5, 6.4), col='#f4ede0'), *both(box((.3, 12.1, .3), (4.5, 0, 5), col='#f4ede0'))], ground=False, dist=1)
E('silo', [cyl(2, 10, (0, 0, 5), n=18, col='#c4ccd6'), ball(2.02, (0, 0, 10), sc=(1, 1, .7), u=18, v=10, col='#8f9bab'), *[torus(2.02, .07, (0, 0, z), n=18, m=4, col='#97a3b3') for z in range(1, 10, 2)]], ground=False, dist=1)
E('hay', [cyl(1.0, 1.5, (0, 0, 1), (0, 90, 0), n=18, bev=.08, col='#d9ae4a').grad('#f2d480'), *[torus(1.01, .03, (x, 0, 1), (0, 90, 0), n=18, m=4, col='#b98a2f') for x in (-.4, .4)]])
E('windmill_base', [cyl(1.9, 9, (0, 0, 4.5), r2=1.2, n=14, col='#f3ead9'), cyl(1.6, 1.8, (0, 0, 9.8), r2=.2, n=14, col='#b5493a'), box((1, .2, 1.9), (0, -1.75, .95), bev=.04, col='#7a4c2a'), cyl(.2, 1.2, (0, -1.4, 8.7), (90, 0, 0), n=8, col='#5e402a')], ground=False, dist=1)
E('windmill_fan', [cyl(.35, .3, (0, 0, 0), (90, 0, 0), n=12, col='#5e402a'), *[q.tr(rot=(0, 90 * i, 0)) for i in range(4) for q in (box((.16, .12, 5.2), (0, 0, 2.6), col='#6e4f33'), box((1.1, .05, 3.8), (.6, 0, 3.1), col='#fff6e4'))]], ground=False)
E('cabin', [box((6, 5, 3), (0, 0, 1.5), bev=.06, seg=1, col='#8b5a34'), *[cyl(.18, 6.3, (0, y, z), (0, 90, 0), n=8, col='#9d6a40') for y in (-2.5, 2.5) for z in np.arange(.2, 3, .37)], plate([(-3.5, 0), (3.5, 0), (0, 2.8)], 7, .05, (0, 0, 3), (90, 0, 90), col='#7c3b2c'), box((1.1, .3, 2), (0, -2.65, 1), col='#4c2f1c'), *both(box((1, .3, 1), (2, -2.65, 1.7), col='#ffe08a', em=.8)), box((.8, .8, 2.4), (1.9, .9, 5), bev=.05, col='#8c8f96')])
E('snowcabin', [box((6, 5, 3), (0, 0, 1.5), bev=.06, seg=1, col='#7d5233'), plate([(-3.5, 0), (3.5, 0), (0, 2.8)], 7, .05, (0, 0, 3), (90, 0, 90), col='#6a3a30'), plate([(-3.8, .05), (3.8, .05), (0, 3.2)], 6.6, .15, (0, 0, 3.12), (90, 0, 90), col='#f6fbff'), box((1.1, .3, 2), (0, -2.65, 1), col='#4c2f1c'), *both(box((1, .3, 1), (2, -2.65, 1.7), col='#ffe08a', em=.9)), box((.8, .8, 2.4), (1.9, .9, 5.2), bev=.05, col='#8c8f96')])
E('snowman', [ball(1.1, (0, 0, .9), u=18, v=12, col='#f4f9ff'), ball(.8, (0, 0, 2.3), u=18, v=12, col='#f8fcff'), ball(.56, (0, 0, 3.35), u=18, v=12, col='#ffffff'), cyl(.09, .7, (0, -.85, 3.35), (90, 0, 0), r2=.01, n=8, col='#ff7f1f'), *both(ball(.07, (.2, -.5, 3.55), u=8, v=6, col='#15181d'), tube([(.7, 0, 2.5), (1.5, -.1, 3.0)], .05, m=5, col='#5b4030')), cyl(.62, .08, (0, 0, 3.75), n=18, col='#1e222b'), cyl(.4, .6, (0, 0, 4.05), n=18, col='#1e222b'), torus(.52, .13, (0, 0, 2.95), n=18, m=8, col='#e5383b')])
E('igloo', [ball(2.8, (0, 0, 0), sc=(1, 1, .9), u=18, v=14, ang=20, col='#d9ecfa').grad('#ffffff'), cyl(1.1, 2.6, (0, -2.6, .5), (90, 0, 0), n=14, ang=20, col='#e6f3fc'), cyl(.8, .1, (0, -3.9, .5), (90, 0, 0), n=14, col='#28425e')])
E('hut', [*[cyl(.13, 3, (x, y, 1.5), n=7, col='#9b7040') for x in (-1.8, 1.8) for y in (-1.5, 1.5)], box((3.9, 3.3, .2), (0, 0, .9), col='#b98550'), box((3.8, .2, 1.1), (0, -1.5, 1.3), col='#29b6c6'), lathe([(3.2, 2.7), (3.1, 2.9), (1.4, 4.1), (.05, 4.9)], 12, ang=20, col='#c89b45').grad('#eecb78')])
def stripes(r, h, n, c1, c2, z=0): return [lathe([(.05, z + h), (r, z), (.05, z - .02)], n, ang=30, col=c1)] 
def umb(name, c1, c2):
    ps = [cyl(.06, 2.7, (0, 0, 1.35), n=6, col='#eeeeee')]
    for i in range(8):
        a0, a1 = 6.283 * i / 8, 6.283 * (i + 1) / 8; bm = bmesh.new(); t = bm.verts.new((0, 0, 3)); m = [bm.verts.new((math.cos(a) * 1.05, math.sin(a) * 1.05, 2.72)) for a in (a0, a1)]; o = [bm.verts.new((math.cos(a) * 1.8, math.sin(a) * 1.8, 2.2)) for a in (a0, a1)]
        bm.faces.new((t, *m)); bm.faces.new((m[0], o[0], o[1], m[1])); bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.03); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        ps.append(P(bm, col=c1 if i % 2 else c2, ang=20))
    E(name, ps + [box((.8, 1.9, .12), (1.3, 0, .35), (0, 0, 0), bev=.03, col=c1), box((.8, .8, .1), (1.3, -1.0, .6), (-40, 0, 0), bev=.03, col=c1)])
umb('umb_a', '#ff4d6d', '#ffffff'); umb('umb_b', '#1fb6ff', '#ffe14d')
E('surf', [ball(1, (x, 0, 1.5), (0, 6, a), (.33, .07, 1.6), u=14, v=12, col=c) for x, c, a in ((-.8, '#ff7a1a', 5), (0, '#19c3b2', -4), (.8, '#ffd23f', 8))])
E('lighthouse', [lathe([(3, 0), (2.7, 4)], 20, col='#e23b3b'), lathe([(2.7, 4), (2.4, 8)], 20, col='#ffffff'), lathe([(2.4, 8), (2.1, 12)], 20, col='#e23b3b'), lathe([(2.1, 12), (1.85, 16)], 20, col='#ffffff'), cyl(2.5, .4, (0, 0, 16.2), n=20, col='#39424e'), cyl(1.3, 2, (0, 0, 17.4), n=14, col='#fff2b0', em=1), lathe([(1.9, 18.4), (0.05, 20)], 16, col='#e23b3b'), box((1.3, .3, 2.4), (0, -2.95, 1.2), col='#5b3a22')])
E('sailboat', [loft([(-3.2, .7, .2, 1.1, 3), (-1, 1.1, -.2, 1.0, 3), (1.4, .9, -.1, 1.1, 3), (3.4, .12, .6, 1.3, 2)], col='#ffffff'), box((1.8, 3.6, .1), (0, -.4, 1.08), col='#c58b4e'), cyl(.09, 7.6, (0, .3, 4.6), n=8, col='#e9e2d5'), plate([(0, 0), (-3, 0), (0, 6.4)], .05, 0, (0, .15, 1.7), (90, 0, 90), col='#ff5964'), plate([(0, 0), (2.6, 0), (0, 5.2)], .05, 0, (0, .5, 1.7), (90, 0, 90), col='#ffffff')])
def cont(c, loc, a=0): return [box((2.4, 6, 2.5), (0, 0, 1.25), bev=.05, seg=1, col=c).tr(loc, (0, 0, a)), *[box((2.5, .1, 2.2), (0, y, 1.25), col=tuple(v * .8 for v in hexc(c))).tr(loc, (0, 0, a)) for y in np.arange(-2.6, 2.7, .52)]]
E('cont_a', cont('#e4572e', (0, 0, 0)) + cont('#17a398', (.2, .2, 2.5)) + cont('#f3b61f', (2.7, 0, 0)) + cont('#2e86de', (2.8, -.3, 2.5)) + cont('#ffffff', (1.4, 0, 5)))
E('cont_b', cont('#2e86de', (0, 0, 0)) + cont('#e4572e', (0, .1, 2.5), 4))
E('crane', [*[box((.7, .7, 18), (x, y, 9), bev=.05, seg=1, col='#f2a516') for x in (-4, 4) for y in (-3, 3)], *[box((8.6, .6, .8), (0, y, z), col='#f2a516') for y in (-3, 3) for z in (9, 17.6)], *[box((.6, 6.4, .8), (x, 0, z), col='#d98c0c') for x in (-4, 4) for z in (9, 17.6)], box((1.6, 34, 1.4), (0, 8, 19), bev=.08, seg=1, col='#e23b3b'), box((2.4, 3, 2.2), (0, 12, 17.4), bev=.1, col='#eef2f6'), box((2.2, 1, 1), (0, 12, 16.9), col='#8fd3ff'), cyl(.05, 7, (0, 18, 15), n=5, col='#333333'), box((2.4, 5, 2.3), (0, 18, 10.5), bev=.05, col='#17a398'), tube([(0, 0, 25), (0, 22, 19.6)], .08, m=5, col='#444444'), box((.8, .8, 6), (0, 0, 22), col='#f2a516')])
E('ship', [loft([(-22, 4.6, 0, 6.5, 6), (-10, 5, -.5, 6.2, 6), (8, 5, -.5, 6.2, 5), (17, 3.2, .5, 7.4, 3), (23, .4, 4, 8.6, 2)], sub=0, col='#b3262d').grad('#22384f'), box((8, 6, 9), (0, -17, 11), bev=.2, col='#f4f6f8'), *[box((8.2, .1, .9), (0, -13.95, z), col='#7fc8ff') for z in (9, 11.5, 14)], cyl(1.1, 4, (0, -18.5, 17), n=14, col='#f2a516'), *[box((2.3, 6, 2.4), (x, y, z), bev=.05, seg=1, col=random.Random(int(x * 7 + y * 3 + z * 11)).choice(['#e4572e', '#17a398', '#f3b61f', '#2e86de', '#8e5bd1'])) for x in (-3, 0, 3) for y in (-9, -2.6, 3.8, 10) for z in (7.4, 9.9)]], dist=6)
def sector(i, c):
    bm = bmesh.new(); a0, a1 = 6.28318 * (i - .5) / 16 - math.pi / 2, 6.28318 * (i + .5) / 16 - math.pi / 2
    r = [[bm.verts.new((math.cos(a) * q, math.sin(a) * q, z)) for q, z in ((6.5, 3.7), (3.4, 5.4), (1.3, 7.2), (.05, 9.2))] for a in (a0, a1)]
    for k in range(3): bm.faces.new((r[0][k], r[1][k], r[1][k + 1], r[0][k + 1]))
    bm.normal_update()
    if bm.faces[:][0].normal.z < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return P(bm, col=c, ang=20)
E('tent', [cyl(6, 4, (0, 0, 2), n=16, ang=10, col='#ffffff')] + [q for i in range(16) for q in ([sector(i, '#e63946' if i % 2 else '#fff4dc')] + ([box((2.36, .14, 4), (0, -5.95, 2), col='#e63946').tr(rot=(0, 0, 22.5 * i))] if i % 2 else []))] + [cyl(.07, 2.4, (0, 0, 9), n=5, col='#ffffff'), plate([(0, 0), (1.6, .4), (0, .8)], .05, 0, (0, 0, 9.3), (90, 0, 0), col='#ffd23f')])
def wheel():
    n = 16; r = 11; ps = []
    for y in (-1, 1):
        ps += [torus(r, .16, (0, y, 0), (90, 0, 0), n=40, m=5, col='#ff4d8d'), torus(r * .62, .10, (0, y, 0), (90, 0, 0), n=32, m=4, col='#ffffff'), *[tube([(0, y, 0), (math.cos(a) * r, y, math.sin(a) * r)], .07, m=4, col='#dfe7f3') for a in np.arange(n) * 6.283 / n], *[ball(.17, (math.cos(a) * r, y * 1.2, math.sin(a) * r), u=8, v=5, em=1, col=c) for a, c in [(6.283 * i / 32, CR[i % 7]) for i in range(32)]]]
    ps += [cyl(.7, 2.8, (0, 0, 0), (90, 0, 0), n=14, col='#ffd23f')]
    E('ferris_wheel', ps, ground=False, ao=.3)
    E('ferris_cabin', [ball(1, (0, 0, -1.1), sc=(.95, .8, .7), u=14, v=10, col='#ffffff'), lathe([(1.1, .0), (.05, .55)], 14, col='#ffffff'), *[cyl(.04, 1.1, (x, 0, -.5), n=5, col='#ffffff') for x in (-.8, .8)]], ground=False, dist=1)
    E('ferris_base', [*[tube([(x, y, 0), (0, y * .75, 13)], .32, m=8, col='#3b5bdb') for x in (-6, 6) for y in (-2.6, 2.6)], box((15, 7, .8), (0, 0, .4), bev=.1, col='#8aa2ff')])
wheel()
def coaster():
    ps = []; pts = [(x, 0, 6 + 5 * math.sin(x * .16) + 1.5 * math.sin(x * .37)) for x in np.arange(-30, 31, 1.5)]
    for y in (-.8, .8): ps.append(tube([(a, y, c) for a, _, c in pts], .13, m=5, col='#ff9a1f'))
    ps.append(tube([(a, 0, c - .7) for a, _, c in pts], .22, m=6, col='#e63946'))
    for i, (a, _, c) in enumerate(pts):
        ps.append(box((.12, 1.7, .1), (a, 0, c - .1), col='#fff1d6'))
        if i % 4 == 0: ps.append(cyl(.16, c - .7, (a, 0, (c - .7) / 2), n=7, col='#f3f6ff'))
    E('coaster', ps, dist=2)
coaster()
def balloon(name, cs):
    ps = [cyl(.03, 2.5, (0, 0, 1.2), n=4, col='#cccccc')]
    ps += [q for i, c in enumerate(cs) for q in (ball(.6, (math.cos(i * 2.1) * .6, math.sin(i * 2.1) * .6, 3.2 + (i % 3) * .7), sc=(1, 1, 1.2), u=14, v=10, col=c), tube([(0, 0, 1.6), (math.cos(i * 2.1) * .6, math.sin(i * 2.1) * .6, 2.6 + (i % 3) * .7)], .015, m=3, col='#dddddd'))]
    E(name, ps, dist=1)
balloon('balloons', ['#ff4d6d', '#ffd23f', '#3ec1d3', '#9b6bff', '#7bd34f'])
E('candy', [tube([(0, 0, 0), (0, 0, 3.4), (.3, 0, 4.2), (1, 0, 4.5), (1.7, 0, 4.2), (1.9, 0, 3.6)], .24, m=10, col='#ffffff'), *[torus(.245, .06, (0, 0, z), (18, 0, 0), n=12, m=5, col='#e63946') for z in np.arange(.4, 3.4, .55)], ball(.3, (0, 0, .1), u=10, v=6, col='#e63946')])
def neon(name, h, w, c, c2):
    E(name, [box((w, w, h), (0, 0, h / 2), bev=.5, seg=2, taper=.62, col='#1d2444').grad('#3d3f7a'), *[box((w * .84, .1, .3), (0, -w * (.5 - .19 * z / h), z), (0, 0, 0), col=c, em=1).tr(rot=(0, 0, 90 * k)) for z in np.arange(3, h - 1, 3.2) for k in range(4)], cyl(.12, 6, (0, 0, h + 3), n=6, col='#8892c0'), ball(.4, (0, 0, h + 6), u=10, v=7, col=c2, em=1), torus(w * .75, .22, (0, 0, h * .72), n=28, m=6, col=c2, em=1)], dist=4)
neon('neo_a', 26, 7, '#19e3ff', '#ff3df0'); neon('neo_b', 36, 8, '#ff4fd8', '#8bff4f'); neon('neo_c', 18, 9, '#ffb020', '#19e3ff')
E('pylon', [lathe([(.7, 0), (.35, .5), (.22, 4), (.5, 4.4), (.05, 5)], 10, ang=25, col='#2c3566'), torus(.75, .1, (0, 0, 3.4), n=18, m=6, col='#19e3ff', em=1), torus(.6, .08, (0, 0, 2.6), n=18, m=6, col='#ff3df0', em=1)])
E('arch', [tube([(math.cos(a) * 14, 0, math.sin(a) * 11 - .5) for a in np.linspace(0, math.pi, 25)], .7, m=8, ang=30, col='#2a335f'), tube([(math.cos(a) * 13.3, 0, math.sin(a) * 10.3 - .5) for a in np.linspace(0, math.pi, 25)], .14, m=6, col='#19e3ff', em=1), tube([(math.cos(a) * 14, -.72, math.sin(a) * 11 - .5) for a in np.linspace(0, math.pi, 25)], .12, m=6, col='#ff3df0', em=1)])
E('pyramid', [box((30 - i * 3.7, 30 - i * 3.7, 2.3), (0, 0, 1.15 + i * 2.3), bev=.12, seg=1, col='#d29b52').grad('#f0c67e') for i in range(8)] + [box((4, 3, 4), (0, -15, 2), bev=.1, seg=1, col='#c18943'), box((2, .2, 3), (0, -16.55, 1.5), col='#3a2413')], dist=4)
E('column', [cyl(.8, .5, (0, 0, .25), n=12, col='#cfa465'), cyl(.55, 4.4, (0, 0, 2.6), n=12, ang=15, r2=.48, col='#e0b878'), box((1.6, 1.6, .5), (0, 0, 5), (0, 0, 8), bev=.06, col='#d3a764')])
def mount(name, r, h, c1, c2, c3, seed, crater=False):
    bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=30, y_segments=30, size=r)
    for v in bm.verts:
        d = v.co.length / r; k = max(0, 1 - d); z = h * k ** 1.25 * (1 + .55 * noise.fractal(v.co * (2.4 / r) + Vector((seed, 0, 0)), 1, 2, 4)) - .03 * h
        if crater and d < .17: z = min(z, h * (.62 + d * .6))
        v.co.z = z
    p = P(bm, col=c1, ang=25).grad(c2); ps = [p]
    if c3:
        q = P(bm.copy(), col=c3, ang=60); zz = h * .56
        bmesh.ops.delete(q.bm, geom=[f for f in q.bm.faces if f.calc_center_median().z < zz + noise.noise(f.calc_center_median() * (6 / r)) * h * .12], context='FACES'); q.tr((0, 0, h * .012)); ps.append(q)
    if crater:
        ps += [cyl(r * .13, .5, (0, 0, h * .70), n=20, col='#ff7a1a', em=1)] + [tube([(math.cos(a + .25 * math.sin(t * 9 + a)) * r * t, math.sin(a + .25 * math.sin(t * 9 + a)) * r * t, h * max(0, 1 - t) ** 1.25 * 1.0 + .02 * h) for t in np.linspace(.15, .72, 12)], list(np.linspace(r * .022, r * .008, 12)), m=6, col='#ff5a14', em=1) for a in (.4, 1.9, 3.3, 4.7, 5.6)]
    E(name, ps, ao=.5, dist=h * .5)
mount('peak_a', 90, 70, '#4e6b4a', '#8d959f', '#ffffff', 1); mount('peak_b', 70, 48, '#55744a', '#9aa07f', None, 5); mount('peak_snow', 90, 66, '#9cb4cc', '#dfeaf5', '#ffffff', 9); mount('peak_sand', 90, 40, '#c4763a', '#eeb870', None, 14); mount('volcano', 100, 72, '#2a2026', '#57424a', None, 3, True)

# ---- pista e largada
E('gantry', [*both(box((1.1, 1.1, 8.4), (11.4, 0, 4.2), bev=.12, col='#1f2a56'), box((1.5, 1.5, .8), (11.4, 0, .4), bev=.1, col='#ffb703'), *[box((1.14, 1.14, .35), (11.4, 0, z), col='#ff2d55') for z in (2.2, 3.8, 5.4)]), box((24, .9, 2.3), (0, 0, 7.6), bev=.15, col='#1f2a56'), box((24.3, 1.0, .22), (0, 0, 8.75), bev=.04, col='#ffb703'), box((24.3, 1.0, .22), (0, 0, 6.45), bev=.04, col='#ffb703'), *[box((.72, .1, .72), (x, y, z), col='#ffffff' if (i + k) % 2 else '#111318') for y in (-.47, .47) for i, x in enumerate(list(np.arange(-10.2, -6.4, .72)) + list(np.arange(6.6, 10.4, .72))) for k, z in enumerate((7.24, 7.96))]], dist=2)
E('cone', [box((.9, .9, .1), (0, 0, .05), bev=.03, col='#e8590c'), cyl(.32, 1.0, (0, 0, .6), r2=.06, n=14, col='#ff6b1a'), cyl(.245, .2, (0, 0, .55), r2=.195, n=14, col='#ffffff'), cyl(.165, .14, (0, 0, .85), r2=.13, n=14, col='#ffffff')], dist=1)
E('barrel', [lathe([(.52, 0), (.6, .1), (.62, .5), (.6, .7), (.62, .9), (.6, 1.3), (.52, 1.4)], 18, col='#e03131'), cyl(.5, .04, (0, 0, 1.41), n=16, col='#868e96'), torus(.62, .03, (0, 0, .5), n=18, m=5, col='#ffffff'), torus(.62, .03, (0, 0, .9), n=18, m=5, col='#ffffff')], dist=1)
E('crate', [box((1.5, 1.5, 1.5), (0, 0, .75), bev=.05, seg=1, col='#c08a4c'), *[box((1.62, .2, .2), (0, y, z), bev=.03, seg=1, col='#8f6231') for y in (-.75, .75) for z in (.12, 1.4)], *[box((.2, 1.62, .2), (x, 0, z), bev=.03, seg=1, col='#8f6231') for x in (-.75, .75) for z in (.12, 1.4)], *[box((.2, .2, 1.4), (x, y, .75), bev=.03, seg=1, col='#8f6231') for x in (-.75, .75) for y in (-.75, .75)]], dist=1)
E('snowball', [ball(1.25, (0, 0, 0), u=20, v=14, col='#eaf5ff').noise(.09, 1.6, 2)], ground=False)
E('boulder', [ico(1.25, (0, 0, 0), sub=2, ang=28, col='#8b6b52').noise(.3, .8, 4)], ground=False)
E('magma', [ico(1.2, (0, 0, 0), sub=2, ang=28, col='#3a2525').noise(.2, .9, 4), ico(1.16, (0, 0, 0), sub=2, ang=28, em=1, col='#ff6a1a')], ground=False, ao=0)
E('beachball', [q for i in range(6) for q in [(lambda p: (bmesh.ops.delete(p.bm, geom=[f for f in p.bm.faces if int((math.atan2(f.calc_center_median().y, f.calc_center_median().x) % 6.2832) / 1.0472) != i], context='FACES'), p)[1])(ball(1.2, u=24, v=14, col=['#ff4d6d', '#ffffff', '#1fb6ff', '#ffffff', '#ffd23f', '#ffffff'][i]))]], ground=False)
E('drone', [ball(.75, sc=(1, 1, .5), u=18, v=10, col='#39427a'), torus(1.0, .12, n=24, m=6, col='#ff3df0', em=1), ball(.25, (0, 0, -.3), u=10, v=7, col='#19e3ff', em=1)], ground=False, ao=.4)
E('taxi', [loft([(-2, .8, .4, 1.0, 4), (-1.2, .9, .35, 1.1, 5), (1.2, .9, .35, 1.0, 5), (2, .8, .4, .85, 4)], col='#ffc21a'), loft([(-1.3, .6, 1.0, 1.2, 4), (-.8, .75, 1.0, 1.65, 4), (.3, .75, 1.0, 1.65, 4), (.9, .6, .95, 1.1, 4)], col='#2b3a4d'), box((.6, .3, .2), (0, -.2, 1.72), bev=.04, col='#ffffff', em=.6), *[cyl(.36, .24, (x, y, .36), (0, 90, 0), n=16, col='#22252b') for x in (-.86, .86) for y in (-1.2, 1.2)], *both(ball(.14, (.55, 1.95, .7), u=10, v=6, col='#fff6cf', em=1), box((.3, .06, .14), (.55, -1.98, .75), col='#ff2a2a', em=.8))], dist=1)
E('tyres', [torus(.42, .2, (0, 0, .2 + i * .38), n=18, m=8, col=c) for i, c in enumerate(('#23262c', '#e9edf2', '#23262c'))], dist=1)
E('arrow_sign', [*both(cyl(.09, 1.4, (1.3, 0, .7), n=7, col='#5f6b7a')), box((3.6, .14, 1.5), (0, 0, 1.9), bev=.05, col='#1b2140'), *[plate([(-.4, -.5), (0, -.5), (.4, 0), (0, .5), (-.4, .5), (0, 0)], .06, 0, (x, y, 1.9), (90, 0, 0), col='#ffd21f', em=.55) for x in (-1.1, 0, 1.1) for y in (-.1, .1)]], dist=1)
E('ramp', [plate([(-3.4, 0), (3.4, 0), (3.4, 1.25)], 1, .02, (0, 0, 0), (90, 0, 90), col='#ffb703').tr(sc=(5.6, 1, 1)), *[plate([(-.7, -.5), (0, .3), (.7, -.5), (.7, -.1), (0, .7), (-.7, -.1)], .03, 0, (x, y, .62 + y * .184 + .02), (10.4, 0, 0), col='#ff2d55', em=.4) for x in (-1.6, 0, 1.6) for y in (-2, -.3, 1.4)]], dist=1)

# ---- itens (desenho próprio)
def melon(name, c, c2, stripe, long=1.0, extra=()):
    """Melão com gomos: cores alternadas, talo e folha."""
    ps = []; n = 12
    for i in range(n):
        p = ball(.60, u=48, v=22, col=c if i % 2 else c2, ang=70)
        def sec(f):
            m = f.calc_center_median()
            return int((math.atan2(m.y, m.x) % 6.28318) / (6.28318 / n)) % n
        bmesh.ops.delete(p.bm, geom=[f for f in p.bm.faces if sec(f) != i], context='FACES')
        for v in p.bm.verts:
            a = math.atan2(v.co.y, v.co.x); g = 1 + .045 * abs(math.sin(a * n / 2)) * (1 - abs(v.co.z) / .62)
            w = .13 * math.sin(v.co.z * 13) if stripe else 0   # listras onduladas
            x, y = v.co.x * g, v.co.y * g; v.co.x = x * math.cos(w) - y * math.sin(w); v.co.y = x * math.sin(w) + y * math.cos(w); v.co.z *= long
        ps.append(p)
    t = .58 * long
    ps += [tube([(0, 0, t - .03), (.02, 0, t + .10), (.09, 0, t + .20)], [.075, .05, .06], m=8, col='#6f7d2c'), plate([(0, 0), (.16, -.15), (.40, -.10), (.50, .02), (.36, .13), (.15, .14)], .03, .008, (.03, 0, t + .07), (12, -14, 25), col='#3f9a3a')]
    E(name, ps + list(extra), dist=.6, ground=False)
melon('melao_verde', '#1f7a34', '#8fd457', True)
melon('melao_amarelo', '#ffcf2e', '#f2a516', False, 1.22)
melon('melao_azul', '#1c49d8', '#4fc3ff', True, 1.0, [torus(.86, .045, (0, 0, 0), (12, 0, 0), n=30, m=6, col='#bff4ff', em=1), *[ball(.07, (math.cos(a) * .86, math.sin(a) * .86, .18 * math.sin(a)), u=8, v=6, col='#ffffff', em=1) for a in (0, 2.1, 4.2)]])
def text3(t, size, deep, **k):
    """Letra em relevo com a fonte do jogo, de frente para -Y."""
    import os
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = t; cu.size = size; cu.extrude = deep / 2; cu.resolution_u = 2; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
    cu.font = bpy.data.fonts.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../assets/fonts/BarlowCondensed-ExtraBold.ttf'), check_existing=True)
    ob = bpy.data.objects.new('t', cu); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update()
    me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); bm = bmesh.new(); bm.from_mesh(me); bpy.data.objects.remove(ob)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); xs = [v.co.x for v in bm.verts]; ys = [v.co.y for v in bm.verts]
    bmesh.ops.translate(bm, verts=bm.verts, vec=(-(min(xs) + max(xs)) / 2, -(min(ys) + max(ys)) / 2, 0)); return P(bm, **k).tr(rot=(90, 0, 0))
def blob(r, seed, z, h, col, n=40):
    rnd = random.Random(seed); f = [(rnd.uniform(.04, .13), rnd.randint(2, 6), rnd.uniform(0, 6)) for _ in range(4)]
    rad = lambda a: r * (1 + sum(q * math.sin(k * a + p) for q, k, p in f))
    return plate([(math.cos(a) * rad(a), math.sin(a) * rad(a)) for a in np.arange(n) * 6.28318 / n], h, 0, (0, 0, z), col=col, ang=60)
# poça no chão: mancha escura com reflexos coloridos
E('oleo', [blob(1.78, 5, .02, .04, '#7a4dff', 48), blob(1.66, 5, .045, .02, '#06060b', 48), blob(1.20, 9, .066, .02, '#5a22c9').tr((.10, .06, 0)), blob(1.02, 9, .084, .02, '#0fb5a6').tr((.10, .06, 0)), blob(.80, 9, .102, .02, '#f2b21a').tr((.10, .06, 0)), blob(.62, 9, .12, .02, '#06060b').tr((.10, .06, 0)), *[blob(q, k, .03, .05, '#06060b', 16).tr((x, y, 0)) for q, k, x, y in ((.24, 2, 2.15, .5), (.18, 3, -1.95, -1.0), (.15, 4, .5, 2.15))]], ao=0, ground=False)
# lata para o ícone do item
E('lata', [box((.78, .44, 1.05), (0, 0, .55), bev=.07, col='#2b3350').grad('#4a5680'), box((.80, .46, .34), (0, 0, .50), bev=.03, col='#ffb703'), plate([(0, -.15), (.085, -.03), (.10, .05), (.05, .12), (-.05, .12), (-.10, .05), (-.085, -.03)], .05, .01, (0, -.235, .48), (-90, 0, 0), col='#12131c'), cyl(.10, .16, (-.20, 0, 1.14), n=14, bev=.02, col='#e8edf4'), tube([(-.02, 0, 1.06), (.02, 0, 1.24), (.30, 0, 1.24), (.34, 0, 1.06)], .045, m=8, col='#e8edf4'), blob(.72, 7, .0, .06, '#0b0b12').tr((.12, -.20, 0), sc=(1, .7, 1))], dist=.5, ground=False)
E('bomba', [ball(.55, (0, 0, .55), u=22, v=14, col='#232a3d').grad('#46506e'), cyl(.2, .16, (0, 0, 1.12), n=14, bev=.02, col='#aeb8c8'), tube([(0, 0, 1.18), (.05, 0, 1.36), (.18, 0, 1.46), (.32, 0, 1.44)], .035, m=6, col='#e9d8a6'), ico(.11, (.34, 0, 1.44), sub=1, col='#ff9a1f', em=1), text3('$', .74, .08).tr((0, -.54, .55)).paint('#ff3b4e', .4)], dist=.6)
E('raio', [plate([(-.10, .75), (.38, .75), (.10, .18), (.40, .18), (-.30, -.80), (-.06, -.08), (-.38, -.08)], .24, .05, (0, 0, .8), (90, 0, 0), col='#ffd21f', em=.35).grad('#fff27a')], ao=.3, ground=False)
E('turbo', [cyl(.30, .95, (0, 0, .75), n=20, bev=.06, col='#ff6a1a').grad('#ffb02e'), ball(.3, (0, 0, 1.2), sc=(1, 1, .7), u=20, v=10, col='#e8edf4'), cyl(.09, .2, (0, 0, 1.46), n=10, col='#8b95a5'), torus(.31, .04, (0, 0, .5), n=20, m=6, col='#ffffff'), lathe([(.12, .30), (.27, .02), (.2, .04)], 16, col='#3a4252'), cyl(.12, .30, (0, 0, .0), r2=.22, n=12, col='#59d8ff', em=1)], dist=.6, ground=False)
E('mega', [*[q for x in (-.34, .34) for q in (cyl(.26, .95, (x, 0, .75), n=18, bev=.06, col='#7a2cff').grad('#e04bff'), ball(.26, (x, 0, 1.2), sc=(1, 1, .7), u=18, v=10, col='#ffe27a'), lathe([(.1, .30), (.24, .02), (.18, .04)], 14, col='#3a4252').tr((x, 0, 0)), cyl(.10, .4, (x, 0, -.06), r2=.2, n=12, col='#ff7ae0', em=1))], box((.5, .3, .3), (0, 0, .8), bev=.05, col='#e8edf4')], dist=.6, ground=False)
E('escudo', [plate([(0, -.85), (.42, -.5), (.62, .1), (.60, .62), (0, .82), (-.60, .62), (-.62, .1), (-.42, -.5)], .18, .05, (0, 0, .85), (90, 0, 0), col='#e8f1fa'), plate([(0, -.70), (.34, -.42), (.50, .1), (.48, .52), (0, .68), (-.48, .52), (-.50, .1), (-.34, -.42)], .26, .04, (0, 0, .85), (90, 0, 0), col='#1a86ff').grad('#35e0ff'), plate([(-.04, .46), (.24, .46), (.06, .10), (.26, .10), (-.18, -.52), (-.03, -.04), (-.24, -.04)], .34, .02, (0, 0, .85), (90, 0, 0), col='#ffffff', em=.3)], dist=.5, ground=False)
E('ima', [tube([(-.44, 0, 1.3), (-.44, 0, .72)] + [(math.cos(a) * .44, 0, .72 + math.sin(a) * .44) for a in np.linspace(math.pi, 2 * math.pi, 12)][1:-1] + [(.44, 0, .72), (.44, 0, 1.3)], .19, m=12, col='#e5202e'), *both(cyl(.195, .3, (.44, 0, 1.4), n=12, bev=.02, col='#eef2f7')), *[torus(.2 + i * .13, .025, (0, 0, 1.68), (90, 0, 0), arc=180, n=12, m=5, col='#ffe14d', em=1) for i in range(3)]], dist=.6, ground=False)
E('moeda', [cyl(.52, .13, (0, 0, 0), (90, 0, 0), n=16, bev=.035, seg=1, col='#ffb300'), torus(.42, .035, (0, -.07, 0), (90, 0, 0), n=16, m=3, col='#ffe066'), torus(.42, .035, (0, .07, 0), (90, 0, 0), n=16, m=3, col='#ffe066'), *[text3('$', .80, .05, col='#fff3b0', ang=30).tr((0, -.08, 0)).tr(rot=(0, 0, a)) for a in (0, 180)]], ao=.3, ground=False)
E('caixa', [ico(.95, sub=0, ang=5, col='#19d3ff', em=.5).grad('#b14dff')], ao=0, ground=False)
E('caixa_aro', [tube([a, b], .045, m=5, col='#ffffff', em=.7) for a, b in (lambda bm: [(e.verts[0].co.copy() * 1.0, e.verts[1].co.copy() * 1.0) for e in bm.edges])(ico(.97, sub=0).bm)] + [ball(.30, u=14, v=10, col='#ffd21f', em=.8), torus(.44, .05, rot=(70, 0, 20), n=20, m=6, col='#ffffff', em=.8)], ao=0, ground=False)
E('podium', [box((3.4, 3.4, 2.4), (0, 0, 1.2), bev=.12, col='#ffc21a'), box((3.4, 3.4, 1.6), (-3.6, 0, .8), bev=.12, col='#c3ccd8'), box((3.4, 3.4, 1.0), (3.6, 0, .5), bev=.12, col='#d08a4a'), box((13, 6, .3), (0, 0, .1), bev=.1, col='#24306b')], dist=2)
