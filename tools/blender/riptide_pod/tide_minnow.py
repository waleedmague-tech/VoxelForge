# Tide Minnow: tiny cute voxel fish (a school of ~12 is instanced in the Riptide renderer). Rigged: body, tail, 2 fins, dorsal.
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from tidecore import *

ID = 'TideMinnow'
V = Vox(ID, (-16, -1, -22), (16, 26, 26), .22, HERE)
X, Y, Z, AX = V.X, V.Y, V.Z, V.AX
DEEP = hx('1b5ccc'); AZ = hx('3b9cf0'); MID = hx('6cc4ff'); LIGHT = hx('a8e4ff'); FOAM = hx('e6f8ff'); BELLY = hx('f6fdff')
EYE = hx('0a1630'); PINK = hx('ffa8c4'); WHITE = hx('ffffff'); CY = hx('5fe0ff')
V.GLOW = {2: hx('8fe8ff')}
bp = V.newid()
sk = V.smin(V.ell((0, 11, -1), (6.6, 7.6, 10.0)), V.ell((0, 12, 9), (3.2, 4.0, 6.0)), 4.0)
body = sk < 0
c = np.zeros((*V.n, 3), np.float32); c[:] = AZ
c[Y > 14.5] = DEEP; c[Y < 10.5] = MID; c[Y < 7.5] = BELLY
c[(Y > 9.6) & (Y < 11.2) & (Z > -4)] = LIGHT                          # side stripe
c[(np.abs(Z - 1.5) < .9) & (Y > 5) & (Y < 15) & (AX > 3.0)] = DEEP    # gill line
V.put(body, c[body], p=bp, l=1)
# tail fluke + dorsal + pectoral fins
tz = 17.0
tf = (AX < .9) & (V.ell((0, 12, tz + 1.5), (1, 7.0, 6.0)) < 0) & (Z > tz - 3)
tf &= ~((Z > tz + 4.2 + np.abs(Y - 12) * .8) & (np.abs(Y - 12) < 2.6))
V.put(tf, np.where((Z > tz + 4)[..., None], FOAM, LIGHT)[tf], p=V.newid(), l=3)
dm = V.chain([(0, 17.6, -2), (0, 22.5, 3.5), (0, 23.5, 8)], [1.4, 1.0, .35])
V.put(dm, LIGHT, p=V.newid(), l=3)
pec = {}
for sg, nm in ((1, 'finL'), (-1, 'finR')):
    pm = V.ell((sg * 8.6, 8.8, 0.5), (3.4, .9, 3.0)) < 0
    V.put(pm, LIGHT, p=V.newid(), l=4); pec[nm] = pm
# big cute eyes + blush + tiny o-mouth
for sg in (1, -1):
    sc_ = V.ell((sg * 5.2, 13.4, -6.6), (2.5, 3.4, 3.4)) < 0
    V.put(sc_, WHITE, p=V.newid(), l=5)
    V.put(V.ell((sg * 6.6, 13.2, -7.6), (1.7, 2.6, 2.4)) < 0, EYE, p=V.newid(), l=6)
    V.put(V.ball((sg * 7.1, 14.8, -8.6), .95), WHITE, p=V.newid(), l=7)
    V.put((V.ell((sg * 6.3, 8.6, -6.0), (1.6, .9, 1.5)) < 0), PINK, p=V.newid(), l=4)
V.put(V.ball((0, 9.6, -10.3), 1.0), EYE, p=V.newid(), l=6)
V.finish(['1b5ccc', '3b9cf0', '6cc4ff', 'a8e4ff', 'e6f8ff', 'f6fdff', '0a1630', 'ffa8c4', 'ffffff', '5fe0ff'])

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if 'render' in argv:
    V.preview([('34', (0, 12, 2), 26, -38, 16, None, 50), ('side', (0, 12, 2), 26, 90, 3, None, 50), ('front', (0, 12, 2), 26, 0, 4, None, 50), ('top', (0, 12, 2), 26, 0, 89, None, 50)], 1)
RIG = [('root', None, (0, 0, 0), (0, 3, 0)), ('body', 'root', (0, 11, -9), (0, 11, 9)), ('tail', 'body', (0, 12, 9), (0, 12, 25)),
       ('finL', 'body', (6, 8.8, 0.5), (13, 8.8, 0.5)), ('finR', 'body', (-6, 8.8, 0.5), (-13, 8.8, 0.5)), ('dorsal', 'body', (0, 17, -2), (0, 23, 6))]
OVR = [(pec['finL'], 'finL'), (pec['finR'], 'finR'), (tf, 'tail'), (dm, 'dorsal')]
V.rig_export(RIG, OVR, {'tail': (0, 0, 28), 'finL': (0, 25, 0), 'finR': (0, -25, 0)}, render='render' in argv)
print('MINNOW_OK')
