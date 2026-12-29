"""Assemble a synchronised group performance without altering any solo action.

The reference timeline is V004. All other strips refer to the actions of
their original .blend files, retimed on the NLA strip. V004 retains every
original frame because it has animated shader parameters as well as bones.
"""
from pathlib import Path
import sys,json,argparse,os,math
from math import pi,sin,cos,atan
import bpy
from mathutils import Vector as V,Quaternion
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ledger import ROOT,table
from profiles import get
from cast.stage import reset,collection,render,rgb,material,Sculpt
from equip import sha,save

PEAK=dict(zip(('V%03d'%k for k in range(1,9)),[459,517,484,461,513,466,507,596]))
MUT=get()['strains']
META={r['id']:r for r in table('performances.csv') if r['id'] in PEAK}
SPANS={k:{} for k in PEAK}
LABELS={}
for r in table('segments.csv'):
    k=r['编号']
    if k not in SPANS:continue
    key=r['GLB动作名']
    SPANS[k][key]=int(r['起始帧']),int(r['结束帧'])
    LABELS[key]=r['动作名称']
PITCH=.132
DEPTH=V((0,-cos(PITCH),sin(PITCH)))
UP=V((0,sin(PITCH),cos(PITCH)))
POS=[(-.47,-.74, .00, .02),(.32,.57,.08,.26),(.40,.57,.08,.62),(.34,.59,.02,.03),
     (-.31,-.62,-.07,-.21),(-.23,.32,-.035,-.34),(.345,.25,.126,.19),(-.29,-.649,-.12,-.641)]
