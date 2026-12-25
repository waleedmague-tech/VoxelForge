"""R6 3-hit sword combo, TWO-HANDED (50f @ 30fps, one-shot).
Both hands stay on the katana hilt every frame. Per frame, a small solver:
  1) places the right fist at an authored grip point G (torso-local),
  2) aims the blade along an authored direction (elevation/azimuth in torso space),
  3) places the left fist on the rear of the hilt.
Torso twist, weight, legs and head carry over from the 1H combo.
Run: blender --background --python build_sword_combo_2h.py
"""
import os, sys, re, inspect, bpy
import numpy as np
from mathutils import Vector

SKILL = r"<local path>"
sys.path.insert(0, os.path.join(SKILL, "scripts"))
import r6_lite_core as core

# non-keyframing copy of keyframe_r6_pose, for fast solver evaluations
_src = inspect.getsource(core.keyframe_r6_pose).replace("def keyframe_r6_pose(", "def _kf_nokey(")
_src = re.sub(r"^(\s*)\S+\.keyframe_insert\(.*\)\s*$", r"\1pass", _src, flags=re.M)
exec(_src, core.__dict__)

OUT = os.path.dirname(os.path.abspath(__file__))
FRAMES = os.path.join(OUT, "frames")
FPS, N = 30, 50

#          ready |----- hit 1 -----------| |------ hit 2 ------| |------- hit 3 -------------|
BEATS = [1,   6,  7,  8,  9, 11,   14, 15, 16, 17, 19,   26, 28, 29, 31, 34,  50]
EASES = [('QUAD','IN'), ('EXPO','OUT'), ('EXPO','OUT'), ('SINE','OUT'), ('BACK','OUT'),
         ('QUAD','IN'), ('EXPO','OUT'), ('EXPO','OUT'), ('SINE','OUT'), ('BACK','OUT'),
         ('CUBIC','INOUT'), ('EXPO','OUT'), ('EXPO','OUT'), ('SINE','OUT'), ('BACK','OUT'),
         ('CUBIC','INOUT')]

def K(vals):
    assert len(vals) == len(BEATS), len(vals)
    return [(BEATS[i], v, *EASES[i]) if i < len(EASES) else (BEATS[i], v)
            for i, v in enumerate(vals)]

