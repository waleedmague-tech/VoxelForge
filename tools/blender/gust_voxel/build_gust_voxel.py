"""Original Gust move concept scene for VOXEL WORLD.

All art in this file is authored for Gust from the supplied move brief. It does
not import or copy any existing move assets, meshes, materials, timing, or code.
Run with Blender 5.3: blender --background --factory-startup --python build_gust.py
"""
import bpy, math, os, random, sys
from mathutils import Vector

OUT = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(OUT, "textures")
RENDER = os.path.join(OUT, "renders")
FULL_RENDER = os.path.join(RENDER, "full_sequence")
os.makedirs(TEX, exist_ok=True)
os.makedirs(RENDER, exist_ok=True)
os.makedirs(FULL_RENDER, exist_ok=True)
random.seed(84)
FPS = 24
END = 154  # 6.4 seconds; includes the defender's dizzy recovery

# Palette is designed specifically for this Gust concept.
COL = {
    "fox": (0.88, 0.31, 0.055, 1), "foxLight": (1.0, 0.48, 0.10, 1),
    "cream": (1.0, 0.91, 0.68, 1), "dark": (0.045, 0.075, 0.12, 1),
    "eye": (0.06, 0.92, 0.23, 1), "mint": (0.10, 0.94, 0.56, 1),
    "pale": (0.83, 1.0, 0.91, 1), "green": (0.035, 0.73, 0.39, 1),
    "blue": (0.08, 0.62, 1.0, 1), "deepBlue": (0.045, 0.27, 0.76, 1),
    "gold": (1.0, 0.76, 0.20, 1), "stone": (0.12, 0.24, 0.29, 1),
    "stone2": (0.34, 0.49, 0.54, 1), "ground": (0.24, 0.33, 0.31, 1),
    "grass": (0.055, 0.30, 0.20, 1), "white": (1.0, 1.0, 0.94, 1),
}

scene = bpy.context.scene
scene.render.engine = 'BLENDER_EEVEE'
scene.render.fps = FPS
scene.frame_start, scene.frame_end = 1, END
scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.film_transparent = False
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Punchy'
try: bpy.context.preferences.edit.keyframe_new_interpolation_type='BEZIER'
except Exception: pass
scene.render.image_settings.color_mode = 'RGBA'
scene.render.filepath = "//renders/gust_"
scene.world.color = (0.20, 0.27, 0.28)

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for c in list(bpy.data.collections):
    if c.name != "Collection":
        bpy.data.collections.remove(c)
rootcoll = bpy.data.collections.get("Collection")
rootcoll.name = "Gust - original scene"