DX,DZ=2.904,3.49
WIDTH,HEIGHT=11.91,7.47
ZC=.905
def placement(uid):
    n=int(uid[-1])-1
    return ((n%4-1.5)*DX,DZ*(.5-n//4)/cos(PITCH))
def timetable(uid):
    primary=MUT[uid]['ability']
    pairs={}
    for key,(a,b) in SPANS['V004'].items():
        source=SPANS[uid]
        if key=='fade':
            start,end=source[primary]
            pairs[PEAK['V004']]=PEAK[uid]
        elif key=='serum' and key not in source:
            # The two mother states do not have a serum animation.
            start=end=source['shell'][1]
        else:start,end=source[key]
        pairs[a]=start;pairs[b]=end
    return sorted(pairs.items())
def retime(ob,plan):
    ad=ob.animation_data
    if not ad:return
    action=ad.action
    assert action and len(ad.nla_tracks)==0,ob.name
    ad.action=None
    ad.use_nla=True
    track=ad.nla_tracks.new()
    track.name='按动作对齐'
    strip=track.strips.new('同步 · '+action.name,1,action)
    strip.use_auto_blend=False
    strip.use_animated_time=True
    strip.frame_end=plan[-1][0]
    strip.extrapolation='HOLD'
    for x,y in plan:
        strip.strip_time=y
        assert strip.keyframe_insert(data_path='strip_time',frame=x)
    curve=strip.fcurves.find('strip_time')
    for point in curve.keyframe_points:point.interpolation='LINEAR'
    assert all(abs(curve.evaluate(x)-y)<.0001 for x,y in plan)
def append_source(uid):
    path=ROOT/META[uid]['blend']
    assert sha(path)==META[uid]['sha256_blend']
    with bpy.data.libraries.load(str(path),link=False) as (source,t):
        assert len(source.scenes)==1
        t.scenes=source.scenes;t.texts=source.texts
    sc=t.scenes[0]
    sc.use_fake_user=True
    sc.name=uid+' · '+MUT[uid]['term']+' / '+MUT[uid]['alias']
    sc['档案编号']=uid;sc['资料名称']=MUT[uid]['term'];sc['技能参考帧']=PEAK[uid]
    sc.render.filepath='//renders/'+uid+'-'
    for note in t.texts:note.use_fake_user=True
    groups=list(sc.collection.children)
    assert len(groups)==3 and groups[0].name.startswith('01 · '+uid)
    groups[1].name='02 · '+uid+' 技能';groups[2].name='03 · '+uid+' 摄影棚'
    for ob in groups[2].all_objects:
        if ob.type=='CAMERA':ob.name=ob.name.split('.')[0]+' / '+uid
    return sc
def performer(source,uid):
    col=collection(uid+' · '+MUT[uid]['term'])
    root=bpy.data.objects.new('定位 · '+uid,None)
    root.empty_display_size=.11
    root.empty_display_type='CIRCLE'
    root['主技能']=MUT[uid]['caption']
    root['原始帧']=PEAK[uid]
    root['演示帧']=461
    col.objects.link(root)
    plan=timetable(uid)
    x,z=placement(uid)
    pose,ability,dx,sx=POS[int(uid[-1])-1]
    # Leave room for the longest reach of claws and the travelling effects.
    for frame,t in [(394,0.),(448,1.),(482,1.),(515,0.)]:
        root.location=(x+dx*(1-t)+sx*t,0,z)
        root.rotation_euler=(0,0,-atan(pose*(1-t)+ability*t))
        root.keyframe_insert('location',frame=frame)
        root.keyframe_insert('rotation_euler',frame=frame)
    refs={}
    for g in list(source.collection.children)[:2]:
        for ob in g.all_objects:
            clone=ob.copy()
            clone.name='同屏 · '+ob.name
            col.objects.link(clone)
            refs[ob]=clone
    for ob,clone in refs.items():
        clone.parent=refs[ob.parent] if ob.parent else root
        for mod in clone.modifiers:
            if mod.type=='ARMATURE':mod.object=refs[mod.object]
        retime(clone,plan)
    return refs

def face_textures():
    font=bpy.data.fonts.load(str(ROOT/'resources'/'Performers.otf'))
    font.pack()
    font.filepath='//Performers.otf'
    bpy.data.texts.new('许可 · OFL').write((ROOT/'resources/OFL.txt').read_text())
    palette={}
    for key,col,lum in [('white','edf6fa',2.35),('teal','56eed6',1.67),('gold','ffb963',1.96),
        ('dim','9dbbcd',1.42),('line','314759',.86),('panel','1e2d41',.83),('base','0e1724',.92)]:
        m=bpy.data.materials.new('表牌 · '+key)
        m.use_nodes=True;m.diffuse_color=rgb(col)
        tree=m.node_tree;node=tree.nodes.new('ShaderNodeEmission')
        node.inputs[0].default_value=m.diffuse_color
        node.inputs[1].default_value=lum
        tree.links.new(node.outputs[0],tree.nodes.get('Material Output').inputs[0])
        palette[key]=m
    return font,palette

def display(sc):
    front=collection('展示 · 编号与技能')
    platforms=collection('展示 · 地台')
    rig=collection('展示 · 镜头与灯光')
    font,palette=face_textures()
    def prop(data,x,z,depth,shade):
        ob=bpy.data.objects.new(data.name,data)
        front.objects.link(ob)
        ob.location=DEPTH*depth+UP*z+V((x,0,0))
        ob.rotation_euler[0]=pi/2-PITCH
        data.materials.append(palette[shade])
        ob.hide_select=True
        ob.visible_diffuse=False;ob.visible_shadow=False;ob.visible_glossy=False
        ob.visible_volume_scatter=False;ob.visible_transmission=False
        return ob
    def panel(x,z,w,h,shade='panel',depth=-2.29):
        me=bpy.data.meshes.new('衬板')
        me.from_pydata([(-w/2,0,-h/2),(w/2,0,-h/2),(w/2,0,h/2),(-w/2,0,h/2)],[],[(0,1,2,3)])
        me.update()
        ob=prop(me,x,z,depth,shade)
        ob.rotation_euler[0]=-PITCH
        return ob
    def label(text,x,z,size,shade='white',align='LEFT'):
        tag=bpy.data.curves.new('铭牌 · '+text[:25],'FONT')
        tag.body=text;tag.align_x=align;tag.align_y='CENTER'
        tag.size=size;tag.font=font;tag.resolution_u=4
        return prop(tag,x,z,-2.22,shade)
    panel(0,ZC,WIDTH*1.33,HEIGHT*1.44,'base',-2.53)
    label('终极变异',-5.759,4.287,.328)
    label('ARCHIVE   /   16      +      2016.12',-4.29,4.272,.182,'teal')
    label('F 110   /   戒备       F 461   /   技能同屏',5.758,4.286,.161,'dim','RIGHT')
    panel(0,4.039,11.52,.012,'line')
    panel(-5.255,4.04,1.01,.021,'teal',-2.27)
    for i,uid in enumerate(PEAK):
        x,z=placement(uid);entry=MUT[uid]
        tint='gold' if i>=6 else 'teal'
        anchor=z*cos(PITCH)-.574
        panel(x,anchor,DX-.07,.37)
        panel(x-DX/2+.055,anchor,.033,.37,tint,-2.26)
        label(uid,x-1.311,anchor,.158,tint)
        label(entry['term'],x-.797,anchor,.209)
        label(entry['caption'],x+1.296,anchor,.132,'dim','RIGHT')
        pos='ffb866' if i>=6 else '56d8c8'
        base=Sculpt('平台 · '+uid,{'mat':('2b3949',.24,.45),'grip':('253140',.31,.42),
            'line':(pos,.34,.38,1.35),'soft':('72909a',.37,.41,.42)})
        base.section('基座')
        base.tube((0,0,-6.5),(0,0,-2.1),76,'grip',80,be=.74)
        base.tube((0,0,-2.4),(0,0,-.47),74.8,'mat',80,be=.47)
        base.hoop((0,0,-.41),(0,0,1),68,.27,'line',108,6)
        base.hoop((0,0,-3.6),(0,0,1),76.03,.32,'soft',108,6)
        for obj in base.finish(None,platforms,False):
            # Avoid leaving a foot unsupported during the ability pose.
            width=(1.23 if uid in ('V008','V006','V007') else 1.073)
            obj.scale=(width,width,1)
            normal,action=POS[i][-2:]
            if uid=='V006':normal=action=0
            for frame,t in [(394,0.),(448,1.),(482,1.),(515,0.)]:
                obj.location=(x+normal*(1-t)+action*t,0,z)
                obj.keyframe_insert('location',frame=frame)
            obj.hide_select=True
    light(sc,rig)
    def camera(name,x,z,width):
        obj=bpy.data.objects.new('总览 · '+name,bpy.data.cameras.new(name))
        rig.objects.link(obj)
        obj.location=DEPTH*14.4+V((x,0,0))+UP*z
        obj.rotation_euler=(-DEPTH).to_track_quat('-Z','Y').to_euler()
        obj.data.type='ORTHO';obj.data.ortho_scale=width;obj.data.display_size=.075
        obj.data.clip_start=.016;obj.data.clip_end=98
        return obj
    sc.camera=camera('01 全员',0,ZC,WIDTH)
    camera('02 两种母体',DX,-DZ/2+1.036,5.876)
    camera('03 疾风和咆哮',-DX,DZ/2+1.002,5.84)
    camera('04 缠绕和魅影',DX,DZ/2+1.002,5.84)
    camera('05 铁甲和妖姬',-DX,-DZ/2+1.002,5.84)
    for screen in bpy.data.screens:
        for a in screen.areas:
            if a.type=='VIEW_3D':
                sp=a.spaces.active
                sp.overlay.show_overlays=False;sp.show_gizmo=False
                sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='MATERIAL'
                sp.shading.show_object_outline=False
                sp.shading.show_cavity=True;sp.shading.cavity_type='BOTH'
                sp.shading.curvature_ridge_factor=1.31;sp.shading.curvature_valley_factor=1.09
                sp.clip_start=.001;sp.clip_end=500
                r=sp.region_3d
                r.view_distance=8.17;r.view_location=UP*ZC
                r.view_rotation=(-DEPTH).to_track_quat('-Z','Y')
                r.view_perspective='CAMERA';r.view_camera_zoom=6
            elif a.type=='OUTLINER':
                a.spaces.active.show_restrict_column_select=True
    return front

def light(sc,g):
    w=sc.world=bpy.data.worlds.new('档案室')
    w.use_nodes=True
    bg=w.node_tree.nodes.get('Background')
    bg.inputs[0].default_value=(.412,.507,.721,1)
    bg.inputs[1].default_value=.126
    sc.view_settings.exposure=-.68
    def area(name,loc,at,shape,power,colour):
        data=bpy.data.lights.new(name,type='AREA')
        data.shape='RECTANGLE'
        data.size,data.size_y=shape
        data.energy=power;data.color=rgb(colour)[:3]
        ob=bpy.data.objects.new(name,data)
        ob.location=loc
        ob.rotation_euler=(V(at)-V(loc)).to_track_quat('-Z','Y').to_euler()
        g.objects.link(ob)
    for n in range(2):
        z=DZ*(.5-n)/cos(PITCH)
        area('顶面柔光',(-2.37,-3.12,z+4.042),(0,0,z+1.),(10.4,1.81),757,'ffe7c9')
        area('正面补光',(3.16,-3.78,z+1.427),(0,0,z+1.),(8.1,1.77),256,'cde0ff')
        area('侧后冷光',(1.45,1.61,z+2.802),(.08,0,z+1.24),(11.385,1.318),840,'82ccff')
        for c in range(4):
            x=(c-1.5)*DX
            area('边缘', (x-1.185,.48,z+.929),(x,0,z+1.12),(.34,1.02),42,'ffb984')

def localize():
    # Drop append history as well as live library dependencies. The shared
    # datablocks remain shared. Make a fresh local ID for each unique source.
    ids=[data for data in bpy.data.user_map() if data.library_weak_reference]
    print('LOCAL',len(ids),sorted(set(data.bl_rna.identifier for data in ids)),flush=True)
    for data in ids:
        assert data.library is None
        name=data.name
        keep=data.use_fake_user
        new=data.copy()
        new.use_fake_user=keep
        assert not new.library_weak_reference,(name,'copy')
        data.user_remap(new)
        data.name='old · '+name
        new.name=name
    bpy.data.batch_remove(ids)
    attached=[ob for ob in bpy.data.user_map() if ob.library]
    assert not attached,attached[:2]
    for lib in list(bpy.data.libraries):
        bpy.data.libraries.remove(lib)
    assert len(bpy.data.libraries)==0
    paths=set(bpy.utils.blend_paths(packed=False))
    assert not any(paths),sorted(paths)[:3]

def build(path,selection):
    sc=reset()
    sc.name='00 · 终极变异 · 动作对照'
    sc.render.resolution_x=3812;sc.render.resolution_y=2390
    sc.cycles.transparent_max_bounces=27
    sc.cycles.max_bounces=3
    sc.cycles.samples=18
    sc.render.threads_mode='AUTO'
    sc.render.filepath='//renders/Ultimate-'
    sc.frame_end=660
    sc['资料范围']='2016 年的六种常规体与两种母体状态，独立造型与动作'
    heads=['终极变异   /   2016.12','','用空格播放。00 场景将同类动作的起止对齐，用来观察八种体型和动作的差异。'
           ,'F 110 观察戒备姿势，F 461 对照各自主技能。F 539 起的解药仅适用于六种常规体，两种母体保持原位。'
           ,'用顶部场景列表选择 V001–V008，进入对应的独立骨架和原始时间线。镜头 05 看面部，06 看完整技能。'
           ,'同屏场景与单体场景共用骨架数据、网格和动作。编辑时请留意共享数据。'
           ,'场景内的照明、配色和角色独立设计。游戏名称只供索引。参考表中的估计与公开记录已区分。','']
    for key,(a,b) in SPANS['V004'].items():
        title={'fade':'技能同屏','heavy':'重击','light':'轻击','serum':'常规体解药'}.get(key,LABELS[key])
        sc.timeline_markers.new(title,frame=a)
    sc.timeline_markers.new('技能展示帧',frame=461);sc.timeline_markers.new('站姿对照',frame=110)
    data={}
    for uid in selection:
        source=append_source(uid)
        bpy.context.window.scene=sc
        pair=performer(source,uid)
        data[uid]=dict(source=source.name,peak=PEAK[uid],plan=timetable(uid),
            sha256=META[uid]['sha256_blend'],parts=len(pair))
        m=MUT[uid]
        heads+=['%s   %s  /  %s     %s  ·  原始第 %d 帧'%(uid,m['term'],m['alias'],m['caption'],PEAK[uid])]
        print('JOIN',uid,source.frame_end,len(pair),flush=True)
    sc['角色映射']=json.dumps(data,ensure_ascii=False)
    bpy.data.texts.new('00 · 操作').write('\n'.join(heads))
    for ob in bpy.data.texts:ob.use_fake_user=True
    front=display(sc)
    sc.frame_set(110);bpy.context.view_layer.update()
    localize()
    sc.frame_set(110);bpy.context.view_layer.update()
    labels=sorted([(round(o.location.dot(UP),1),o.location.x+o.bound_box[0][0],o.location.x+o.bound_box[4][0],o.name)
             for o in front.objects if o.type=='FONT'])
    for a,b in zip(labels,labels[1:]):
        if a[0]==b[0]:assert a[2]+.021<b[1],(a,b)
    save(path)
    print('COMBINED',len(bpy.data.scenes),len(sc.objects),path.stat().st_size,sha(path),flush=True)
def set_edition(edition):
    if edition:
        from revision_set import performances
        META.update({r['id']:r for r in performances(edition,subset=True) if r['id'] in PEAK})

def main():
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument('--out',type=Path,default=ROOT/'complete/Archive16-Ultimate.blend')
    a.add_argument('--only')
    a.add_argument('--edition',type=Path)
    a.add_argument('--read',action='store_true')
    a.add_argument('--shots',type=Path);a.add_argument('--frames',default='110,461')
    a.add_argument('--width',type=int,default=1460)
    a.add_argument('--samples',type=int,default=4);a.add_argument('--threads',type=int,default=2)
    args=a.parse_args(sys.argv[sys.argv.index('--')+1:])
    set_edition(args.edition)
    path=args.out.resolve()
    if args.edition and not args.read:
        if path==ROOT/'complete/Archive16-Ultimate.blend':
            path=args.edition.resolve()/'complete/Archive16-Ultimate-II.blend'
        path.parent.mkdir(parents=True,exist_ok=True)
    if args.read:bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
    else:build(path,args.only.split(',') if args.only else list(PEAK))
    if args.shots:
        folder=args.shots.resolve();folder.mkdir(parents=True,exist_ok=True)
        sc=bpy.context.scene;sc.render.threads_mode='FIXED'
        for num in args.frames.split(','):
            sc.frame_set(int(num))
            render(sc,folder/(num+'.png'),args.width,args.samples,True,args.threads)
if __name__=='__main__':main()
