"""Render and export the actual Luau surfaces. Run Blender from repository root."""
import bpy,math,sys,subprocess,zipfile
from pathlib import Path
from mathutils import Matrix,Vector
from math import radians
bpy.ops.wm.read_factory_settings(use_empty=True)
out=Path.cwd()/'airframes/art'
raw=subprocess.check_output(['.tools/luau','scripts/airframes_export.luau'],text=True)
scene=bpy.context.scene
preview='quick' in sys.argv
def paint(name,c,metal=.12,r=.34,e=0.0):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    p=mat.node_tree.nodes.get('Principled BSDF')
    mat.diffuse_color=tuple((float(x)/255)**2.2 for x in c)+(1,)
    p.inputs['Base Color'].default_value=mat.diffuse_color
    p.inputs['Roughness'].default_value=r
    p.inputs['Metallic'].default_value=metal
    if e:
        p.inputs['Emission Color'].default_value=mat.diffuse_color
        p.inputs['Emission Strength'].default_value=e
    return mat
ships={}
for s in raw.splitlines():
    tag,*data=s.split('\t')
    if tag=='SHIP':
        name=data[0]
        ships[name]=verts,groups,colors,socket=[],{},{},list(map(float,data[1:]))
    elif tag=='MAT':
        k=data[0]
        colors[k]=paint(name+' | '+k,data[1:],.74 if k in ['alloy','carbon','glass'] else .23,.13 if k=='glass' else .34,{'lamp':3,'tail':3,'hot':4}.get(k,0))
    elif tag=='V':
        x,y,z=map(float,data)
        verts.append((x,-z,y))
    elif tag=='F':
        f=tuple(int(i)-1 for i in data[:3])
        groups.setdefault(data[4],[]).append((f,data[3]))
def obj(key,data,collection):
    v=bpy.data.objects.new(key,data)
    collection.objects.link(v)
    return v
roots=[]
for i,(name,(verts,groups,colors,socket)) in enumerate(ships.items()):
    col=bpy.data.collections.new(name)
    scene.collection.children.link(col)
    root=obj(name,None,col)
    roots.append(root)
    root.empty_display_type='PLAIN_AXES'
    root.empty_display_size=.32
    for part,faces in groups.items():
        keys=list(dict.fromkeys(x for f,k in faces for x in f))
        lut={k:i for i,k in enumerate(keys)}
        me=bpy.data.meshes.new(name+' | '+part)
        me.from_pydata([verts[k] for k in keys],[],[tuple(lut[j] for j in f) for f,k in faces])
        me.update()
        assert not me.validate()
        o=obj(me.name,me,col)
        o.parent=root
        materials=list(dict.fromkeys(k for f,k in faces))
        for k in materials:me.materials.append(colors[k])
        for p,(_,k) in zip(me.polygons,faces): p.material_index=materials.index(k)
    for sign,side in [(-1,'L'),(1,'R')]:
        m=obj(name+'.Jet.'+side,None,col)
        m.empty_display_type='CIRCLE'
        m.empty_display_size=.26
        m.rotation_euler.x=radians(90)
        m.parent=root
        m.location=(sign*socket[0],-socket[1],-.12)
    if not preview:
        bpy.ops.object.select_all(action='DESELECT')
        for o in col.objects:o.select_set(True)
        bpy.context.view_layer.objects.active=root
        bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,export_format='GLB',export_yup=True,export_animations=False)
    root.location=((i%3-1)*12, (0.5-i//3)*14,0)
if not preview:
    with zipfile.ZipFile(out/'Airframes-GLB.zip','w',compression=zipfile.ZIP_DEFLATED) as pack:
        for name in ships:
            glb=out/(name+'.glb')
            pack.write(glb,glb.name)
            glb.unlink()
    bpy.ops.object.select_all(action='DESELECT')
    for window in bpy.context.screen.areas:
        if window.type=='VIEW_3D':
            v=window.spaces.active
            v.region_3d.view_distance=34
            v.overlay.show_extras=False
            v.shading.color_type='MATERIAL'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'Airframes.blend'),compress=True)
