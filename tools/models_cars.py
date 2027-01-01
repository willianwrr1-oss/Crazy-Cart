"""Carros, pilotos, rodas, aerofólios e para-choques do Kart Racer."""
from kit3d import *
D = dict(mat='dark'); C = dict(mat='chrome'); A = dict(mat='accent'); PT = dict(mat='paint'); G = dict(mat='glass')
LF = dict(mat='light_f'); LR = dict(mat='light_r'); GL = dict(mat='glow')

def fender(x, y, r, w, mat='paint', arc=165, lift=0.0, t=.07, tilt=0):
    """Para-lama: casca curva acima da roda."""
    bm = bmesh.new(); n = 14; prof = [(-1, -.05), (-.96, .5), (-.75, .88), (0, 1.0), (.75, .88), (.96, .5), (1, -.05)]; rows = []
    for i in range(n + 1):
        a = R(90 - arc / 2 + arc * i / n) + R(tilt); row = []
        for px, pz in prof:
            rr = r + lift + t + (pz - 1) * .16
            row.append(bm.verts.new((px * w / 2, math.cos(a) * rr, math.sin(a) * rr)))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        for j in range(len(prof) - 1): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.045)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return P(bm, mat=mat, ang=50).tr((x, y, r))
def both(*ps):
    o = []
    for p in ps: o += [p, p.mir()]
    return o
def cockpit(y, z, w=.46, l=.62):
    """Cavidade escura, borda, banco, volante e para-brisa."""
    return [ball(1, (0, y, z), sc=(w, l, .10), mat='dark'), torus(1, .09, (0, y, z + .05), sc=(w, l, .7), n=28, **D),
            box((.62, .16, .62), (0, y - .50, z + .26), (-14, 0, 0), bev=.07, **D), box((.44, .10, .46), (0, y - .43, z + .27), (-14, 0, 0), bev=.05, **A),
            torus(.17, .028, (0, y + .40, z + .30), (62, 0, 0), n=18, m=8, **D), cyl(.03, .3, (0, y + .5, z + .2), (62, 0, 0), n=8, **C)]
def shield(y, z, w=.5, h=.26, lean=-38):
    bm = bmesh.new(); rows = []
    for t in (0, .5, 1):
        rows.append([bm.verts.new((math.sin(a) * w * (1 - .12 * t), (math.cos(a) - 1) * w * .75 - t * h * math.tan(R(-lean)) * .7, t * h * (1 - .25 * abs(math.sin(a))))) for a in np.linspace(-1.25, 1.25, 13)])
    for a, b in zip(rows, rows[1:]):
        for j in range(12): bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.02); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return P(bm, ang=70, **G).tr((0, y, z))
def lamp(x, y, z, r=.11, sc=(1, .5, 1), mat='light_f'):
    return [ball(r, (x, y, z), sc=sc, mat=mat, u=14, v=8), torus(r * 1.05, .02, (x, y - .01 * (1 if mat == 'light_f' else -1), z), (90, 0, 0), n=16, m=6, **C)]
def pipe(x, y, z, r=.065, l=.4, up=0):
    d = R(up); return [cyl(r, l, (x, y - l / 2 * math.cos(d), z + l / 2 * math.sin(d)), (90 - up, 0, 0), n=14, bev=.012, **C), cyl(r * .72, .02, (x, y - l * math.cos(d) - .004, z + l * math.sin(d)), (90 - up, 0, 0), n=12, **D)]
def mirror(x, y, z):
    return both(tube([(x - .13, y, z - .08), (x, y, z)], .018, m=6, **D), ball(.075, (x + .04, y, z + .01), sc=(1, .55, .7), u=12, v=8, **PT))

CARS = {}
def car(key, parts, **a):
    """a: rodas (dx, y, raio, largura), assento, aerofólio, bico, escapes."""
    emit('car_' + key, parts, dist=.9); CARS[key] = a

