"""Create and re-open standalone, reversible first-person Blender scenes.

blender -b -t 3 --factory-startup --python-exit-code 1 -P scripts/forearms.py -- \
  --out ../build/first --report ../build/first.csv
Use --render <dir> --shots A002-83-hip,A002-28-aim for transparent PNGs.
"""
import argparse, csv, hashlib, json, math, sys
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT/'integration/blender'), str(ROOT/'scripts')]
from ledger import table
import viewmodel
import library as addon

RECORDS = {r['id']:r for r in table('performances.csv') if r['group']=='持械'}
STOCK = {r['道具编号']:r for r in table('equipped.csv')}
assert set(RECORDS)==set(STOCK) and len(STOCK)==248


def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def camera_layout(scene,cam):
    scene.camera=cam
    for area in bpy.context.screen.areas:
        if area.type!='VIEW_3D':
            continue
        space=area.spaces.active
        space.overlay.show_overlays=False
        space.shading.type='SOLID'
        space.shading.color_type='MATERIAL'
        space.shading.show_cavity=True
        space.shading.cavity_type='WORLD'
        space.shading.show_specular_highlight=True
        space.shading.background_type='VIEWPORT'
        space.shading.background_color=(.021,.031,.05)
        space.camera=cam
        space.region_3d.view_perspective='CAMERA'
        space.region_3d.view_camera_zoom=11.
        space.region_3d.view_camera_offset=(0.,0.)
        space.clip_start=.03
        space.clip_end=100.
    scene.render.filepath='//frames/'+scene['模型编号']+'-'
    scene.render.threads_mode='AUTO'
    scene.render.use_file_extension=True
    scene.render.image_settings.color_depth='8'
    scene.render.image_settings.compression=44
    scene.render.fps=24
    scene.render.fps_base=1.0
    scene.render.resolution_percentage=100
    scene.render.use_border=False
    scene.use_preview_range=False
    scene.render.use_motion_blur=False
    scene.render.use_stamp=False


def create(uid,file,profile):
    info=RECORDS[uid]
    source=ROOT/info['blend']
    assert digest(source)==info['sha256_blend']
    assert file.resolve()!=source.resolve()
    bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False,use_scripts=False)
    scene=bpy.context.scene
    addon.annotate(scene,uid,'gear',info['blend'])
    cams=viewmodel.configure(scene,uid,profile)
    scene['archive16_profile']=json.dumps(profile,ensure_ascii=False)
    scene['检索名']=STOCK[uid]['名称']
    camera_layout(scene,cams['hip'])
    bpy.context.preferences.filepaths.save_version=0
    result=bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True,relative_remap=False)
    assert 'FINISHED' in result


def compare(actual,values):
    x,y,z,pitch,yaw,fov=values
    errors=[
        (actual.matrix_world.translation-Vector((x,-z,y))).length,
        (actual.matrix_world.to_3x3()@Vector((0.,0.,-1.))-
         Vector((math.sin(yaw)*math.cos(pitch),-math.cos(yaw)*math.cos(pitch),-math.sin(pitch)))).length,
        (actual.matrix_world.to_3x3()@Vector((1.,0.,0.))-
         Vector((-math.cos(yaw),-math.sin(yaw),0.))).length,
        abs(2*math.atan(actual.data.sensor_width/(2*viewmodel.ASPECT*actual.data.lens))-math.radians(fov)),
    ]
    assert max(errors)<3e-6,(actual.name,errors,values)
    return max(errors)


