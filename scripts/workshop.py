"""Rebuild the collection from the CSV using Blender, with no add-ons or downloads."""
import argparse
from pathlib import Path
import sys, csv, json, os, time
import bpy, mathutils
from mathutils import Matrix,Quaternion
from math import atan, radians
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'scripts'))
import geometry as g
from hardware import *
from rifles import *
from longarms import *
from compact import *
from archery import *
from sidearms import *
from blades import *
from throwables import *
from extras import *
from challenge_props import CHALLENGE, patrol_markings

from ledger import read_rows

def draw(row):
    sh=row['shape']
    if sh in CHALLENGE: CHALLENGE[sh]()
    elif sh in ('ak','ak12','q03','galil','type56','an94','rpk'):ak_family()
    elif sh in ('m4','m4a4','ar15','hk416','energy','ad16'):ar_family()
    elif sh in 'q95 q97 q88 famas aug auga3 ots tavor caseless fn2k g11'.split():bullpup()
    elif sh in 'scar m14 sg551 fal xm8'.split():service()
    elif sh in 'awm svd msr m200 m96 scout ssg lr4 barrett q10 inferno dsr'.split():precise()
    elif sh in 'rotary mg3 m249 mk kac'.split():support()
    elif sh in 'mp5 uzi p90 tommy pp19 fmg ump sterling mp40'.split():compact()
    elif sh in 'm3 maul lever jack judge rage xm'.split():smoothbore()
    elif sh in 'cross'.split():crossbow()
    elif sh in 'compound'.split():bow()
    elif sh in 'glock usp deagle m500 python infinity sling beretta q92 flint ripper cz75 colt px4 snow svi mauser m93 peacemaker viper revolver'.split():sidearm()
    elif row["slot"]=="近战武器" or sh in ("hero","mechsword","claw","talon","sickles","nunchaku"):melee()
    elif row["slot"]=="投掷武器":thrown()
    elif row["slot"] in ("模式装备","随身道具"):equipment()
    else:raise NotImplementedError((row['name'],sh))

def build(row):
    uid=row['id']
    name=uid+' · '+row['name']
    coll=bpy.data.collections.new(name)
    st=g.begin(row)
    draw(row)
    armory_trim(row)
    patrol_markings(row)
    objs=g.make_meshes(coll,uid)
    root=bpy.data.objects.new(name,None)
    root.empty_display_size=.016
    root.empty_display_type='PLAIN_AXES'
    coll.objects.link(root)
    for k,v in row.items():root[k]=v
    root['制作说明']='独立创作 · 静态展陈道具'
    hands={}
    for h,obj in objs:
        if h and h not in hands:
            pivot=bpy.data.objects.new(uid+' '+h,None)
            pivot.empty_display_size=.012
            pivot.empty_display_type='PLAIN_AXES'
            coll.objects.link(pivot)
            pivot.parent=root
            hands[h]=pivot
        obj.parent=hands[h] if h else root
    return coll,root,objs

def bounds(objs):
    pts=[g.A(p) for h,obj in objs for p in obj.bound_box]
    mi=g.A(min(q) for q in zip(*pts))
    ma=g.A(max(q) for q in zip(*pts))
    return mi,ma

def edit_origins(root,objs):
    """Give individual components and left/right groups intuitive rotation pivots.

    Run once, after laying out the display. The world-space shapes stay put.
    """
    groups={}
    for h,ob in objs:
        if h:groups.setdefault(h,[]).append((h,ob))
    for h,members in groups.items():
        lo,hi=bounds(members)
        pivot=members[0][1].parent
        pivot.location=(lo+hi)*.5
        pivot['部件组']=h
    for h,ob in objs:
        lo,hi=bounds([(h,ob)])
        center=(lo+hi)*.5
        ob.data.transform(Matrix.Translation(-center))
        ob.location=center if ob.parent==root else center-ob.parent.location
        ob.data.update()

def aim(obj,point):
    obj.rotation_euler=(g.A(point)-obj.location).to_track_quat('-Z','Y').to_euler()

