# Sea Star: cute coral starfish that bounces out of the ring-geyser finale (7/11/15 pops). Rigged: center + 5 arms x 2.
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from tidecore import *

ID = 'SeaStar'
V = Vox(ID, (-22, -1, -22), (22, 18, 22), .28, HERE)
X, Y, Z, AX = V.X, V.Y, V.Z, V.AX
CORAL = hx('ff8a5c'); PEACH = hx('ffb48a'); CREAMS = hx('fff0dc'); BELLY = hx('ffe3c8'); DEEPC = hx('f06a48')
EYE = hx('0a1630'); WHITE = hx('ffffff'); PINK = hx('ff6f91')
V.GLOW = {2: hx('ffe8c8')}
CP = V.newid()
arms = []; armm = []
disc = V.ell((0, 5.2, 0), (7.2, 4.6, 7.2)) < 0
tot = disc.copy()
for k in range(5):
    a = k * 2 * math.pi / 5; d = np.array((math.sin(a), 0, -math.cos(a)))
    pts = [(0, 4.8, 0), tuple(d * 7 + (0, 4.8, 0)), tuple(d * 13 + (0, 5.4, 0)), tuple(d * 18 + (0, 7.4, 0))]
    am = V.chain(pts, [4.6, 3.6, 2.5, 1.1]); armm.append(am); tot |= am
    arms.append((a, d, pts))
c = np.zeros((*V.n, 3), np.float32); c[:] = CORAL
c[Y > 8.0] = PEACH
c[Y < 4.0] = BELLY
c[(Y < 5.0) & (np.sqrt(X * X + Z * Z) > 3)] = BELLY
V.put(tot, c[tot], p=CP, l=1)
# cream bumps down each arm + a tip dot
for a, d, pts in arms:
    for dist in (5.5, 8.5, 11.5, 14.5, 16.8):
        pos = d * dist; ly = float(np.interp(dist, [0, 7, 13, 18], [4.8, 4.8, 5.4, 7.4])); rr = float(np.interp(dist, [0, 7, 13, 18], [4.6, 3.6, 2.5, 1.1]))
        bump = V.ball((pos[0], ly + rr * .72, pos[2]), max(.9, rr * .36)); V.put(bump & tot, CREAMS, p=V.newid(), l=2)
# cute face on the disc (front = -z)
for sg in (1, -1):
    V.put(V.ell((sg * 2.5, 8.6, -2.6), (1.35, 1.9, 1.4)) < 0, EYE, p=V.newid(), l=6)
    V.put(V.ball((sg * 2.9, 9.7, -3.4), .6), WHITE, p=V.newid(), l=7)
    V.put((V.ell((sg * 4.6, 7.4, -3.2), (1.4, .8, 1.1)) < 0), PINK, p=V.newid(), l=4)
V.put(V.ell((0, 7.6, -4.9), (1.3, .6, .6)) < 0, EYE, p=V.newid(), l=6)
V.finish(['ff8a5c', 'ffb48a', 'fff0dc', 'ffe3c8', 'f06a48', '0a1630', 'ffffff', 'ff6f91'])

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if 'render' in argv:
    V.preview([('34', (0, 5, 0), 30, -35, 28, None, 50), ('top', (0, 5, 0), 30, 0, 89.9, None, 50), ('front', (0, 5, 0), 30, 0, 8, None, 50), ('face', (0, 7, -3), 15, -20, 20, None, 50)], 1)
RIG = [('root', None, (0, 0, 0), (0, 3, 0)), ('center', 'root', (0, 4, 0), (0, 8, 0))]
for k, (a, d, pts) in enumerate(arms):
    RIG.append(('arm%d_1' % k, 'center', pts[0], pts[2])); RIG.append(('arm%d_2' % k, 'arm%d_1' % k, pts[2], pts[3]))
OVR = []
V.rig_export(RIG, OVR, {'arm0_1': (20, 0, 0), 'arm1_1': (0, 0, 15), 'arm3_2': (25, 0, 0)}, render='render' in argv)
print('STAR_OK')