# 1 Faísca: roadster equilibrado
car('faisca', [loft([(-1.55, .40, .34, .62, 3), (-1.35, .62, .24, .74, 3), (-.8, .74, .2, .80, 3.4), (0, .70, .18, .70, 3.6), (.7, .66, .19, .66, 3.4), (1.25, .54, .22, .58, 3), (1.6, .36, .27, .46, 2.6)], **PT),
    box((1.32, 2.2, .1), (0, -.05, .2), bev=.04, **D), *cockpit(-.35, .74), shield(.38, .70),
    *both(fender(.80, 1.02, .34, .40), fender(.82, -1.02, .38, .46), *lamp(.33, 1.44, .46, .10), box((.10, 1.0, .16), (.74, 0, .30), bev=.04, **A), box((.2, .06, .07), (.4, -1.53, .58), bev=.02, **LR)),
    plate([(-.16, -.5), (.16, -.5), (.10, .42), (-.10, .42)], .05, .02, (0, .95, .655), (-9, 0, 0), **A), *mirror(.62, .35, .86), *both(*pipe(.2, -1.45, .34)), box((.5, .07, .14), (0, 1.60, .36), bev=.03, **D)],
    wheels=[[.80, 1.02, .34, .30], [.82, -1.02, .38, .36]], seat=[0, -.42, .76], wing=[0, -1.42, .74], nose=[0, 1.62, .26], ex=[[.2, -1.86, .34], [-.2, -1.86, .34]])

# 2 Zangão: leve, redondo, muito ágil
car('zangao', [ball(1, (0, -.95, .56), sc=(.62, .74, .44), u=28, v=16, **PT), ball(1, (0, .72, .47), sc=(.56, .92, .31), u=28, v=16, **PT), box((.9, 1.9, .24), (0, -.1, .32), bev=.1, seg=3, **PT),
    *[torus(1, .035, (0, y, .56), (90, 0, 0), sc=(s, s * .71, 1), n=30, m=6, **D) for y, s in ((-.75, .60), (-1.02, .625), (-1.28, .56))],
    *cockpit(-.25, .62, .42, .54), shield(.36, .60, .42, .24),
    *both(fender(.72, .90, .31, .34, 'accent'), fender(.76, -.98, .35, .40, 'accent'), *lamp(.26, 1.46, .52, .13, (1, .6, 1)), ball(1, (.44, -1.0, .98), (0, 32, 24), (.09, .42, .26), u=14, v=8, **G), box((.16, .05, .1), (.28, -1.60, .60), bev=.02, **LR)),
    ball(.09, (0, 1.63, .44), **D), *pipe(0, -1.55, .36, .09, .3, 10), box((1.0, 2.1, .08), (0, -.1, .19), bev=.03, **D)],
    wheels=[[.72, .90, .31, .26], [.76, -.98, .35, .32]], seat=[0, -.32, .64], wing=[0, -1.38, .92], nose=[0, 1.60, .24], ex=[[0, -1.86, .41]])

# 3 Rolo: pesado e resistente
car('rolo', [box((1.24, 1.5, .62), (0, .78, .66), bev=.13, seg=3, taper=.9, **PT), box((1.36, 1.35, .44), (0, -.95, .56), bev=.12, seg=3, **PT), box((1.18, 3.0, .22), (0, 0, .34), bev=.06, **D),
    *cockpit(-.32, .80, .50, .58), shield(.28, .94, .54, .24), box((.94, .10, .42), (0, 1.55, .64), bev=.05, **C), *[box((.05, .06, .34), (x, 1.61, .64), bev=.015, **D) for x in np.linspace(-.36, .36, 7)],
    *both(fender(.88, 1.0, .44, .46, lift=.02, t=.09), fender(.90, -1.0, .47, .54, lift=.02, t=.09), *lamp(.50, 1.54, .82, .12), *[p for p in pipe(.70, -.42, .86, .075, .55, 62)], box((.22, .06, .13), (.46, -1.63, .62), bev=.02, **LR), box((.14, 1.1, .12), (.78, 0, .34), bev=.04, **C)),
    box((.42, .52, .20), (0, .86, 1.02), bev=.06, **D), *[cyl(.075, .16, (x, y, 1.16), n=12, bev=.015, **C) for x in (-.1, .1) for y in (.72, .98)],
    tube([(-.50, -.98, .7), (-.46, -.92, 1.50), (0, -.92, 1.58), (.46, -.92, 1.50), (.50, -.98, .7)], .05, **A)],
    wheels=[[.88, 1.0, .44, .38], [.90, -1.0, .47, .46]], seat=[0, -.40, .82], wing=[0, -1.44, .80], nose=[0, 1.68, .34], ex=[[.7, -.72, 1.42], [-.7, -.72, 1.42]])

