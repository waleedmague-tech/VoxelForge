# Storm Wyrm v2: voxel lightning dragon (stud-voxel brick pipeline, machinery from the skill's kraken_brick.py)
# Design coords in UNITS: x right, y up, z back (front = -z). The voxel grid is SC x finer than a unit (SC=2: 0.5-unit cells) for detail.
import bpy, math, os, sys
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SKILL = os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel')
sys.path.insert(0, os.path.join(SKILL, 'scripts'))
import brick_rig
OUT = os.path.join(HERE, 'out_' + os.path.splitext(os.path.basename(__file__))[0]); REN = os.path.join(OUT, 'render'); os.makedirs(REN, exist_ok=True)
ID = 'StormWyrm'
STUD_PNG = os.path.join(SKILL, 'assets', 'roblox_square_studs.png')

SC = 1.5; CS = 1.0 / SC
lo = np.array((-34.0, -2.0, -52.0)); hi = np.array((34.0, 62.0, 224.0))
n = ((hi - lo) * SC).astype(int)
cx = lo[0] + CS / 2 + CS * np.arange(n[0]); cy = lo[1] + CS / 2 + CS * np.arange(n[1]); cz = lo[2] + CS / 2 + CS * np.arange(n[2])
X, Y, Z = np.meshgrid(cx, cy, cz, indexing='ij'); AX = np.abs(X)
col = np.zeros((*n, 3), np.float32); kind = np.zeros(n, np.int8)
pid = np.zeros(n, np.int32); lvl = np.zeros(n, np.float32)

