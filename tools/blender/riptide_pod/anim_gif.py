# Blender script: import a rigged GLB, drive a procedural swim wave through the spine bones, render frames (Workbench), build a GIF.
# usage: blender -b --factory-startup --python anim_gif.py -- <glb> <outdir> <prefix> <bone prefix> <amp deg> <waves> [frames] [az] [el]
import bpy, sys, os, math
from mathutils import Vector, Euler
a = sys.argv[sys.argv.index('--') + 1:]
glb, out, pre, bp, amp, waves = a[0], a[1], a[2], a[3], float(a[4]), float(a[5])
N = int(a[6]) if len(a) > 6 else 24; az = float(a[7]) if len(a) > 7 else -35; el = float(a[8]) if len(a) > 8 else 30
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
sc = bpy.context.scene
arm = [o for o in sc.objects if o.type == 'ARMATURE'][0]
meshes = [o for o in sc.objects if o.type == 'MESH' and any(m.type == 'ARMATURE' for m in o.modifiers)]
for o in [o for o in sc.objects if o.type == 'MESH' and o not in meshes]: o.hide_render = True
sc.render.engine = 'BLENDER_WORKBENCH'; sh = sc.display.shading
sh.light = 'STUDIO'; sh.color_type = 'VERTEX'; sh.show_shadows = False; sh.show_cavity = True
R = 520; sc.render.resolution_x = sc.render.resolution_y = R; sc.view_settings.view_transform = 'Standard'
sc.world = bpy.data.worlds.new('W'); sc.world.color = (.75, .85, .95)
pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
mn = Vector([min(p[i] for p in pts) for i in range(3)]); mx = Vector([max(p[i] for p in pts) for i in range(3)])
cen = (mn + mx) / 2; size = (mx - mn).length
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = size * 1.05; cam.data.clip_end = size * 10
azr, elr = math.radians(az), math.radians(el)
cam.location = cen + Vector((math.sin(azr) * math.cos(elr), -math.cos(azr) * math.cos(elr), math.sin(elr))) * size * 2
cam.rotation_euler = (cen - cam.location).to_track_quat('-Z', 'Y').to_euler()
sp = sorted([b.name for b in arm.data.bones if b.name.startswith(bp)], key=lambda s: int(s.split('_')[-1]))
for f in range(N):
    ph = f / N * 2 * math.pi
    for i, nm in enumerate(sp):
        pb = arm.pose.bones[nm]; pb.rotation_mode = 'XYZ'
        w = math.sin(ph - i / len(sp) * waves * 2 * math.pi)
        pb.rotation_euler = Euler((0, 0, math.radians(amp * w * (.5 + .5 * i / len(sp)))))
    if 'jaw' in arm.pose.bones:
        jb = arm.pose.bones['jaw']; jb.rotation_mode = 'XYZ'; jb.rotation_euler = Euler((math.radians(-14 - 12 * math.sin(ph * 2)), 0, 0))
    bpy.context.view_layer.update()
    sc.render.filepath = os.path.join(out, '%s_%02d.png' % (pre, f)); bpy.ops.render.render(write_still=True)
print('ANIM_OK', N)
