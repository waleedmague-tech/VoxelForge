# Shared voxel toolkit for the Riptide pod models (machinery from the stud-voxel skill's storm_wyrm_brick.py, simplified).
# 1 grid cell = 1 design unit = brick_rig.S studs. Coordinates: x right, y up, z back (front = -z).
import bpy, math, os, sys
import numpy as np
from mathutils import Vector

SKILL = os.path.expanduser('~/.claude/skills/lihfolk-stud-voxel')
sys.path.insert(0, os.path.join(SKILL, 'scripts'))
import brick_rig
STUD_PNG = os.path.join(SKILL, 'assets', 'roblox_square_studs.png')


def hx(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def lin(c): return np.where(c > .04045, ((c + .055) / 1.055) ** 2.4, c / 12.92)


class Vox:
    def __init__(s, ID, lo, hi, studs_per_cell, here):
        s.ID = ID; s.lo = np.array(lo, float); s.hi = np.array(hi, float); s.S = studs_per_cell
        brick_rig.S = studs_per_cell
        s.OUT = os.path.join(here, 'out_' + ID); s.REN = os.path.join(s.OUT, 'render'); os.makedirs(s.REN, exist_ok=True)
        s.n = (s.hi - s.lo).astype(int)
        cx, cy, cz = (s.lo[k] + .5 + np.arange(s.n[k]) for k in range(3))
        s.X, s.Y, s.Z = np.meshgrid(cx, cy, cz, indexing='ij'); s.AX = np.abs(s.X)
        s.col = np.zeros((*s.n, 3), np.float32); s.kind = np.zeros(s.n, np.int8)
        s.pid = np.zeros(s.n, np.int32); s.lvl = np.zeros(s.n, np.float32); s._id = 10
        s.GLOW = {}

    # ---------- masks
    def newid(s): s._id += 1; return s._id
    def put(s, m, rgb, k=1, p=0, l=0.0):
        s.col[m] = rgb; s.kind[m] = k; s.pid[m] = p; s.lvl[m] = l
    def ell(s, c, r):
        px, py, pz = (s.X - c[0]) / r[0], (s.Y - c[1]) / r[1], (s.Z - c[2]) / r[2]
        k0 = np.sqrt(px * px + py * py + pz * pz)
        k1 = np.sqrt((px / r[0]) ** 2 + (py / r[1]) ** 2 + (pz / r[2]) ** 2) + 1e-9
        return k0 * (k0 - 1) / k1
    @staticmethod
    def smin(a, b, k):
        h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
    def box(s, x0, x1, y0, y1, z0, z1, sym=True):
        xx = s.AX if sym else s.X
        return (xx > x0) & (xx < x1) & (s.Y > y0) & (s.Y < y1) & (s.Z > z0) & (s.Z < z1)
    def ball(s, c, r): return (s.X - c[0]) ** 2 + (s.Y - c[1]) ** 2 + (s.Z - c[2]) ** 2 < r * r
    def cap(s, a, b, ra, rb):
        a = np.array(a, float); b = np.array(b, float); ab = b - a
        mn = np.minimum(a, b) - max(ra, rb) - 1; mx = np.maximum(a, b) + max(ra, rb) + 1
        i0 = [max(0, int(mn[k] - s.lo[k])) for k in range(3)]; i1 = [min(s.n[k], int(mx[k] - s.lo[k]) + 1) for k in range(3)]
        sl = tuple(slice(i0[k], i1[k]) for k in range(3))
        xs, ys, zs = s.X[sl], s.Y[sl], s.Z[sl]
        t = np.clip(((xs - a[0]) * ab[0] + (ys - a[1]) * ab[1] + (zs - a[2]) * ab[2]) / (ab.dot(ab) + 1e-9), 0, 1)
        d = np.sqrt((xs - a[0] - ab[0] * t) ** 2 + (ys - a[1] - ab[1] * t) ** 2 + (zs - a[2] - ab[2] * t) ** 2)
        out = np.zeros(s.n, bool); out[sl] = d <= ra + (rb - ra) * t
        return out
    def chain(s, pts, radii):
        m = np.zeros(s.n, bool)
        for i in range(len(pts) - 1): m |= s.cap(pts[i], pts[i + 1], radii[i], radii[i + 1])
        return m
    @staticmethod
    def catmull(P, step=.4):
        P = np.array(P, float); P = np.vstack([P[0] * 2 - P[1], P, P[-1] * 2 - P[-2]]); out = []
        for i in range(1, len(P) - 2):
            p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
            m = max(2, int(np.linalg.norm(p2 - p1) / step))
            for t in np.linspace(0, 1, m, endpoint=False):
                t2, t3 = t * t, t * t * t
                out.append(.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
        out.append(P[-2]); return np.array(out)
    def tube(s, C, radii):
        """capsule chain along a dense polyline with per-point radius"""
        m = np.zeros(s.n, bool)
        for i in range(len(C) - 1): m |= s.cap(C[i], C[i + 1], radii[i], radii[i + 1])
        return m

    # ---------- finish: edge shading + palette snap
    def finish(s, palette):
        dark = np.zeros(s.n, bool)
        for ax in range(3):
            for sg in (1, -1):
                np_ = np.roll(s.pid, sg, axis=ax); nl = np.roll(s.lvl, sg, axis=ax)
                dark |= (s.pid > 0) & (np_ > 0) & (np_ != s.pid) & ((nl > s.lvl) | ((nl == s.lvl) & (np_ > s.pid)))
        s.col = np.clip(s.col, 0, 1)
        PAL = np.array([hx(h) for h in palette]); sol = s.kind == 1
        cs = s.col[sol]; dd = ((cs[:, None, :] - PAL[None]) ** 2).sum(-1)
        s.col[sol] = PAL[np.argmin(dd, 1)]
        s.col[dark & (s.kind == 1)] *= .84              # edge shading AFTER the snap so whites never turn into another palette colour
        print('PALETTE', len(PAL), 'bricks', int((s.kind > 0).sum()))

    # ---------- preview mesh (studs)
    def _build(s, name, mask):
        solid = s.kind > 0; verts = []; faces = []; cols = []; uvs = []; nv = 0
        def exposed(m, ax, sg):
            nb = np.roll(solid, -sg, axis=ax); sl = [slice(None)] * 3; sl[ax] = -1 if sg > 0 else 0; nb[tuple(sl)] = False
            return m & ~nb
        for ax in range(3):
            u, w = [k for k in range(3) if k != ax]
            for sg in (1, -1):
                e = np.argwhere(exposed(mask, ax, sg))
                if not len(e): continue
                base = s.lo + e; off = np.zeros(3); off[ax] = 1 if sg > 0 else 0
                q = []; t = []
                for du, dw in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    dd_ = off.copy(); dd_[u] = du; dd_[w] = dw; q.append(base + dd_)
                    t.append(np.stack([(e[:, u] + du) / 16.0, (e[:, w] + dw) / 16.0], 1))
                q = np.stack(q, 1); t = np.stack(t, 1); k = len(e)
                idx = nv + np.arange(4 * k).reshape(k, 4)
                if not ((sg > 0) != (ax == 1)): q = q[:, ::-1]; t = t[:, ::-1]
                verts.append(q.reshape(-1, 3)); faces.append(idx); nv += 4 * k; uvs.append(t.reshape(-1, 2))
                cols.append(np.repeat(s.col[e[:, 0], e[:, 1], e[:, 2]], 4, axis=0))
        Vt = np.concatenate(verts) * s.S; Cv = np.concatenate(cols); UV = np.concatenate(uvs)
        Vb = np.stack([Vt[:, 0], Vt[:, 2], Vt[:, 1]], 1)
        me = bpy.data.meshes.new(name); me.from_pydata(Vb.tolist(), [], np.concatenate(faces).tolist())
        ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        ca.data.foreach_set('color', np.concatenate([lin(np.clip(Cv, 0, 1)), np.ones((len(Cv), 1))], 1).ravel())
        ul = me.uv_layers.new(name='UVMap'); li = np.zeros(len(me.loops), np.int64); me.loops.foreach_get('vertex_index', li)
        ul.data.foreach_set('uv', UV[li].ravel())
        ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob

    def preview(s, views, scale_hint, res=900):
        """views: list of (name, target(x,y,z design units), dist studs, az, el, ortho_scale or None, lens)"""
        for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
        body = s._build(s.ID, s.kind == 1)
        m = bpy.data.materials.new('Brick'); m.use_nodes = True
        nt = m.node_tree; bs = nt.nodes['Principled BSDF']; at = nt.nodes.new('ShaderNodeAttribute'); at.attribute_name = 'Col'
        bs.inputs['Roughness'].default_value = .55
        tx = nt.nodes.new('ShaderNodeTexImage'); tx.image = bpy.data.images.load(STUD_PNG); tx.image.colorspace_settings.name = 'Non-Color'
        mx = nt.nodes.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'OVERLAY'; mx.inputs['Factor'].default_value = 1
        nt.links.new(at.outputs['Color'], mx.inputs[6]); nt.links.new(tx.outputs['Color'], mx.inputs[7]); nt.links.new(mx.outputs[2], bs.inputs['Base Color'])
        body.data.materials.append(m)
        for k, c_ in s.GLOW.items():
            if not (s.kind == k).any(): continue
            o = s._build('Glow%d' % k, s.kind == k)
            gm = bpy.data.materials.new('Glow%d' % k); gm.use_nodes = True; b2 = gm.node_tree.nodes['Principled BSDF']
            cl = (*lin(c_), 1); b2.inputs['Base Color'].default_value = cl; b2.inputs['Emission Color'].default_value = cl
            b2.inputs['Emission Strength'].default_value = 3.0; o.data.materials.append(gm)
        sc = bpy.context.scene
        ENG = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items.keys() else 'BLENDER_EEVEE_NEXT'
        for nm, e, rot, an in (('Sun', 3.0, (52, 0, -12), 22), ('FillL', 1.6, (62, 0, -80), 40), ('FillR', 1.8, (62, 0, 80), 40), ('Back', 1.0, (60, 0, 170), 40)):
            L_ = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'SUN')); sc.collection.objects.link(L_)
            L_.data.energy = e; L_.data.angle = math.radians(an); L_.rotation_euler = tuple(math.radians(v_) for v_ in rot)
        sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = sc.render.resolution_y = res
        sc.world = sc.world or bpy.data.worlds.new('W'); sc.world.color = (.62, .76, .9)
        for attr in ('use_gtao', 'use_raytracing'):
            try: setattr(sc.eevee, attr, True)
            except Exception: pass
        cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 5000
        sc.render.engine = ENG
        for (nm, tgt, dist, az, el, ortho, lens) in views:
            t = Vector((tgt[0] * s.S, tgt[2] * s.S, tgt[1] * s.S))
            dv = Vector((math.cos(math.radians(el)) * math.sin(math.radians(az)), -math.cos(math.radians(el)) * math.cos(math.radians(az)), math.sin(math.radians(el))))
            cam.location = t + dv * dist; cam.rotation_euler = (t - cam.location).to_track_quat('-Z', 'Y').to_euler(); cam.data.lens = lens
            cam.data.type = 'ORTHO' if ortho else 'PERSP'
            if ortho: cam.data.ortho_scale = ortho
            sc.render.filepath = os.path.join(s.REN, '%s_%s.png' % (s.ID, nm)); bpy.ops.render.render(write_still=True)

    def rig_export(s, RIG, overrides, pose, render=True):
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(s.OUT, s.ID + '.blend'))
        return brick_rig.export(s.ID, s.OUT, s.lo, s.kind, s.col, RIG, overrides, glow=s.GLOW, pose=pose, render=render)