scene.render.engine='CYCLES'
scene.cycles.samples=5 if preview else 36
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.render.resolution_x=2160
scene.render.resolution_y=1380
scene.render.resolution_percentage=50 if preview else 100
scene.render.image_settings.file_format='JPEG'
scene.render.image_settings.quality=95
world=bpy.data.worlds.new("Softbox")
world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.31,.4,.55,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.5
scene.world=world
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=.1
camera=obj("Camera",bpy.data.cameras.new("Camera"),scene.collection)
camera.data.type='ORTHO'
camera.data.ortho_scale=39.6
camera.location.z=55
scene.camera=camera
def area(x,y,z,s,w,c,shape='DISK'):
    l=bpy.data.lights.new("Light",'AREA')
    l.energy=w
    l.color=c
    l.shape=shape
    l.size=s
    if shape=='RECTANGLE': l.size_y=s*.18
    a=obj('Light',l,scene.collection)
    a.location=(x,y,z)
    a.rotation_euler=(-a.location).to_track_quat('-Z','Y').to_euler()
area(-17,13,22,16,8200,(1,.94,.87),'RECTANGLE')
area(21,2,15,13,6100,(.65,.85,1),'RECTANGLE')
area(0,-24,7,18,2900,(.66,.79,1))
area(-4,25,2,24,6300,(.36,.72,1),'RECTANGLE')
def block(x,y,z,w,h,mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    b=bpy.context.object
    b.dimensions=(w,h,.02)
    b.data.materials.append(mat)
def fontfile(f):
    return bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/'+f+'.ttf')
bold=fontfile("DejaVuSans-Bold")
mono=fontfile("DejaVuSansMono")
def text(x,y,msg,size,material,font=mono,right=False):
    f=bpy.data.curves.new('Mark',type='FONT')
    f.body=msg
    f.font=font
    f.size=size
    f.align_x='RIGHT' if right else 'LEFT'
    f.align_y='CENTER'
    t=obj('Mark',f,scene.collection)
    t.location=(x,y,9)
    t.visible_shadow=False
    f.materials.append(material)
    return f
ground=paint('Ground',[15,24,36],.04,.77)
line=paint('Line',[69,96,118],0,.8,.18)
white=paint('Text',[238,244,251],0,.7,.65)
muted=paint('Caption',[151,188,216],0,.6,.5)
block(0,0,-5,80,70,ground)
text(-19,11.47,'GALACTIC RACING',1.02,white,bold)
text(-11.86,11.48,'/    ZENITH    +    AIRFRAMES',.54,muted)
heading=text(19,11.45,'',.54,muted,right=True)
block(0,10.58,-4.95,38,.023,line)
block(0,-.78,-4.95,38,.023,line)
for x in (-6.37,6.37):block(x,-.80,-4.95,.017,21.97,line)
for i,root in enumerate(roots):
    x=(i%3-1)*12.75
    y=5.14-11.31*(i//3)
    dye=ships[root.name][2]['enamel']
    block(x-5.36,y-4.65,8.88,.105,.77,dye)
    text(x-5.02,y-4.64,root.name.upper(),.94,white,bold)
    text(x+5.34,y-4.62,'0'+str(i+1)+'   '+['STABILITY','IMPULSE','BANK','BANK','IMPULSE','STABILITY'][i],.46,muted,right=True)
for rear in (False,True):
    heading.body='06    /    '+('AFT VIEW' if rear else 'FRONT VIEW')
    for i,root in enumerate(roots):
        x=(i%3-1)*12.75
        y=5.56-11.31*(i//3)
        mat=Matrix.Rotation(radians(-64 if rear else -50),4,'X') @ Matrix.Rotation(radians(-24 if rear else 123),4,'Z')
        points=[mat@Vector(p) for p in ships[root.name][0]]
        lo=[min(p[k] for p in points) for k in range(3)]
        hi=[max(p[k] for p in points) for k in range(3)]
        scale=min(10.87/(hi[0]-lo[0]),8.0/(hi[1]-lo[1]))
        root.matrix_world=Matrix.Translation((x-(lo[0]+hi[0])*scale/2,y-(lo[1]+hi[1])*scale/2,0))@mat@Matrix.Scale(scale,4)
    scene.render.filepath=str((Path.cwd().parent if preview else out)/('Rear.jpg' if rear else 'Fleet.jpg'))
    bpy.ops.render.render(write_still=True)