T = {
'tz': [2.94, 2.70, 2.80, 2.62, 2.58, 2.66, 2.72, 2.80, 2.60, 2.56, 2.64, 3.08, 2.88, 2.46, 2.42, 2.52, 2.94],
'ty': [0.00, 0.24,-0.12,-0.42,-0.46,-0.40,-0.30,-0.38,-0.52,-0.55,-0.48,-0.36,-0.50,-0.62,-0.64,-0.58, 0.00],
'tpit': [ 8.0,  2.0, 16.0, 32.0, 34.0, 28.0, 22.0, 18.0, 30.0, 32.0, 26.0,-12.0, 10.0, 40.0, 42.0, 34.0,  8.0],
'trol': [ 2.0, 14.0,  4.0,-16.0,-18.0,-12.0,-18.0, -6.0, 16.0, 18.0, 12.0,  4.0,  0.0, -4.0, -5.0, -3.0,  2.0],
'tyaw': [10.0, -75.0, 0.0, 80.0, 84.0, 72.0, 95.0, 40.0, -72.0, -76.0, -62.0, -48.0, -6.0, 74.0, 78.0, 66.0, 10.0],
'hp': [ 4.0,  8.0,  2.0, -4.0, -3.0,  0.0,  0.0,  2.0, -2.0, -1.0,  0.0,-10.0,  0.0, 12.0, 14.0,  8.0,  4.0],
'hr': [ 0.0, -6.0, -2.0,  6.0,  7.0,  4.0,  6.0,  2.0, -6.0, -7.0, -4.0,  1.0,  0.0,  2.0,  2.5,  1.0,  0.0],
'hy': [ 2.0,-14.0, -4.0, 12.0, 14.0,  9.0, 16.0,  6.0,-12.0,-14.0, -9.0, -4.0, -2.0,  2.0,  3.0,  2.5,  2.0],
'rlp': [ 10,  16,  26,  40,  42,  36,   30,  34,  26,  24,  28,   20,  30,  46,  48,  42,   10],
'rlr': [  8,  12,   6,   4,   3,   5,    6,   4,  10,  11,   8,    6,   7,   8,   9,   8,    8],
'rly': [-14,  -2,  10,  22,  24,  18,   10,  -6, -20, -22, -16,   -4,   0,   4,   5,   2,  -14],
'rlsy': [.14, .06, .18, .26, .28, .22,  .20, .22, .16, .14, .18,  .10, .20, .30, .32, .26,  .14],
'rlsz': [0.0, .10, .06, .14, .16, .10,  .18, .12, .06, .05, .08,  .04, .12, .24, .26, .18,  0.0],
'llp': [-12,  -6, -34, -48, -50, -44,  -40, -36, -42, -44, -40,  -20, -44, -56, -58, -50,  -12],
'llr': [ -8, -12,  -4, -10, -11,  -9,   -6,  -8, -12, -13, -10,   -8,  -9, -12, -13, -10,   -8],
'lly': [ 12,  22,  18,  26,  27,  22,   30,  20,   6,   4,  10,   14,  16,  18,  19,  16,   12],
'llsy': [-.14,-.08,-.34,-.44,-.46,-.40, -.38,-.34,-.40,-.42,-.38, -.20,-.40,-.50,-.52,-.44, -.14],
'llsz': [0.0, .12, .32, .20, .18, .12,  .08, .06, .14, .15, .10,  .34, .30, .22, .20, .14,  0.0],
# ---- two-hand grip: right fist rides a circle (radius RC) around the chest in the sagittal plane;
#      'ga' = angle on that circle (deg, + = up, 0 = chest level), 'gx' = small lateral offset ----
#        rdy    c1    bd1   i1    h1    k1  | c2    bd2   i2    h2    k2  | up3   bd3   i3    h3    ov3  | set
'gx':  [ 0.00, 0.08, 0.05, 0.12, 0.14, 0.08, 0.15, 0.06,-0.05,-0.06,-0.02, 0.00, 0.04, 0.08, 0.09, 0.06, 0.00],
'ga':  [-15.0, 30.0, 22.0, -35.0, -40.0, -28.0, -48.0, -15.0, 28.0, 32.0, 10.0, 30.0, 12.0, 5.0, 2.0, -4.0, -15.0],
# blade direction in torso frame: elevation (up +) and azimuth (0 fwd, +left, -right, 180 back)
'bel': [30.0, 55.0, 15.0, -12.0, -16.0, -5.0, -30.0, 15.0, 55.0, 58.0, 40.0, 60.0, 82.0, 8.0, 4.0, 12.0, 30.0],
'baz': [5.0, -150.0, -60.0, -5.0, 0.0, -8.0, 110.0, 40.0, -35.0, -38.0, -20.0, 180.0, 100.0, -8.0, -6.0, -4.0, 5.0],
# arm shoulder shifts (torso-local): inward x and forward y
'rasx':[ 0.25, 0.30, 0.30, 0.30, 0.30, 0.28, 0.30, 0.28, 0.25, 0.25, 0.25, 0.30, 0.30, 0.32, 0.32, 0.30, 0.25],
'lasx':[-0.25,-0.28,-0.30,-0.30,-0.30,-0.28,-0.30,-0.28,-0.26,-0.26,-0.25,-0.30,-0.30,-0.32,-0.32,-0.30,-0.25],
'rasy':[-0.25,-0.20,-0.25,-0.42,-0.44,-0.32,-0.25,-0.35,-0.38,-0.40,-0.30,-0.20,-0.30,-0.45,-0.46,-0.38,-0.25],
'lasy':[-0.28,-0.22,-0.28,-0.45,-0.47,-0.35,-0.28,-0.38,-0.41,-0.43,-0.33,-0.22,-0.33,-0.48,-0.49,-0.41,-0.28],
}
T = {k: K(v) for k, v in T.items()}

RC = 1.40                    # reach circle radius (rigid 1.55-stud arms, both fists on the grip)
HILT_LEFT_HAND_Y = 0.45      # how far back along the hilt the left fist sits
GRIP_REST = (-1.5, 0.0, 1.95)
LHAND_REST = (1.5, 0.0, 1.95)

def tmap(Rt, centre, g):
    return Vector(centre) + Rt @ (Vector(g) - Vector((0, 0, 3.0)))