def hx(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
ND = hx('14264a'); NM = hx('1c3560'); NL = hx('2a4a80'); ST = hx('4f86c0')
PL = hx('8aa8cc'); PD = hx('5a76a0')
E = hx('f0fbff'); CB = hx('62c8ff'); CD = hx('2a7fc0')
BLACK = hx('060a14'); WHITE = hx('e8eef6'); HRN = hx('1a2a48'); HLT = hx('b8d4ee')
GLOW = {2: hx('7fd8ff'), 3: hx('f4fbff')}

def put(m, rgb, k=1, p=0, l=0.0):
    col[m] = rgb; kind[m] = k; pid[m] = p; lvl[m] = l
def sd_ell(c, r):
    px, py, pz = (X - c[0]) / r[0], (Y - c[1]) / r[1], (Z - c[2]) / r[2]
    k0 = np.sqrt(px * px + py * py + pz * pz)
    k1 = np.sqrt((px / r[0]) ** 2 + (py / r[1]) ** 2 + (pz / r[2]) ** 2) + 1e-9
    return k0 * (k0 - 1) / k1
def smin(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def box(x0, x1, y0, y1, z0, z1, sym=True):
    xx = AX if sym else X
    return (xx > x0) & (xx < x1) & (Y > y0) & (Y < y1) & (Z > z0) & (Z < z1)
def cap(a, b, ra, rb):
    a = np.array(a, float); b = np.array(b, float); ab = b - a
    mn = np.minimum(a, b) - max(ra, rb) - 1; mx = np.maximum(a, b) + max(ra, rb) + 1
    i0 = [max(0, int((mn[k] - lo[k]) * SC)) for k in range(3)]; i1 = [min(n[k], int((mx[k] - lo[k]) * SC) + 1) for k in range(3)]
    sl_ = tuple(slice(i0[k], i1[k]) for k in range(3))
    xs, ys, zs = X[sl_], Y[sl_], Z[sl_]
    t = np.clip(((xs - a[0]) * ab[0] + (ys - a[1]) * ab[1] + (zs - a[2]) * ab[2]) / (ab.dot(ab) + 1e-9), 0, 1)
    d = np.sqrt((xs - a[0] - ab[0] * t) ** 2 + (ys - a[1] - ab[1] * t) ** 2 + (zs - a[2] - ab[2] * t) ** 2)
    out = np.zeros(n, bool); out[sl_] = d <= ra + (rb - ra) * t
    return out
def chain(pts, radii):
    m = np.zeros(n, bool)
    for i in range(len(pts) - 1): m |= cap(pts[i], pts[i + 1], radii[i], radii[i + 1])
    return m
def ix(v, a): return int(round((v - lo[a]) * SC - .5))
NEXT = [10]
def newid(): NEXT[0] += 1; return NEXT[0]
def catmull(P, step=.4):
    P = np.array(P, float); P = np.vstack([P[0] * 2 - P[1], P, P[-1] * 2 - P[-2]]); out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        m = max(2, int(np.linalg.norm(p2 - p1) / step))
        for t in np.linspace(0, 1, m, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(P[-2]); return np.array(out)

# ------------------------------------------------------------------ body: a LONG slim serpent, neck then a conical spiral of coils, armour bands, belly plates, lightning cracks
neck = [(0, 34, -16), (0, 32, -10), (1, 27, -5), (3, 22, -2)]
zk = [3 + 7.0 * k for k in range(31)]
spi = [(11.0 * math.sin(2 * math.pi * (z_ - 3) / 74 + .28), 24 + 8.0 * math.sin(2 * math.pi * (z_ - 3) / 52 - .52), z_) for z_ in zk]
SPINE = neck + spi
C = catmull(SPINE, .6)
seg_len = np.linalg.norm(np.diff(C, axis=0), axis=1); S = np.concatenate([[0], np.cumsum(seg_len)]); L = S[-1]
F = S / L
R_PROF = np.interp(F, [0, .05, .15, .5, .8, 1.0], [4.2, 4.6, 4.8, 4.2, 2.8, 1.0])
T_ = np.gradient(C, axis=0); T_ /= np.linalg.norm(T_, axis=1, keepdims=True) + 1e-9
UPV = np.array((0, 1.0, 0))
N_ = UPV - T_ * (T_ @ UPV)[:, None]; N_ /= np.linalg.norm(N_, axis=1, keepdims=True) + 1e-9
B_ = np.cross(T_, N_)
bd = np.full(n, 1e9, np.float32); bi = np.zeros(n, np.int32); bt = np.zeros(n, np.float32)
for i in range(len(C) - 1):
    a = C[i]; ab = C[i + 1] - a; l2 = ab.dot(ab) + 1e-9
    r_ = max(R_PROF[i], R_PROF[i + 1]) + 2
    mn = np.minimum(C[i], C[i + 1]) - r_; mx = np.maximum(C[i], C[i + 1]) + r_
    i0 = [max(0, int((mn[k] - lo[k]) * SC)) for k in range(3)]; i1 = [min(n[k], int((mx[k] - lo[k]) * SC) + 1) for k in range(3)]
    sl_ = tuple(slice(i0[k], i1[k]) for k in range(3))
    xs, ys, zs = X[sl_], Y[sl_], Z[sl_]
    t = np.clip(((xs - a[0]) * ab[0] + (ys - a[1]) * ab[1] + (zs - a[2]) * ab[2]) / l2, 0, 1)
    dd = np.sqrt((xs - a[0] - ab[0] * t) ** 2 + (ys - a[1] - ab[1] * t) ** 2 + (zs - a[2] - ab[2] * t) ** 2)
    q = (dd - (R_PROF[i] + (R_PROF[i + 1] - R_PROF[i]) * t)).astype(np.float32)
    sbd = bd[sl_]; w = q < sbd
    sbd[w] = q[w]; sbi = bi[sl_]; sbi[w] = i; sbt = bt[sl_]; sbt[w] = t[w]
idx = np.nonzero(bd < 1.3)
bdv = bd[idx]; biv = bi[idx]; btv = bt[idx]
sv = S[biv] + seg_len[np.minimum(biv, len(seg_len) - 1)] * btv
Rv = R_PROF[biv]
cpv = C[biv] + (C[np.minimum(biv + 1, len(C) - 1)] - C[biv]) * btv[:, None]
vv = np.stack([X[idx], Y[idx], Z[idx]], -1) - cpv
TH = np.arctan2((vv * B_[biv]).sum(-1), (vv * N_[biv]).sum(-1))
bandf = sv / 2.6; bandi = np.floor(bandf).astype(int)
sw = np.where(bandi % 2 == 0, .6, 0.0) + .2 * np.sin(np.clip(bandf % 1.0, 0, 1) * np.pi)
inside = (bdv < sw) & (sv > 1.5)
shell = bdv > -1.7
side = (np.abs(TH) >= .85) & (np.abs(TH) <= 2.25)
c = np.tile(NM, (len(sv), 1))
c[side & (bandi % 2 == 0)] = NL
c[np.abs(TH) < .85] = ST
c[np.abs(TH) > 2.25] = PL
c[(np.abs(TH) > 2.25) & (np.mod(sv, 2.2) < .6)] = PD                                         # belly plate seams
def zig(s, ph, per=5.0, amp=.34):
    k = np.floor(s / per).astype(int)
    h0 = np.sin((k + ph) * 12.9898) * 43758.5453; h0 -= np.floor(h0)
    h1 = np.sin((k + 1 + ph) * 12.9898) * 43758.5453; h1 -= np.floor(h1)
    u = (s / per) - k
    return (h0 + (h1 - h0) * u - .5) * 2 * amp
crack = np.zeros(len(sv), bool)
for sd_ in (1, -1):
    thc = sd_ * 1.3 + zig(sv, 3 + sd_, 5.5)
    crack |= (np.abs(TH - thc) * Rv < .8) & (np.abs(TH) > .45)
    for sp0 in range(6, int(L) - 8, 8):
        thc = sd_ * (1.15 + .45 * ((sp0 // 8) % 2)) + (sv - sp0) * .1 * sd_
        crack |= (np.abs(sv - sp0 - 2.4) < 2.4) & (np.abs(TH - thc) * Rv < .7)
crack &= shell & (sv > 4) & (sv < L - 3)
c[crack] = CB
c[crack & (np.mod(np.floor(sv * 1.3) + (TH > 0), 4) == 0)] = E
c[(np.abs(TH) < .22) & (bdv > -1.2) & (np.mod(np.floor(sv / 1.3), 2) == 0)] = CD         # dorsal ridge
ii = tuple(a_[inside] for a_ in idx)
col[ii] = c[inside]; kind[ii] = 1; pid[ii] = 0
del bd, bi, bt, bdv, biv, btv, vv, cpv, TH, sv, Rv, bandf, bandi, sw, c, crack, side, shell, inside

# ------------------------------------------------------------------ head
HEAD = np.zeros(n, bool); JAW = np.zeros(n, bool)
HP = newid()
sk = smin(sd_ell((0, 34.6, -19.5), (6.6, 5.6, 7.2)), sd_ell((0, 32.9, -29.5), (4.1, 2.8, 8.2)), 2.8)
sk = smin(sk, sd_ell((0, 36.8, -14), (5.6, 4.5, 5.8)), 3)
band = np.floor((Z + 42) / 2.4).astype(int)
skm = sk < np.where(band % 2 == 0, .55, .05)
skm &= ~(sd_ell((0, 29.2, -26.5), (3.8, 1.55, 7.9)) < .35)
put(skm, NM, p=HP, l=2)
put(skm & (Y > 35.8) & (Z > -27), ST, p=HP, l=3)
put(skm & (Y < 31.4) & (Z < -20), NL, p=HP, l=2)
put(skm & (np.abs(X) > 4.5) & (Y > 33) & (Y < 36) & ((np.floor(Z / 1.4) + np.floor(Y / 1.4)) % 2 == 0) & (Z > -26), NL, p=HP, l=2)  # cheek scales
HEAD |= skm
mc = (AX < 3.1) & (Y > 29.9) & (Y < 31.3) & (Z > -36) & (Z < -19.5) & skm
put(mc & (Z < -22.5), BLACK, p=HP, l=2); HEAD |= mc
for zt in np.arange(-34, -24, 1.7):
    for sx in (1, -1):
        tm = box(2.0, 3.1, 29.5, 30.9, zt - .45, zt + .45) & ((X * sx) > 0)
        put(tm, WHITE, p=HP, l=4); HEAD |= tm
for sx in (1, -1):
    fm = box(2.0, 3.2, 27.6, 30.6, -35.3, -33.7) & ((X * sx) > 0)
    put(fm, WHITE, p=HP, l=5); HEAD |= fm
jw = (sd_ell((0, 28.7, -26.5), (3.6, 1.5, 7.9)) < .35) & (Z < -17.5)
put(jw, NL, p=HP + 1, l=2); put(jw & (Y < 28.3), PD, p=HP + 1, l=2)
for zt in np.arange(-33, -26, 1.9):
    for sx in (1, -1):
        tm = box(1.8, 3.0, 28.9, 30.3, zt - .45, zt + .45) & ((X * sx) > 0)
        put(tm, WHITE, p=HP + 1, l=4); jw |= tm
JAW |= jw
throat = (AX < 1.8) & (Y > 28.4) & (Y < 30.2) & (Z > -23) & (Z < -19.4)
put(throat, GLOW[2], k=2); HEAD |= throat
EY = np.zeros(n, bool)
for sx in (1, -1):
    ey = ((X * sx) > 4.7) & (np.abs(Z + 21.7) < 2.8) & (np.abs(Y - (35.5 + (Z + 21.7) * -.24)) < .95) & (sk < .6) & (sk > -2.0)
    EY |= ey
put(EY, GLOW[3], k=3); HEAD |= EY
for sx in (1, -1):
    bm = ((X * sx) > 4.3) & ((X * sx) < 7.8) & (Y > 36.3 + (Z + 21) * -.2) & (Y < 38.0 + (Z + 21) * -.2) & (Z > -25.5) & (Z < -16) & (sk < 1.9)
    put(bm, ST, p=HP, l=6); HEAD |= bm
    for k_, z_ in enumerate((-23.5, -20.0, -16.5)):                                         # brow spikes
        sp_ = chain([(5.0 * sx, 38.0 + (z_ + 21) * -.2, z_), (6.6 * sx, 40.2 - k_ * .3, z_ + 1.8), (7.4 * sx, 41.2 - k_ * .6, z_ + 3.4)], [1.0, .7, .3])
        put(sp_, HLT, p=newid(), l=8); HEAD |= sp_
nost = box(1.0, 1.9, 33.4, 34.6, -38.0, -36.0) & (sk < 1.0)
put(nost, BLACK, p=HP, l=7); HEAD |= nost
nh = chain([(0, 34.8, -35.5), (0, 37.0, -38.0), (0, 38.8, -38.6)], [1.1, .8, .3]); put(nh, HLT, p=newid(), l=8); HEAD |= nh   # nose horn
for sx in (1, -1):                                                                           # main horns + prongs
    hp = [(3.4 * sx, 38.4, -16), (5.4 * sx, 43.5, -12), (6.6 * sx, 48.5, -6), (5.4 * sx, 52.5, 0), (3.2 * sx, 54, 6.5)]
    hm = chain(hp, [2.3, 1.9, 1.4, .95, .5])
    put(hm, HLT, p=newid(), l=8); put(chain(hp[:2], [2.4, 1.9]), HRN, p=newid(), l=9); HEAD |= hm
    for pp, rr, dx in ((hp[1], .9, 2.4), (hp[2], .8, 2.2), (hp[3], .6, 1.8)):
        pm = chain([pp, (pp[0] + dx * sx, pp[1] - 1.4, pp[2] + 2.6)], [rr + .4, .35]); put(pm, HLT, p=newid(), l=8); HEAD |= pm
    for yy, zz, ln in ((32.8, -22.5, 3.2), (32.4, -25.8, 2.8), (32.0, -29.0, 2.3)):           # cheek spikes along the jaw line
        cs_ = chain([(5.2 * sx, yy, zz), (7.2 * sx, yy - .6, zz + 1.4), ((5.2 + ln * 1.6) * sx, yy - 1.2, zz + 3.0)], [1.1, .8, .3]); put(cs_, HLT, p=newid(), l=8); HEAD |= cs_
    e1 = chain([(5.4 * sx, 36.2, -16.5), (9.5 * sx, 39.5, -14.5), (13.0 * sx, 40.5, -11.5)], [1.4, 1.0, .4]); put(e1, ST, p=newid(), l=8); HEAD |= e1       # ear fins
    e2 = chain([(5.4 * sx, 34.6, -16.0), (9.8 * sx, 36.0, -13.5), (12.6 * sx, 35.8, -10.5)], [1.2, .8, .35]); put(e2, ST, p=newid(), l=8); HEAD |= e2
    e3 = chain([(9.5 * sx, 39.5, -14.5), (10.4 * sx, 36.6, -14.0)], [.6, .5]); put(e3, CB, p=newid(), l=9); HEAD |= e3
beard_m = np.zeros(n, bool)
for dx, ln in ((0, 8), (1.4, 6.5), (-1.4, 6.5)):                                             # lightning beard on the chin
    bm_ = chain([(dx, 27.6, -31), (dx * 1.3, 24.5, -29.5), (dx * 1.8, 21.5 - ln * .1, -27)], [.9, .75, .4]); put(bm_, CB, p=newid(), l=10); beard_m |= bm_
JAW |= beard_m
WK = []
WP = [((3.0, 31.8, -32.0), (7, 29.0, -34), (12, 28.5, -31), (16, 25, -25), (18.5, 19, -17), (19.5, 13, -9)),
      ((2.6, 33.8, -32.5), (6, 35.5, -36), (11, 37, -34), (15, 34.5, -28), (18, 29, -21), (19, 23, -13))]
for sx in (1, -1):
    for pts in WP:
        P = [(x * sx, y, z) for x, y, z in pts]
        Cw = catmull(P, .4)
        mk = np.zeros(n, bool)
        for i in range(len(Cw) - 1):
            f_ = i / (len(Cw) - 1)
            mk |= cap(Cw[i], Cw[i + 1], .75 - .4 * f_, .75 - .45 * (i + 1) / (len(Cw) - 1))
        put(mk, CB, p=newid(), l=10)
        WK.append((P, Cw, mk))

# ------------------------------------------------------------------ mane: tall spikes (every third one lightning-kinked), shoulder spikes
MANE = np.zeros(n, bool)
for sI in np.arange(3.0, L - 4, 2.1):
    k_ = int(np.argmin(np.abs(S - sI)))
    base = C[k_] + N_[k_] * (R_PROF[k_] - .4)
    f_ = sI / L
    ln = (3.0 + 4.4 * math.sin(math.pi * min(1.0, f_ * 1.7))) * (1.0 if f_ < .85 else (1 - f_) / .15 * .8 + .2)
    tipd = N_[k_] * ln - T_[k_] * (ln * .55)
    idx = int(sI / 2.1)
    if idx % 3 == 0:
        kink = B_[k_] * 1.4
        pts_ = [tuple(base), tuple(base + tipd * .38 + kink), tuple(base + tipd * .64 - kink * .6), tuple(base + tipd)]
        sp_ = chain(pts_, [1.5, 1.1, .8, .35])
    else:
        sp_ = chain([tuple(base), tuple(base + tipd * .55), tuple(base + tipd)], [1.45, 1.05, .45])
    put(sp_, CB if idx % 2 == 0 else CD, p=newid(), l=11)
    put(chain([tuple(base + tipd * .3), tuple(base + tipd * .95)], [.5, .3]), E, p=newid(), l=12)
    MANE |= sp_
shoulder = np.zeros(n, bool)
for sx in (1, -1):
    for z_, ln in ((-5, 4.5), (-1, 4.0)):
        k_ = int(np.argmin(np.abs(C[:24, 2] - z_)))
        base = C[k_] + B_[k_] * sx * (R_PROF[k_] - .6) + np.array((0, 1.2, 0))
        d_ = B_[k_] * sx * ln * .8 + np.array((0, ln * .7, 0)) - T_[k_] * ln * .5
        sp_ = chain([tuple(base), tuple(base + d_ * .6), tuple(base + d_)], [1.5, 1.0, .35]); put(sp_, HLT, p=newid(), l=11); shoulder |= sp_

# ------------------------------------------------------------------ legs with claws, storm pearl in the front claw, fanned tail
LEG = {}
legdefs = {'legFL': ((4.4, 22.5, -3), (9.0, 17.5, -9), 1), 'legFR': ((-4.4, 22.5, -3), (-9.0, 17.5, -9), -1)}
kH = int(len(C) * .42)
for nm_, sg_ in (('legBL', 1), ('legBR', -1)):
    a_h = tuple(C[kH] + B_[kH] * sg_ * (R_PROF[kH] - .4)); legdefs[nm_] = (a_h, (a_h[0] + sg_ * 1.2, a_h[1] - 6.0, a_h[2] - 1.0), sg_)
PEARL_C = np.array((-11.0, 16.0, -13.0))
for nm, (a_, b_, sg) in legdefs.items():
    mid = ((a_[0] + b_[0]) / 2 + sg * 1.0, (a_[1] + b_[1]) / 2 + .6, (a_[2] + b_[2]) / 2 - .8)
    big = nm.startswith('legB')
    lm = chain([a_, mid, b_], [2.9 if big else 2.2, 2.4 if big else 1.9, 1.8 if big else 1.4])
    put(lm, NM, p=newid(), l=13); put(lm & (Y > mid[1]) & (np.abs(X - a_[0]) < 3), NL, p=newid(), l=13); m_ = lm.copy()
    toes = ((-1.8, -2.2), (0, -3.0), (1.8, -2.2)) if not nm == 'legFR' else ((-1.2, -2.6), (-2.6, -1.2), (-.2, -.8))
    for dx, dz in toes:
        tip = (b_[0] + dx, b_[1] - (1.1 if not nm == 'legFR' else .2), b_[2] + dz)
        cl = chain([b_, tip], [1.1, .4]); put(cl, E, p=newid(), l=14); m_ |= cl
    spur = chain([mid, (mid[0] + sg * 1.8, mid[1] + 1.8, mid[2] + 1.6)], [1.0, .3]); put(spur, HLT, p=newid(), l=14); m_ |= spur
    LEG[nm] = m_
pearl = (np.sqrt((X - PEARL_C[0]) ** 2 + (Y - PEARL_C[1]) ** 2 + (Z - PEARL_C[2]) ** 2) < 2.7)
put(pearl, GLOW[2], k=2)
PEARLM = pearl.copy()
connect = chain([(-9.0, 17.5, -9), tuple(PEARL_C + np.array((1.6, 1.2, 1.6)))], [1.2, 1.0]); put(connect, NL, p=newid(), l=14); LEG['legFR'] |= connect
LEG['legFR'] |= PEARLM
endp = np.array(C[-1], float); tdir = C[-1] - C[-8]; tdir /= np.linalg.norm(tdir)
sdir = np.cross(tdir, UPV); sdir /= np.linalg.norm(sdir) + 1e-9
FAN = np.zeros(n, bool); TINE = {}
for k_ in range(-3, 4):                                                                      # tail fan: seven blades
    ang = k_ * .32
    d_ = tdir * math.cos(ang) + sdir * math.sin(ang) * 1.0 + UPV * (.25 - abs(k_) * .05)
    ln = 11 - abs(k_) * 1.3
    bl = chain([tuple(endp), tuple(endp + d_ * ln * .4), tuple(endp + d_ * ln)], [1.7 - abs(k_) * .12, 1.1, .35])
    put(bl, CB if k_ % 2 == 0 else CD, p=newid(), l=15)
    tp = chain([tuple(endp + d_ * ln * .72), tuple(endp + d_ * ln)], [.6, .3]); put(tp, GLOW[2], k=2)
    FAN |= bl | tp
TINE['fan'] = ([tuple(endp), tuple(endp + tdir * 11)], FAN)

# ------------------------------------------------------------------ shading + palette
solid = kind > 0
dark = np.zeros(n, bool)
for ax in range(3):
    for s in (1, -1):
        np_ = np.roll(pid, s, axis=ax); nl = np.roll(lvl, s, axis=ax)
        dark |= (pid > 0) & (np_ > 0) & (np_ != pid) & ((nl > lvl) | ((nl == lvl) & (np_ > pid)))
col[dark & (kind == 1)] *= .78
col = np.clip(col, 0, 1)
PAL = np.array([hx(h) for h in ('14264a', '1c3560', '2a4a80', '4f86c0', '8aa8cc', '5a76a0', 'f0fbff', '62c8ff', '2a7fc0', '060a14', 'e8eef6', '1a2a48', 'b8d4ee')])
sol = kind == 1
cs = col[sol]; dd = ((cs[:, None, :] - PAL[None]) ** 2).sum(-1)
col[sol] = PAL[np.argmin(dd, 1)]
print('PALETTE', len(PAL), 'colours in use:', len(np.unique(np.argmin(dd, 1))))

# ------------------------------------------------------------------ mesh
def lin(c): return np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92)
def exposed(mask, ax, s):
    nb = np.roll(solid, -s, axis=ax)
    sl_ = [slice(None)] * 3; sl_[ax] = -1 if s > 0 else 0; nb[tuple(sl_)] = False
    return mask & ~nb
def build(name, mask, with_studs):
    verts = []; faces = []; cols = []; uvs = []; nv = 0
    for ax in range(3):
        u, w = [k for k in range(3) if k != ax]
        for s in (1, -1):
            e = np.argwhere(exposed(mask, ax, s))
            if not len(e): continue
            base = lo + e * CS; off = np.zeros(3); off[ax] = CS if s > 0 else 0
            q = []; t = []
            for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)):
                dd_ = off.copy(); dd_[u] = du * CS; dd_[w] = dw * CS; q.append(base + dd_)
                t.append(np.stack([(e[:, u] + du) / 16.0, (e[:, w] + dw) / 16.0], 1))
            q = np.stack(q, 1); t = np.stack(t, 1); k = len(e)
            idx = nv + np.arange(4 * k).reshape(k, 4)
            if not ((s > 0) != (ax == 1)): idx = idx[:, ::-1]; t = t[:, ::-1]; q = q[:, ::-1]; idx = nv + np.arange(4 * k).reshape(k, 4)
            verts.append(q.reshape(-1, 3)); faces.append(idx); nv += 4 * k; uvs.append(t.reshape(-1, 2))
            cols.append(np.repeat(col[e[:, 0], e[:, 1], e[:, 2]], 4, axis=0))
    Vt = np.concatenate(verts); Cv = np.concatenate(cols); UV = np.concatenate(uvs)
    Vb = np.stack([Vt[:, 0], Vt[:, 2], Vt[:, 1]], 1)
    me = bpy.data.meshes.new(name); me.from_pydata(Vb.tolist(), [], np.concatenate(faces).tolist())
    ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
    ca.data.foreach_set('color', np.concatenate([lin(np.clip(Cv, 0, 1)), np.ones((len(Cv), 1))], 1).ravel())
    ul = me.uv_layers.new(name='UVMap')
    li = np.zeros(len(me.loops), np.int64); me.loops.foreach_get('vertex_index', li)
    ul.data.foreach_set('uv', UV[li].ravel())
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob

for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
body = build('StormWyrm', kind == 1, True)
m = bpy.data.materials.new('Brick'); m.use_nodes = True
nt = m.node_tree; bs = nt.nodes['Principled BSDF']; at = nt.nodes.new('ShaderNodeAttribute'); at.attribute_name = 'Col'
bs.inputs['Roughness'].default_value = .6
tx = nt.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(STUD_PNG); tx.interpolation = 'Linear'
tx.image.colorspace_settings.name = 'Non-Color'
mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'OVERLAY'; mx.inputs['Factor'].default_value = 1
nt.links.new(at.outputs['Color'], mx.inputs[6]); nt.links.new(tx.outputs['Color'], mx.inputs[7]); nt.links.new(mx.outputs[2], bs.inputs['Base Color'])
body.data.materials.append(m); body['glow'] = False
GL = []
for k, c_ in GLOW.items():
    if not (kind == k).any(): continue
    o = build('Glow%d' % k, kind == k, False)
    gm = bpy.data.materials.new('Glow%d' % k); gm.use_nodes = True; b2 = gm.node_tree.nodes['Principled BSDF']
    cl = (*lin(c_), 1); b2.inputs['Base Color'].default_value = cl; b2.inputs['Emission Color'].default_value = cl
    b2.inputs['Emission Strength'].default_value = 5.0; gm.diffuse_color = cl
    o.data.materials.append(gm); o.color = cl; GL.append(o)
print('VOX_OK', int((kind > 0).sum()), 'bricks', len(body.data.polygons), 'faces')

def B(x, y, z): return Vector((x, z, y))
def render_all():
    sc = bpy.context.scene
    ENG = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items.keys() else 'BLENDER_EEVEE_NEXT'
    for nm, e, rot, an in (('Sun', 2.8, (52, 0, -12), 22), ('FillL', 1.5, (62, 0, -80), 40), ('FillR', 1.7, (62, 0, 80), 40), ('Back', .9, (60, 0, 170), 40)):
        L_ = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'SUN')); sc.collection.objects.link(L_)
        L_.data.energy = e; L_.data.angle = math.radians(an); L_.rotation_euler = tuple(math.radians(v_) for v_ in rot)
    sh = sc.display.shading; sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x = sc.render.resolution_y = 900
    sc.world = sc.world or bpy.data.worlds.new('W'); sc.world.color = (.55, .62, .74)
    for attr in ('use_gtao', 'use_raytracing'):
        try: setattr(sc.eevee, attr, True)
        except Exception: pass
    me = bpy.data.meshes.new('G'); s_ = 3000
    me.from_pydata([(-s_, -s_, -.5), (s_, -s_, -.5), (s_, s_, -.5), (-s_, s_, -.5)], [], [(0, 1, 2, 3)])
    g = bpy.data.objects.new('Ground', me); sc.collection.objects.link(g)
    gm = bpy.data.materials.new('Gnd'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.12, .15, .2, 1)
    me.materials.append(gm)
    cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 5000
    def view(name, tgt, dist, az, el, lens=50, ortho=None):
        t = B(*tgt)
        dv = Vector((math.cos(math.radians(el)) * math.sin(math.radians(az)), -math.cos(math.radians(el)) * math.cos(math.radians(az)), math.sin(math.radians(el))))
        cam.location = t + dv * dist; cam.rotation_euler = (t - cam.location).to_track_quat('-Z', 'Y').to_euler(); cam.data.lens = lens
        cam.data.type = 'ORTHO' if ortho else 'PERSP'
        if ortho: cam.data.ortho_scale = ortho
        p = os.path.join(REN, '%s_%s.png' % (ID, name))
        sc.render.engine = ENG; sc.render.film_transparent = False; sc.render.filepath = p; bpy.ops.render.render(write_still=True)
        sc.render.engine = 'BLENDER_WORKBENCH'; sh.light = 'FLAT'; sh.color_type = 'OBJECT'; sh.show_shadows = False; sh.show_cavity = False
        g.hide_render = True; sc.render.film_transparent = True; sc.render.filepath = p[:-4] + '_mask.png'; bpy.ops.render.render(write_still=True)
        sc.render.film_transparent = False; keep = tuple(sc.world.color); sc.world.color = (0, 0, 0); sh.background_type = 'WORLD'
        body.color = (0, 0, 0, 1)
        sc.render.filepath = p[:-4] + '_glow.png'; bpy.ops.render.render(write_still=True)
        sc.world.color = keep; g.hide_render = False
    for nm, az, el in (('ortho_front', 0, 0), ('ortho_side', 90, 0), ('ortho_back', 180, 0), ('ortho_top', 0, 89.9)):
        if not ONLY or nm in ONLY: view(nm, (0, 28, 80), 700, az, el, ortho=290)
    cen = (0, 28, 80); D = 420
    for nm, a in (('rest_34', (cen, D, -38, 14)), ('rest_side', (cen, D, 90, 6)), ('rest_front', (cen, D, 0, 8)), ('rest_back', (cen, D, 160, 14)),
                  ('face', ((0, 35, -24), 62, 0, 4)), ('headside', ((0, 36, -22), 70, 90, 4)), ('head34', ((0, 36, -22), 70, -38, 12)), ('claw', ((-11, 16, -10), 50, -40, 12))):
        if ONLY and nm not in ONLY: continue
        view(nm, *a)

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
ONLY = [a for a in argv if a != 'render']
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, ID + '.blend'))
if 'render' in argv: render_all()

