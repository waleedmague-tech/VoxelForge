# Whirl Conch: a spiral shell with a little blue creature and a glowing pearl; spins at the heart of the whirlpool, then cracks open.
import os, sys, math
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from tidecore import *

ID = 'WhirlConch'
V = Vox(ID, (-26, -1, -42), (26, 62, 24), .30, HERE)
X, Y, Z, AX = V.X, V.Y, V.Z, V.AX
CREAM = hx('fff1de'); LILAC = hx('46c4d0'); LILAC2 = hx('2a9fb8'); PEARLP = hx('ffc9e0'); TIP = hx('b8f0f4'); SHD = hx('cfe0e6')
MID = hx('4fb0f4'); LIGHT = hx('98d8ff'); AZ = hx('2b86e0'); EYE = hx('0a1630'); WHITE = hx('ffffff'); PINK = hx('ffa8c4'); FOAM = hx('e6f8ff')
V.GLOW = {2: hx('ffe6f4')}
R = np.sqrt(X * X + Z * Z); ang = np.arctan2(Z, X); h = np.clip((Y - 6) / 48.0, 0, 1)
prof = 19.5 * np.clip(1 - h, 0, 1) ** .9 * (1 + .17 * np.sin(2 * np.pi * 3.0 * h + 1.0)) * (1 + .18 * np.sin(np.pi * np.clip(h * 2.2, 0, 1)))
ph = np.sin(3 * ang - 2 * np.pi * h * 3.4)
ridge = 1 + .11 * ph
shell = (Y > 6) & (Y < 54) & (R < prof * ridge)
SP = V.newid()
c = np.zeros((*V.n, 3), np.float32); c[:] = CREAM
c[ph > .35] = LILAC; c[ph > .8] = LILAC2
c[(ph < -.8)] = FOAM
c[h > .86] = TIP; c[(h > .74) & (h <= .86) & (ph < .35)] = PEARLP
c[(Y < 10)] = SHD
cav = V.ell((0, 15, -16), (11, 9.5, 11)) < 0
inner = shell & (V.ell((0, 15, -16), (14.5, 12.5, 14.5)) < 0)
shell_vis = shell & ~cav
c[inner] = PEARLP
V.put(shell_vis, c[shell_vis], p=SP, l=1)
# shoulder spikes on the two biggest whorls (conch look)
spikes = np.zeros(V.n, bool)
for hk, nsp, off in ((.24, 7, .0), (.5, 6, .5)):
    yk = 6 + hk * 48; rk = float(19.5 * (1 - hk) ** .9 * (1 + .17 * math.sin(2 * math.pi * 3.0 * hk + 1.0)) * (1 + .18 * math.sin(math.pi * min(1, hk * 2.2))))
    for q in range(nsp):
        a_ = (q + off) / nsp * 2 * math.pi + hk * 9
        if -2.6 < a_ % (2 * math.pi) - math.pi * 1.5 < 2.6 and hk < .3: pass
        p0 = (math.cos(a_) * (rk - 1.5), yk, math.sin(a_) * (rk - 1.5)); p1 = (math.cos(a_) * (rk + 4.5), yk + 2.0, math.sin(a_) * (rk + 4.5))
        spikes |= V.chain([p0, p1], [2.0, .6])
spikes &= ~cav
V.put(spikes & ~shell_vis, CREAM, p=V.newid(), l=2)
shell_vis |= spikes
shell_m = shell_vis.copy()
pearl = V.ball((0, 14, -9.5), 4.8); V.put(pearl, V.GLOW[2], k=2)
# the little creature under the shell: a soft blue foot, two eye stalks, blush
BP = V.newid()
foot = V.smin(V.ell((0, 6.5, -13), (13.5, 5.0, 11.5)), V.ell((0, 8, -20), (7, 5, 6)), 3.5) < 0
foot &= ~(shell)
fc = np.where((Y > 8.2)[..., None], MID, AZ)
V.put(foot, fc[foot], p=BP, l=2)
V.put(foot & (Y < 4.0), LIGHT, p=BP, l=2)
eyeL = np.zeros(V.n, bool); eyeR = np.zeros(V.n, bool)
for sg, nm in ((1, 'L'), (-1, 'R')):
    st = V.chain([(sg * 4.8, 10, -21), (sg * 5.6, 17, -25), (sg * 6.0, 23, -26)], [1.7, 1.4, 1.3]); V.put(st, MID, p=V.newid(), l=3)
    sc_ = V.ball((sg * 6.0, 25.5, -26.5), 4.0); V.put(sc_, WHITE, p=V.newid(), l=4)
    pu = V.ball((sg * 6.4, 25.4, -29.8), 2.3); V.put(pu, EYE, p=V.newid(), l=5)
    sh = V.ball((sg * 7.1, 27.0, -31.2), 1.0); V.put(sh, WHITE, p=V.newid(), l=6)
    m = st | sc_ | pu | sh
    if sg > 0: eyeL |= m
    else: eyeR |= m
for sg in (1, -1):
    V.put((V.ell((sg * 7.4, 8.3, -23.2), (2.2, 1.3, 2.0)) < 0) & foot, PINK, p=V.newid(), l=4)
V.put(V.ell((0, 8.6, -25.3), (2.4, 1.0, 1.0)) < 0, EYE, p=V.newid(), l=5)     # tiny smile
V.finish(['fff1de', 'b9a4f2', '8f7ae0', 'ffc9e0', 'ff9ec4', 'd9c2ee', '4fb0f4', '98d8ff', '2b86e0', '0a1630', 'ffffff', 'ffa8c4', 'e6f8ff'])

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if 'render' in argv:
    V.preview([('34', (0, 24, -4), 52, -38, 18, None, 50), ('side', (0, 24, -4), 52, 90, 4, None, 50), ('front', (0, 24, -4), 52, 0, 8, None, 50), ('top', (0, 24, -4), 52, 0, 89, None, 50),
               ('face', (0, 14, -22), 24, -20, 10, None, 50)], 1)
RIG = [('root', None, (0, 0, 0), (0, 4, 0)), ('base', 'root', (0, 6, -10), (0, 6, -18)), ('shell', 'base', (0, 8, 0), (0, 54, 0)),
       ('eyeL', 'base', (4.8, 10, -21), (6.0, 24, -26)), ('eyeR', 'base', (-4.8, 10, -21), (-6.0, 24, -26))]
OVR = [(shell_m | pearl, 'shell'), (eyeL, 'eyeL'), (eyeR, 'eyeR')]
V.rig_export(RIG, OVR, {'shell': (0, 0, 40), 'eyeL': (0, 0, -15), 'eyeR': (0, 0, 15)}, render='render' in argv)
print('CONCH_OK')

