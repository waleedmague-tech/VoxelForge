"""Conductor - sculpted voxel human, built in the Voxel World voxelmon format.

blender --background --factory-startup --python build_conductor.py

Shapes are signed-distance primitives (ellipsoids, rounded boxes, tapered cones, lathe profiles) voxelized
at V studs, one voxel grid per part, so parts overlap at the joints and nothing has holes when posed.
Blender axes: +X her right, +Y forward (she faces +Y), +Z up; 1 unit = 1 stud. Roblox: (x, z, -y).

Parts (MeadowActors names): Body (torso, skirt, neck, collar bow), Head (head, hair, cap, back bow),
LegFL / LegFR (left / right arm), LegBL / LegBR (left / right leg). Skeleton Root -> Body -> others.
"""
import bpy, bmesh, os, math
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
EXP = os.path.join(HERE, "export"); REN = os.path.join(HERE, "renders")
os.makedirs(EXP, exist_ok=True); os.makedirs(REN, exist_ok=True)
V = 0.1
X0, Y0, Z0 = -1.7, -1.3, 0.0
xs = np.arange(X0 + V / 2, 1.7, V); ys = np.arange(Y0 + V / 2, 1.4, V); zs = np.arange(Z0 + V / 2, 7.0, V)
X, Y, Z = np.meshgrid(xs, ys, zs, indexing="ij")

PAL = dict(
    skin="F7D2B4", skin_d="E7B697", blush="F4A0B2", mouth="A23A4E",
    eye_d="2B1A14", eye_m="8A4E2E", eye_w="FFFFFF",
    hair="5E3521", hair_d="40231A", hair_l="80502F",
    hat="D93C88", hat_d="A82866", hat_l="EE72AF", hat_rim="F8CADF", visor="3F1528",
    gold="F0BE55", gold_d="BE8A2E", pink="EC5296", pink_d="BC3474",
    vest="7E2042", vest_d="5F1732", shirt="FFF6F8", tag="F6E6BC",
    skirt="6C1A37", skirt_d="4C1026", hem="F3E6EB", sock="FFF4F7", shoe="5A1A30", shoe_d="2C0B17",
    sleeve="FAEDF2", sleeve_d="E6CCD8", cuff="E0558F",
)
NAMES = list(PAL); CID = {n: i for i, n in enumerate(NAMES)}
PARTS = ["Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR"]
G = {p: np.full(X.shape, -1, np.int16) for p in PARTS}


# ------------------------------------------------------------------ primitives (boolean masks)
def ell(c, r):
    return ((X - c[0]) / r[0]) ** 2 + ((Y - c[1]) / r[1]) ** 2 + ((Z - c[2]) / r[2]) ** 2 <= 1


def rbox(c, h, rad):
    q = [np.abs(X - c[0]) - (h[0] - rad), np.abs(Y - c[1]) - (h[1] - rad), np.abs(Z - c[2]) - (h[2] - rad)]
    out = np.sqrt(sum(np.maximum(a, 0) ** 2 for a in q))
    ins = np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0)
    return out + ins - rad <= 0


def cone(a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float); ab = b - a
    t = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1] + (Z - a[2]) * ab[2]) / ab.dot(ab), 0, 1)
    d = np.sqrt((X - a[0] - t * ab[0]) ** 2 + (Y - a[1] - t * ab[1]) ** 2 + (Z - a[2] - t * ab[2]) ** 2)
    return d <= ra + (rb - ra) * t