# ------------------------------------------------------------------ rig (exported in voxel units: design units * SC)
def V(p): return tuple(np.array(p, float) * SC)
RIG = [('root', None, (0, 0, 0), (0, 4 * SC, 0))]
SP_N = 40
fr = np.linspace(0, 1, SP_N + 1)
SPP = [tuple(C[np.argmin(np.abs(F - f))]) for f in fr]
for i in range(SP_N):
    RIG.append(('sp_%d' % i, 'root' if i == 0 else 'sp_%d' % (i - 1), V(SPP[i]), V(SPP[i + 1])))
RIG.append(('head', 'sp_0', V((0, 33.5, -17)), V((0, 33.5, -37))))
RIG.append(('jaw', 'head', V((0, 29.4, -18.5)), V((0, 28.6, -35))))
OVR = []
OVR.append((HEAD & ~JAW, 'head')); OVR.append((JAW, 'jaw'))
XV, YV, ZV = X * SC, Y * SC, Z * SC
WKN = 0
for P, Cw, mk in WK:
    s_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Cw, axis=0), axis=1))])
    Pp = [V(Cw[np.argmin(np.abs(s_ - s_[-1] * f))]) for f in (0, .34, .67, 1)]
    ch = [('wk%d_%d' % (WKN, i + 1), 'head' if i == 0 else 'wk%d_%d' % (WKN, i), Pp[i], Pp[i + 1]) for i in range(3)]
    RIG += ch; OVR += brick_rig.limb(XV, YV, ZV, mk & (kind > 0), ch); WKN += 1
for nm, mk in LEG.items():
    a_ = legdefs[nm][0]; b_ = legdefs[nm][1]
    par = 'sp_2' if nm.startswith('legF') else 'sp_%d' % int(.42 * SP_N)
    RIG.append((nm, par, V(a_), V((b_[0], b_[1] - 1.5, b_[2] - 1.0)))); OVR.append((mk & (kind > 0), nm))
RIG.append(('fan', 'sp_39', V(TINE['fan'][0][0]), V(TINE['fan'][0][1]))); OVR.append((FAN & (kind > 0), 'fan'))
brick_rig.export(ID, OUT, lo * SC, kind, col, RIG, OVR, glow=GLOW,
                 pose={'jaw': (28, 0, 0), 'sp_3': (0, 0, 14), 'sp_9': (0, 0, -18), 'sp_16': (0, 0, 22), 'sp_24': (0, 0, -16), 'sp_32': (0, 0, 14), 'head': (-8, 0, 0)},
                 render='render' in argv)
print('BL_OK')