def verify(uid,file,profile,deep=False,complete=False):
    bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=True,use_scripts=False)
    sc=bpy.context.scene
    assert sc['archive16_id']==uid and sc['archive16_variant']=='gear' and sc['archive16_fps']
    assert sc['archive16_sha256']==RECORDS[uid]['sha256_blend']
    assert json.loads(sc['archive16_profile'])==profile
    assert not bpy.data.libraries and not bpy.utils.blend_paths(absolute=True,packed=False)
    assert sc.render.film_transparent and sc.render.image_settings.color_mode=='RGBA'
    assert sc.render.resolution_x==1920 and sc.render.resolution_y==1080
    assert sc.render.fps==24 and int(RECORDS[uid]['frames'])==sc.frame_end
    assert sc.camera.get('archive16_slot')=='hip' and not sc.use_preview_range
    assert not any(m.camera for m in sc.timeline_markers)
    spaces = [a.spaces.active for a in bpy.context.screen.areas if a.type=='VIEW_3D']
    assert spaces and all(s.region_3d.view_perspective=='CAMERA' and s.camera==sc.camera for s in spaces)
    role=RECORDS[uid]['rig']
    meshes=[o for o in sc.objects if o.type=='MESH']
    hidden=[o for o in meshes if o.name.startswith((role+' ','Stage ')) and o.name[5:7] not in ('04','05')]
    assert len(hidden)>=14 and all(o.hide_render and o.hide_viewport for o in hidden)
    arms=[o for o in meshes if o.name.startswith(role+' ') and not o.hide_render]
    assert len(arms)==4 and all(not o.hide_viewport and o.name[5:7] in ('04','05') for o in arms)
    props=[o for o in meshes if o.name.startswith(uid) and not o.hide_render]
    assert props
    cameras={o['archive16_slot']:o for o in sc.objects if o.get('archive16_slot')}
    assert len(cameras)==2
    cuts={r['key']:(r['start'],r['end']) for r in json.loads(sc['段落'])}
    assert len(cuts)==int(RECORDS[uid]['segments'])
    start=sc.frame_current
    assert start==sum(cuts['aim'])//2
    f={1,start,sc.frame_end}
    if 'reload' in cuts:
        a,b=cuts['reload']
        f.update(range(a,b+1) if deep else (a,a+(b-a)//6,(a+b)//2,b-(b-a)//10,b))
    if complete:f=set(range(1,sc.frame_end+1))
    peak=0.
    for frame in sorted(f):
        sc.frame_set(frame)
        for slot,cam in cameras.items():
            guess=viewmodel.preset(profile,slot,cuts.get('reload'),frame)
            peak=max(peak,compare(cam,guess))
    sc.frame_set(start)
    return dict(id=uid,name=STOCK[uid]['名称'],rig=role,preset=profile['kind'],
                frames=sc.frame_end,start=start,segments=len(cuts),hands=len(arms),hidden=len(hidden),
                meshes=len(props),camera_samples=len(f)*2,max_error=f'{peak:.9g}',
                hip_vfov=profile['hip'][5],aim_vfov=profile['aim'][5],
                path='foreground/'+file.name,bytes=file.stat().st_size,sha256=digest(file),
                source_sha256=sc['archive16_sha256'])


def render(scene,args,uid,frame,slot):
    assert 1<=frame<=scene.frame_end and slot in viewmodel.SLOTS
    output=args.render/(uid+'-'+str(frame)+'-'+slot+'.png')
    cam=viewmodel.switch(bpy.context,scene,slot,False)
    scene.frame_set(frame)
    assert scene.camera==cam
    scene.render.resolution_x=args.width
    scene.render.resolution_y=round(args.width*9/16)
    scene.cycles.samples=args.samples
    scene.cycles.use_denoising=not args.no_denoise
    scene.render.threads_mode='FIXED'
    scene.render.threads=args.threads
    scene.render.filepath=str(output)
    scene.render.image_settings.compression=12
    bpy.ops.render.render(write_still=True)
    assert output.stat().st_size>1000
    print('CAMERA_PNG',uid,slot,frame,output.stat().st_size,flush=True)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--report',type=Path)
    p.add_argument('--arms',type=Path,help='Reopen edition foregrounds, using the exact matching presets and poses')
    p.add_argument('--only')
    p.add_argument('--verify',action='store_true')
    p.add_argument('--deep',action='store_true')
    p.add_argument('--resume',action='store_true')
    p.add_argument('--render',type=Path)
    p.add_argument('--shots',default='')
    p.add_argument('--width',type=int,default=1280)
    p.add_argument('--samples',type=int,default=10)
    p.add_argument('--threads',type=int,default=2)
    p.add_argument('--no-denoise',action='store_true')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    out=args.out.resolve()
    assert not out.is_relative_to(ROOT/'equipped')
    out.mkdir(parents=True,exist_ok=True)
    shots={}
    if args.render:
        args.render=args.render.resolve()
        args.render.mkdir(exist_ok=True,parents=True)
        for text in args.shots.split(','):
            uid,frame,slot=text.split('-')
            shots.setdefault(uid,[]).append((int(frame),slot))
    revised={}
    if args.arms:
        from arm_updates import reports,arm_rows
        args.arms=args.arms.resolve(strict=True)
        assert args.verify and out==args.arms/'foreground'
        revised=reports(args.arms)
        RECORDS.update({r['id']:r for r in arm_rows(args.arms,revised)})
    codes=args.only.split(',') if args.only else sorted(shots or revised or STOCK)
    if args.arms:assert set(codes)<=set(revised)
    assert len(codes)==len(set(codes)) and set(codes)<=set(STOCK)
    rows=[]
    for i,uid in enumerate(codes,1):
        file=out/(uid+'.blend')
        profile=viewmodel.read(uid)
        if uid in revised:profile=revised[uid]['foreglb'].get('framing',profile)
        if not args.verify and not (args.resume and file.is_file()):
            create(uid,file,profile)
        row=verify(uid,file,profile,args.deep,uid in revised)
        if uid in revised:
            info=revised[uid]
            assert row['sha256']==info['files']['foreground']['sha256'],uid
            assert row['camera_samples']==info['foreground']['camera_samples'],uid
        rows.append(row)
        print('FOREGROUND',i,len(codes),uid,row['camera_samples'],row['max_error'],flush=True)
        for frame,slot in shots.get(uid,()):
            render(bpy.context.scene,args,uid,frame,slot)
    if args.report:
        with args.report.open('w',encoding='utf-8-sig',newline='') as stream:
            writer=csv.DictWriter(stream,fieldnames=rows[0],lineterminator='\n')
            writer.writeheader()
            writer.writerows(rows)
    print('FOREGROUND_OK',len(rows),'scenes',sum(r['camera_samples'] for r in rows),'cameras',
          max(float(r['max_error']) for r in rows),'peak deviation',flush=True)


if __name__=='__main__':
    main()