def main():
    os.makedirs(OUT, exist_ok=True)
    arm, meshes, _ = core.build_r6_rig(palette="classic")
    core.attach_basic_sword(arm)
    ev = lambda k, f, lag=0.0: core.eval_track(T[k], f, lag=lag)
    rest_inv = {b.name: b.matrix_local.inverted() for b in arm.data.bones}

    def evaluated():
        bpy.context.view_layer.update()
        return arm.evaluated_get(bpy.context.evaluated_depsgraph_get())

    def pt(e, bone, p):
        return e.pose.bones[bone].matrix @ (rest_inv[bone] @ Vector(p))

    def lm(fn, q0, lo, hi, qref, mu, iters=7):
        q = np.clip(np.array(q0, float), lo, hi)
        def cv(x): return np.concatenate([fn(x), mu * (x - qref)])
        r = cv(q); lam = 1e-2
        for _ in range(iters):
            J = np.zeros((len(r), len(q)))
            for j in range(len(q)):
                d = np.zeros_like(q); d[j] = 1.0
                J[:, j] = cv(np.clip(q + d, lo, hi)) - r
            try:
                step = -np.linalg.solve(J.T @ J + lam * np.eye(len(q)), J.T @ r)
            except np.linalg.LinAlgError:
                break
            qn = np.clip(q + step, lo, hi); rn = cv(qn)
            if rn @ rn < r @ r: q, r, lam = qn, rn, lam * 0.5
            else: lam *= 4.0
        return q, float(np.linalg.norm(fn(q)))

    def best(fn, inits, lo, hi, qref, mu, iters=7):
        res = [lm(fn, i, lo, hi, qref, mu, iters) for i in inits]
        return min(res, key=lambda t: t[1])

    prev = {"R": np.array([-70., -25., 20., 0., 0.]), "W": np.array([20., 0.]), "L": np.array([-80., 25., -10., 0.45 * 30, 0., 0., 0.])}
    sol1 = None
    worst = {"grip": 0.0, "blade": 0.0, "lhand": 0.0}

    for f in range(1, N + 1):
        torso_eul = (ev('tpit', f, 0.3), ev('trol', f, 0.3), ev('tyaw', f, 0.3))
        centre = (0.0, ev('ty', f), ev('tz', f))
        Rt = core.rot_xyz_deg(*torso_eul)
        S = dict(
            torso_center=centre, torso_euler_deg=torso_eul,
            head_euler_deg=(ev('hp', f, 1.5), ev('hr', f, 1.5), ev('hy', f, 1.5)),
            limb_eulers_deg={
                "Right Arm": (-70., -25., 20.), "Left Arm": (-80., 25., -10.),
                "Right Leg": (ev('rlp', f), ev('rlr', f), ev('rly', f)),
                "Left Leg":  (ev('llp', f), ev('llr', f), ev('lly', f)),
            },
            limb_shifts={
                "Right Arm": (ev('rasx', f, 0.3), ev('rasy', f, 0.3), 0.0),
                "Left Arm":  (ev('lasx', f, 0.3), ev('lasy', f, 0.3), 0.0),
                "Right Leg": (-0.10, ev('rlsy', f), ev('rlsz', f)),
                "Left Leg":  (0.10, ev('llsy', f), ev('llsz', f)),
            },
            weapon_euler_deg=(20., 0., 0.),
        )
        def apply(): core._kf_nokey(arm, frame=f, clamp_floor_z=0.0, **S)

        ga = np.radians(ev('ga', f, 0.3))
        fwd = 0.5 * (S['limb_shifts']['Right Arm'][1] + S['limb_shifts']['Left Arm'][1])
        G = tmap(Rt, centre, (ev('gx', f, 0.3), fwd - RC * np.cos(ga), 3.5 + RC * np.sin(ga)))
        el, az = np.radians(ev('bel', f, 0.5)), np.radians(ev('baz', f, 0.5))
        d_local = Vector((np.sin(az) * np.cos(el), -np.cos(az) * np.cos(el), np.sin(el)))
        d_world = (Rt @ d_local).normalized()

        # 1) right fist -> G (shoulder may slide forward/up a little: dsy, dsz)
        sx0R, sy0R, _ = S['limb_shifts']["Right Arm"]
        def setR(q):
            S['limb_eulers_deg']["Right Arm"] = tuple(q[:3])
            S['limb_shifts']["Right Arm"] = (sx0R, sy0R + q[3] / 30.0, q[4] / 30.0)
        def fr(q):
            setR(q); apply()
            return np.array(pt(evaluated(), 'Weapon', GRIP_REST) - G)
        lo = np.array([-200., -100., -150., -0.15 * 30, -0.05 * 30]); hi = np.array([60., 100., 150., 0.15 * 30, 0.3 * 30])
        inits = [prev["R"]] + ([sol1["R"]] if f >= 36 else []) + ([np.array(a_ + (0., 0.)) for a_ in ((-70, -30, 25), (-120, -30, 15), (-150, -20, 10), (-40, -30, 30))] if f == 1 else [])
        qR, eR = best(fr, inits, lo, hi, prev["R"], 0.004, 9)
        setR(qR)

        # 2) blade direction
        def fw(q):
            S['weapon_euler_deg'] = (q[0], 0.0, q[1]); apply()
            return np.array(evaluated().pose.bones['Weapon'].matrix.to_3x3() @ Vector((0, 1, 0)) - d_world)
        loW, hiW = np.array([-120., -180.]), np.array([120., 180.])
        initsW = [prev["W"]] + ([sol1["W"]] if f >= 36 else []) + [np.array([a, b]) for a in (-60., 0., 60.) for b in (-120., -40., 40., 120.)]
        qW, eW = best(fw, initsW, loW, hiW, prev["W"], 0.0015, 8)
        S['weapon_euler_deg'] = (qW[0], 0.0, qW[1]); apply()

        # 3) left fist -> hilt (fist slides along hilt; shoulder may shift in/forward/up)
        sx0L, sy0L, _ = S['limb_shifts']["Left Arm"]
        def setL(q):
            S['limb_eulers_deg']["Left Arm"] = tuple(q[:3])
            S['limb_shifts']["Left Arm"] = (sx0L + q[4] / 30.0, sy0L + q[5] / 30.0, q[6] / 30.0)
        def fl(q):
            setL(q); apply()
            e = evaluated()
            H = pt(e, 'Weapon', (GRIP_REST[0], q[3] / 30.0, GRIP_REST[2]))
            return np.array(pt(e, 'Left Arm', LHAND_REST) - H)
        loL = np.array([-200., -100., -150., 0.0 * 30, -0.12 * 30, -0.15 * 30, -0.05 * 30])
        hiL = np.array([60., 100., 150., 0.80 * 30, 0.12 * 30, 0.15 * 30, 0.3 * 30])
        sL = HILT_LEFT_HAND_Y * 30
        initsL = [prev["L"]] + ([sol1["L"]] if f >= 36 else []) + ([np.array(a_ + (sL, 0., 0., 0.)) for a_ in ((-80, 25, -10), (-120, 25, -20), (-150, 20, -10), (-40, 30, 0))] if f == 1 else [])
        qL, eL = best(fl, initsL, loL, hiL, prev["L"], 0.004, 10)
        if eL > 0.2:   # stuck in a local minimum? retry from a grid of starting arm poses
            grid = [np.array([p_, r_, y_, sL, 0., 0., 0.]) for p_ in (-60., -100., -140., -170.)
                    for r_ in (0., 35., 70.) for y_ in (-30., 10., 50.)]
            qL2, eL2 = best(fl, grid, loL, hiL, prev["L"], 0.004, 10)
            if eL2 < eL: qL, eL = qL2, eL2
        setL(qL)

        prev.update(R=qR, W=qW, L=qL)
        if f == 1: sol1 = {k: v.copy() for k, v in prev.items()}
        worst["grip"] = max(worst["grip"], eR); worst["blade"] = max(worst["blade"], eW); worst["lhand"] = max(worst["lhand"], eL)
        print(f"[2H f{f:02d}] grip_err={eR:.2f} blade_err={eW:.2f} lhand_err={eL:.2f}")

        core.keyframe_r6_pose(arm, frame=f, clamp_floor_z=0.0, **S)

    print("[2H worst]", {k: round(v, 2) for k, v in worst.items()})
    core.finalize_action(arm, "R6_Sword_Combo_2H", N, fps=FPS, cyclic=False)
    core.check_basic_anatomy(arm, N, label="Sword Combo 2H")
    core.export_r6_fbx(arm, meshes, os.path.join(OUT, "r6_sword_combo_2h.fbx"))
    core.export_r6_luau(arm, N, os.path.join(OUT, "R6SwordCombo2H.luau"),
                        seq_name="R6SwordCombo2H", fps=FPS, loop=False, priority="Action")
    cam = core.build_preview_stage(accent_color=(0.2, 0.8, 1.0), cam_loc=(-2.0, -13.5, 4.2))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "r6_sword_combo_2h.blend"))
    core.render_hero_preview(cam, FRAMES, N, samples=10, res=(480, 300))

main()
