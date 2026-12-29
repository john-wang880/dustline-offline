"""Second set of eight performances, sharing IDs and time codes with Archive 16.

In Blender, build the editable scenes with --out, or use the Python bpy wheel
for contact lighting tests (--study) without exporting a second skeleton.
"""
from pathlib import Path
import argparse,sys,time,json,hashlib,os
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
import actors
from cast.stage import collection,reset,cam,render
from cast.portrait import focus,moody
from cast.rig import Skeleton,V,M,Z,unit
from cast.strain import STRAINS,stature
from cast.weather import paint
from cast.revision import Fitting,revised,treat
from cast.movement import Movement
from equip import save,sha

def inspect(role,a):
    scene=reset()
    b=stature(role)
    sk=Skeleton(b)
    group=collection('01 · '+role.uid)
    rig=sk.spawn(role.uid,group)
    sculpt=Fitting(role,sk).draw()
    models=sculpt.finish(rig,group)
    paint(models,int(role.uid[1:]))
    treat(models,role)
    stage=collection('03 · 棚灯')
    moody(stage,b)
    lens=cam(stage,'试片',(75,-190,109),(0,0,110),230)
    book=Movement(sk,role)
    height=a.width*1.25
    if a.angle in ('head','shoulder'):height=a.width
    scene.render.resolution_x=a.width;scene.render.resolution_y=round(height)
    print('ASSEMBLY',role.uid,len(models),sum(len(m.data.vertices) for m in models),
          sum(len(m.data.polygons) for m in models),'faces',flush=True)
    for name in a.study.split(','):
        key,_,progress=name.partition('@')
        if key.isdigit():frame=int(key)
        else:frame=book.location(key,float(progress or '.36'))
        q=book.at(frame)
        for bone,t,r in q.pose.channels():
            obj=rig.pose.bones[bone]
            obj.location=t;obj.rotation_mode='QUATERNION';obj.rotation_quaternion=r
        bpy.context.view_layer.update()
        loc={'head':(.39,-1,.04),'back':(-.45,1,.21),'left':(1,-.1,.17),
             'right':(-1,-.17,.12),'front':(0,-1,.06),'wide':(.61,-1,.035),
             'shoulder':(-.69,-1,.11),'hero':(-.52,-1,.135),'low':(-.71,-1,-.12)}.get(a.angle,(.34,-1,.1))
        focus(scene,models,lens,loc,1.093)
        if a.angle in ('head','shoulder'):
            height=(39 if a.angle=='head' else 99)*b.skull*unit
            center=(q.pose.start('Head')+V((0,-1.5,10.5 if a.angle=='head' else -5))*b.skull)*unit
            lens.location=center+V(loc).normalized()*4
            lens.data.ortho_scale=height
        scene.render.film_transparent=a.transparent
        if a.transparent:scene.render.image_settings.color_mode='RGBA'
        target=(a.out/(role.uid+'-'+name+'-'+a.angle+'.png')).resolve()
        print('STUDY',target,frame,flush=True)
        render(scene,target,a.width,a.samples,not a.no_denoise,a.threads)

def emit(role,a):
    uid=role.uid;st=time.monotonic()
    from cast.impact import syndrome
    target=a.out
    for name in ['reports','cast','repertory']:(target/name).mkdir(exist_ok=True,parents=True)
    record=target/'reports'/(uid+'.json')
    native=target/'cast'/(uid+'.blend');exchange=target/'repertory'/(uid+'.glb')
    report,groups,assets=actors.build(uid,not a.fast,role=role,sculptor=Fitting,
                       choreography=Movement,effects_builder=syndrome,surface=treat)
    sc,rig,models,book,samples=assets
    rig['修订']='02'
    rig['造型']=role.motifs
    assert report['armature']==len(rig.data.bones)
    save(native.resolve())
    from cast.interchange import export
    report.update(size=native.stat().st_size,sha256=sha(native))
    report.update(export(exchange.resolve(),groups,report['segments']))
    report.update(glb_size=exchange.stat().st_size,sha256_glb=sha(exchange),edition=2,
                  statement=role.motifs)
    record.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
    print('REFITTED',uid,report['vertices'],'vertices',report['frames'],'frames',
          round(time.monotonic()-st,1),'seconds',flush=True)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--ids',default=','.join(STRAINS))
    p.add_argument('--study',help='Comma separated take@phase or frame numbers')
    p.add_argument('--width',type=int,default=524)
    p.add_argument('--angle',default='main')
    p.add_argument('--samples',type=int,default=4)
    p.add_argument('--threads',type=int,default=1)
    p.add_argument('--transparent',action='store_true')
    p.add_argument('--no-denoise',action='store_true')
    p.add_argument('--fast',action='store_true')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    args.out.mkdir(parents=True,exist_ok=True)
    for uid in args.ids.split(','):
        role=revised(STRAINS[uid])
        if args.study:inspect(role,args)
        else:emit(role,args)

if __name__=='__main__':main()