def lathe(zl, rxl, ryl, cx=0.0, cy=0.0, mod=None):
    rx = np.interp(Z, zl, rxl); ry = np.interp(Z, zl, ryl)
    if mod is not None:
        m = 1 + mod(np.arctan2(Y - cy, X - cx)); rx = rx * m; ry = ry * m
    return (((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2 <= 1) & (Z >= zl[0]) & (Z <= zl[-1])


def fill(part, mask, col):
    G[part][mask] = CID[col]


def paint(part, mask, col):
    g = G[part]; g[mask & (g >= 0)] = CID[col]


# ------------------------------------------------------------------ legs (thigh -> knee -> calf -> shoe)
for s, name in ((1, "LegBR"), (-1, "LegBL")):
    leg = (cone((s * .27, 0, 2.78), (s * .26, 0, 1.5), .26, .19) | cone((s * .26, 0, 1.5), (s * .25, -.02, .4), .19, .13)
           | ell((s * .255, -.05, 1.08), (.19, .2, .32)))
    fill(name, leg, "skin")
    paint(name, Z < 1.42, "sock")
    paint(name, (Z >= 1.3) & (Z < 1.42), "pink")
    shoe = rbox((s * .25, .07, .17), (.17, .31, .17), .11)
    fill(name, shoe, "shoe")
    paint(name, shoe & (Z < .1), "shoe_d")
    paint(name, shoe & (np.abs(Y - .02) < .05) & (Z > .2), "gold")                # strap
    paint(name, shoe & (np.abs(Y - .02) < .05) & (Z > .2) & (np.abs(X - s * .25) < .06), "gold_d")

# ------------------------------------------------------------------ body: torso, skirt, neck, collar, bow
TZ = [2.85, 3.1, 3.3, 3.55, 3.85, 4.1, 4.3, 4.45, 4.56]
TRX = [.50, .46, .42, .47, .55, .59, .60, .52, .30]
TRY = [.35, .32, .29, .32, .37, .39, .36, .30, .21]
torso = lathe(TZ, TRX, TRY) | ell((.19, .2, 4.0), (.2, .18, .17)) | ell((-.19, .2, 4.0), (.2, .18, .17))
fill("Body", torso, "vest")
front = np.interp(Z, TZ, TRY)
x_e = .07 + (Z - 3.45) * .3                                                         # vest opening edge
paint("Body", torso & (Y > .1) & (np.abs(X) < x_e) & (Z > 3.45), "vest_d")
paint("Body", torso & (Y > .1) & (np.abs(np.abs(X) - x_e) < .045) & (Z > 3.42) & (Z < 4.5), "gold")
paint("Body", torso & (Y > .1) & (np.abs(X) < (Z - 4.02) * .9) & (Z > 4.02), "shirt")
paint("Body", torso & (Z > 3.36) & (Z < 3.47), "gold")                              # vest hem
paint("Body", torso & (Y > .15) & (X > -.48) & (X < -.22) & (Z > 4.02) & (Z < 4.16), "tag")
for bz in (3.62, 3.82, 4.0):                                                        # buttons (relief)
    fill("Body", ell((0, np.interp(bz, TZ, TRY) + .03, bz), (.07, .07, .06)), "gold")
fill("Body", ell((.3, .37, 3.72), (.07, .05, .06)), "gold")                         # little badge
paint("Body", ell((.3, .41, 3.72), (.03, .03, .03)), "pink")
fill("Body", cone((0, 0, 4.4), (0, 0, 4.95), .15, .14), "skin")                    # neck
fill("Body", cone((0, .02, 4.42), (0, .02, 4.6), .23, .2) & (Y > -.05), "shirt")   # collar
for s in (1, -1):                                                                   # neck bow
    fill("Body", ell((s * .13, .33, 4.47), (.12, .07, .08)), "pink")
    fill("Body", cone((s * .04, .35, 4.42), (s * .11, .37, 4.22), .04, .035), "pink")
fill("Body", ell((0, .38, 4.47), (.05, .05, .06)), "pink_d")

pleat = lambda th: .05 * np.abs(np.sin(5 * th))
SZ = [1.48, 1.8, 2.4, 3.0, 3.4]
skirt = lathe(SZ, [1.0, .96, .82, .62, .47], [.82, .79, .66, .48, .34], cy=-.03, mod=None)
fill("Body", skirt, "skirt")
th = np.arctan2(Y + .03, X)
paint("Body", skirt & (np.mod(th * 8 / math.pi, 1) < .2) & (Z < 3.2), "skirt_d")   # 16 even pleat lines
paint("Body", skirt & (Z > 3.28), "skirt_d")                                         # waistband
paint("Body", skirt & (Z < 1.7), "hem")
paint("Body", skirt & (Z >= 1.7) & (Z < 1.8), "gold")

# ------------------------------------------------------------------ arms (puff sleeve, forearm, cuff, hand)
for s, name in ((1, "LegFR"), (-1, "LegFL")):
    puff = ell((s * .75, 0, 4.17), (.27, .28, .31))
    arm = cone((s * .74, 0, 4.15), (s * .84, .03, 3.15), .19, .155)
    fill(name, puff | arm, "sleeve")
    paint(name, arm & ~puff & (Z < 3.6) & (X * s > .85), "sleeve_d")
    paint(name, puff & (Z < 3.93), "pink")                                         # puff piping
    paint(name, (Z < 3.36), "cuff")
    paint(name, (Z >= 3.3) & (Z < 3.38), "gold")
    fill(name, cone((s * .835, .03, 3.32), (s * .85, .03, 3.08), .185, .19), "cuff")
    paint(name, cone((s * .835, .03, 3.32), (s * .85, .03, 3.08), .185, .19) & (Z > 3.26), "gold")
    fill(name, ell((s * .865, .04, 2.92), (.11, .14, .17)), "skin")

# ------------------------------------------------------------------ head, hair, cap
H = "Head"
fill(H, rbox((0, .03, 5.45), (.6, .55, .62), .28), "skin")
bang = 5.6 + .09 * np.abs(np.sin(X * 11)) + .08 * (np.abs(X) < .1)
facecut = (Y > .12) & (Z < bang) & (np.abs(X) < .52) & (Z > 4.7)
shell = rbox((0, -.02, 5.52), (.69, .65, .7), .34)
SBZ = [3.32, 3.6, 4.4, 5.2, 5.7]
strands = lambda t: .07 * np.abs(np.sin(10 * t))
back = lathe(SBZ, [.74, .8, .76, .72, .66], [.22, .27, .28, .3, .38], cy=-.5, mod=strands)
curls = np.zeros(X.shape, bool)
for i, cx in enumerate((-.56, -.28, 0, .28, .56)):
    curls |= ell((cx, -.5, 3.42 + (.1 if i % 2 else 0)), (.17, .22, .17))
locks = np.zeros(X.shape, bool)
for s in (1, -1):
    locks |= cone((s * .58, .22, 5.45), (s * .62, .18, 4.62), .15, .11) | ell((s * .6, .17, 4.55), (.14, .14, .13))
hair = ((shell & ~facecut) | back | curls | locks) & ~(Z > 5.98)   # cap sits on the hair
fill(H, hair, "hair")
paint(H, hair & (np.abs(np.sin(X * 14 + Z * 2.2 + Y * 6)) < .22), "hair_d")
paint(H, hair & (np.abs(np.sin(X * 14 + Z * 2.2 + Y * 6)) > .96), "hair_l")
tb = np.arctan2(Y + .5, X)
paint(H, back & (Y < -.55) & (np.abs(np.sin(10 * tb)) < .3), "hair_d")
# face (front layer)
F = (Y > .35)
def px_(x, z, col):   # paint one face pixel at voxel centre (x, z) on the front layer
    paint(H, F & (np.abs(X - x) < .04) & (np.abs(Z - z) < .04), col)


for s in (1, -1):     # 2-wide x 3-tall anime eyes: dark lash row, pupil + highlight, warm iris
    px_(s * .15, 5.45, "eye_d"); px_(s * .25, 5.45, "eye_d")
    px_(s * .15 if s > 0 else -.25, 5.35, "eye_d"); px_(s * .25 if s > 0 else -.15, 5.35, "eye_w")
    px_(s * .15, 5.25, "eye_m"); px_(s * .25, 5.25, "eye_m")
    px_(s * .35, 5.15, "blush"); px_(s * .45, 5.15, "blush")
px_(-.05, 5.05, "mouth"); px_(.05, 5.05, "mouth"); px_(-.15, 5.15, "mouth"); px_(.15, 5.15, "mouth")
# back bow
for s in (1, -1):
    fill(H, ell((s * .3, -.86, 4.45), (.27, .1, .17)), "pink")
    paint(H, ell((s * .3, -.86, 4.45), (.27, .1, .17)) & (np.abs(X) < .16), "pink_d")
    tail = cone((s * .06, -.84, 4.36), (s * .25, -.8, 3.82), .065, .06)
    fill(H, tail, "pink"); paint(H, tail & (Z < 3.95), "gold")
fill(H, ell((0, -.9, 4.45), (.08, .08, .09)), "pink_d")
# cap
band = lathe([5.86, 6.12], [.73, .74], [.7, .71], cy=-.02)
fill(H, band, "hat")
paint(H, band & (Z < 5.97), "gold"); paint(H, band & (Z >= 5.97) & (Z < 6.05), "hat_rim")
crown = lathe([6.05, 6.14, 6.28, 6.4, 6.47], [.7, .83, .86, .8, .62], [.67, .79, .82, .76, .58], cy=-.04)
fill(H, crown, "hat")
paint(H, crown & (Z < 6.14), "hat_d"); paint(H, crown & (Z > 6.44) & (np.abs(X) < .45) & (np.abs(Y + .04) < .4), "hat_l")
vr = (X / .55) ** 2 + ((Y - .3) / .48) ** 2
visor = (Z >= 5.82) & (Z <= 5.93) & (Y > .5) & (vr <= 1.15)
fill(H, visor, "visor")
fill(H, ell((0, .78, 6.25), (.09, .07, .1)), "gold"); paint(H, ell((0, .84, 6.25), (.04, .03, .05)), "pink")
for s in (1, -1):
    fill(H, ell((s * .19, .74, 6.31), (.13, .06, .05)), "gold")

# ------------------------------------------------------------------ palette
CELL, GRID = 8, 8
img = bpy.data.images.new("palette", GRID * CELL, GRID * CELL, alpha=False)
px = np.ones((GRID * CELL, GRID * CELL, 4), np.float32); UVC = {}
for i, n in enumerate(NAMES):
    cx, cy = i % GRID, i // GRID
    px[cy * CELL:(cy + 1) * CELL, cx * CELL:(cx + 1) * CELL, :3] = [int(PAL[n][k:k + 2], 16) / 255 for k in (0, 2, 4)]
    UVC[i] = ((cx + .5) / GRID, (cy + .5) / GRID)
img.pixels.foreach_set(px.ravel())
img.filepath_raw = os.path.join(EXP, "palette.png"); img.file_format = 'PNG'; img.save()
mat = bpy.data.materials.new("ConductorPalette"); mat.use_nodes = True
nt = mat.node_tree; bsdf = nt.nodes["Principled BSDF"]
tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img; tex.interpolation = 'Closest'
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"]); bsdf.inputs["Roughness"].default_value = .8


# ------------------------------------------------------------------ greedy meshing
def mesh_part(name, g):
    P = {tuple(int(v) for v in idx): int(g[tuple(idx)]) for idx in np.argwhere(g >= 0)}
    org = Vector((X0, Y0, Z0)); quads = []
    for a in range(3):
        u, w = (a + 1) % 3, (a + 2) % 3
        for s in (1, -1):
            layers = {}
            for p, c in P.items():
                q = list(p); q[a] += s
                if tuple(q) not in P:
                    layers.setdefault(p[a], {})[(p[u], p[w])] = c
            for L, m in layers.items():
                seen = set()
                for (cu, cw) in sorted(m):
                    if (cu, cw) in seen:
                        continue
                    c = m[(cu, cw)]; W = 1
                    while m.get((cu, cw + W)) == c and (cu, cw + W) not in seen:
                        W += 1
                    Hh = 1
                    while all(m.get((cu + Hh, cw + k)) == c and (cu + Hh, cw + k) not in seen for k in range(W)):
                        Hh += 1
                    for i in range(Hh):
                        for k in range(W):
                            seen.add((cu + i, cw + k))
                    cs = []
                    for (du, dw) in ((0, 0), (Hh, 0), (Hh, W), (0, W)):
                        v = [0, 0, 0]; v[a] = L + (1 if s > 0 else 0); v[u] = cu + du; v[w] = cw + dw
                        cs.append(Vector(v) * V + org)
                    if s < 0:
                        cs.reverse()
                    quads.append((cs, c))
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
    for cs, c in quads:
        f = bm.faces.new([bm.verts.new(v) for v in cs])
        for l in f.loops:
            l[uvl].uv = UVC[c]
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); me.materials.append(mat)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    return ob, 2 * len(quads)


for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
sc = bpy.context.scene
objs, stats = {}, {}
for p in PARTS:
    objs[p], stats[p] = mesh_part(p, G[p])

# ------------------------------------------------------------------ skeleton (joint pivots, studs)
JOINTS = {"Body": ((0, 0, 3.0), "Root"), "Head": ((0, 0, 4.75), "Body"),
          "LegFL": ((-.74, 0, 4.25), "Body"), "LegFR": ((.74, 0, 4.25), "Body"),
          "LegBL": ((-.27, 0, 2.75), "Body"), "LegBR": ((.27, 0, 2.75), "Body")}
TAILS = {"Body": (0, 0, 4.5), "Head": (0, 0, 6.2), "LegFL": (-.86, 0, 2.8), "LegFR": (.86, 0, 2.8),
         "LegBL": (-.25, 0, .2), "LegBR": (.25, 0, .2)}
arm_data = bpy.data.armatures.new("ConductorRig"); rig = bpy.data.objects.new("ConductorRig", arm_data)
sc.collection.objects.link(rig); bpy.context.view_layer.objects.active = rig; rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones
r = eb.new("Root"); r.head = (0, 0, 0); r.tail = (0, 0, 1)
for n in PARTS:
    b = eb.new(n); b.head = JOINTS[n][0]; b.tail = TAILS[n]
for n in PARTS:
    eb[n].parent = eb[JOINTS[n][1]]
bpy.ops.object.mode_set(mode='OBJECT')
for n, ob in objs.items():
    vg = ob.vertex_groups.new(name=n); vg.add(list(range(len(ob.data.vertices))), 1.0, 'REPLACE')
    ob.parent = rig; mod = ob.modifiers.new("Armature", 'ARMATURE'); mod.object = rig


# ------------------------------------------------------------------ Studio assembler
def rb(v):
    return Vector((v[0], v[2], -v[1]))


def v3(v):
    return "Vector3.new(%.4f, %.4f, %.4f)" % tuple(v)


lo_all, hi_all = Vector((1e9,) * 3), Vector((-1e9,) * 3); rows = []
for n in PARTS:
    co = [v.co for v in objs[n].data.vertices]
    lo = Vector((min(c.x for c in co), min(c.y for c in co), min(c.z for c in co)))
    hi = Vector((max(c.x for c in co), max(c.y for c in co), max(c.z for c in co)))
    lo_all = Vector(map(min, lo_all, lo)); hi_all = Vector(map(max, hi_all, hi)); s = hi - lo
    rows.append('\t["%s"] = {center = %s, size = %s, pivot = %s, parent = "%s"},'
                % (n, v3(rb((lo + hi) / 2)), v3((s.x, s.z, s.y)), v3(rb(Vector(JOINTS[n][0]))), JOINTS[n][1]))
s_all = hi_all - lo_all
tmpl = open(os.path.join(HERE, "BuildConductorVoxelmon.template.lua"), encoding="utf-8").read()
open(os.path.join(EXP, "BuildConductorVoxelmon.lua"), "w", encoding="utf-8").write(
    tmpl.replace("--@LAYOUT", "\n".join(rows))
        .replace("--@ROOT", "center = %s, size = %s" % (v3(rb((lo_all + hi_all) / 2)), v3((s_all.x, s_all.z, s_all.y))))
        .replace("--@TRIS", str(sum(stats.values()))))

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "conductor_voxelmon.blend"))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=os.path.join(EXP, "conductor_rigged.fbx"), use_selection=False,
                         object_types={'ARMATURE', 'MESH'}, axis_forward='-Z', axis_up='Y', add_leaf_bones=False,
                         bake_anim=False, mesh_smooth_type='FACE', path_mode='COPY', embed_textures=True)
