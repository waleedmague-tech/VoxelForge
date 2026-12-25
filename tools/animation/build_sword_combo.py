"""R6 3-hit sword combo (50f @ 30fps, one-shot).
Hit 1 (1H): diagonal down-cut R->L          coil F6  -> impact F8
Hit 2 (1H): backhand rising cut L->R        coil F14 -> impact F16 (reverses the twist)
Hit 3 (2H): heavy overhead finisher         rise F26 -> impact F29, hold, long recovery to F50
Principles: hips/legs lead, torso follows, arm+blade lag and whip; body nearly stops before
each fast phase; each hit escalates; blade carries past impact; long recovery.
Run: blender --background --python build_sword_combo.py
"""
import os, sys, bpy

SKILL = r"<local path>"
sys.path.insert(0, os.path.join(SKILL, "scripts"))
import r6_lite_core as core

OUT = os.path.dirname(os.path.abspath(__file__))
FRAMES = os.path.join(OUT, "frames")
FPS, N = 30, 50

#          ready |----- hit 1 -----------| |------ hit 2 ------| |------- hit 3 (2H) -------|
BEATS = [1,   6,  7,  8,  9, 11,   14, 15, 16, 17, 19,   26, 28, 29, 31, 34,  50]
EASES = [('QUAD','IN'), ('EXPO','OUT'), ('EXPO','OUT'), ('SINE','OUT'), ('BACK','OUT'),
         ('QUAD','IN'), ('EXPO','OUT'), ('EXPO','OUT'), ('SINE','OUT'), ('BACK','OUT'),
         ('CUBIC','INOUT'), ('EXPO','OUT'), ('EXPO','OUT'), ('SINE','OUT'), ('BACK','OUT'),
         ('CUBIC','INOUT')]

def K(vals):
    assert len(vals) == len(BEATS)
    return [(BEATS[i], v, *EASES[i]) if i < len(EASES) else (BEATS[i], v)
            for i, v in enumerate(vals)]

T = {
# ---------------- TORSO (weight + exaggerated twist) ----------------
#            rdy   c1    bd1   i1    h1    k1  | c2    bd2   i2    h2    k2  | up3   bd3   i3    h3    ov3  | settle
'tz':   [2.94, 2.70, 2.80, 2.62, 2.58, 2.66, 2.72, 2.80, 2.60, 2.56, 2.64, 3.08, 2.88, 2.46, 2.42, 2.52, 2.94],
'ty':   [0.00, 0.24,-0.12,-0.42,-0.46,-0.40,-0.30,-0.38,-0.52,-0.55,-0.48,-0.36,-0.50,-0.62,-0.64,-0.58, 0.00],
'tpit': [ 8.0,  2.0, 16.0, 32.0, 34.0, 28.0, 22.0, 18.0, 30.0, 32.0, 26.0,-12.0, 10.0, 40.0, 42.0, 34.0,  8.0],
'trol': [ 2.0, 14.0,  4.0,-16.0,-18.0,-12.0,-18.0, -6.0, 16.0, 18.0, 12.0,  4.0,  0.0, -4.0, -5.0, -3.0,  2.0],
'tyaw': [10.0,-75.0,  0.0, 80.0, 84.0, 72.0, 95.0, 40.0,-72.0,-76.0,-62.0,-22.0, -6.0, 14.0, 17.0, 12.0, 10.0],
# ---------------- HEAD (world aim, trails) ----------------
'hp':   [ 4.0,  8.0,  2.0, -4.0, -3.0,  0.0,  0.0,  2.0, -2.0, -1.0,  0.0,-10.0,  0.0, 12.0, 14.0,  8.0,  4.0],
'hr':   [ 0.0, -6.0, -2.0,  6.0,  7.0,  4.0,  6.0,  2.0, -6.0, -7.0, -4.0,  1.0,  0.0,  2.0,  2.5,  1.0,  0.0],
'hy':   [ 2.0,-14.0, -4.0, 12.0, 14.0,  9.0, 16.0,  6.0,-12.0,-14.0, -9.0, -4.0, -2.0,  2.0,  3.0,  2.5,  2.0],
# ---------------- RIGHT ARM (sword hand) ----------------
'rap':  [-60,-152,-128, -78, -72, -66,  -50, -90,-105,-108,-100, -172,-150, -55, -50, -45,  -60],
'rar':  [ 20,  40,  52, -28, -32, -24,  -40, -10,  72,  75,  66,  -18, -22, -24, -24, -22,   20],
'ray':  [ 10, -24,   2,  38,  42,  34,   50,  20, -30, -32, -26,    2,   0,  -2,  -1,   2,   10],
'rasx': [0.0, 0.0, 0.0, 0.0, 0.0, 0.0,  0.0, 0.0, 0.0, 0.0, 0.0, 0.30, 0.32, 0.34, 0.34, 0.30, 0.0],
'rasy': [-.05, .12,-.08,-.28,-.30,-.24, -.10,-.20,-.26,-.28,-.22,  .05,-.10,-.30,-.32,-.26, -.05],
# ---------------- WRIST / BLADE ----------------
'wrx':  [-28,  38,  24, -58, -62, -50,  -30,  -5,  12,  16,  10,   55,  32, -42, -45, -40,  -28],
'wrz':  [ 22,  52,  20, -42, -46, -36,  -40, -10, -12, -10, -14,    0,   0,   0,   1,   4,   22],
# ---------------- LEFT ARM (counterbalance, then joins grip on hit 3) ----------------
'lap':  [-30, -88, -30,  60,  64,  52,  -70, -20,  50,  54,  45, -172,-150, -55, -50, -45,  -30],
'lar':  [-14,  -8, -24, -38, -40, -32,  -10, -30, -55, -58, -50,   18,  22,  24,  24,  22,  -14],
'lay':  [ -8, -22,  -4,  16,  18,  12,  -10,   0, -10, -12,  -8,   -2,   0,   2,   1,  -2,   -8],
'lasx': [0.0, 0.0, 0.0, 0.0, 0.0, 0.0,  0.0, 0.0, 0.0, 0.0, 0.0,-0.30,-0.32,-0.34,-0.34,-0.30, 0.0],
# ---------------- LEGS (lead the motion) ----------------
'rlp':  [ 10,  16,  26,  40,  42,  36,   30,  34,  26,  24,  28,   20,  30,  46,  48,  42,   10],
'rlr':  [  8,  12,   6,   4,   3,   5,    6,   4,  10,  11,   8,    6,   7,   8,   9,   8,    8],
'rly':  [-14,  -2,  10,  22,  24,  18,   10,  -6, -20, -22, -16,   -4,   0,   4,   5,   2,  -14],
'rlsy': [.14, .06, .18, .26, .28, .22,  .20, .22, .16, .14, .18,  .10, .20, .30, .32, .26,  .14],
'rlsz': [0.0, .10, .06, .14, .16, .10,  .18, .12, .06, .05, .08,  .04, .12, .24, .26, .18,  0.0],
'llp':  [-12,  -6, -34, -48, -50, -44,  -40, -36, -42, -44, -40,  -20, -44, -56, -58, -50,  -12],
'llr':  [ -8, -12,  -4, -10, -11,  -9,   -6,  -8, -12, -13, -10,   -8,  -9, -12, -13, -10,   -8],
'lly':  [ 12,  22,  18,  26,  27,  22,   30,  20,   6,   4,  10,   14,  16,  18,  19,  16,   12],
'llsy': [-.14,-.08,-.34,-.44,-.46,-.40, -.38,-.34,-.40,-.42,-.38, -.20,-.40,-.50,-.52,-.44, -.14],
'llsz': [0.0, .12, .32, .20, .18, .12,  .08, .06, .14, .15, .10,  .34, .30, .22, .20, .14,  0.0],
}
T = {k: K(v) for k, v in T.items()}

