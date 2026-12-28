"""Shore, an original compact field blade for Dustline.

Run with 'blender --background --factory-startup --python shore.py' in
a build directory. Then run 'godot --headless --script bake.gd' in the
same directory, and copy shore.res to the root of the game.

The guard centre is the origin. The generator uses the game's Y-up axes,
transforms the objects into Blender's Z-up axes and saves an editable
blend. The JSON intermediate keeps the surface class of each triangle
for the existing grain, edge highlight and animation shader in Godot.
"""
import bmesh
import bpy
from math import cos, sin, pi
import json
from pathlib import Path

out = Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
materials = []
palette = []

def paint(name, rgb, kind, metallic=.77, rough=.3):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    c = [((rgb >> k & 255) / 255.)**2.2 for k in (16,8,0)] + [1.]
    m.diffuse_color = c
    bs = m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = c
    bs.inputs['Metallic'].default_value = metallic
    bs.inputs['Roughness'].default_value = rough
    m['dustline_surface'] = kind
    materials.append(m)
    palette.append((rgb<<8) | kind)
    return len(palette)-1

ink = paint('Recess',0x090F1A,1,.2,.45)
rubber = paint('Grip',0x19242C,5,.07,.85)
knurl = paint('Overmould',0x293741,5,.09,.73)
graphite = paint('DLC',0x212F40,12)
steel = paint('Spine',0x58687B,1)
satin = paint('Flats',0x8799A4,7)
pearl = paint('Swedge',0xC9D5D1,9)
edge = paint('Hone',0xEDE7D8,8,.88,.2)
bevel = paint('Grind',0xDDD6C5,7)
enamel = paint('Turquoise inlay',0x0A9EAB,12,.47,.26)
lagoon = paint('Anodised',0x037685,9)
ice = paint('Witness line',0x53F6F7,8,.35,.19)
bronze = paint('Bronze washer',0xCAA76B,9)
nodes = []

def mesh(name, pts, faces, slots, radius=0.):
    data = bpy.data.meshes.new(name)
    data.from_pydata([(x,-z,y) for x,y,z in pts],[],faces)
    lut = {}
    for k in slots:
        if k not in lut:
            lut[k] = len(lut)
            data.materials.append(materials[k])
    for f, k in zip(data.polygons,slots):
        f.material_index = lut[k]
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    ob = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(ob)
    if radius:
        b = ob.modifiers.new('Edge break','BEVEL')
        b.width = radius
        b.segments = 1
        b.limit_method = 'ANGLE'
        b.angle_limit = .40
    nodes.append(ob)
    return ob

def plate(name,k,width,outline,bevel=.0,centre=0.):
    n = len(outline)
    points = [(centre+d*width/2,y,z) for d in [-1,1] for z,y in outline]
    faces = [list(range(n)), list(range(n,n*2))]
    for j in range(n):
        i = (j+1)%n
        faces.append([j,i,i+n,j+n])
    mesh(name,points,faces,[k]*len(faces),bevel)

def spindle(name,k,lo,hi,a,b=None,z=0.,n=16,rim=0.):
    b = a if b is None else b
    points = [(r*cos(t*2*pi/n),y,z+r*sin(t*2*pi/n)) for y,r in ((lo,a),(hi,b)) for t in range(n)]
    faces = [list(range(n)), list(range(n,n*2))]
    for j in range(n):
        i = (j+1)%n
        faces.append([j,i,i+n,j+n])
    mesh(name,points,faces,[k]*len(faces),rim)

def fastener(name,k,z,y,x,r,depth,n=12,angle=0.,bevel=.0):
    plate(name,k,depth,[(z+r*cos(angle+t*2*pi/n),y+r*sin(angle+t*2*pi/n)) for t in range(n)],bevel,x)

# A changing cross section gives the spine, hollow grind and secondary
# bevel real planes. The last station before the point is the reticle
# contact on both the light swing and the heavy swing.
stations = [
    # height, cutting edge, shoulder, spine, half thickness
    (.015, -.370,-.192,.349,.086),
    (.271, -.368,-.191,.349,.086),
    (.339, -.334,-.200,.349,.086),
    (.405, -.405,-.218,.349,.086),
    (1.10, -.466,-.256,.349,.086),
    (1.86, -.563,-.303,.349,.086),
    (2.04, -.544,-.272,.349,.086),
    (2.38, -.441,-.174,.349,.086),
    (2.59, -.351,-.102,.353,.078),
    (2.89, -.210, .009,.291,.064),
    (3.12, -.094, .064,.244,.052),
    (3.423, .029, .101,.164,.027),
]
pts,faces,ids = [],[],[]
for y,z0,z1,z2,h in stations:
    w = z2-z1
    z3 = z2 - min(.054+.24*max(y-2.24,0),w*.63)
    z4 = z2 - (z2-z3)*.29
    cross = [(0.,z0),(.29*h,z0+.26*(z1-z0)),(.92*h,z1), (h,z1+w*.078),
             (h,z3),(.54*h,z4),(.42*h,z2)]
    row = cross+[(-x,z) for x,z in reversed(cross[1:])]
    pts.extend((x,y,z) for x,z in row)
n = len(row)
faces.append(list(range(n)))
ids.append(steel)
profile = [edge,bevel,satin,steel,pearl,satin,graphite,satin,pearl,steel,satin,bevel,edge]
for r in range(len(stations)-1):
    for j,k in enumerate(profile):
        a,b = r*n+j,r*n+(j+1)%n
        faces.append([a,b,b+n,a+n])
        ids.append(k)
