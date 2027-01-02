"""Peças básicas de modelagem (bpy) e exportação para assets/models.bin."""
import bpy, bmesh, math, json, struct, zlib
import numpy as np
from mathutils import Vector, Matrix, Euler, noise
from mathutils.bvhtree import BVHTree
R = math.radians

def hexc(c):
    if isinstance(c, str):
        c = c.lstrip('#'); c = [int(c[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c)

class P:
    """Uma peça: vértices, faces, material, cor, brilho próprio e ângulo de suavização."""
    def __init__(s, bm, mat='vc', col='#ffffff', em=0.0, ang=40):
        s.bm, s.mat, s.col, s.em, s.ang = bm, mat, hexc(col), em, ang
    def tr(s, loc=(0, 0, 0), rot=(0, 0, 0), sc=1):
        sc = (sc,) * 3 if isinstance(sc, (int, float)) else sc
        m = Matrix.LocRotScale(Vector(loc), Euler([R(a) for a in rot]), Vector(sc))
        s.bm.transform(m)
        if sc[0] * sc[1] * sc[2] < 0: bmesh.ops.reverse_faces(s.bm, faces=s.bm.faces)
        return s
    def paint(s, col, em=0.0):
        s.col = hexc(col); s.em = em; return s
    def copy(s):
        return P(s.bm.copy(), s.mat, s.col, s.em, s.ang)
    def mir(s):
        return s.copy().tr(sc=(-1, 1, 1))
    def noise(s, amp, scale, seed=0):
        for v in s.bm.verts:
            v.co += noise.noise_vector(v.co * scale + Vector((seed, seed * 2.3, seed * .7))) * amp
        return s
    def grad(s, col, axis=2):
        s.col2 = hexc(col); s.axis = axis; return s

def _new(): return bmesh.new()
def box(size, loc=(0, 0, 0), rot=(0, 0, 0), bev=0.0, seg=2, taper=1.0, **k):
    bm = _new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        t = taper if v.co.z > 0 else 1
        v.co = Vector((v.co.x * size[0] * t, v.co.y * size[1] * t, v.co.z * size[2]))
    if bev: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bev, segments=seg, profile=.6, affect='EDGES')
    return P(bm, **k).tr(loc, rot)
def pane(size, loc=(0, 0, 0), **k):
    """só a face da frente (-y) de uma caixa: janelas e letreiros de prédio"""
    bm = _new(); bmesh.ops.create_cube(bm, size=1); bm.normal_update(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y > -.9], context='FACES')
    for v in bm.verts: v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return P(bm, **k).tr(loc)
def cyl(r1, h, loc=(0, 0, 0), rot=(0, 0, 0), r2=None, n=16, bev=0.0, seg=2, caps=True, **k):
    bm = _new(); r2 = r1 if r2 is None else r2
    bmesh.ops.create_cone(bm, cap_ends=caps, segments=n, radius1=r1, radius2=max(r2, 1e-4), depth=h)
    if bev:
        ed = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5]
        bmesh.ops.bevel(bm, geom=ed, offset=bev, segments=seg, profile=.5, affect='EDGES')
    return P(bm, **k).tr(loc, rot)
def ball(r, loc=(0, 0, 0), rot=(0, 0, 0), sc=1, u=20, v=12, **k):
    bm = _new(); bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=r)
    k.setdefault('ang', 80)
    return P(bm, **k).tr(sc=sc).tr(loc, rot)
def ico(r, loc=(0, 0, 0), sub=2, sc=1, rot=(0, 0, 0), **k):
    bm = _new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    return P(bm, **k).tr(sc=sc).tr(loc, rot)
def torus(r, t, loc=(0, 0, 0), rot=(0, 0, 0), n=24, m=10, arc=360, sc=1, **k):
    a = [R(arc) * i / n for i in range(n + (arc < 360))]
    return tube([(r * math.cos(x), r * math.sin(x), 0) for x in a], t, m=m, closed=arc >= 360, **k).tr(sc=sc).tr(loc, rot)
def tube(pts, rad, m=8, closed=False, **k):
    """Tubo por uma lista de pontos; rad pode ser número ou lista."""
    bm = _new(); pts = [Vector(p) for p in pts]; n = len(pts); rings = []
    rad = [rad] * n if isinstance(rad, (int, float)) else rad
    up = None
    for i, p in enumerate(pts):
        a = pts[(i - 1) % n] if closed or i else p; b = pts[(i + 1) % n] if closed or i < n - 1 else p
        d = (b - a).normalized()
        if up is None: up = d.orthogonal().normalized()
        up = (up - d * up.dot(d)).normalized(); s = d.cross(up)
        rings.append([bm.verts.new(p + (up * math.cos(6.28318 * j / m) + s * math.sin(6.28318 * j / m)) * rad[i]) for j in range(m)])
    for i in range(n if closed else n - 1):
        A, B = rings[i], rings[(i + 1) % n]
        for j in range(m): bm.faces.new((A[j], A[(j + 1) % m], B[(j + 1) % m], B[j]))
    if not closed: bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    k.setdefault('ang', 60)
    return P(bm, **k)