def main():
    os.makedirs(OUT, exist_ok=True)
    arm, meshes, _ = core.build_r6_rig(palette="classic")
    core.attach_basic_sword(arm)
    ev = lambda k, f, lag=0.0: core.eval_track(T[k], f, lag=lag)
    for f in range(1, N + 1):
        core.keyframe_r6_pose(
            arm, frame=f,
            torso_center=(0.0, ev('ty', f), ev('tz', f)),
            torso_euler_deg=(ev('tpit', f, 0.3), ev('trol', f, 0.3), ev('tyaw', f, 0.3)),
            head_euler_deg=(ev('hp', f, 1.5), ev('hr', f, 1.5), ev('hy', f, 1.5)),
            limb_eulers_deg={
                "Right Arm": (ev('rap', f, 0.6), ev('rar', f, 0.6), ev('ray', f, 0.6)),
                "Left Arm":  (ev('lap', f, 0.8), ev('lar', f, 0.8), ev('lay', f, 0.8)),
                "Right Leg": (ev('rlp', f), ev('rlr', f), ev('rly', f)),
                "Left Leg":  (ev('llp', f), ev('llr', f), ev('lly', f)),
            },
            limb_shifts={
                "Right Arm": (ev('rasx', f, 0.6), ev('rasy', f, 0.6), 0.0),
                "Left Arm":  (ev('lasx', f, 0.8), 0.0, 0.0),
                "Right Leg": (-0.10, ev('rlsy', f), ev('rlsz', f)),
                "Left Leg":  (0.10, ev('llsy', f), ev('llsz', f)),
            },
            weapon_euler_deg=(ev('wrx', f, 0.3), 0.0, ev('wrz', f, 0.3)),
            clamp_floor_z=0.0,
        )
    core.finalize_action(arm, "R6_Sword_Combo", N, fps=FPS, cyclic=False)
    core.check_basic_anatomy(arm, N, label="Sword Combo")
    core.export_r6_fbx(arm, meshes, os.path.join(OUT, "r6_sword_combo.fbx"))
    core.export_r6_luau(arm, N, os.path.join(OUT, "R6SwordCombo.luau"),
                        seq_name="R6SwordCombo", fps=FPS, loop=False, priority="Action")
    cam = core.build_preview_stage(accent_color=(0.2, 0.8, 1.0))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "r6_sword_combo.blend"))
    core.render_hero_preview(cam, FRAMES, N, samples=10, res=(480, 300))

main()