bpy.ops.object.select_all(action='DESELECT')
for n in PARTS:
    objs[n].select_set(True)
bpy.context.view_layer.objects.active = objs["Body"]
bpy.ops.export_scene.gltf(filepath=os.path.join(EXP, "conductor_parts.glb"), export_format='GLB', use_selection=True,
                          export_yup=True, export_skins=False, export_animations=False)

# ------------------------------------------------------------------ renders: hero 3/4 + turnaround (perspective)
sc.render.engine = 'BLENDER_EEVEE'; sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs["Color"].default_value = (.42, .3, .38, 1)
w.node_tree.nodes["Background"].inputs["Strength"].default_value = .9
sun = bpy.data.objects.new("key", bpy.data.lights.new("key", 'SUN')); sun.data.energy = 3.2; sun.data.angle = .2
sc.collection.objects.link(sun)
rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", 'SUN')); rim.data.energy = 1.6
rim.data.color = (1, .75, .9); sc.collection.objects.link(rim)
bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=6)
gm = bpy.data.meshes.new("ground"); bm.to_mesh(gm); bm.free()
gmat = bpy.data.materials.new("g"); gmat.use_nodes = True
gmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.32, .2, .27, 1)
gm.materials.append(gmat); ground = bpy.data.objects.new("ground", gm); sc.collection.objects.link(ground)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 85


