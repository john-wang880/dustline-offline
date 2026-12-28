"""Build the independent, fully posed operator demonstration for a weapon."""
import argparse,time,sys,json,hashlib,os
from pathlib import Path
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from cast.bake import *
from cast.roster import courier,ROLES,stature
from cast.tailor import Tailor

SPECIAL=['E002','E003','E004','E005','E007','E008','E009','E010']

def sha(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def save(p):
    p.parent.mkdir(parents=True,exist_ok=True)
    tmp=p.with_name('.'+p.name)
    bpy.ops.wm.save_as_mainfile(filepath=str(tmp),compress=True,check_existing=False,relative_remap=False)
    tmp.replace(p)

def create(uid,role,deep=True):
    t0=time.monotonic()
    sc=reset()
    sc.render.resolution_x=1600;sc.render.resolution_y=900
    coll=collection('01 · '+role.uid+' '+role.name)
    sk=Skeleton(stature(role))
    rig=sk.spawn(role.uid,coll)
    costume=Tailor(role,sk).draw()
    shapes=costume.finish(rig,coll)
    tools=collection('02 · '+uid+' '+ITEMS[uid]['name'])
    mounts=mesh_props(uid,tools)
    book=Routine(sk,mounts)
    samples=[book.at(f) for f in range(1,book.end+1)]
    segments,action=timeline(sc,rig,uid,book,samples)
    rig_props(rig,book,samples)
    fx=collection('03 · 特效')
    actorfx(fx,book,samples)
    studio=collection('04 · 展台与镜头')
    illuminate(studio)
    cameras(sc,rig,book,studio,samples)
    desc(coll,sc,rig,role,book)
    preview=book.location('aim',.63)
    observe(sc,rig)
    audit=check_samples(sc,rig,book,samples,None if deep else [1,preview,book.end])
    sc.frame_set(preview)
    for ob in studio.objects:
        if ob.type in ('MESH','LIGHT'):ob.hide_set(True)
    bpy.context.view_layer.update()
    stats=dict(id=uid,operator=role.uid,name=ITEMS[uid]['name'],actor=role.name,
            frames=book.end,preview=preview,grips=len(mounts),segments=segments,
            moving_parts=sum(len(m.nodes) for m in mounts),
            armature=len(sk.j),cameras=sum(o.type=='CAMERA' for o in studio.objects),
            meshes=len(shapes),vertices=sum(len(ob.data.vertices) for ob in shapes),
            seconds=round(time.monotonic()-t0,2),**audit)
    return stats,(coll,tools,fx),(sc,rig,book,samples)

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out',default=ROOT/'equipped',type=Path)
    ap.add_argument('--reports',type=Path,required=True)
    ap.add_argument('--portable',type=Path)
    ap.add_argument('--only',default='')
    ap.add_argument('--first',default='')
    ap.add_argument('--operator',choices=ROLES)
    ap.add_argument('--resume',action='store_true')
    ap.add_argument('--fast',action='store_true',help='Check selected frames only')
    a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    t0=time.monotonic()
    ids=a.only.split(',') if a.only else list(RULES)+SPECIAL
    if a.first:ids=list(dict.fromkeys(a.first.split(',')+ids))
    a.reports.mkdir(exist_ok=True,parents=True)
    for i,key in enumerate(ids):
        r=ROLES[a.operator] if a.operator else courier(key)
        output=a.out.resolve()/(key+'.blend')
        audit=a.reports.resolve()/(key+'.json')
        path=(a.portable.resolve()/(key+'.glb')) if a.portable else None
        if a.resume and audit.exists() and output.exists():
            report=json.loads(audit.read_text())
            if (report['sha256']==sha(output) and report['operator']==r.uid
                and (not path or path.is_file() and report.get('sha256_glb')==sha(path))):continue
        start=time.monotonic()
        report,groups,spec=create(key,r,not a.fast)
        save(output)
        report.update(sha256=sha(output),size=output.stat().st_size)
        if path:
            from cast.interchange import export
            flags=export(path,groups,report['segments'])
            report.update(sha256_glb=sha(path),glb_size=path.stat().st_size,**flags)
        audit.write_text(json.dumps(report,ensure_ascii=False))
        print('POISED',key,i+1,r.uid,report['frames'],report['size'],round(time.monotonic()-start,2),
              'total',round(time.monotonic()-t0,2),flush=True)

if __name__=='__main__':main()