def studio(scene,samples=8,w=1000,h=600):
    scene.render.engine='CYCLES'
    scene.cycles.samples=samples
    scene.cycles.max_bounces=4
    scene.cycles.use_denoising=os.getenv("ARMORY_DENOISE",str(int(bpy.app.version[:3]==(4,3,0))))=="1"
    scene.cycles.use_adaptive_sampling=True
    scene.cycles.use_light_tree=True
    scene.render.resolution_x=w;scene.render.resolution_y=h
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.render.image_settings.file_format='PNG'
    scene.render.image_settings.color_mode='RGBA'
    scene.render.image_settings.color_depth='8'
    scene.render.use_file_extension=True
    scene.render.use_persistent_data=False
    scene.world=bpy.data.worlds.new('冷灰反射棚')
    scene.world.use_nodes=True
    bg=scene.world.node_tree.nodes.get('Background')
    bg.inputs['Color'].default_value=(.50,.57,.69,1)
    bg.inputs['Strength'].default_value=.66
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.view_settings.exposure=.0
    lights=bpy.data.collections.new('STUDIO · 灯光与相机')
    scene.collection.children.link(lights)
    cam=bpy.data.objects.new("产品相机",bpy.data.cameras.new('正交摄影'))
    lights.objects.link(cam)
    scene.camera=cam;cam.data.type='ORTHO';cam.data.clip_start=.001;cam.data.clip_end=500
    for name,loc,power,size,sy,color in [
        ('主光',(-.9,-1.05,1.65),54,1.55,.86,(1,.89,.75)),
        ('冷轮廓',(.25,.9,1.1),67,1.6,.24,(.54,.77,1)),
        ('镀层高光',(1,-.72,.11),20,.33,1.01,(.88,.95,1)),
        ('底部反射',(-.13,-.16,-.75),9,1.57,.30,(.61,.72,1)),
        ('尾光',(-1.27,.17,.42),27,.37,.61,(1,.78,.58))]:
        light=bpy.data.lights.new(name,'AREA')
        light.shape='RECTANGLE';light.energy=power;light.size=size;light.size_y=sy;light.color=color
        obj=bpy.data.objects.new(name,light);lights.objects.link(obj)
        obj.location=loc;aim(obj,(0,0,0))
    return cam,lights

def frame(root,objs,cam,scene,direction=(.37,-1,.23),pad=1.13):
    mi,ma=bounds(objs)
    width=max(ma-mi)
    center=(mi+ma)*.5
    root.scale=(1/width,)*3
    root.location=-center/width
    cam.location=g.A(direction).normalized()*3
    aim(cam,(0,0,0))
    q=cam.rotation_euler.to_quaternion().inverted()
    allpts=[q@((g.A(v)-center)/width) for h,obj in objs for v in obj.bound_box]
    lo=g.A(min(a) for a in zip(*allpts));hi=g.A(max(a) for a in zip(*allpts))
    ratio=scene.render.resolution_x/scene.render.resolution_y
    size=hi-lo; offset=(hi+lo)/2;offset.z=0
    cam.location+=q.inverted()@offset
    cam.data.ortho_scale=max(size.x,size.y*ratio)*pad/min(1,ratio)
    bpy.context.view_layer.update()

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--out',type=Path,default=ROOT/'.local')
    parser.add_argument('--only',default='')
    parser.add_argument('--samples',type=int,default=8)
    parser.add_argument('--width',type=int,default=1100)
    parser.add_argument('--height',type=int,default=620)
    parser.add_argument('--view',choices=('side','three','rear'),default='three')
    parser.add_argument('--render',action='store_true')
    parser.add_argument('--resume',action='store_true')
    parser.add_argument('--fit',action='store_true')
    args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    out=args.out.resolve();out.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    cam,lights=studio(scene,args.samples,args.width,args.height)
    rows=read_rows()
    selection=args.only.split(',')
    start=time.monotonic()
    for row in rows:
        uid=row['id']
        if args.only and not any(uid.startswith(i) or row['shape']==i or row['group']==i for i in selection):continue
        if args.resume and (out/(uid+'.png')).exists():continue
        name=uid+' · '+row['name']
        print('BUILD',name,flush=True)
        coll,root,objs=build(row)
        scene.collection.children.link(coll)
        bpy.context.view_layer.update()
        mi,ma=bounds(objs)
        print('COUNT',name,len(objs),sum(len(o.data.vertices) for _,o in objs),tuple(round(p,3) for p in ma-mi),flush=True)
        if args.render:
            direction={'side':(.0,-1,0),'three':(.43,-1,.26),'rear':(-.65,1,.31)}[args.view]
            if args.fit:
                extent=ma-mi
                ratio=max(.65,min(4.0,extent.x/max(.001,extent.z+.25*extent.y+.08*extent.x)))
                scene.render.resolution_x=round(args.width*min(1,ratio**.56))
                scene.render.resolution_y=round(scene.render.resolution_x/ratio)
                if row['slot'] in ('投掷武器','随身道具'):direction=(.61,-1,.39) if args.view=='three' else direction
            frame(root,objs,cam,scene,direction,1.09)

            scene.render.filepath=str(out/(uid+'.png'))
            bpy.ops.render.render(write_still=True)
        scene.collection.children.unlink(coll)
        for obj in list(coll.objects):bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.collections.remove(coll)
    print('FINISHED',round(time.monotonic()-start,2),flush=True)
if __name__=='__main__':main()

