"""Read the original cameras from all cast .blend files. Export poses in GLB basis."""
from pathlib import Path
import argparse,sys,json,math
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ledger import ROOT,table
from distribute import digest
def coords(v):
    return [round(float(x),7) for x in (v.x,v.z,-v.y)]
def record(entry):
    src=ROOT/entry['blend']
    assert digest(src)==entry['sha256_blend']
    bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False,use_scripts=False)
    sc=bpy.context.scene
    lenses=sorted([o for o in sc.objects if o.type=='CAMERA'],key=lambda o:o.name)
    values=[]
    for i,o in enumerate(lenses,1):
        data=o.data
        assert o.name.startswith(str(i).zfill(2)),o.name
        assert data.sensor_fit=='AUTO' and data.shift_x==data.shift_y==0 and data.type in ('ORTHO','PERSP')
        eye=o.matrix_world.translation
        basis=o.matrix_world.to_3x3()
        axis=basis@Vector((0,0,1))
        assert abs((basis@Vector((1,0,0))).z)<.0001,(o.name,basis)
        # Positive is the longest ortho span. Negative encodes a horizontal FOV.
        size=data.ortho_scale if data.type=='ORTHO' else -data.angle_x
        label=o.name.split(' · ',1)[-1]
        values.append([label,coords(eye),coords(axis),round(size,7),round(data.clip_start,5)])
    aspect=(sc.render.resolution_x*sc.render.pixel_aspect_x)/(sc.render.resolution_y*sc.render.pixel_aspect_y)
    return {'reference':sc.frame_current,'aspect':round(aspect,7),'lenses':values}

if __name__=='__main__':
    ap=argparse.ArgumentParser()
    ap.add_argument('--only',default='')
    ap.add_argument('--out',required=True,type=Path)
    ap.add_argument('--edition',type=Path)
    ap.add_argument('--arms',type=Path)
    a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    from revision_set import performances
    if a.arms:
        assert not a.edition
        from arm_updates import arm_rows
        rows=arm_rows(a.arms)
    else:rows=performances(a.edition,subset=bool(a.edition))
    a.out.parent.mkdir(parents=True,exist_ok=True)
    src={};total=0
    for row in rows:
        uid=row['id']
        if a.only and not any(uid.startswith(v) for v in a.only.split(',')):continue
        src[uid]=record(row);total+=len(src[uid]['lenses'])
        if len(src)%20==0:print('CAMERAS',uid,len(src),total,flush=True)
    assert len(src)>0
    a.out.write_text(json.dumps(src,ensure_ascii=False,indent=1)+'\n')
    print('LENS_OK',len(src),total,flush=True)
