"""Build the editable character performances and their independent glTF clips."""
import sys,os,time,json,hashlib,argparse
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from cast import roster,strain
from cast.hive import Brood
from cast.tailor import Tailor
from cast.weather import paint
from cast.locomotion import Solo
from cast.bake import *
from cast.portrait import shoot,moody
from equip import sha,save
CAST={**roster.ROLES,**strain.STRAINS}
def annotated(sc,coll,rig,r,book):
    sc.name=r.uid+' · '+r.name
    rig['设计编号']=r.uid;rig['代号']=r.name
    rig['用途']='独立美术设计 · 动作参考'
    rig['循环片段']='idle / guard / walk / run / low'
    rig['帧率']=24
    rig['动作数']=len(book.takes)
    if book.mon:rig['动作类型']=' / '.join(strain.SCENES[k] for k in r.moves)
    else:rig['配套演示']='equipped/'+r.prop+'.blend'
    note=bpy.data.texts.new('阅读 · '+r.uid)
    lines=[r.uid+'   '+r.name,'','按空格播放。用时间线上的标记定位片段，段落起止均含本帧。',
       '01 形象适合打开时的姿势，02 全程动作跟踪完整肢体范围。03 背部，04 侧面，05 面部。',
       '采用固定根的循环行走和奔跑。游戏中的位移和技能计时需要由控制器处理。',
       'GlTF 内的 Preview 为整段动画，其他动作可按英文名称单独播放。']
    if book.mon:lines+=['06 技能全景会包含远端效果。时间线显示施放过程，游戏中的持续时间另见参数表。']
    else:lines+=['配套持械动作单独保存，可在 equipped 中按编号 '+r.prop+' 查找。']
    lines+=['','造型、材质、代码和动画均为本项目独立设计。','']
    lines += [f'{s.start:>3} – {s.end:<3}  {s.key:<13} {s.title}' for s in book.takes]
    note.write('\n'.join(lines))
    coll.asset_mark()
    coll.asset_data.description='Archive 16 · '+r.name+' · 24 fps · '+str(len(book.takes))+' clips'
    for tag in ['Archive 16',r.uid,r.name,'变异体' if book.mon else '角色']:
        coll.asset_data.tags.new(tag)
def build(uid,deep=True,*,role=None,sculptor=None,choreography=None,effects_builder=None,surface=None):
    start=time.monotonic()
    role=role or CAST[uid]
    assert role.uid==uid
    monster=uid.startswith('V')
    sc=reset()
    b=(strain if monster else roster).stature(role)
    sk=Skeleton(b)
    group=collection('01 · '+uid+' '+role.name)
    rig=sk.spawn(uid,group)
    sculpt=(sculptor or (Brood if monster else Tailor))(role,sk).draw()
    models=sculpt.finish(rig,group)
    if monster:paint(models,int(uid[1:]))
    if surface:surface(models,role)
    book=(choreography or Solo)(sk,role)
    samples=[book.at(i) for i in range(1,book.end+1)]
    segments,action=timeline(sc,rig,uid,book,samples)
    fxgroup=collection('02 · 技能')
    effects=[];points=[]
    if monster:
        from cast.field import syndrome
        effects,points=(effects_builder or syndrome)(book,samples,fxgroup,models)
    stage=collection('03 · 摄影棚')
    if monster:moody(stage,b)
    else:illuminate(stage)
    preview=book.location('guard',.36) if monster else book.location('idle',.12)
    annotated(sc,group,rig,role,book)
    center,margin=shoot(sc,stage,models,sculpt,book,samples,preview,points)
    observe(sc,rig,center)
    read=check_samples(sc,rig,book,samples,None if deep else [1,preview,book.end])
    sc.frame_set(preview)
    for ob in stage.objects:
        if ob.type in ('MESH','LIGHT'):ob.hide_set(True)
    bpy.context.view_layer.update()
    size=sum(len(ob.data.vertices) for ob in models)
    report=dict(id=uid,name=role.name,term=role.ref,segments=segments,frames=book.end,preview=preview,
         armature=len(sk.j),meshes=len(models),vertices=size,
         surfaces=sum(len(ob.data.polygons) for ob in models),fx_parts=len(effects),
         cameras=sum(x.type=='CAMERA' for x in stage.objects),camera_margin=margin,
         **read,seconds=round(time.monotonic()-start,2))
    return report,(group,fxgroup),(sc,rig,models,book,samples)
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out',default=ROOT/'cast',type=Path)
    ap.add_argument('--reports',type=Path,required=True)
    ap.add_argument('--portable',type=Path)
    ap.add_argument('--only',default='')
    ap.add_argument('--resume',action='store_true')
    ap.add_argument('--fast',action='store_true',help='Check selected frames only')
    a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    ids=list(CAST) if not a.only else [k for k in CAST if any(k.startswith(i) for i in a.only.split(','))]
    assert ids,a.only
    t=time.monotonic()
    a.reports.mkdir(parents=True,exist_ok=True)
    for i,uid in enumerate(ids,1):
        start=time.monotonic()
        path=a.out.resolve()/(uid+'.blend')
        anim=a.portable.resolve()/(uid+'.glb') if a.portable else None
        check=a.reports.resolve()/(uid+'.json')
        if a.resume and check.exists() and path.exists():
            doc=json.loads(check.read_text())
            if sha(path)==doc['sha256'] and (not anim or anim.exists() and sha(anim)==doc.get('sha256_glb')):continue
        report,groups,assets=build(uid,deep=not a.fast)
        save(path)
        report.update(size=path.stat().st_size,sha256=sha(path))
        if anim:
            from cast.interchange import export
            new=export(anim,groups,report['segments'])
            report.update(glb_size=anim.stat().st_size,sha256_glb=sha(anim),**new)
        check.write_text(json.dumps(report,ensure_ascii=False))
        print('PERFORMANCE',uid,i,len(ids),report['frames'],report['vertices'],report['size'],
               round(time.monotonic()-start,2),'total',round(time.monotonic()-t,2),flush=True)

if __name__=='__main__':main()