# 4 Flecha: bico longo, rodas expostas, muita velocidade
car('flecha', [loft([(-1.6, .20, .30, .72, 2.6), (-1.2, .34, .24, .92, 2.4), (-.7, .46, .20, .84, 2.8), (0, .46, .18, .66, 3), (.7, .32, .22, .56, 2.8), (1.4, .19, .26, .44, 2.4), (2.0, .10, .27, .37, 2.2)], n=22, **PT),
    *cockpit(-.28, .68, .36, .56), shield(.30, .63, .34, .16), *both(loft([(-1.0, .20, .24, .60, 3), (-.5, .27, .20, .60, 3.4), (.15, .22, .24, .58, 3)], **PT).tr((.56, 0, 0)), box((.32, .04, .26), (.57, .165, .41), bev=.03, **D),
        *[tube([(.25, y, z), (.72, 1.2, z2)], .025, m=6, **D) for y, z, z2 in ((1.05, .42, .44), (1.4, .38, .40), (1.05, .28, .28))], *[tube([(.3, y, z), (.74, -1.18, z2)], .03, m=6, **D) for y, z, z2 in ((-1.0, .5, .46), (-1.4, .46, .42), (-1.2, .3, .3))],
        plate([(0, -.2), (.86, -.26), (.90, .02), (.1, .16)], .035, .01, (0, 1.86, .22), **A), box((.03, .36, .2), (.90, 1.75, .28), bev=.01, **PT), box((.05, .04, .1), (.1, -1.62, .55), bev=.01, **LR), *lamp(.10, 1.93, .36, .035)),
    box((.2, .4, .24), (0, -.92, 1.02), bev=.08, **PT), box((.13, .03, .15), (0, -.71, 1.03), bev=.02, **D), *mirror(.52, .30, .82), box((1.5, 1.5, .04), (0, -.45, .17), bev=.015, **D), *pipe(0, -1.55, .52, .09, .26)],
    wheels=[[.84, 1.2, .36, .30], [.86, -1.18, .40, .42]], seat=[0, -.36, .66], wing=[0, -1.62, .74], nose=[0, 1.98, .20], ex=[[0, -1.84, .52]])

# 5 Duna: bugue alto, gaiola tubular
cage = lambda x: tube([(x, .55, .66), (x * .86, .18, 1.42), (x * .84, -.72, 1.50), (x * .9, -1.45, .78)], .042, **A)
car('duna', [loft([(-1.45, .44, .44, .76, 4), (-.8, .56, .38, .74, 4), (0, .58, .36, .68, 4), (.7, .50, .40, .72, 3.4), (1.30, .32, .48, .66, 3)], **PT), box((1.0, 2.4, .12), (0, -.1, .36), bev=.04, **D),
    *cockpit(-.35, .72, .46, .58), *both(cage(.54), *[tube([(.35, y, .48), (.80, y2, .44)], .035, m=6, **D) for y, y2 in ((1.2, 1.05), (.8, 1.05), (-.8, -1.05), (-1.25, -1.05))],
        tube([(.46, .9, .82), (.74, 1.05, .52)], .06, m=10, **C), tube([(.50, -.95, .95), (.76, -1.05, .55)], .06, m=10, **C), *lamp(.22, 1.30, .60, .09), *lamp(.30, .22, 1.50, .085), *lamp(.10, .22, 1.50, .085), fender(.92, 1.05, .46, .38, arc=95, lift=.06, tilt=-8), fender(.92, -1.05, .50, .44, arc=95, lift=.06, tilt=8), box((.12, .05, .12), (.32, -1.48, .62), bev=.02, **LR)),
    tube([(-.464, .18, 1.42), (.464, .18, 1.42)], .042, **A), tube([(-.454, -.72, 1.5), (.454, -.72, 1.5)], .042, **A), torus(.30, .11, (0, -1.42, .98), (68, 0, 0), n=20, m=10, **D), cyl(.2, .1, (0, -1.42, .98), (68, 0, 0), n=16, bev=.02, **C), *both(*pipe(.38, -1.35, .52, .055, .35, 15))],
    wheels=[[.92, 1.05, .46, .34], [.92, -1.05, .50, .42]], seat=[0, -.42, .74], wing=[0, -1.30, 1.30], nose=[0, 1.36, .40], ex=[[.38, -1.72, .62], [-.38, -1.72, .62]])