tip = len(pts)
pts.append((0.,3.628,.111))
for j,k in enumerate(profile):
    faces.append([tip,tip-n+j,tip-n+(j+1)%n])
    ids.append(k)
mesh('01 | Compound bevel',pts,faces,ids)
# The two recesses are separate, with a thin satin border and a
# machine-blue floor. The two witness marks are large enough for a
# first person view with a 720p viewport.
for d in [-1,1]:
    def detail(label,k,outline,x=.093,w=.009,b=.0):
        plate(label,k,w,outline,b,d*x)
    detail('02 | Relief',graphite,[(-.162,.211),(-.218,1.870),(-.101,2.329),(.080,2.722),(.149,2.265),(.173,.471),(.094,.211)],.086,.015,.003)
    detail('03 | Inset',ink,[(-.126,.384),(-.179,1.842),(-.051,2.291),(.071,2.567),(.117,2.18),(.143,.521),(.092,.369)],.094,.008,.002)
    detail('04 | Enamel channel',enamel,[(-.067,.500),(-.133,1.810),(-.076,2.062),(.056,2.420),(.084,1.991),(.103,.608),(.069,.493)],.099,.008)
    detail('05 | Tapered stripe',ice,[(-.029,.624),(-.093,1.833),(.009,2.180),(-.021,1.807),(.068,.765)],.104,.006)
    detail('06 | Stroke',pearl,[(-.182,.252),(-.138,.318),(.026,.318),(-.004,.252)],.096,.010)
    for i in range(3):
        z=-.151+.062*i
        detail('07 | Witness',edge,[(z,.432),(z+.027,.548),(z+.052,.548),(z+.025,.432)],.105,.009)
    for i in range(4):
        y=.62+i*.238
        if d==1:
            plate('08 | Jimping',graphite,.202,[(.185,y),(.185,y+.122),(.370,y+.212),(.370,y+.092)],.009)
        detail('09 | Filed crest',satin,[(.217,y+.051),(.217,y+.094),(.346,y+.159),(.346,y+.116)],.104,.009)
    for i in range(3):
        y=1.928+i*.102
        detail('10 | Distance mark',pearl,[(.185,y),(.185,y+.037),(.263,y+.065),(.263,y+.029)],.087,.009)
plate('11 | Tang',graphite,.214,[(-.341,.076),(-.337,.209),(-.236,.285),(.304,.285),(.357,.204),(.354,.026)],.023)
plate('12 | Hook guard',graphite,.457,[(-.670,.161),(-.548,.020),(-.313,-.070),(.404,-.079),(.617,-.050),(.715,.055),(.623,.174),(.310,.139),(-.146,.148),(-.431,.158),(-.621,.266)],.042)
plate('13 | Guard highlight',lagoon,.478,[(-.648,.170),(-.596,.219),(-.455,.128),(-.273,.100),(.422,.105),(.628,.136),(.664,.094),(.371,.042),(-.310,.046),(-.474,.069)],.009)
for d in [-1,1]:
    for z,y in ((-.468,.084),(.474,.044)):
        fastener('14 | Seat',ink,z,y,d*.242,.092,.030,12,0.,.009)
        fastener('15 | Rivet',bronze,z,y,d*.259,.066,.018,12,0.,.005)
        fastener('16 | Allen',ink,z,y,d*.270,.034,.009,6,.1)
spindle('17 | Handle',rubber,-1.763,-.072,.301,.276)
spindle('18 | Ferrule',steel,-.199,-.069,.32,.349,n=16,rim=.022)
spindle('19 | Liner',lagoon,-.25,-.198,.307,.318)
for i in range(7):
    y=-.271-.178*i
    r=.299+.028*sin((i+.88)*pi/8)
    spindle('20 | Grip band',knurl,y-.132,y,r,r-.012,n=12,rim=.018)
spindle('21 | Tang ring',lagoon,-1.614,-1.49,.345,.329,n=16,rim=.013)
spindle('22 | Lock line',ice,-1.596,-1.567,.349)
spindle('23 | Pommel',graphite,-1.897,-1.612,.313,.355,n=12,rim=.042)
spindle('24 | Strike plate',steel,-1.957,-1.881,.266,.300,n=12,rim=.018)
spindle('25 | Cap',ink,-1.971,-1.950,.199,n=12)
for d in [-1,1]:
    fastener('26 | Detent',bronze,.02,-1.763,d*.328,.082,.046,12,0.,.010)
    fastener('27 | Drive',ink,.02,-1.763,d*.353,.045,.006,6,.1)

# Bake into one unindexed draw surface. Reverse Blender's winding order
# for Godot while preserving its authored split normals and paint indexes.
bpy.context.view_layer.update()
graph = bpy.context.evaluated_depsgraph_get()
triangles=[]
def game_vec(v):
    return [round(v.x,6), round(v.z,6),round(-v.y,6)]
for ob in nodes:
    obj=ob.evaluated_get(graph)
    me=obj.to_mesh()
    me.calc_loop_triangles()
    for tri in me.loop_triangles:
        if tri.area < 1e-10:
            continue
        v=[game_vec(me.vertices[i].co) for i in reversed(tri.vertices)]
        k=materials.index(me.materials[tri.material_index].original)
        triangles.append([palette[k],game_vec(tri.normal),*v])
    obj.to_mesh_clear()
(out/'shore.json').write_text(json.dumps(triangles,separators=(',',':')))
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'shore.blend'),compress=True)
print('Shore geometry:',len(triangles),'triangles')