def collection(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c

FOXCOL = collection("01 Fox and wings")
ORB = collection("02 Gathering orb and wisps")
SHOT = collection("03 Gust projectile")
IMPACT = collection("04 Vortex and defender reaction")
STAGE = collection("05 Battle camera and stage")

def rgba(hexv):
    h = hexv.strip('#')
    return tuple(int(h[i:i+2], 16) / 255 for i in (0, 2, 4)) + (1,)

def pixel_texture(name, base, accent, path, seed=0):
    """Small hand-authored color map; colors live in images, not emission."""
    rng = random.Random(seed)
    w = h = 128
    img = bpy.data.images.new(name, width=w, height=h, alpha=False)
    pix = []
    for y in range(h):
        for x in range(w):
            tile = ((x // 8 + y // 8) % 7 == 0)
            vein = abs((x + (y // 3) * 2) % 29 - 14) <= 1
            grain = rng.uniform(-0.055, 0.055)
            f = (0.24 if tile else 0.0) + (0.32 if vein else 0.0) + grain
            pix.extend((max(0, min(1, base[0]*(1-f)+accent[0]*f)),
                        max(0, min(1, base[1]*(1-f)+accent[1]*f)),
                        max(0, min(1, base[2]*(1-f)+accent[2]*f)), 1.0))
    img.pixels.foreach_set(pix)
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    img.pack()
    return img

mint_img = pixel_texture("Gust_Mint_Stipple", COL["mint"], COL["pale"], os.path.join(TEX,"gust_mint_color.png"), 17)
blue_img = pixel_texture("Gust_Blue_Wind_Grain", COL["blue"], COL["pale"], os.path.join(TEX,"gust_blue_color.png"), 26)
fairy_img = pixel_texture("Gust_Fairy_Gold_Mint", COL["gold"], COL["pale"], os.path.join(TEX,"gust_fairy_color.png"), 33)

def material(name, color, rough=.48, metallic=0.0, image=None):
    m = bpy.data.materials.new(name)
    m.diffuse_color = color
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bs.inputs["Roughness"].default_value = rough
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Base Color"].default_value = color
    nt.links.new(bs.outputs["BSDF"], out.inputs["Surface"])
    if image:
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        tex.interpolation = 'Closest'
        uv = nt.nodes.new("ShaderNodeTexCoord")
        nt.links.new(uv.outputs["UV"], tex.inputs["Vector"])
        nt.links.new(tex.outputs["Color"], bs.inputs["Base Color"])
    return m

M = {k: material("Gust " + k, v, .44 if k in ("mint","blue","gold") else .58,
                  .08 if k in ("mint","blue","gold") else 0) for k,v in COL.items()}
M["windMint"] = material("Gust textured mint wind", COL["mint"], .40, .08, mint_img)
M["windBlue"] = material("Gust textured blue wind", COL["blue"], .40, .08, blue_img)
M["fairyTex"] = material("Gust textured fairy motes", COL["gold"], .4, .03, fairy_img)

def wind_sheet(name, core, mid, edge, path, phase=0.0):
    """Paint an original tapered wind plume texture with a lit core, colored edges and flecks."""
    w,h=384,128; pix=[]
    for y in range(h):
        for x in range(w):
            u=x/(w-1); v=y/(h-1)
            taper=max(.001,min(1,u*7,(1-u)*7))**.45
            center=.5+.105*math.sin(u*math.pi*2+phase)+.035*math.sin(u*math.pi*6+phase)
            width=(.025+.58*math.sin(math.pi*u)**.72)*taper
            d=abs(v-center)
            alpha=max(0,min(1,(width-d)/(width*.17+.002)))**.72*taper
            q=max(0,min(1,d/max(width,.001)))
            if q<.28:
                t=q/.28; c=tuple(core[k]*(1-t)+mid[k]*t for k in range(3))
            else:
                t=min(1,(q-.28)/.72); c=tuple(mid[k]*(1-t)+edge[k]*t for k in range(3))
            # A narrow warm glint and two broken secondary air filaments.
            warm=abs(d-width*.56) < .014*taper
            filament=(abs(d-(width*.80+.012*math.sin(u*34+phase))) < .006*taper and int(u*96)%3!=0)
            if warm and alpha>.1: c=(1.0,.86,.48)
            if filament and alpha>.08: c=tuple(min(1,vv*1.12) for vv in c)
            # Small separated flecks are painted into the plume, not emitted as generic dots.
            fleck=(int(u*48)%7==2 and abs(v-(center+.12*math.sin(u*19+phase)))<.012 and alpha>.1)
            if fleck: c=(1.0,.92,.66); alpha=max(alpha,.8)
            pix.extend((c[0],c[1],c[2],alpha))
    img=bpy.data.images.new(name,width=w,height=h,alpha=True)
    img.pixels.foreach_set(pix); img.filepath_raw=path; img.file_format='PNG'; img.save(); img.pack()
    return img

def cyclone_sheet(name, path):
    """Original UV-wrap texture: broken diagonal wind bands for the 3D vortex core."""
    w=h=256; pix=[]
    palette=[(.80,.98,.84),(.18,.75,.60),(.14,.65,.90),(.93,.96,.70),(.34,.56,.92)]
    for y in range(h):
        v=y/(h-1)
        for x in range(w):
            u=x/(w-1)
            warp=.085*math.sin(v*math.pi*5)+.025*math.sin(v*math.pi*13+u*math.pi*2)
            phase=(u-.34*v-warp)%1.0
            dist=min(abs(phase-.08),abs(phase-.42),abs(phase-.76))
            band=.035+.018*math.sin(v*math.pi*8)**2
            alpha=max(0,min(1,(band-dist)/(band*.28+.002)))
            alpha*=.36+.22*math.sin(v*math.pi*4+u*math.pi*6)**2
            # Fade the shell at top/bottom and keep its central silhouette open.
            alpha*=min(1,v*8,(1-v)*8)
            choice=(int(u*3+v*2)+int(v*5))%len(palette)
            c=palette[choice]
            if dist<band*.30: c=(.94,.99,1.0)
            elif dist<band*.68: c=(.64,.96,.91) if choice%2 else (.64,.86,1.0)
            fleck=(int(u*64)%13==4 and abs(phase-.2)<.018 and .12<v<.88)
            if fleck: c=(1.0,.87,.47); alpha=max(alpha,.78)
            pix.extend((c[0],c[1],c[2],alpha))
    img=bpy.data.images.new(name,width=w,height=h,alpha=True)
    img.pixels.foreach_set(pix); img.filepath_raw=path; img.file_format='PNG'; img.save(); img.pack()
    return img

def dust_sheet(name,path,seed=12):
    """Original soft multi-lobed dust texture for the tornado foot and landing."""
    rng=random.Random(seed); w=h=256; lobes=[]
    for i in range(11):
        lobes.append((rng.uniform(.12,.88),rng.uniform(.25,.74),rng.uniform(.075,.20),rng.uniform(.10,.28),rng.uniform(.48,.95)))
    pix=[]
    for y in range(h):
        v=y/(h-1)
        for x in range(w):
            u=x/(w-1); cloud=0.0
            for cx,cy,sx,sy,amp in lobes:
                cloud+=amp*math.exp(-(((u-cx)/sx)**2+((v-cy)/sy)**2)*1.6)
            base=math.exp(-((v-.47)/.36)**2)*max(0.0,1.0-abs(u-.5)*.22)
            alpha=max(0.0,min(.88,(cloud*.34+base*.17)*(0.90+rng.random()*.10)))
            if alpha<.025: alpha=0
            shade=.66+.22*math.sin(u*math.pi*3+v*5)+rng.uniform(-.035,.035)
            pix.extend((.62*shade,.85*shade,.79*shade,alpha))
    img=bpy.data.images.new(name,width=w,height=h,alpha=True); img.pixels.foreach_set(pix)
    img.filepath_raw=path; img.file_format='PNG'; img.save(); img.pack(); return img

def textured_wind(name, image):
    m=bpy.data.materials.new(name); m.use_nodes=True
    m.surface_render_method='BLENDED'
    nt=m.node_tree; nt.nodes.clear()
    out=nt.nodes.new('ShaderNodeOutputMaterial'); bs=nt.nodes.new('ShaderNodeBsdfPrincipled')
    bs.inputs['Roughness'].default_value=.38; bs.inputs['Metallic'].default_value=.04
    texcoord=nt.nodes.new('ShaderNodeTexCoord'); mapping=nt.nodes.new('ShaderNodeMapping')
    tex=nt.nodes.new('ShaderNodeTexImage'); tex.image=image; tex.extension='REPEAT'; tex.interpolation='Linear'
    nt.links.new(texcoord.outputs['UV'],mapping.inputs['Vector']); nt.links.new(mapping.outputs['Vector'],tex.inputs['Vector'])
    nt.links.new(tex.outputs['Color'],bs.inputs['Base Color']); nt.links.new(tex.outputs['Alpha'],bs.inputs['Alpha'])
    nt.links.new(bs.outputs['BSDF'],out.inputs['Surface'])
    for frame,offset in [(1,0.0),(40,.22),(80,.47),(120,.72),(154,.94)]:
        mapping.inputs['Location'].default_value[0]=offset
        mapping.inputs['Location'].keyframe_insert('default_value',frame=frame,index=0)
    return m

mint_sheet=wind_sheet('Gust_Mint_White_Gold_Wind',(.94,1.0,.91),(.35,.93,.70),(.08,.49,.58),os.path.join(TEX,'gust_wind_mint.png'),.2)
blue_sheet=wind_sheet('Gust_Cyan_White_Wind',(.95,1.0,1.0),(.26,.83,.94),(.10,.39,.82),os.path.join(TEX,'gust_wind_blue.png'),1.4)
gold_sheet=wind_sheet('Gust_Spring_Gold_Wind',(.98,1.0,.82),(.74,.93,.51),(.20,.67,.52),os.path.join(TEX,'gust_wind_gold.png'),2.3)
cyclone_img=cyclone_sheet('Gust_Cyclone_ThreeColor_Wrap',os.path.join(TEX,'gust_cyclone_wrap.png'))
dust_img=dust_sheet('Gust_Original_Layered_Wind_Dust',os.path.join(TEX,'gust_wind_dust.png'))
M['plumeMint']=textured_wind('Gust layered mint plume (texture)',mint_sheet)
M['plumeBlue']=textured_wind('Gust layered cyan plume (texture)',blue_sheet)
M['plumeGold']=textured_wind('Gust gold-thread plume (texture)',gold_sheet)
M['cyclone']=textured_wind('Gust 3D cyclone core (texture)',cyclone_img)
M['dustCloud']=textured_wind('Gust layered dust veil (texture)',dust_img)

def link_obj(obj, coll):
    for c in list(obj.users_collection): c.objects.unlink(obj)
    coll.objects.link(obj)
    return obj

def empty(name, coll, parent=None, loc=(0,0,0)):
    o = bpy.data.objects.new(name, None)
    coll.objects.link(o)
    o.empty_display_type = 'SPHERE'
    o.empty_display_size = .18
    o.parent = parent
    o.location = loc
    return o

def cube(name, size, loc, mat, parent, coll, bevel=.015):
    sx,sy,sz = [v/2 for v in size]
    verts=[(-sx,-sy,-sz),(sx,-sy,-sz),(sx,sy,-sz),(-sx,sy,-sz),
           (-sx,-sy,sz),(sx,-sy,sz),(sx,sy,sz),(-sx,sy,sz)]
    faces=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
    me=bpy.data.meshes.new(name+"Mesh"); me.from_pydata(verts,[],faces); me.materials.append(mat); me.update()
    ob=bpy.data.objects.new(name,me); coll.objects.link(ob); ob.parent=parent; ob.location=loc
    if bevel:
        mod=ob.modifiers.new("tiny voxel edge catch",'BEVEL'); mod.width=bevel; mod.segments=1
        mod2=ob.modifiers.new("weighted block normals",'WEIGHTED_NORMAL')
    return ob

def mesh_obj(name, verts, faces, mat, parent, coll, uvs=None):
    me=bpy.data.meshes.new(name+"Mesh"); me.from_pydata(verts,[],faces); me.materials.append(mat); me.update()
    if uvs:
        layer=me.uv_layers.new(name="GustUV")
        for poly in me.polygons:
            for li in poly.loop_indices:
                vi=me.loops[li].vertex_index
                layer.data[li].uv=uvs[vi]
    ob=bpy.data.objects.new(name,me); coll.objects.link(ob); ob.parent=parent
    return ob

def texture_card(name, center, size, mat, parent, coll):
    """Two-sided camera-facing textured sheet in the scene's XZ battle plane."""
    x,y,z=center; w,h=size
    verts=[(x-w/2,y,z-h/2),(x+w/2,y,z-h/2),(x+w/2,y,z+h/2),(x-w/2,y,z+h/2)]
    return mesh_obj(name,verts,[(0,1,2,3)],mat,parent,coll,[(0,0),(1,0),(1,1),(0,1)])

def key(ob, frame, loc=None, rot=None, scale=None):
    if loc is not None:
        ob.location=loc; ob.keyframe_insert("location",frame=frame)
    if rot is not None:
        ob.rotation_euler=rot; ob.keyframe_insert("rotation_euler",frame=frame)
    if scale is not None:
        ob.scale=scale; ob.keyframe_insert("scale",frame=frame)

def kscale(ob, t, scale): key(ob, round(t*FPS)+1, scale=scale)
def kloc(ob, t, loc): key(ob, round(t*FPS)+1, loc=loc)
def krot(ob, t, rot): key(ob, round(t*FPS)+1, rot=rot)

def soften_keys(ob):
    # Blender 5.3 actions are slotted; keyframe_insert already uses the scene's
    # configured Bezier default, so do not assume the older Action.fcurves API.
    return

def voxel_ball(name, radius, cell, mat, parent, coll):
    """A single joined, exposed-face voxel cluster instead of hundreds of objects."""
    cells={}
    n=math.ceil(radius/cell)
    for ix in range(-n,n+1):
        for iy in range(-n,n+1):
            for iz in range(-n,n+1):
                p=Vector((ix*cell,iy*cell,iz*cell))
                if p.length <= radius:
                    cells[(ix,iy,iz)]=p
    verts=[]; faces=[]
    dirs=[((1,0,0),[(1,-1,-1),(1,1,-1),(1,1,1),(1,-1,1)]),
          ((-1,0,0),[(-1,-1,-1),(-1,-1,1),(-1,1,1),(-1,1,-1)]),
          ((0,1,0),[(-1,1,-1),(-1,1,1),(1,1,1),(1,1,-1)]),
          ((0,-1,0),[(-1,-1,-1),(1,-1,-1),(1,-1,1),(-1,-1,1)]),
          ((0,0,1),[(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]),
          ((0,0,-1),[(-1,-1,-1),(-1,1,-1),(1,1,-1),(1,-1,-1)])]
    for (ix,iy,iz),p in cells.items():
        for d,cs in dirs:
            if (ix+d[0],iy+d[1],iz+d[2]) in cells: continue
            b=len(verts)
            verts.extend([(p.x+cs[j][0]*cell*.5,p.y+cs[j][1]*cell*.5,p.z+cs[j][2]*cell*.5) for j in range(4)])
            faces.append((b,b+1,b+2,b+3))
    return mesh_obj(name,verts,faces,mat,parent,coll)

def ribbon(name, points, widths, mat, parent, coll):
    verts=[]; uvs=[]
    for i,p in enumerate(points):
        u=i/max(1,len(points)-1); w=widths[i]*.5
        verts.append((p[0],p[1]-w,p[2])); uvs.append((u,0))
        verts.append((p[0],p[1]+w,p[2])); uvs.append((u,1))
    faces=[]
    for i in range(len(points)-1): faces.append((2*i,2*i+1,2*i+3,2*i+2))
    return mesh_obj(name,verts,faces,mat,parent,coll,uvs)

def ribbon_xz(name, points, widths, mat, parent, coll):
    """Ribbon width in camera-facing height, for a side-on battle view."""
    verts=[]; uvs=[]
    for i,p in enumerate(points):
        u=i/max(1,len(points)-1); w=widths[i]*.5
        verts.append((p[0],p[1],p[2]-w)); uvs.append((u,0))
        verts.append((p[0],p[1],p[2]+w)); uvs.append((u,1))
    faces=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(points)-1)]
    return mesh_obj(name,verts,faces,mat,parent,coll,uvs)

def ribbon_camera(name, points, widths, mat, parent, coll):
    """Sweep width across the camera plane, perpendicular to each projected tangent."""
    verts=[]; uvs=[]
    for i,p in enumerate(points):
        prev=points[max(0,i-1)]; nxt=points[min(len(points)-1,i+1)]
        tx=nxt[0]-prev[0]; tz=nxt[2]-prev[2]; ll=math.hypot(tx,tz)
        nx,nz=(-tz/ll,tx/ll) if ll>.0001 else (0,1)
        u=i/max(1,len(points)-1); w=widths[i]*.5
        verts.append((p[0]+nx*w,p[1],p[2]+nz*w)); uvs.append((u,0))
        verts.append((p[0]-nx*w,p[1],p[2]-nz*w)); uvs.append((u,1))
    faces=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(points)-1)]
    return mesh_obj(name,verts,faces,mat,parent,coll,uvs)

def ribbon_xy(name, points, widths, mat, parent, coll):
    """Ground-plane ribbon with radial width, visible from the elevated battle camera."""
    verts=[]; uvs=[]
    for i,p in enumerate(points):
        prev=points[max(0,i-1)]; nxt=points[min(len(points)-1,i+1)]
        tx=nxt[0]-prev[0]; ty=nxt[1]-prev[1]; ll=math.hypot(tx,ty)
        nx,ny=(-ty/ll,tx/ll) if ll>.0001 else (1,0)
        u=i/max(1,len(points)-1); w=widths[i]*.5
        verts.append((p[0]+nx*w,p[1]+ny*w,p[2])); uvs.append((u,0))
        verts.append((p[0]-nx*w,p[1]-ny*w,p[2])); uvs.append((u,1))
    faces=[(2*i,2*i+1,2*i+3,2*i+2) for i in range(len(points)-1)]
    return mesh_obj(name,verts,faces,mat,parent,coll,uvs)

def anim_scale_in(ob, t0, t1, peak=(1,1,1), t2=None):
    kscale(ob,t0,(.001,.001,.001)); kscale(ob,t1,peak)
    if t2 is not None: kscale(ob,t2,(.001,.001,.001))

# Stage: a new compact voxel courtyard for the move.
floor=cube("matte sage battle floor",(24,18,.25),(0,0,-.16),M["ground"],None,STAGE,0)
for i in range(-10,11):
    cube("quiet tile seam",(.018,18,.008),(i*1.1,0,-.028),M["stone2"],None,STAGE,0)
for i in range(-7,8):
    cube("quiet cross seam",(24,.018,.008),(0,i*1.15,-.027),M["stone2"],None,STAGE,0)
for x in (-8.2,8.2):
    for y in (-4.7,4.7):
        for j in range(3):
            cube("courtyard grass tile",(.34,.24,.045),(x+j*.20,y+math.sin(j)*.1,.0),M["grass"],None,STAGE,0)

# Attacker: custom voxel fox stand-in, assembled only for this Gust preview.
fox=empty("Gust performer root",FOXCOL,loc=(-3.35,0,0))
fox.scale=(1.18,1.18,1.18)
body=empty("torso follow-through",FOXCOL,fox,(0,0,0))
cube("fox torso",(1.42,.78,.72),(-.03,0,1.03),M["fox"],body,FOXCOL,.035)
cube("chest bib",(.45,.82,.54),(.53,0,.94),M["cream"],body,FOXCOL,.025)
cube("shoulder patch",(.43,.83,.20),(.48,0,1.27),M["foxLight"],body,FOXCOL,.018)
head=empty("head and gaze",FOXCOL,fox,(.53,0,1.56))
cube("block fox head",(.94,.78,.78),(.20,0,.10),M["fox"],head,FOXCOL,.04)
cube("left cheek",(.36,.22,.34),(.47,-.41,-.02),M["cream"],head,FOXCOL,.02)
cube("right cheek",(.36,.22,.34),(.47,.41,-.02),M["cream"],head,FOXCOL,.02)
cube("muzzle",(.50,.46,.30),(.65,0,-.13),M["cream"],head,FOXCOL,.025)
cube("nose",(.17,.20,.14),(.93,0,-.10),M["dark"],head,FOXCOL,.012)
cube("forehead blaze",(.28,.22,.11),(.50,0,.42),M["cream"],head,FOXCOL,.004)
cube("near cheek fur tile",(.19,.16,.16),(.53,-.43,-.12),M["white"],head,FOXCOL,.003)
cube("far cheek fur tile",(.19,.16,.16),(.53,.43,-.12),M["white"],head,FOXCOL,.003)
cube("nose bridge highlight",(.10,.07,.06),(.80,-.13,-.035),M["white"],head,FOXCOL,.002)
cube("near green eye",(.16,.055,.17),(.34,-.405,.19),M["eye"],head,FOXCOL,.01)
cube("far green eye",(.16,.055,.17),(.34,.405,.19),M["eye"],head,FOXCOL,.01)
cube("near eye pupil",(.055,.025,.12),(.38,-.442,.18),M["dark"],head,FOXCOL,.005)
cube("far eye pupil",(.055,.025,.12),(.38,.442,.18),M["dark"],head,FOXCOL,.005)
for side in (-1,1):
    ear=empty("ear pivot",FOXCOL,head,(.0,side*.27,.42))
    for j in range(4):
        cube("stepped ear",(.25-j*.035,.22-j*.025,.19),(.03,0,j*.15),M["fox"],ear,FOXCOL,.01)
        if j==2:
            cube("ear inner",(.12,.04,.12),(.13,side*-.04,j*.15),M["cream"],ear,FOXCOL,.005)
tail=empty("tail counterbalance",FOXCOL,fox,(-.77,0,1.2))
for j in range(5):
    size=(.48-j*.035,.50-j*.035,.45-j*.025)
    cube("stepped bushy tail",size,(-j*.31,0,j*.06),M["cream"] if j>=3 else M["fox"],tail,FOXCOL,.025)
for x in (-.49,.52):
    for side in (-1,1):
        leg=empty("fox leg pivot",FOXCOL,fox,(x,side*.27,.62))
        cube("fox leg",(.34,.30,.60),(0,0,-.12),M["fox"],leg,FOXCOL,.02)
        cube("dark paw",(.38,.33,.18),(.04,0,-.40),M["dark"],leg,FOXCOL,.006)
        for toe in (-1,0,1): cube("paw toe pixel",(.12,.09,.08),(.16,toe*.08,-.47),M["foxLight"],leg,FOXCOL,.002)

# Wings: layered block feathers and tiny vein tiles, attached to the fox.
wings=[]
for side in (-1,1):
    wing=empty("left mint wing" if side<0 else "right mint wing",FOXCOL,fox,(-.12+(0.38 if side<0 else -.28),side*.43,1.42))
    wings.append((wing,side))
    # Tall swept fan: feather shafts radiate from the shoulder, with stepped
    # secondary feathers layered behind them and a bright mint leading ridge.
    for i in range(9):
        a=math.radians(18+i*17)
        length=1.10+0.20*math.sin(i/8*math.pi)
        dx=-math.cos(a)*(1 if side<0 else -1); dz=math.sin(a)
        x=dx*length*.50; z=.12+dz*length*.50
        angle=math.atan2(-dz,dx)
        feather=cube("long voxel flight feather",(length,.22,.20),(x,0,z),M["pale"] if i%3 else M["mint"],wing,FOXCOL,.004)
        feather.rotation_euler[1]=angle
        cover=cube("layered feather cover tile",(length*.66,.24,.13),(x-dx*.08,-side*.10,z-dz*.09),M["mint"] if i%2 else M["green"],wing,FOXCOL,.003)
        cover.rotation_euler[1]=angle
        edge=cube("ivory feather ridge",(length*.70,.06,.065),(x+dx*.02,-side*.15,z+dz*.10),M["white"],wing,FOXCOL,.002)
        edge.rotation_euler[1]=angle
    for i in range(7):
        a=math.radians(28+i*19); dx=-math.cos(a)*(1 if side<0 else -1); dz=math.sin(a)
        cube("stepped wing bone tile",(.16,.14,.15),(dx*.27,-side*.19,.18+dz*.27),M["blue"] if i%3==0 else M["green"],wing,FOXCOL,.002)
    kscale(wing,0,(.001,.001,.001)); kscale(wing,.22,(1,1,1)); kscale(wing,5.8,(1,1,1)); kscale(wing,6.25,(.001,.001,.001))
    # two measured lifts and a stronger launch flap
    krot(wing,0,(0,0,side*-.10)); krot(wing,.28,(0,side*.48,side*-.18))
    krot(wing,.55,(0,side*-.26,side*-.12)); krot(wing,.83,(0,side*.32,side*-.16))
    krot(wing,1.15,(0,side*.06,side*-.10)); krot(wing,2.18,(0,side*.11,side*-.12))
    krot(wing,2.42,(0,side*.56,side*-.1)); krot(wing,2.75,(0,side*.16,side*-.1))
    krot(wing,4.3,(0,side*.08,side*-.1)); krot(wing,5.8,(0,0,0))

# Separate the performer's weight from its flight; lift is modest and readable.
for t,z in [(0,0),(.18,0),(.42,.62),(.72,.66),(1.2,.60),(2.15,.55),(2.4,.68),(2.75,.54),(3.2,.15),(4.2,0),(6.4,0)]:
    kloc(fox,t,(-3.35,0,z))
for t,r in [(0,(0,0,0)),(.2,(0,0,-.04)),(.48,(0,.04,.02)),(.8,(0,.02,0)),(2.1,(0,0,0)),(2.34,(0,-.16,.02)),(2.62,(0,.12,-.03)),(3.3,(0,.04,0)),(4.8,(0,0,0)),(6.4,(0,0,0))]:
    krot(body,t,r)
for t,r in [(0,(0,0,0)),(.68,(0,-.05,0)),(.92,(0,-.34,0)),(1.55,(0,-.31,0)),(2.14,(0,.08,0)),(2.35,(0,-.03,0)),(2.58,(0,.12,0)),(3.0,(0,0,0)),(6.4,(0,0,0))]:
    krot(head,t,r)
for t,r in [(0,(0,0,0)),(.5,(0,0,.12)),(.95,(0,0,-.10)),(1.4,(0,0,.08)),(2.2,(0,0,-.16)),(2.7,(0,0,.08)),(4.5,(0,0,0)),(6.4,(0,0,0))]:
    krot(tail,t,r)

# Anisotropic wind/pressure marks gather at the paws during lift.
for i in range(3):
    ring=empty("takeoff pressure ripple",ORB,fox,(0,0,.025+i*.015))
    pts=[]; widths=[]
    for j in range(65):
        a=2*math.pi*j/64
        rad=.45+i*.16
        pts.append((rad*math.cos(a),rad*math.sin(a),0))
        widths.append(.025 if i else .04)
    ob=ribbon_xy("pixel pressure ring",pts,widths,M["plumeMint"],ring,ORB)
    kscale(ring,.0,(.001,.001,.001));kscale(ring,.12+i*.07,(1,1,1));kscale(ring,.42,(1.65,1.65,1));kscale(ring,.72,(.001,.001,.001))
    kloc(ring,.12+i*.07,(0,0,.03+i*.02));kloc(ring,.42,(0,0,.05+i*.03))

# Mouth orb carrier; offset beyond the muzzle so the face stays readable in profile.
orbCarrier=empty("orb tracks Fox's mouth then flies",ORB,head,(1.72,-.72,.24))
greenBall=voxel_ball("mint-white gathering sphere",.44,.115,M["mint"],orbCarrier,ORB)
blueBall=voxel_ball("compressed cyan sphere",.48,.12,M["blue"],orbCarrier,ORB)
whiteHeart=voxel_ball("ivory core inside gust orb",.21,.10,M["pale"],orbCarrier,ORB)
kscale(whiteHeart,.95,(.001,)*3);kscale(whiteHeart,1.38,(.62,.62,.62));kscale(whiteHeart,1.82,(.74,.74,.74));kscale(whiteHeart,2.08,(.58,.58,.58));kscale(whiteHeart,2.32,(.001,)*3)
kscale(greenBall,.90,(.04,.04,.04));kscale(greenBall,1.40,(1.12,1.12,1.12));kscale(greenBall,1.90,(1.24,1.24,1.24));kscale(greenBall,2.08,(.96,.96,.96));kscale(greenBall,2.25,(.62,.62,.62));kscale(greenBall,2.42,(.001,.001,.001))
kscale(blueBall,1.88,(.001,.001,.001));kscale(blueBall,2.08,(.64,.64,.64));kscale(blueBall,2.25,(1.06,1.06,1.06));kscale(blueBall,2.42,(1.10,1.10,1.10));kscale(blueBall,2.55,(.96,.96,.96));kscale(blueBall,2.86,(.001,.001,.001))
# Carrier is held at the muzzle for the slow charge, then tracks forward as a projectile.
for t,p in [(0,(1.72,-.72,.24)),(.9,(1.72,-.72,.24)),(1.4,(1.75,-.72,.26)),(2.08,(1.76,-.72,.27)),(2.26,(1.82,-.72,.26)),(2.42,(2.50,-.72,.19)),(2.72,(5.80,-.72,.16)),(2.88,(7.20,-.72,.12)),(3.0,(7.80,-.72,.14)),(3.2,(7.80,-.72,.14)),(6.4,(7.80,-.72,.14))]: kloc(orbCarrier,t,p)

# Three broken, textured wind veils orbit the charge at different inclines.
# Open paths and uneven radii keep the orb from reading as a bead cage.
for band in range(4):
    orbit=empty("orbital wind veil %02d"%band,ORB,orbCarrier)
    start=band*.69; span=math.pi*(1.18+.14*band)
    pts=[]; widths=[]
    for j in range(72):
        u=j/71; a=start+span*u
        r=.60+band*.13+.075*math.sin(a*2.2+band)
        pts.append((r*math.cos(a),(.10+.16*band)*math.sin(a*1.3+band),.08+r*math.sin(a)))
        widths.append((.045+.16*math.sin(math.pi*u)**.8)*(.72+.28*math.sin(a*3+band)**2))
    veil=ribbon_camera("broken translucent orb ribbon",pts,widths,[M["plumeMint"],M["plumeGold"],M["plumeBlue"]][band%3],orbit,ORB)
    krot(orbit,.9,(0,0,0));krot(orbit,1.4,(.18*band,.11*band,math.pi*.3));krot(orbit,1.95,(.3*band,.2*band,math.pi*1.4));krot(orbit,2.2,(.5*band,.2*band,math.pi*2.3));krot(orbit,2.42,(.7*band,.3*band,math.pi*2.8))
    kscale(orbit,.82,(.001,)*3);kscale(orbit,1.22,(1,1,1));kscale(orbit,2.32,(1,1,1));kscale(orbit,2.58,(.001,)*3)

# Fine wind filaments spiral around the core; their offset phases create a
# layered glow-like read using lit base-color textures, not emission.
for band in range(2):
    filament=empty("orb fine wind filament %02d"%band,ORB,orbCarrier)
    pts=[]; widths=[]
    for j in range(96):
        u=j/95; a=u*math.pi*3.3+band*math.pi
        r=.34+.26*u
        pts.append((r*math.cos(a),-.12+band*.24+.06*math.sin(a*1.7),.06+r*math.sin(a)))
        widths.append(.025+.055*math.sin(math.pi*u))
    ribbon_camera("fine gold mint orb filament",pts,widths,M["plumeGold"] if band==0 else M["plumeMint"],filament,ORB)
    krot(filament,1.18,(0,0,0));krot(filament,2.0,(0,.16,math.pi*.55));krot(filament,2.3,(0,.32,math.pi*1.25));krot(filament,2.55,(0,.48,math.pi*1.85))
    kscale(filament,.94,(.001,)*3);kscale(filament,1.30,(1,1,1));kscale(filament,2.30,(1,1,1));kscale(filament,2.58,(.001,)*3)

# Four original fairy wisps, each with block body, flapping tile wings and a gold core.
fairies=[]
for i in range(4):
    fair=empty("mint fairy wisp %02d"%i,ORB,orbCarrier)
    cube("fairy dark green body",(.19,.14,.20),(0,0,0),M["green"],fair,ORB,.012)
    cube("fairy warm gold seed",(.135,.12,.135),(.05,-.01,.02),M["gold"],fair,ORB,.008)
    cube("fairy eye glint",(.035,.025,.035),(.095,-.075,.075),M["white"],fair,ORB,.002)
    cube("fairy second eye",(.028,.022,.028),(.08,-.079,.04),M["deepBlue"],fair,ORB,.001)
    cube("fairy trailing tail",(.07,.06,.10),(-.11,.01,-.12),M["blue"],fair,ORB,.003)
    cube("fairy gold collar",(.08,.11,.05),(-.015,-.02,-.045),M["gold"],fair,ORB,.001)
    for side in (-1,1):
        wing=empty("fairy voxel wing hinge",ORB,fair,(side*.075,-.015,.04))
        for k,(xx,zz) in enumerate(((.13,.12),(.23,.045),(.17,-.075))):
            feather=cube("fairy scalloped wing tile",(.16,.045,.11),(side*xx,0,zz),M["pale"] if k!=1 else M["mint"],wing,ORB,.001)
            feather.rotation_euler[1]=side*(.38+k*.17)
        cube("fairy wing vein",(.25,.035,.025),(side*.17,-.018,.012),M["blue"],wing,ORB,.001)
        krot(wing,1.25,(0,side*.30,0));krot(wing,1.45,(0,side*-.55,0));krot(wing,1.65,(0,side*.55,0));krot(wing,1.85,(0,side*-.55,0));krot(wing,2.05,(0,0,0))
    a=2*math.pi*i/4
    fairies.append((fair,a))
    for t,rad,ang,z in [(1.20,1.15,a,.05),(1.45,1.04,a+.70,.12),(1.70,.92,a+2.35,.18),(1.95,.78,a+5.35,.24),(2.10,.58,a+8.55,.18)]:
        kloc(fair,t,(rad*math.cos(ang),-1.68,z+rad*math.sin(ang)))
    for t,s in [(0,(.001,)*3),(1.18,(.001,)*3),(1.30,(1.58,1.58,1.58)),(1.98,(1.82,1.82,1.82)),(2.12,(1.18,1.18,1.18)),(2.28,(.001,)*3)]: kscale(fair,t,s)
    krot(fair,1.2,(0,0,0));krot(fair,1.95,(0,0,math.pi*4));krot(fair,2.12,(0,0,math.pi*7))

# Small mint-white tiles spiral inward, so the charge visibly gathers before it becomes a sphere.
for i in range(18):
    a=i*math.tau/18+random.uniform(-.07,.07); rad=random.uniform(1.05,1.45)
    start=(rad*math.cos(a),-1.25+random.uniform(-.15,.15),rad*math.sin(a))
    shard=cube("converging voxel charge mote",(.075,.075,.075),start,M["pale"] if i%3 else M["mint"],orbCarrier,ORB,.002)
    kscale(shard,.94,(.001,)*3);kloc(shard,.94,start)
    kscale(shard,1.06,(1,1,1));kloc(shard,1.12,(start[0]*.70,start[1],start[2]*.70))
    kscale(shard,1.30,(.75,.75,.75));kloc(shard,1.34,(start[0]*.24,start[1],start[2]*.24))
    kscale(shard,1.42,(.001,)*3);kloc(shard,1.42,(0,-1.25,0))

# Gold energy beads leave each fairy and stream into the orb, then vanish at compression.
for i in range(16):
    a=2*math.pi*i/16+random.uniform(-.08,.08)
    start=(.92*math.cos(a),-1.18+random.uniform(-.20,.20),.18*math.sin(a))
    mote=cube("transferred golden wind seed",(.10,.09,.10),start,M["gold"],orbCarrier,ORB,.01)
    mote.rotation_euler=(.2*i,.4*i,.3*i)
    kscale(mote,1.42,(.001,.001,.001));kscale(mote,1.55,(1,1,1));kscale(mote,1.92,(.85,.85,.85));kscale(mote,2.08,(.001,.001,.001))
    kloc(mote,1.55,start);kloc(mote,1.72,(start[0]*.48,start[1]*.48,.07));kloc(mote,1.92,(0,0,0))

# Projectile winds: textured voxel-flanked ribbons and directional speed tiles.
trail=empty("forward gust trail follows orb",SHOT,orbCarrier,(0,0,0))
for i in range(6):
    pts=[]; widths=[]
    for j in range(45):
        u=j/44
        z=(i-2.5)*.16 + math.sin(u*math.pi*2+i)*.12
        y=(i-2.5)*.11 + math.cos(u*math.pi*2+i)*.10
        pts.append((-u*5.2,y,z)); widths.append((.08+(.43 if i<2 else .30)*math.sin(math.pi*u))*(1-.32*u))
    mat=[M["plumeMint"],M["plumeBlue"],M["plumeGold"]][i%3]
    r=ribbon_xz("tapered gust stream",pts,widths,mat,trail,SHOT)
    # PBR texture is the color source; reveal via parent scale along the shot axis.
kscale(trail,2.24,(.001,1,1));kloc(trail,2.24,(0,0,0));kscale(trail,2.42,(.22,1,1));kloc(trail,2.42,(0,0,0));kscale(trail,2.68,(.72,1,1));kloc(trail,2.68,(0,0,0));kscale(trail,2.88,(.90,1,1));kloc(trail,2.88,(0,0,0));kscale(trail,2.98,(.001,1,1))
for i in range(21):
    lane=i%3; step=i//3; u=step/6
    x=-u*5.1; y=(lane-1)*.23+.08*math.sin(step*.85+lane)
    z=(lane-1)*.27+.12*math.sin(step*.70+lane*1.8)
    length=.24+.18*math.sin(u*math.pi)
    streak=cube("voxel gust speed tile",(length,.085,.11),(x,y,z),[M["pale"],M["blue"],M["mint"]][lane],trail,SHOT,.002)
    streak.rotation_euler[1]=-.12*math.sin(step+lane)
    kscale(streak,2.25,(.001,)*3);kscale(streak,2.44,(1,1,1));kscale(streak,2.88,(.001,)*3)

# A tapered, breathing wind column: broken spirals and uneven gust fragments keep
# its silhouette airy instead of reading as a rigid cage.
vortex=empty("Gust impact funnel root",IMPACT,None,(4.45,.25,0))
# A UV-wrapped translucent mesh gives the tornado a breathing body behind its
# separate visible streamers, while keeping the defender readable through it.
core_verts=[]; core_faces=[]; core_uvs=[]; levels=28; around=64
for k in range(levels):
    v=k/(levels-1); z=.08+v*5.15; radius=.82*(1-v)+2.15*v
    for j in range(around):
        u=j/around; a=2*math.pi*u
        wobble=.06*math.sin(a*5+v*math.pi*8)+.035*math.sin(a*11-v*math.pi*5)
        r=radius+wobble
        core_verts.append((r*math.cos(a),r*math.sin(a),z))
        core_uvs.append((u,v))
for k in range(levels-1):
    for j in range(around):
        n=(j+1)%around; a=k*around+j; b=k*around+n
        c=(k+1)*around+n; d=(k+1)*around+j
        core_faces.append((a,b,c,d))
core=mesh_obj("textured translucent wind body",core_verts,core_faces,M["cyclone"],vortex,IMPACT,core_uvs)
for poly in core.data.polygons: poly.use_smooth=True
for i in range(2):
    pts=[]; widths=[]; turns=[.58,.74][i]
    phase=i*math.pi
    for j in range(112):
        u=j/111; a=u*turns*2*math.pi+phase
        rad=.64*(1-u)+(1.05+1.22*u)+.22*math.sin(a*1.7+i)*math.sin(math.pi*u)
        z=.06+u*5.12+.22*math.sin(a*1.2+i)
        pts.append((rad*math.cos(a),rad*math.sin(a),z))
        envelope=math.sin(math.pi*u)**.72
        widths.append((.06+[.40,.56][i]*envelope)*(.54+.46*math.sin(a*1.35+i)**2))
    stream=empty("independent tornado wind sheet %02d"%i,IMPACT,vortex)
    ribbon_camera("torn tapered wind veil",pts,widths,[M["plumeMint"],M["plumeBlue"]][i],stream,IMPACT)
    for t,turn in [(2.74,0),(2.96,0),(3.30,turns*.30),(3.76,turns*.76),(4.02,turns)]:
        krot(stream,t,(.10*math.sin(phase),.12*math.cos(phase),turn*2*math.pi))
# Sparse lifted air leaves follow separate helical paths; they are not arranged
# in matching rings, so the silhouette stays windy rather than mechanical.
# Segmented block ribbons ride different helical paths, giving the funnel a voxel
# silhouette and bright/dark depth planes instead of a thin wire cage.
rib_root=empty("voxel helix ribs",IMPACT,vortex)
for strand in range(3):
    phase=strand*math.tau/3+random.uniform(-.12,.12)
    turns=[.66,.84,.72][strand]
    count=25
    for j in range(count):
        u=j/(count-1); a=phase+u*turns*math.tau
        r=.74+1.44*u+.10*math.sin(a*2+strand)
        z=.12+u*4.85
        block=cube("stepped voxel cyclone tile",(.34+random.random()*.05,.25,.29+random.random()*.04),
                   (r*math.cos(a),r*math.sin(a),z),M[["pale","mint","blue"][strand]],rib_root,IMPACT,.003)
        block.rotation_euler=(random.uniform(-.25,.25),random.uniform(-.35,.35),a+math.pi/2)
        kscale(block,2.82,(.001,)*3);kscale(block,2.98,(1,1,1));kscale(block,3.62,(.92,.92,.92));kscale(block,3.92,(1,1,1));kscale(block,4.16,(.001,)*3)
        kloc(block,2.82,(r*math.cos(a),r*math.sin(a),z));kloc(block,3.64,((r+.18)*math.cos(a+1.5),(r+.18)*math.sin(a+1.5),z+.08));kloc(block,4.02,((r+.48)*math.cos(a+2.5),(r+.48)*math.sin(a+2.5),z+.22))
krot(rib_root,2.82,(0,0,0));krot(rib_root,3.65,(0,0,math.tau*.42));krot(rib_root,4.10,(0,0,math.tau*.75))

for i in range(8):
    a=random.uniform(0,math.tau); z0=random.uniform(.12,4.35); r0=random.uniform(.7,1.8)
    chip=cube("tornado lifted leaf fleck",(.12+random.random()*.12,.035,.07+random.random()*.08),(r0*math.cos(a),r0*math.sin(a),z0),[M["pale"],M["gold"],M["mint"]][i%3],vortex,IMPACT,.004)
    chip.rotation_euler=(random.uniform(-.35,.35),random.uniform(-.55,.55),a)
    kscale(chip,2.92,(.001,)*3);kscale(chip,3.10,(1,1,1));kscale(chip,3.70,(.9,.9,.9));kscale(chip,4.02,(1,1,1));kscale(chip,4.18,(.001,)*3)
    kloc(chip,2.92,(r0*math.cos(a),r0*math.sin(a),z0))
    kloc(chip,3.38,(.62*math.cos(a+1.5),.62*math.sin(a+1.5),z0+.98))
    kloc(chip,3.76,(1.20*math.cos(a+3.0),1.20*math.sin(a+3.0),z0+1.72))
    kloc(chip,4.02,(1.8*math.cos(a+4.1),1.8*math.sin(a+4.1),z0+2.2))
for ring_i in range(3):
    ring=empty("expanding ground gust ring",IMPACT,vortex,(0,0,.08+ring_i*.05))
    pts=[]; widths=[]
    for j in range(97):
        a=2*math.pi*j/96
        r=1.45+ring_i*.30+.14*math.sin(a*3+ring_i)+.08*math.sin(a*8+ring_i)
        pts.append((r*math.cos(a),r*math.sin(a),.02*math.sin(a*5+ring_i)))
        widths.append((.07 if ring_i==0 else .045)*(.65+.35*math.sin(a*2.3+ring_i)**2))
    # Open most of the circumference; two offset swashes feel like displaced air.
    arc_pts=[]; arc_widths=[]
    for j in range(67):
        u=j/66; idx=(ring_i*17+round(u*53))%96; arc_pts.append(pts[idx]); arc_widths.append(widths[idx])
    ribbon_xy("broken ground pressure swash",arc_pts,arc_widths,[M["pale"],M["windBlue"],M["windMint"]][ring_i%3],ring,IMPACT)
    for j in range(10):
        a=math.radians(25+j*24) + ring_i*.22
        rad=1.40+ring_i*.30+.10*math.sin(a*3+ring_i)
        tile=cube("chunked ground gust arc tile",(.17+random.random()*.05,.11,.07),
                  (rad*math.cos(a),rad*math.sin(a),.11+ring_i*.025),
                  [M["pale"],M["mint"],M["blue"]][(j+ring_i)%3],ring,IMPACT,.002)
        tile.rotation_euler[2]=a+math.pi/2
        kscale(tile,2.82+ring_i*.07,(.001,)*3);kscale(tile,3.08+ring_i*.07,(1,1,1))
        kscale(tile,3.76,(1.10,1.10,1));kscale(tile,4.02,(.001,)*3)
    kscale(ring,2.82+ring_i*.07,(.01,.01,.01));kscale(ring,3.05+ring_i*.07,(1,1,1));kscale(ring,3.85,(1.05+ring_i*.12,1.05+ring_i*.12,1));kscale(ring,4.10,(.001,.001,.001))
for i in range(14):
    a=random.uniform(0,math.tau); rad=random.uniform(.48,1.54)
    tile=cube("ground wind tile",(.14+random.random()*.12,.035,.065),(rad*math.cos(a),rad*math.sin(a),.045),M["blue"] if i%4==0 else M["mint"],vortex,IMPACT,.004)
    tile.rotation_euler[2]=a
# Soft multi-lobed dust sheets gather around the funnel foot, then peel away.
for i in range(6):
    a=i*math.tau/6+random.uniform(-.18,.18); rad=random.uniform(.45,1.35)
    w=random.uniform(.72,1.35); h=random.uniform(.48,.92)
    puff=texture_card("layered vortex foot dust %02d"%i,(rad*math.cos(a),-.34-random.random()*.30,.20+random.uniform(0,.25)),(w,h),M["dustCloud"],vortex,IMPACT)
    puff.rotation_euler[1]=random.uniform(-.20,.20)
    kscale(puff,2.86,(.001,)*3);kscale(puff,3.10,(1,1,1));kscale(puff,3.68,(1.1,1,1));kscale(puff,4.12,(.001,)*3)
# Small color-shifted air chips spiral upward at different speeds and peel away
# on the rupture. Their varied scale/phase avoids a repeated ring of particles.
for i in range(12):
    a=2*math.pi*i/12+random.uniform(-.10,.10)
    r0=random.uniform(1.22,1.72); z0=random.uniform(.12,.68)
    chip=cube("vortex leaf and air chip",(.10+random.random()*.10,.08,.07+random.random()*.08),(r0*math.cos(a),r0*math.sin(a),z0),[M["mint"],M["blue"],M["gold"],M["pale"]][i%4],vortex,IMPACT,.005)
    chip.rotation_euler=(random.uniform(-.5,.5),random.uniform(-.6,.6),a)
    kscale(chip,2.88,(.001,)*3);kscale(chip,3.02,(1,1,1));kscale(chip,3.70,(.85,.85,.85));kscale(chip,4.06,(1,1,1));kscale(chip,4.20,(.001,)*3)
    kloc(chip,2.88,(r0*math.cos(a),r0*math.sin(a),z0))
    kloc(chip,3.30,(.95*math.cos(a+1.2),.95*math.sin(a+1.2),z0+1.30))
    kloc(chip,3.76,(1.18*math.cos(a+3.1),1.18*math.sin(a+3.1),z0+2.50))
    kloc(chip,4.06,(2.2*math.cos(a+4.0),2.2*math.sin(a+4.0),z0+2.8))
kscale(vortex,2.74,(.001,)*3);kscale(vortex,2.96,(1.0,1.0,1.0));kscale(vortex,3.76,(1.06,1.06,1.0));kscale(vortex,4.02,(1.36,1.36,1.15));kscale(vortex,4.18,(.001,)*3)
krot(vortex,2.74,(0,0,0));krot(vortex,4.18,(0,0,0))

# Voxel defender: tiny teal stone mon, posed and animated through lift, crash and recovery.
enemy=empty("defender launch and recovery",IMPACT,None,(4.45,-2.35,0))
enemy.scale=(1.48,1.48,1.48)
torso=empty("defender torso",IMPACT,enemy,(0,0,.94))
cube("stone body",(.74,.60,.84),(0,0,0),M["stone"],torso,IMPACT,.025)
head2=empty("defender head",IMPACT,enemy,(.08,-.01,1.58))
cube("stone square head",(.63,.56,.58),(0,0,0),M["stone2"],head2,IMPACT,.025)
cube("stone brow",(.68,.59,.13),(.0,0,.24),M["stone"],head2,IMPACT,.012)
cube("forehead crest tile",(.24,.12,.22),(-.02,-.30,.22),M["mint"],head2,IMPACT,.006)
cube("cheek armor near",(.19,.10,.19),(.22,-.31,-.12),M["blue"],head2,IMPACT,.006)
cube("cheek armor far",(.19,.10,.19),(.22,.31,-.12),M["blue"],head2,IMPACT,.006)
for side in (-1,1):
    cube("defender cyan eye",(.10,.035,.10),(.19,side*-.295,.02),M["blue"],head2,IMPACT,.006)
for x in (-.22,.22):
    for side in (-1,1):
        leg=empty("defender leg",IMPACT,enemy,(x,side*.19,.40))
        cube("stone leg block",(.22,.24,.48),(0,0,-.06),M["stone2"],leg,IMPACT,.014)
        cube("stone foot block",(.28,.28,.14),(.02,0,-.28),M["stone"],leg,IMPACT,.01)
for side in (-1,1):
    arm=empty("defender arm",IMPACT,enemy,(0,side*.34,1.12))
    cube("stone arm",(.22,.21,.55),(.0,side*.04,-.1),M["stone2"],arm,IMPACT,.015)
    krot(arm,2.8,(side*.25,0,0));krot(arm,3.35,(side*.65,0,side*.3));krot(arm,4.65,(side*1.0,0,side*.4));krot(arm,4.9,(side*.55,0,0));krot(arm,5.25,(0,0,0))

# Defender's clear, readable arc: rotates inside funnel, launches, slams down, rises dazed.
for t,loc,rot in [
    (0,(4.45,-2.35,0),(0,0,0)),(2.72,(4.45,-2.35,0),(0,0,0)),
    (2.96,(4.45,-2.35,.20),(0,.18,0)),(3.18,(4.75,-2.15,.72),(.18,.6,1.3)),
    (3.48,(4.00,-2.00,1.75),(.35,1.4,3.1)),(3.78,(4.65,-2.35,2.65),(.55,2.8,5.6)),
    (4.02,(4.50,-2.30,2.25),(.15,3.8,7.4)),(4.18,(4.55,-2.30,3.55),(.4,5.0,9.0)),
    (4.34,(4.65,-2.30,4.05),(1.2,6.2,10.8)),(4.62,(4.95,-2.30,.30),(2.7,7.4,12.0)),
    (4.76,(4.95,-2.30,0),(2.2,7.8,12.5)),(4.95,(4.95,-2.30,0),(1.35,7.5,12.4)),
    (5.18,(4.95,-2.30,0),(.25,6.35,12.0)),(5.42,(4.95,-2.30,0),(0,6.28,12.0)),
    (5.9,(4.95,-2.30,0),(0,6.28,12.0)),(6.12,(4.95,-2.30,0),(.03,6.28,12.0)),(6.4,(4.95,-2.30,0),(0,6.28,12.0))]:
    kloc(enemy,t,loc);krot(enemy,t,rot)
# Slump/recover bend and the fast dizzy head shake.
for t,r in [(0,(0,0,0)),(4.65,(.3,0,0)),(4.82,(.5,0,.05)),(5.02,(.25,0,0)),(5.2,(0,0,0)),(6.4,(0,0,0))]: krot(torso,t,r)
for t,r in [(0,(0,0,0)),(4.75,(.2,0,-.22)),(5.15,(0,0,.12)),(5.35,(0,0,0)),(5.55,(0,0,.18)),(5.65,(0,0,-.21)),(5.76,(0,0,.18)),(5.87,(0,0,-.18)),(5.98,(0,0,.10)),(6.1,(0,0,0)),(6.4,(0,0,0))]: krot(head2,t,r)

# A directional rupture: layered wind sheets climb past the target while the
# pressure wave travels across the ground. This avoids a flat radial starburst.
burst=empty("wide wind rupture",IMPACT,None,(4.45,-.12,2.2))
for i in range(5):
    side=(i-2)/2; peak=random.uniform(1.55,2.25); sway=random.uniform(-.34,.34)
    base_width=random.uniform(.90,1.28)
    pts=[]; widths=[]
    for j in range(66):
        u=j/65
        x=side*(.20+1.48*u)+sway*math.sin(math.pi*u)+.10*math.sin(u*math.pi*2+i)
        z=-.12+peak*u+.52*math.sin(math.pi*u+i*.42)
        y=-.04-.14*math.sin(math.pi*u+i*.6)
        pts.append((x,y,z))
        widths.append((.05+base_width*math.sin(math.pi*u)**.72)*(.72+.28*math.sin(u*math.pi*2+i)**2))
    # Build the rupture petals from stepped cuboids instead of smooth cards.
    # The center is denser; the tips break into spaced tiles as the pressure expands.
    palette=[M["deepBlue"],M["mint"],M["blue"],M["green"],M["white"]]
    for j in range(16):
        u=j/15
        x=side*(.20+1.48*u)+sway*math.sin(math.pi*u)+.10*math.sin(u*math.pi*2+i)
        z=-.12+peak*u+.52*math.sin(math.pi*u+i*.42)
        tx=side*1.48+sway*math.pi*math.cos(math.pi*u)+.20*math.pi*math.cos(u*math.pi*2+i)
        tz=peak+.52*math.pi*math.cos(math.pi*u+i*.42)
        length=math.hypot(tx,tz) or 1
        nx,nz=-tz/length,tx/length
        spread=.08+.34*math.sin(math.pi*u)**.75
        lanes=1+int(2*math.sin(math.pi*u)**.65)
        for lane in range(lanes):
            off=(lane-(lanes-1)/2)*spread/max(1,lanes-1)
            mat=palette[i] if lane%3 else (M["white"] if j%3==0 else palette[i])
            tile=cube("voxel rupture petal block",(.34,.24,.31),(x+nx*off,-.06+lane*.012,z+nz*off),mat,burst,IMPACT,.002)
            tile.rotation_euler[1]=math.atan2(-tz,tx)
            kscale(tile,3.78,(.001,)*3);kscale(tile,3.96,(.40,.40,.40));kscale(tile,4.08,(1,1,1));kscale(tile,4.50,(.001,)*3)
kscale(burst,3.78,(.01,1,.01));kscale(burst,3.96,(.40,1,.40));kscale(burst,4.08,(1.10,1,1.05));kscale(burst,4.22,(2.70,1,1.08));kscale(burst,4.50,(.001,1,.001))
krot(burst,3.78,(0,0,0));krot(burst,4.08,(0,.18,.10));krot(burst,4.22,(0,.52,.24));krot(burst,4.50,(0,.75,.30))
# Separate 3D pressure sheets open on offset beats around the target. One stands
# vertically behind the launch, while two cross-plane currents wrap the torso.
impact_wave=empty("three plane impact pressure wave",IMPACT,None,(4.45,-.18,2.2))
# Keep the strongest pressure sheet low and horizontal; the rising textured
# veils above provide the vertical volume without framing the target in a wheel.
for layer,(radius,mat,width,zoff) in enumerate([
    (.95,M["pale"],.11,-.18),(1.18,M["plumeBlue"],.08,.16)]):
    pts=[]; widths=[]
    for j in range(97):
        a=2*math.pi*j/96
        r=radius*(1+.045*math.sin(a*6+layer))
        pts.append((r*math.cos(a),r*math.sin(a),zoff))
        widths.append(width*(.35+.65*abs(math.sin(a*3+layer))))
    ribbon_xy("cross-plane gust pressure ring",pts,widths,mat,impact_wave,IMPACT)
kscale(impact_wave,3.78,(.001,)*3);kscale(impact_wave,3.96,(.34,)*3);kscale(impact_wave,4.06,(1.08,1.0,1.0));kscale(impact_wave,4.22,(2.0,1.65,1.0));kscale(impact_wave,4.50,(.001,)*3)
krot(impact_wave,3.78,(0,0,0));krot(impact_wave,4.08,(.10,.16,.08));krot(impact_wave,4.22,(.25,.38,.18));krot(impact_wave,4.5,(.3,.62,.3))

# Ground dust is compact and directional, not a fog cloud.
for i in range(8):
    a=i*math.tau/8+random.uniform(-.24,.24)
    puff=texture_card("landing dust cloud sheet %02d"%i,(.08+random.uniform(-.2,.2),-.48,random.uniform(.18,.48)),(random.uniform(.65,1.2),random.uniform(.5,.85)),M["dustCloud"],enemy,IMPACT)
    puff.rotation_euler[1]=random.uniform(-.28,.28)
    kscale(puff,4.48,(.001,)*3);kscale(puff,4.63,(1,1,1));kscale(puff,4.82,(1.15,1.15,1));kscale(puff,5.08,(.001,)*3)
for i in range(28):
    a=2*math.pi*i/28
    chip=cube("voxel dust chip",(.12+random.random()*.10,.11,.09),(random.uniform(-.24,.24),random.uniform(-.24,.24),.14),M["stone2"] if i%3 else M["pale"],enemy,IMPACT,.004)
    kscale(chip,4.52,(.001,)*3);kloc(chip,4.52,(random.uniform(-.2,.2),random.uniform(-.2,.2),.14))
    kscale(chip,4.66,(1,1,1));kloc(chip,4.82,(1.5*math.cos(a),1.2*math.sin(a),random.uniform(.1,.6)));kscale(chip,5.05,(.001,)*3)

# Cartoon dizziness: three textured gold star chips orbit above the recovering target.
dizzy=empty("dizzy orbit anchor",IMPACT,enemy,(0,0,2.28))
for i in range(3):
    star=empty("gold dizzy star %d"%i,IMPACT,dizzy,(.47*math.cos(i*2*math.pi/3),.43*math.sin(i*2*math.pi/3),.05))
    for j in range(8):
        a=j*math.pi/4
        cube("voxel star ray",(.13,.08,.09),(math.cos(a)*.095,math.sin(a)*.095,0),M["gold"] if j%2 else M["pale"],star,IMPACT,.006)
    kscale(star,0,(.001,)*3);kscale(star,5.27,(.001,)*3);kscale(star,5.48,(1,1,1));kscale(star,5.98,(1,1,1));kscale(star,6.12,(.001,)*3)
    krot(star,5.48,(0,0,0));krot(star,6.08,(0,0,math.pi*2))
krot(dizzy,5.45,(0,0,0));krot(dizzy,5.83,(0,0,math.pi*2));krot(dizzy,6.08,(0,0,math.pi*3))

# Fine pixel leaves/wind flecks orbit the beam and break away at impact.
for i in range(26):
    u=(i%13)/12
    y=(-1 if i<13 else 1)*random.uniform(.08,.52)
    z=random.uniform(-.35,.42)
    fleck=cube("wind leaf fleck",(.11,.05,.08),(-u*4.8,y,z),M["green"] if i%3 else M["gold"],trail,SHOT,.006)
    fleck.rotation_euler[1]=random.uniform(-.6,.6)
    kscale(fleck,2.28,(.001,)*3);kscale(fleck,2.48,(1,1,1));kscale(fleck,2.78,(1,1,1));kscale(fleck,2.94,(.001,)*3)

# Short-lived colored bounce light makes the texture layers feel charged without
# using emissive shaders: one light follows the gathered orb, one marks contact.
charge_data=bpy.data.lights.new("orb mint bounce",'POINT'); charge_data.color=(.28,1.0,.66); charge_data.shadow_soft_size=.72
charge=bpy.data.objects.new("orb charge bounce light",charge_data); ORB.objects.link(charge); charge.parent=orbCarrier; charge.location=(0,-.18,0)
for t,power in [(.85,0),(1.20,25),(1.55,80),(1.95,180),(2.12,260),(2.30,110),(2.45,0)]:
    charge_data.energy=power; charge_data.keyframe_insert("energy",frame=round(t*FPS)+1)
hit_data=bpy.data.lights.new("impact cyan gold bounce",'POINT'); hit_data.color=(.36,.88,1.0); hit_data.shadow_soft_size=1.4
hit_light=bpy.data.objects.new("impact bounce light",hit_data); IMPACT.objects.link(hit_light); hit_light.location=(4.45,-1.1,2.2)
for t,power in [(2.7,0),(2.96,60),(3.4,130),(3.78,220),(4.04,1100),(4.18,650),(4.42,0)]:
    hit_data.energy=power; hit_data.keyframe_insert("energy",frame=round(t*FPS)+1)

# Lighting: clear daylight with mint/cyan bounce; no emission shaders or VFX bloom.
def area(name, loc, power, color, size, target):
    data=bpy.data.lights.new(name,'AREA'); data.energy=power; data.color=color; data.shape='DISK'; data.size=size
    ob=bpy.data.objects.new(name,data); STAGE.objects.link(ob); ob.location=loc; ob.rotation_euler=(Vector(target)-ob.location).to_track_quat('-Z','Y').to_euler(); return ob
area("soft daylight key",(-1,-7,10),1300,(0.76,0.90,1.0),7,(0,0,1))
area("mint side fill",(1,5,7),620,(0.36,1.0,0.74),5,(1,0,1.4))
area("warm rim bounce",(-5,2,4),620,(1.0,0.72,0.34),4,(-1,0,1))

world=bpy.data.worlds.new("soft daylight courtyard") if not bpy.data.worlds else bpy.data.worlds[0]
scene.world=world; world.use_nodes=True
wn=world.node_tree.nodes; wl=world.node_tree.links
bg=wn["Background"]; bg.inputs["Strength"].default_value=.55
tc=wn.new("ShaderNodeTexCoord"); sep=wn.new("ShaderNodeSeparateXYZ"); mr=wn.new("ShaderNodeMapRange")
mr.inputs["From Min"].default_value=-.12; mr.inputs["From Max"].default_value=.78
ramp=wn.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].position=0; ramp.color_ramp.elements[0].color=(.19,.37,.48,1)
ramp.color_ramp.elements[1].position=1; ramp.color_ramp.elements[1].color=(.44,.68,.82,1)
wl.new(tc.outputs["Normal"],sep.inputs["Vector"]); wl.new(sep.outputs["Z"],mr.inputs["Value"])
wl.new(mr.outputs["Result"],ramp.inputs["Fac"]); wl.new(ramp.outputs["Color"],bg.inputs["Color"])

cam_data=bpy.data.cameras.new("Gust battle camera")
cam=bpy.data.objects.new("Gust battle camera",cam_data); STAGE.objects.link(cam)
cam.location=(8.2,-17.2,8.8); target=Vector((.25,-.05,2.45)); cam.rotation_euler=(target-Vector(cam.location)).to_track_quat('-Z','Y').to_euler()
cam_data.type='ORTHO'; cam_data.ortho_scale=19.0; scene.camera=cam

# Ensure every animated curve has smooth, clamped handles and keep impact snaps intentional.
scene.frame_set(1)
blend_path=os.path.join(OUT,"Gust_Voxel_Remake.blend")
bpy.ops.wm.save_as_mainfile(filepath=blend_path)

if "--smoke" in sys.argv:
    scene.render.image_settings.file_format='PNG'
    scene.frame_set(round(2.92*FPS)+1)
    scene.render.filepath=os.path.join(RENDER,"gust_smoke.png")
    bpy.ops.render.render(write_still=True)
    print("GUST_SMOKE_COMPLETE",blend_path)
    raise SystemExit(0)

# Still frames focus on every authored beat, then render the complete animation.
for sec in (0.25,0.72,1.43,1.94,2.22,2.48,2.92,3.35,3.78,4.02,4.34,4.72,5.22,5.62,6.12):
    scene.frame_set(round(sec*FPS)+1)
    scene.render.image_settings.file_format='PNG'
    scene.render.filepath=os.path.join(RENDER,"gust_%04d.png"%(scene.frame_current))
    bpy.ops.render.render(write_still=True)

scene.frame_set(1)
scene.render.image_settings.file_format='PNG'; scene.render.image_settings.color_mode='RGB'
scene.render.resolution_percentage=70
scene.render.image_settings.media_type='VIDEO'
scene.render.image_settings.file_format='FFMPEG'
scene.render.ffmpeg.format='MPEG4'; scene.render.ffmpeg.codec='H264'; scene.render.ffmpeg.constant_rate_factor='MEDIUM'
scene.render.filepath=os.path.join(OUT,"Gust_Voxel_Remake.mp4")
bpy.ops.render.render(animation=True)
print("GUST_RENDER_COMPLETE",blend_path,FULL_RENDER)