# 6 Cometa: cunha futurista
car('cometa', [loft([(-1.6, .62, .30, .66, 5), (-1.0, .78, .22, .78, 5), (-.2, .74, .18, .66, 5), (.7, .62, .18, .50, 5), (1.5, .46, .20, .34, 5), (1.8, .40, .22, .28, 5)], n=20, sub=0, ang=28, **PT),
    *cockpit(-.30, .68, .42, .60), shield(.44, .60, .46, .22, -50),
    *both(fender(.80, 1.05, .34, .34, t=.06), fender(.84, -1.05, .38, .42, t=.07), plate([(0, 0), (.5, 0), (.72, .52), (.52, .52)], .05, .015, (.62, -1.66, .72), (90, 0, -90), **A), box((.42, .05, .035), (.32, 1.77, .285), (0, 0, -8), bev=.01, **LF), box((.03, 1.3, .05), (.76, 0, .40), bev=.01, **GL),
        lathe([(.12, 0), (.17, .05), (.15, .3), (.10, .32), (.10, .1)], 18, mat='chrome').tr((.30, -1.55, .46), (90, 0, 0)), cyl(.10, .02, (.30, -1.72, .46), (90, 0, 0), n=16, **GL), box((.5, .04, .04), (.34, -1.60, .64), bev=.01, **LR)),
    box((1.34, 2.4, .06), (0, 0, .18), bev=.02, **D), plate([(-.28, -.4), (.28, -.4), (.16, .42), (-.16, .42)], .04, .015, (0, 1.05, .475), (-13, 0, 0), **A)],
    wheels=[[.80, 1.05, .34, .30], [.84, -1.05, .38, .38]], seat=[0, -.38, .70], wing=[0, -1.45, .76], nose=[0, 1.80, .20], ex=[[.3, -1.86, .46], [-.3, -1.86, .46]])

# 7 Trovão: muscle com motor exposto
car('trovao', [loft([(-1.65, .58, .34, .70, 4), (-1.2, .74, .24, .82, 4), (-.4, .70, .20, .76, 4), (.4, .68, .20, .74, 4), (1.2, .66, .24, .72, 4), (1.62, .60, .30, .64, 4)], **PT),
    *cockpit(-.50, .78, .46, .56), shield(.16, .76, .50, .24), box((.44, .62, .2), (0, .78, .84), bev=.05, **D), box((.34, .46, .16), (0, .80, 1.0), bev=.06, **C), box((.30, .05, .12), (0, 1.04, 1.02), bev=.02, **D),
    *both(*[tube([(.22, y, .86), (.40, y, .92), (.60, y - .06, .78), (.74, y - .1, .5)], .04, m=8, **C) for y in (.60, .78, .96)], fender(.80, 1.08, .37, .38), fender(.84, -1.08, .44, .52, t=.09), *lamp(.44, 1.60, .52, .10), *lamp(.22, 1.62, .52, .075), box((.36, .05, .10), (.34, -1.67, .56), bev=.02, **LR), *pipe(.76, -.1, .28, .07, .62), box((.05, 1.2, .10), (.74, -.1, .44), bev=.02, **A)),
    box((1.0, .06, .18), (0, 1.63, .40), bev=.04, **D), box((1.3, 2.7, .1), (0, 0, .22), bev=.03, **D)],
    wheels=[[.80, 1.08, .37, .32], [.84, -1.08, .44, .48]], seat=[0, -.57, .80], wing=[0, -1.50, .84], nose=[0, 1.68, .30], ex=[[.76, -.74, .28], [-.76, -.74, .28]])

