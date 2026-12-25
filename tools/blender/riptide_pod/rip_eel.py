# Rip Eel v2: the cute water-serpent that IS the rip current (Riptide, tide tier 3). Stud-voxel, rigged for Roblox.
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from tidecore import *

ID = 'RipEel'
V = Vox(ID, (-40, -2, -46), (40, 52, 118), .30, HERE)
X, Y, Z, AX = V.X, V.Y, V.Z, V.AX
DEEP = hx('1550b8'); AZ = hx('2b86e0'); MID = hx('4fb0f4'); LIGHT = hx('98d8ff'); FOAM = hx('e6f8ff'); BELLY = hx('f6fdff')
EYE = hx('0a1630'); PINK = hx('ffa8c4'); CY = hx('5fe0ff'); WHITE = hx('ffffff'); NAV = hx('0b2b6e'); AZ2 = hx('2678d2'); TONG = hx('ff8fb0')
V.GLOW = {2: hx('8fe8ff')}

# ---------------- spine: S-curve in x, neck rears up into the head
zk = [-6, 6, 16, 30, 50, 72, 92, 100]
cyk = [18.0, 14.0, 11.0, 10.0, 10.0, 11.0, 13.0, 14.5]
Rk = [8.0, 8.6, 8.8, 8.2, 7.2, 5.6, 3.4, 1.5]
def cy_at(z): return np.interp(z, zk, cyk)
def R_at(z): return np.interp(z, zk, Rk)
def cx_at(z): return 8.0 * np.sin(2 * np.pi * (z + 6) / 84.0) * np.clip((z + 6) / 30.0, 0, 1)
CX = cx_at(Z); CYv = cy_at(Z); Rv = R_at(Z)
dx = X - CX; dy = Y - CYv
r2 = np.sqrt(dx * dx + dy * dy)
body = (Z > -6) & (Z < 100) & (r2 < Rv)
th = np.arctan2(dx, dy)                               # 0 = top, +-pi = belly
BP = V.newid()
band = np.floor((Z + 6) / 4.0).astype(int)
c = np.zeros((*V.n, 3), np.float32)
c[:] = AZ
c[np.abs(th) < .8] = DEEP
sd_ = (np.abs(th) < 1.55) & (np.abs(th) >= .8)
c[sd_ & (band % 2 == 0)] = AZ; c[sd_ & (band % 2 == 1)] = AZ2
c[(np.abs(th) >= 1.55) & (np.abs(th) < 2.3)] = MID
c[np.abs(th) >= 2.3] = BELLY
c[(np.abs(th) >= 2.3) & (np.mod(Z, 4.0) < 1.0)] = FOAM
for zf in range(8, 92, 7):                            # foam freckles
    for sg in (1, -1):
        zc = zf + (3 if (zf // 7) % 2 else 0); tc = sg * (1.1 + .25 * ((zf // 7) % 2))
        xc = cx_at(zc) + math.sin(tc) * R_at(zc); yc = cy_at(zc) + math.cos(tc) * R_at(zc)
        m = ((X - xc) ** 2 + (Y - yc) ** 2 + (Z - zc) ** 2 < (R_at(zc) * .27) ** 2 + .5) & body & (r2 > Rv - 1.8)
        c[m] = FOAM
for sg in (1, -1):                                    # a flowing light stripe down each side = the current
    wv = sg * (1.28 + .2 * np.sin(Z / 5.5))
    m = (np.abs(th - wv) * Rv < .8) & (Z > 8) & (Z < 90) & (r2 > Rv - 1.9)
    c[m] = LIGHT
V.put(body, c[body], p=BP, l=1)

# ---------------- dorsal crest: rows of breaking-wave curls that lean toward the tail
hf = np.interp(Z, [-4, 6, 20, 45, 70, 96], [3.0, 9.0, 11.0, 8.0, 5.0, 1.5])
u = np.mod(Z + 3, 7.0) / 7.0
hh = hf * (.25 + .75 * np.sqrt(u))
fin = (np.abs(X - CX) < 1.0) & (Z > -4) & (Z < 98) & (Y > CYv + Rv - 1.4) & (Y < CYv + Rv + hh)
fcol = np.where((Y > CYv + Rv + hh - 1.7)[..., None], FOAM, np.where((Y > CYv + Rv + 1.0)[..., None], LIGHT, MID))
V.put(fin, fcol[fin], p=V.newid(), l=3)
fin_m = fin.copy()

# ---------------- pectoral paddles (follow the S-curve at their z)
pecs = {}
for sg, nm in ((1, 'finL'), (-1, 'finR')):
    zc = 10.0; xc = float(cx_at(zc))
    P1 = V.ell((xc + sg * 13.0, 8.8, zc), (6.8, 1.2, 4.6)); P2 = V.ell((xc + sg * 17.5, 7.8, zc + 3.2), (3.6, .9, 2.8))
    pm = V.smin(P1, P2, 2.0) < 0
    pc = np.where((np.abs(X - xc) > 15.5)[..., None], FOAM, np.where((np.abs(X - xc) > 11.5)[..., None], LIGHT, MID))
    V.put(pm, pc[pm], p=V.newid(), l=4); pecs[nm] = pm

# ---------------- tail: swept fluke with a notch
tz = 100.0; tx = float(cx_at(tz)); ty = float(cy_at(tz))
tf = (np.abs(X - tx) < 1.0) & (V.ell((tx, ty, tz + 7), (1, 10, 14)) < 0) & (Z > tz - 1)
tf &= ~((Z > tz + 9.5 + np.abs(Y - ty) * .85) & (np.abs(Y - ty) < 3.0 + (Z - tz) * .12))
tcol = np.where((Z > tz + 13)[..., None], FOAM, np.where((Z > tz + 7)[..., None], LIGHT, MID))
V.put(tf, tcol[tf], p=V.newid(), l=5); tail_m = tf.copy()

# ---------------- head (faces -z, at the neck's x = 0)
HP = V.newid(); JP = V.newid()
sk = V.smin(V.ell((0, 19.5, -11), (10.2, 9.0, 10.4)), V.ell((0, 16.2, -22), (6.8, 4.8, 6.8)), 3.8)
skm = sk < 0
skm &= ~((Y < 14.6) & (Z < -12))                      # mouth gap; the jaw fills the lower half
JAWm = (V.ell((0, 12.8, -20), (5.6, 2.4, 7.8)) < 0) & (Z < -12.5)
Hc = np.zeros((*V.n, 3), np.float32); Hc[:] = AZ
Hc[Y > 21.0] = DEEP; Hc[(Y <= 21.0) & (Y > 16.5)] = AZ; Hc[Y <= 16.5] = MID; Hc[(Y < 15.4) & (Z < -14)] = LIGHT
V.put(skm, Hc[skm], p=HP, l=2)
Jc = np.where((Y < 12.2)[..., None], BELLY, LIGHT)
V.put(JAWm, Jc[JAWm], p=JP, l=2)
smile = skm & (np.abs(Y - (15.0 + .02 * X * X)) < .6) & (Z < -16.5) & (Z > -27.5)
V.put(smile, EYE, p=HP, l=3)
tong = JAWm & (V.ell((0, 13.9, -21), (3.6, 1.0, 5.6)) < 0) & (Y > 13.2)
V.put(tong, TONG, p=JP, l=3)
HEADm = skm | JAWm
for sg in (1, -1):                                    # nostrils
    nm_ = V.box(1.5, 2.6, 18.6, 19.6, -29.5, -27.5) & ((X * sg) > 0) & (Y > 18.2) & (V.ell((0, 16.2, -22), (7.4, 5.4, 7.4)) < .5)
    V.put(nm_, NAV, p=HP, l=4)
# big cute eyes: white sclera, big dark pupil facing forward-out, two shines. Cheek blush stays lower.
eyes = np.zeros(V.n, bool)
for sg in (1, -1):
    ec = (sg * 8.6, 21.4, -17.2)
    sc_ = V.ell(ec, (3.2, 4.6, 4.6)) < 0
    V.put(sc_, WHITE, p=V.newid(), l=5); eyes |= sc_
    pu = V.ell((sg * 10.5, 21.0, -18.6), (2.6, 4.0, 3.5)) < 0
    V.put(pu & sc_ | (pu & (V.ell(ec, (3.6, 5.0, 5.0)) < 0)), EYE, p=V.newid(), l=6); eyes |= pu
    s1 = V.ball((sg * 11.7, 23.2, -20.2), 1.45); V.put(s1, WHITE, p=V.newid(), l=7); eyes |= s1
    s2 = V.ball((sg * 11.9, 19.2, -16.6), .8); V.put(s2, WHITE, p=V.newid(), l=7); eyes |= s2
    bl = (V.ell((sg * 8.8, 14.6, -19.0), (2.4, 1.3, 2.6)) < 0) & ((X * sg) > 5.5)
    V.put(bl, PINK, p=V.newid(), l=4); eyes |= bl
HEADm |= eyes
extras = []
for sg in (1, -1):                                    # ear fins: two sweeping fins each side
    for pts, rr, colr in (([(sg * 9.0, 23.0, -9), (sg * 14.5, 28.0, -4), (sg * 20.0, 26.5, 4)], [2.0, 1.4, .5], LIGHT),
                          ([(sg * 9.4, 20.0, -8), (sg * 15.5, 21.5, -3.5), (sg * 21.0, 18.5, 3.5)], [1.7, 1.2, .45], MID)):
        em = V.chain(pts, rr); V.put(em, colr, p=V.newid(), l=8); extras.append(em); HEADm |= em
for k, (z_, h_) in enumerate(((-13, 5.0), (-9, 7.0), (-5, 6.0))):   # little crown of three wave-tips
    sm_ = V.chain([(0, 27.5, z_), (0, 27.5 + h_ * .6, z_ + 2.4), (0, 27.5 + h_, z_ + 4.6)], [1.8, 1.3, .5]); V.put(sm_, FOAM if k == 1 else LIGHT, p=V.newid(), l=8); extras.append(sm_); HEADm |= sm_
BARB = []                                             # whisker barbels with glowing bead tips
for sg in (1, -1):
    P = [(sg * 4.2, 13.8, -27.0), (sg * 9.5, 11.0, -32.5), (sg * 16.0, 10.0, -33.0), (sg * 21.0, 13.5, -28.5), (sg * 22.5, 19.0, -24.0)]
    Cw = V.catmull(P, .5); mk = np.zeros(V.n, bool)
    for i in range(len(Cw) - 1):
        mk |= V.cap(Cw[i], Cw[i + 1], 1.05 - .55 * i / (len(Cw) - 1), 1.05 - .55 * (i + 1) / (len(Cw) - 1))
    V.put(mk, CY, p=V.newid(), l=9)
    bead = V.ball(np.array(P[-1]) + np.array([sg * .8, 1.8, -.6]), 2.3); V.put(bead, V.GLOW[2], k=2)
    BARB.append((P, mk | bead))
for (bx, by, bz, br) in ((-8, 38, -8, 2.2), (3, 42, -15, 2.8), (10, 36, -4, 1.7)):   # bubble crown floating over the head
    V.put(V.ball((bx, by, bz), br), V.GLOW[2], k=2)

V.finish(['1550b8', '2b86e0', '4fb0f4', '98d8ff', 'e6f8ff', 'f6fdff', '0a1630', 'ffa8c4', '5fe0ff', 'ffffff', '0b2b6e', '2678d2', 'ff8fb0'])

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if 'render' in argv:
    Vw = [('side', (0, 16, 46), 150, 90, 5, 50, 50), ('34', (0, 16, 40), 90, -40, 20, None, 38), ('top', (0, 16, 46), 150, 0, 89.9, 50, 50),
          ('head', (0, 19, -14), 38, -32, 8, None, 50), ('headfront', (0, 19, -14), 38, 0, 5, None, 50), ('tail', (tx, 14, 98), 36, 40, 14, None, 50)]
    V.preview(Vw, 1)

# ---------------- rig
RIG = [('root', None, (0, 0, 0), (0, 4, 0))]
SPz = np.linspace(-6, 100, 22)
def pt(zv): return (float(cx_at(zv)), float(cy_at(zv)), float(zv))
for i in range(21):
    RIG.append(('sp_%d' % i, 'root' if i == 0 else 'sp_%d' % (i - 1), pt(SPz[i]), pt(SPz[i + 1])))
RIG.append(('head', 'sp_0', (0, 17.5, -6), (0, 16.0, -27)))
RIG.append(('jaw', 'head', (0, 13.8, -12), (0, 12.8, -27)))
RIG.append(('finL', 'sp_2', (xc := float(cx_at(10)) + 9, 8.8, 10), (xc + 10, 7.8, 13))); RIG.append(('finR', 'sp_2', (float(cx_at(10)) - 9, 8.8, 10), (float(cx_at(10)) - 19, 7.8, 13)))
RIG.append(('tailfin', 'sp_20', pt(100), (tx, ty, 116)))
OVR = [(HEADm & ~JAWm, 'head'), (JAWm, 'jaw'), (pecs['finL'], 'finL'), (pecs['finR'], 'finR'), (tail_m, 'tailfin')]
bi = 0
for P, mk in BARB:
    ch = [('barb%d_1' % bi, 'head', P[0], P[2]), ('barb%d_2' % bi, 'barb%d_1' % bi, P[2], P[4])]
    RIG += ch; OVR += brick_rig.limb(X, Y, Z, mk & (V.kind > 0), ch); bi += 1
pose = {'jaw': (-30, 0, 0), 'head': (0, 0, 10), 'finL': (0, 20, 0), 'finR': (0, -20, 0)}
for i, a in enumerate((-6, -12, -16, -14, -8, 2, 12, 20, 24, 20, 12, 0, -10, -18, -22, -18, -10, 0, 8, 12, 12)): pose['sp_%d' % i] = (0, 0, a)
V.rig_export(RIG, OVR, pose, render='render' in argv)
print('EEL_OK')
