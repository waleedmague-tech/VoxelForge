# Tide Manta: a calm cute manta ray gliding in circles over the arena, dragging the side currents. Wing bones for flapping.
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from tidecore import *

ID = 'TideManta'
V = Vox(ID, (-46, -2, -26), (46, 30, 72), .30, HERE)
X, Y, Z, AX = V.X, V.Y, V.Z, V.AX
DEEP = hx('1550b8'); AZ = hx('2b86e0'); MID = hx('4fb0f4'); LIGHT = hx('98d8ff'); FOAM = hx('e6f8ff'); BELLY = hx('f6fdff')
EYE = hx('0a1630'); PINK = hx('ffa8c4'); WHITE = hx('ffffff'); CY = hx('5fe0ff')
V.GLOW = {2: hx('8fe8ff')}
t = np.clip(AX / 40.0, 0, 1)
zf = -9 + .22 * AX; zb = 10 + .62 * AX
u = np.clip((Z - zf) / (zb - zf + 1e-6), 0, 1)
yc = 11 + 4.0 * t ** 1.6                                  # wing tips curl up a little
thick = (.5 + 4.6 * (1 - t) ** 1.2) * np.sqrt(np.clip(4 * u * (1 - u), 0, 1)) + .5
wing = (AX < 40) & (Z > zf) & (Z < zb) & (np.abs(Y - yc) < thick)
body = V.smin(V.ell((0, 11, 1), (10, 6.0, 14)), V.ell((0, 11, -9), (11, 5.2, 7)), 4.0) < 0
shape = wing | body
MP = V.newid()
c = np.zeros((*V.n, 3), np.float32); c[:] = AZ
edge = np.minimum(Z - zf, zb - Z)
c[:] = np.where((AX < 12)[..., None], DEEP, np.where((AX < 26)[..., None], hx('1f6dd0'), AZ))
c[(edge < 1.6) & (AX > 9)] = LIGHT
c[(edge < .9) & (AX > 9)] = FOAM
for k, (sx_, sz_) in enumerate(((12, 4), (19, 9), (26, 14), (33, 20), (14, 14), (22, 20))):    # pale manta spots
    for sg in (1, -1):
        m = ((X - sg * sx_) ** 2 + (Z - sz_) ** 2 < 4.6) & (Y > yc - .5) & (AX > 8)
        c[m & shape] = LIGHT
c[(Y < yc - .6) & shape] = BELLY
c[(Y < 8.8) & body] = BELLY
V.put(shape, c[shape], p=MP, l=1)
# cephalic horns (curl forward) and eyes + blush
horns = {}
for sg, nm in ((1, 'hornL'), (-1, 'hornR')):
    P = [(sg * 6.5, 11.0, -13.5), (sg * 8.5, 11.4, -19.5), (sg * 7.0, 11.0, -24.5), (sg * 4.2, 10.5, -26.5)]
    Cw = V.catmull(P, .5); hm = np.zeros(V.n, bool)
    for i in range(len(Cw) - 1):
        f0 = i / (len(Cw) - 1); f1 = (i + 1) / (len(Cw) - 1); hm |= V.cap(Cw[i], Cw[i + 1], 2.1 - 1.2 * f0, 2.1 - 1.2 * f1)
    V.put(hm, MID, p=V.newid(), l=3); horns[nm] = (P, hm)
eyes = np.zeros(V.n, bool)
for sg in (1, -1):
    e = V.ell((sg * 8.0, 15.4, -9.0), (3.0, 3.6, 3.6)) < 0; V.put(e, WHITE, p=V.newid(), l=5); eyes |= e
    pu = V.ell((sg * 9.4, 15.6, -10.4), (2.0, 2.8, 2.6)) < 0; V.put(pu, EYE, p=V.newid(), l=6); eyes |= pu
    s1 = V.ball((sg * 10.0, 17.4, -11.6), 1.1); V.put(s1, WHITE, p=V.newid(), l=7); eyes |= s1
    bl = (V.ell((sg * 10.2, 12.4, -8.4), (2.2, 1.0, 2.0)) < 0) & (Y > 11.5) & ((V.ell((0, 11, -9), (11.6, 5.8, 7.6)) < .6)); V.put(bl, PINK, p=V.newid(), l=4); eyes |= bl
V.put(V.ell((0, 14.4, -14.2), (3.0, 1.0, 1.0)) < 0, EYE, p=V.newid(), l=5)     # smile
# tail: long whip with foam rings and a glowing bead
TP = [(0, 11, 14), (0, 11, 30), (3, 11.5, 46), (0, 12, 60)]
Ct = V.catmull(TP, .5); tail = np.zeros(V.n, bool)
for i in range(len(Ct) - 1):
    f0 = i / (len(Ct) - 1); f1 = (i + 1) / (len(Ct) - 1); tail |= V.cap(Ct[i], Ct[i + 1], 1.9 - 1.3 * f0, 1.9 - 1.3 * f1)
tc = np.where((np.mod(Z, 7.0) < 1.6)[..., None], FOAM, np.where((Y > 11.5)[..., None], DEEP, MID))
V.put(tail, tc[tail] , p=V.newid(), l=3)
bead = V.ball((0, 12.4, 62), 2.4); V.put(bead, V.GLOW[2], k=2)
V.finish(['1550b8', '2b86e0', '4fb0f4', '98d8ff', 'e6f8ff', 'f6fdff', '0a1630', 'ffa8c4', 'ffffff', '5fe0ff', '1f6dd0'])

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if 'render' in argv:
    V.preview([('34', (0, 12, 14), 80, -38, 24, None, 45), ('top', (0, 12, 14), 80, 0, 89.9, 34, 45), ('front', (0, 12, 14), 80, 0, 6, None, 45),
               ('face', (0, 13, -12), 26, -25, 18, None, 50), ('under', (0, 11, 14), 80, -30, -50, None, 45)], 1)
def sg3(sg, a, b): return ((sg * a[0], a[1], a[2]), (sg * b[0], b[1], b[2]))
RIG = [('root', None, (0, 0, 0), (0, 4, 0)), ('body', 'root', (0, 11, 8), (0, 11, -8))]
for sg, nm in ((1, 'L'), (-1, 'R')):
    pts = [(3, 11, 0), (14, 11.8, 3), (26, 13.2, 8), (39, 15, 14)]
    for i in range(3):
        RIG.append(('w%s%d' % (nm, i + 1), 'body' if i == 0 else 'w%s%d' % (nm, i), (sg * pts[i][0], pts[i][1], pts[i][2]), (sg * pts[i + 1][0], pts[i + 1][1], pts[i + 1][2])))
tp = [(0, 11, 12), (0, 11, 28), (1.5, 11.4, 44), (0, 12, 60)]
for i in range(3): RIG.append(('tail%d' % (i + 1), 'body' if i == 0 else 'tail%d' % i, tp[i], tp[i + 1]))
OVR = [(tail | bead, 'tail1')]
OVR = []
for nm, (P, hm) in horns.items():
    ch = [(nm + '1', 'body', P[0], P[2]), (nm + '2', nm + '1', P[2], P[3])]
    RIG += ch; OVR += brick_rig.limb(X, Y, Z, hm, ch)
V.rig_export(RIG, OVR, {'wL1': (0, 0, 18), 'wL2': (0, 0, 22), 'wL3': (0, 0, 26), 'wR1': (0, 0, -18), 'wR2': (0, 0, -22), 'wR3': (0, 0, -26), 'tail1': (0, 0, 14), 'tail2': (0, 0, -22)}, render='render' in argv)
print('MANTA_OK')