# 8 Imperador: hipercarro largo
car('imperador', [loft([(-1.7, .66, .36, .74, 4), (-1.2, .84, .26, .88, 3.4), (-.6, .80, .20, .86, 3.4), (.1, .70, .18, .70, 3.8), (.8, .74, .19, .60, 3.6), (1.4, .66, .20, .48, 3.4), (1.82, .46, .22, .36, 3)], n=24, **PT),
    *cockpit(-.35, .74, .44, .60), shield(.42, .67, .48, .24, -48),
    *both(fender(.86, 1.12, .37, .36, t=.05), fender(.90, -1.10, .42, .46, t=.06), box((.10, .6, .30), (.80, -.42, .52), (0, 0, -8), bev=.04, **D), plate([(0, 0), (.95, 0), (.75, .30), (.25, .24)], .045, .015, (.42, -1.55, .84), (90, 0, 90), **PT), plate([(-.2, 0), (.16, .06), (.20, .11), (-.16, .08)], .06, .01, (.50, 1.60, .42), (40, 0, -16), **LF), box((.26, .08, .16), (.44, 1.70, .28), bev=.03, **D),
        *[box((.02, .4, .20), (x, -1.62, .30), bev=.005, **D) for x in (.15, .35, .55)], plate([(0, 0), (.5, -.12), (.5, -.06), (0, .06)], .04, .01, (.10, -1.72, .62), (90, 0, 0), **LR), *pipe(.12, -1.6, .47, .07, .18)),
    box((1.5, 2.9, .06), (0, 0, .19), bev=.02, **A), box((.24, .9, .10), (0, -1.05, .90), bev=.05, **D), plate([(-.10, -.5), (.10, -.5), (.05, .5), (-.05, .5)], .03, .01, (0, 1.15, .575), (-11, 0, 0), **A), *mirror(.70, .45, .84)],
    wheels=[[.86, 1.12, .37, .34], [.90, -1.10, .42, .46]], seat=[0, -.42, .76], wing=[0, -1.52, .88], nose=[0, 1.84, .20], ex=[[.12, -1.82, .47], [-.12, -1.82, .47]])

# Rodas: raio 1, largura 1 (escaladas no jogo). Pneu à parte do aro.
def tyre(kind):
    w = .5; prof = [(.62, -w * .86), (.80, -w), (.93, -w * .92), (1.0, -w * .66), (1.0, w * .66), (.93, w * .92), (.80, w), (.62, w * .86)]
    ps = [lathe(prof + prof[:1], 36, caps=False, mat='tyre', ang=35)]
    if kind == 'terra': ps += [box((.2, .11, .46), (math.cos(a) * .99, math.sin(a) * .99, z), (0, 0, math.degrees(a)), bev=.02, seg=1, mat='tyre') for i in range(18) for z, a in ((.24, R(20 * i)), (-.24, R(20 * i + 10)))]
    if kind == 'gelo': ps += [cyl(.022, .1, (math.cos(a) * 1.0, math.sin(a) * 1.0, z), (90, 0, math.degrees(a) + 90), n=6, mat='chrome') for i in range(16) for z, a in ((.2, R(22.5 * i)), (-.2, R(22.5 * i + 11)))]
    if kind == 'chuva': ps += [torus(1.0, .02, (0, 0, z), n=36, m=4, **D) for z in (-.2, 0, .2)]
    emit('tyre_' + kind, [p.tr(rot=(0, 90, 0)) for p in ps], dist=.5, ground=False)
for k in ('liso', 'chuva', 'terra', 'gelo'): tyre(k)
def rim(name, ps):
    base = [lathe([(.60, .40), (.66, .44), (.66, -.44), (.60, -.40), (.02, -.40)], 28, caps=False, mat='rim'), lathe([(.60, .40), (.57, .10), (.02, .08)], 28, caps=False, mat='dark'), cyl(.13, .12, (0, 0, .30), n=16, bev=.03, **C)]
    a = []
    for p in base + ps: a.append(p.tr(rot=(0, 90, 0)))
    emit('rim_' + name, a, dist=.5, ground=False)
spoke = lambda n, f: [f().tr(rot=(0, 0, 360 * i / n)) for i in range(n)]
rim('classica', spoke(5, lambda: box((.52, .17, .10), (.34, 0, .27), bev=.03, mat='rim')))
rim('raiada', spoke(12, lambda: box((.54, .05, .07), (.34, 0, .27), bev=.015, seg=1, mat='rim')))
rim('estrela', spoke(6, lambda: plate([(.05, -.13), (.60, -.04), (.60, .04), (.05, .13)], .10, .02, (0, 0, .28), mat='rim')))
rim('turbina', spoke(9, lambda: box((.50, .13, .05), (.35, 0, .27), (28, 0, 14), bev=.015, seg=1, mat='rim')))
rim('blindada', [cyl(.56, .08, (0, 0, .28), n=28, bev=.03, mat='rim')] + spoke(8, lambda: cyl(.05, .05, (.44, 0, .33), n=10, bev=.01, **C)))
rim('neon', spoke(3, lambda: box((.50, .22, .08), (.33, 0, .27), bev=.03, mat='rim')) + [torus(.50, .035, (0, 0, .32), n=28, m=6, **GL)])