def shoot(direction, path, rx, ry, height=3.3, dist=24):
    d = Vector(direction).normalized()
    cam.location = Vector((0, 0, height)) + d * dist + Vector((0, 0, dist * .12))
    cam.rotation_euler = (Vector((0, 0, height)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    ang = math.atan2(d.x, d.y)
    sun.rotation_euler = (math.radians(50), 0, -ang + math.radians(35) + math.pi)
    rim.rotation_euler = (math.radians(60), 0, -ang + math.radians(160) + math.pi)
    sc.render.resolution_x, sc.render.resolution_y = rx, ry; sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


shoot((.75, 1, 0), os.path.join(REN, "hero.png"), 900, 1100, dist=22)
shoot((.35, 1, 0), os.path.join(REN, "face.png"), 700, 700, height=5.4, dist=7)
tiles = []
for i, dvec in enumerate(((0, 1, 0), (-1, 0, 0), (0, -1, 0), (1, 0, 0))):
    f = os.path.join(REN, "view_%d.png" % i); shoot(dvec, f, 480, 720, dist=26)
    tiles.append(np.array(bpy.data.images.load(f).pixels[:], np.float32).reshape(720, 480, 4))
out = bpy.data.images.new("sheet", 1920, 720); out.pixels.foreach_set(np.concatenate(tiles, axis=1).ravel())
out.filepath_raw = os.path.join(REN, "turnaround.png"); out.file_format = 'PNG'; out.save()
print("TRIS", stats, sum(stats.values()))
print("DONE")