def loft(st, n=20, sub=1, **k):
    """st: (y, meia largura, base, topo, expoente). Corpo liso ao longo de Y."""
    bm = _new(); rings = []
    for y, w, z0, z1, e in st:
        ring = []; c, h = (z0 + z1) / 2, (z1 - z0) / 2
        for j in range(n):
            a = 2 * math.pi * (j + .5) / n; ca, sa = math.cos(a), math.sin(a)
            ring.append(bm.verts.new((w * math.copysign(abs(ca) ** (2 / e), ca), y, c + h * math.copysign(abs(sa) ** (2 / e), sa))))
        rings.append(ring)
    for A, B in zip(rings, rings[1:]):
        for j in range(n): bm.faces.new((A[j], A[(j + 1) % n], B[(j + 1) % n], B[j]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    if sub: bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True, smooth=.6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    k.setdefault('ang', 45)
    return P(bm, **k)
def plate(pts, h, bev=0.0, loc=(0, 0, 0), rot=(0, 0, 0), **k):
    """Polígono (x, y) extrudado h em Z."""
    bm = _new(); lo = [bm.verts.new((x, y, -h / 2)) for x, y in pts]; hi = [bm.verts.new((x, y, h / 2)) for x, y in pts]
    bm.faces.new(lo[::-1]); bm.faces.new(hi); n = len(pts)
    for i in range(n): bm.faces.new((lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bev: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bev, segments=2, profile=.6, affect='EDGES')
    return P(bm, **k).tr(loc, rot)
def lathe(prof, n=24, caps=True, **k):
    """prof: lista (raio, z)."""
    bm = _new(); rings = [[bm.verts.new((r * math.cos(6.28318 * j / n), r * math.sin(6.28318 * j / n), z)) for j in range(n)] for r, z in prof]
    for A, B in zip(rings, rings[1:]):
        for j in range(n): bm.faces.new((A[j], A[(j + 1) % n], B[(j + 1) % n], B[j]))
    if caps: bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return P(bm, **k)

MODELS = {}; BLOB = bytearray(); _rng = np.random.default_rng(3)
def _dirs(n):
    i = np.arange(n) + .5; ph = np.arccos(1 - 2 * i / n); th = math.pi * (1 + 5 ** .5) * i
    return [Vector(v) for v in np.stack([np.cos(th) * np.sin(ph), np.sin(th) * np.sin(ph), np.cos(ph)], 1)]
DIRS = _dirs(72)

def emit(name, parts, ao=1.0, dist=1.2, ground=True):
    """Junta as peças, calcula sombra de contato por vértice e grava."""
    data = []; allv = []; allf = []
    for p in parts:
        me = bpy.data.meshes.new('m'); bmesh.ops.triangulate(p.bm, faces=p.bm.faces); p.bm.to_mesh(me)
        for f in me.polygons: f.use_smooth = True
        me.set_sharp_from_angle(angle=R(p.ang))
        nv, nl = len(me.vertices), len(me.loops)
        co = np.empty(nv * 3, 'f'); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
        vi = np.empty(nl, 'i'); me.loops.foreach_get('vertex_index', vi)
        no = np.empty(nl * 3, 'f'); me.corner_normals.foreach_get('vector', no); no = no.reshape(-1, 3)
        base = len(allv); allv += [Vector(c) for c in co]; allf += [tuple(int(a) + base for a in vi[i:i + 3]) for i in range(0, nl, 3)]
        data.append((p, co, vi, no)); bpy.data.meshes.remove(me)
    lo = min(v.z for v in allv)
    if ground:
        b = len(allv); allv += [Vector((x, y, lo - .02)) for x, y in ((-200, -200), (200, -200), (200, 200), (-200, 200))]
        allf += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    tree = BVHTree.FromPolygons(allv, allf); groups = {}
    for p, co, vi, no in data:
        c = np.array(p.col)
        cols = np.tile(c, (len(vi), 1))
        if hasattr(p, 'col2'):
            t = co[:, p.axis]; t = (t - t.min()) / max(1e-6, np.ptp(t)); cols = c * (1 - t[vi, None]) + np.array(p.col2) * t[vi, None]
        key = np.concatenate([co[vi], no], 1).round(4); uq, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        inv = inv.reshape(-1); aov = np.ones(len(uq))
        if ao:
            for i, r in enumerate(uq):
                n = Vector(r[3:]).normalized(); o = Vector(r[:3]) + n * .012; occ = tot = 0
                for d in DIRS:
                    w = d.dot(n)
                    if w <= .05: continue
                    tot += w; h = tree.ray_cast(o, d, dist)
                    if h[0] is not None: occ += w * (1 - h[3] / dist)
                aov[i] = 1 - ao * occ / tot
        g = groups.setdefault(p.mat, [[], [], [], [], 0]); cu = cols[first]
        if p.mat == 'vc': cu = np.clip(cu, 0, 1) * (aov[:, None] * .85 + .15) if p.em == 0 else cu
        else: cu = np.stack([aov] * 3, 1)
        g[0].append(uq[:, :3]); g[1].append(uq[:, 3:]); g[2].append(np.concatenate([cu, np.full((len(uq), 1), p.em)], 1)); g[3].append(inv + g[4]); g[4] += len(uq)
    surf = []; tris = 0
    for mat, (v, n, c, ix, cnt) in groups.items():
        v = np.concatenate(v); n = np.concatenate(n); c = np.concatenate(c); ix = np.concatenate(ix).reshape(-1, 3)[:, ::-1]
        gv = np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1).astype('<f4'); gn = np.stack([n[:, 0], n[:, 2], -n[:, 1]], 1).astype('<f4')
        off = len(BLOB); BLOB.extend(gv.tobytes()); BLOB.extend(gn.tobytes()); BLOB.extend((np.clip(c, 0, 1)).astype('<f4').tobytes()); BLOB.extend(ix.astype('<i4').tobytes())
        surf.append([mat, off, cnt, ix.size]); tris += len(ix)
    MODELS[name] = surf; print(f'{name:16s} {tris:6d} tri', flush=True)

def save(path, extra=None):
    h = json.dumps({'models': MODELS, 'extra': extra or {}}).encode()
    z = zlib.compress(bytes(BLOB), 9)
    open(path, 'wb').write(struct.pack('<4sIII', b'CCM1', len(h), len(BLOB), len(z)) + h + z); print(path, len(h) + len(z))