# Aerofólios (origem no ponto de fixação traseiro)
def foil(w, y, z, c=.34, a=-10, mat='paint'):
    return box((w, c, .045), (0, y, z), (a, 0, 0), bev=.018, mat=mat)
ends = lambda w, y, z, h=.26, l=.46, mat='accent': both(plate([(-l / 2, -h / 2), (l / 2, -h / 2), (l / 2 - .06, h / 2), (-l / 2, h / 2)], .035, .01, (w / 2, y, z), (90, 0, 90), mat=mat))
emit('wing_pato', [loft([(-.16, .60, .0, .16, 3), (.05, .60, .0, .07, 3)], sub=0, **PT)], dist=.4, ground=False)
emit('wing_esporte', [foil(1.36, -.1, .34), *ends(1.36, -.1, .34, .2, .36), *both(box((.05, .16, .34), (.42, -.06, .16), (12, 0, 0), bev=.015, **D))], dist=.6, ground=False)
emit('wing_gt', [foil(1.62, -.16, .62, .40), foil(1.62, -.32, .74, .16, -26, 'accent'), *ends(1.62, -.18, .64, .40, .54), *both(box((.045, .20, .62), (.36, -.06, .30), (10, 0, 0), bev=.012, **D))], dist=.7, ground=False)
emit('wing_duplo', [foil(1.40, -.12, .30, .34, -8, 'accent'), foil(1.40, -.12, .66, .34, -14), *ends(1.40, -.12, .46, .62, .48, 'paint'), *both(box((.05, .16, .34), (.34, -.06, .14), bev=.012, **D))], dist=.7, ground=False)
emit('wing_asa', [*both(plate([(0, -.16), (.80, -.42), (.98, -.38), (.46, .10), (0, .20)], .05, .015, (0, -.08, .30), (0, -24, 0), **PT), tube([(.78, -.48, .67), (.96, -.45, .75)], .025, m=6, **GL)), box((.10, .24, .30), (0, -.06, .14), bev=.03, **D)], dist=.6, ground=False)
# Para-choques
emit('bump_esporte', [plate([(-.62, -.12), (.62, -.12), (.46, .14), (-.46, .14)], .05, .015, (0, .02, 0), **A), *both(box((.04, .24, .16), (.58, -.02, .06), bev=.01, **D))], dist=.4, ground=False)
emit('bump_tubo', [tube([(-.56, -.16, .10), (-.50, .10, .12), (0, .16, .12), (.50, .10, .12), (.56, -.16, .10)], .045, **C), tube([(-.40, .08, .28), (0, .14, .30), (.40, .08, .28)], .035, **C), *both(tube([(.30, .12, .12), (.30, .10, .28)], .03, **C))], dist=.4, ground=False)
emit('bump_dentes', [box((1.0, .14, .16), (0, .02, .06), bev=.04, **D), *[cyl(.055, .26, (x, .18, .07), (-90, 0, 0), r2=.004, n=10, **C) for x in np.linspace(-.42, .42, 7)]], dist=.4, ground=False)
emit('bump_lamina', [plate([(-.74, -.2), (.74, -.2), (.70, -.02), (.2, .12), (-.2, .12), (-.70, -.02)], .035, .01, (0, .04, -.02), **D), *both(plate([(-.12, 0), (.16, 0), (.05, .22), (-.12, .22)], .03, .01, (.72, -.04, .02), (90, 0, 90), **A), box((.4, .03, .025), (.30, .125, .03), (0, 0, -12), bev=.008, **GL))], dist=.4, ground=False)

# Pilotos: corpo, capacete e enfeites
emit('driver', [ball(1, (0, 0, .17), sc=(.25, .19, .27), mat='suit', u=20, v=12),
    *both(tube([(.21, .02, .30), (.31, .16, .20), (.24, .36, .18), (.14, .50, .20)], [.085, .075, .065, .06], mat='suit'), ball(.082, (.13, .53, .21), mat='accent', u=12, v=8)), torus(.13, .035, (0, .0, .42), n=16, m=8, mat='accent'), box((.10, .02, .16), (0, .185, .22), bev=.01, mat='accent')], dist=.5, ground=False)
