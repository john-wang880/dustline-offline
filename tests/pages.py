"""Look for collisions in the actual board text, composition and model placement."""
import bpy, sys
from mathutils import Vector, Matrix
from pathlib import Path
from itertools import combinations
from collections import Counter
import argparse
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from ledger import read_rows, addresses, chap, CHAPTERS

def check(path,rows):
    bpy.ops.wm.open_mainfile(filepath=str(path.resolve()),load_ui=True)
    seen=set()
    book=addresses(rows)
    byid={r['id']:r for r in rows}
    counter=Counter()
    errors=[]
    for s in bpy.data.scenes:
        bpy.context.window.scene=s
        bpy.context.view_layer.update()
        is_cover=s.name.startswith('00')
        captions=[]
        scene_ids=set()
        for ob in s.objects:
            if ob.type=='FONT':
                # The background window can leave the matrices of inactive
                # scenes unevaluated. Text objects are always unparented.
                assert not ob.parent and ob.rotation_mode=='XYZ' and not ob.constraints
                matrix=Matrix.LocRotScale(ob.location,ob.rotation_euler,ob.scale)
                coords=[matrix @ Vector(co) for co in ob.bound_box]
                x,y,z=zip(*[p[:] for p in coords])
                txt=ob.data.body
                caption=(min(x),max(x),min(z),max(z),txt)
                captions.append(caption)
                if not (-3.24<=min(x)<max(x)<=3.24 and -1.84<=min(z)<max(z)<=1.84):
                    errors.append((s.name, 'off board',caption))
                if txt in byid:scene_ids.add(txt)
        for a,b in combinations(captions,2):
            if max(a[0],b[0])<min(a[1],b[1])+.006 and max(a[2],b[2])<min(a[3],b[3])+.003:
                errors.append((s.name,'colliding labels',a,b))
        counter['pages']+=1
        counter['labels']+=len(captions)
        if is_cover:
            inst={o.instance_collection['ID'] for o in s.objects if o.instance_collection}
            assert inst and inst==scene_ids,(inst,scene_ids)
        else:
            objects={o.get('id') for o in s.objects if o.type=='EMPTY' and o.get('id')}
            assert objects and objects==scene_ids,(s.name,objects,scene_ids)
            for key in scene_ids:
                group=byid[key]['group']
                chapter,page=book[key]
                title=f'{chapter[:2]}   {group}   /   {page:02d}'
                assert s.name==title,(s.name,title,key)
                assert key not in seen,key
                seen.add(key)
                counter['models']+=1
        assert len(captions)==4+3*len(scene_ids)
        assert len(scene_ids)==s['条目数']
    assert seen==set(byid),(seen-set(byid),set(byid)-seen)
    for err in errors[:50]:print('LAYOUT_ERROR',err,flush=True)
    assert not errors, f'{len(errors)} layout issues in {path}'
    print('PAGES_OK',path.name,dict(counter),flush=True)
    return counter

def main():
    p=argparse.ArgumentParser()
    p.add_argument('file',type=Path)
    p.add_argument('--only',default='')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    rows=read_rows()
    if args.only:
        rows=[r for r in rows if r['group'] in args.only.split(',')]
    if args.file.is_dir():
        total=Counter()
        for g in CHAPTERS:
            records=[r for r in rows if r['group']==g]
            if records:total+=check(args.file/(chap(g)+'.blend'),records)
        print('FULL_LIBRARY',dict(total),flush=True)
    else:check(args.file,rows)
if __name__=='__main__':main()