# recorta a viseira: só a faixa da frente
def visor():
    p = ball(.296, (0, 0, .26), sc=(1, 1.09, 1.0), u=36, v=26, mat='glass')
    bmesh.ops.delete(p.bm, geom=[f for f in p.bm.faces if not (f.calc_center_median().y > .06 and .165 < f.calc_center_median().z < .385)], context='FACES')
    bmesh.ops.solidify(p.bm, geom=p.bm.faces[:], thickness=-.014); return p
emit('helmet', [ball(.29, (0, 0, .26), sc=(1, 1.08, 1.0), u=30, v=20, mat='helm'), torus(.215, .035, (0, .02, .055), n=24, m=8, **D), visor(), tube([(0, -.30, .32), (0, -.22, .47), (0, -.02, .558), (0, .16, .50), (0, .23, .42)], [.02, .03, .034, .03, .015], mat='accent')], ao=.8, dist=.4, ground=False)
H = dict(ao=.9, dist=.3, ground=False)
emit('orn_gato', both(cyl(.10, .20, (.16, 0, .56), (0, 22, 0), r2=.01, n=4, bev=0, mat='helm'), cyl(.06, .14, (.165, .035, .55), (0, 22, 0), r2=.01, n=4, mat='accent')), **H)
emit('orn_moicano', [box((.055, .13, .22 - abs(i - 2) * .035), (0, -.24 + i * .115, .60 - abs(i - 2.2) ** 2 * .035), (28 - i * 16, 0, 0), bev=.02, mat='accent', taper=.6) for i in range(5)], **H)
emit('orn_chifres', both(tube([(.22, 0, .42), (.34, 0, .48), (.40, .03, .60), (.37, .06, .72)], [.07, .06, .04, .006], mat='accent')), **H)
emit('orn_antena', both(tube([(.10, 0, .52), (.15, -.02, .66), (.20, 0, .78)], .014, m=6, **D), ball(.05, (.20, 0, .80), u=12, v=8, **GL)), **H)
emit('orn_helice', [cyl(.02, .14, (0, 0, .60), n=8, **C), *both(box((.26, .07, .015), (.13, 0, .67), (14, 0, 0), bev=.006, mat='accent')), ball(.035, (0, 0, .68), u=10, v=8, mat='helm')], **H)
emit('orn_barbatana', [plate([(-.34, .02), (.20, .02), (-.04, .20), (-.30, .34), (-.24, .12)], .035, .012, (0, 0, .46), (90, 0, 90), mat='accent')], **H)
emit('orn_coroa', [lathe([(.19, 0), (.215, 0), (.235, .10), (.21, .10)], 20, **C).tr((0, 0, .47)), *[cyl(.045, .13, (math.cos(a) * .222, math.sin(a) * .222, .62), n=6, r2=.004, **C) for a in np.arange(0, 6.2, 6.283 / 7)], *[ball(.022, (math.cos(a) * .23, math.sin(a) * .23, .53), u=8, v=6, **GL) for a in np.arange(.4, 6.6, 6.283 / 7)]], **H)
emit('orn_coelho', both(ball(1, (.11, -.03, .74), (6, 10, 0), (.055, .035, .22), u=14, v=10, mat='helm'), ball(1, (.112, .0, .74), (6, 10, 0), (.032, .02, .17), u=12, v=8, mat='accent')), **H)
emit('orn_fones', [tube([(math.sin(a) * .325, 0, .27 + math.cos(a) * .325) for a in np.linspace(-1.5, 1.5, 15)], .028, **D), *both(cyl(.10, .07, (.33, 0, .26), (0, 90, 0), n=18, bev=.02, mat='accent'))], **H)
def cap():
    p = ball(.302, (0, 0, .26), sc=(1, 1.08, 1.0), mat='accent', u=26, v=20)
    bmesh.ops.delete(p.bm, geom=[f for f in p.bm.faces if f.calc_center_median().z < .405], context='FACES'); return p
emit('orn_bone', [cap(), box((.42, .30, .03), (0, .36, .43), (-10, 0, 0), bev=.012, mat='accent')], **H)
