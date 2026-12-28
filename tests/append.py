"""Test appending every asset into a new empty .blend and actually instancing it.

Uses the Blender library loader and the evaluated dependency graph. Run against
the 12 chapter directory, the combined book or a standalone studio folder.
"""
import argparse,sys
from pathlib import Path
from collections import Counter
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from ledger import read_rows,table,chap,CHAPTERS,CATALOGS

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('source',type=Path)
    ap.add_argument('--only',default='')
    ap.add_argument('--linked',action='store_true')
    args=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    expected={r['id']:r for r in table('components.csv')}
    source=args.source.resolve()
    seen=set()
    meshes=vertices=0
    use=args.only.split(',') if args.only else CHAPTERS
    files=[source] if source.is_file() else sorted(source.rglob('*.blend'))
    allrows=read_rows()
    relevant={r['id'] for r in allrows if r['group'] in use}
    assert relevant
    for file in files:
        if not file.is_file():raise FileNotFoundError(str(file))
        if args.only and file.is_relative_to(source) and source.is_dir():
            if file.relative_to(source).parts[0].removesuffix('.blend') not in [chap(g) for g in use]:
                continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        sc=bpy.context.scene
        with bpy.data.libraries.load(str(file),assets_only=True,link=args.linked) as (available,dst):
            wanted=[i for i in available.collections if i[:4] in relevant]
            assert not available.objects and not available.materials,file
            assert wanted,file
            dst.collections=wanted
        assert len(dst.collections)==len(wanted)
        per_id=Counter()
        bases={}
        for i,asset in enumerate(dst.collections):
            uid=asset['ID']
            assert uid in relevant and uid not in seen and asset.name.startswith(uid+' · '),uid
            assert asset.get('名称')==expected[uid]['name']
            assert bool(asset.library)==args.linked
            assert not asset.children
            assert {o.type for o in asset.objects}=={'MESH','EMPTY'}
            seen.add(uid)
            empty=bpy.data.objects.new('试取 '+uid,None)
            empty.instance_type='COLLECTION'
            empty.instance_collection=asset
            # A non-trivial transform catches a missing instance offset.
            empty.location=(i%12-5.25,i//12+.23,.73)
            empty.rotation_euler.z=.27
            sc.collection.objects.link(empty)
            [root]=[o for o in asset.objects if o.parent is None]
            bases[uid]=(empty,root)
            assert (root.location-asset.instance_offset).length<1e-5,uid
        bpy.context.view_layer.update()
        dep=bpy.context.evaluated_depsgraph_get()
        for inst in dep.object_instances:
            if not inst.is_instance:continue
            obj=inst.object
            uid=inst.parent.instance_collection['ID']
            if obj.type=='EMPTY':continue
            assert obj.type=='MESH' and obj.get('目录编号')==uid
            assert all(mat and mat.use_nodes for mat in obj.data.materials),uid
            assert obj.data.uv_layers.active is not None
            origin,root=bases[uid]
            # Mesh local origins were placed at part centres. The composed
            # transform must be independent of where the gallery displayed it.
            p=obj.original
            loc=p.location.copy()
            while p.parent and p.parent!=root:
                p=p.parent
                loc=p.matrix_local @ loc
            assert p.parent==root
            loc=origin.matrix_world @ (loc*root.scale.x)
            assert (loc-inst.matrix_world.translation).length<2e-4,(uid,p.name)
            per_id[uid]+=1
            meshes+=1
            vertices+=len(obj.data.vertices)
        assert set(per_id)==set(bases)
        assert not sc.camera and not bpy.data.cameras and not bpy.data.lights
        for uid,count in per_id.items():assert count==int(expected[uid]['parts']),uid
        if len(per_id)>1 or len(seen)%25==0:
            print('IMPORTED',file.name,'items',len(per_id),'meshes',sum(per_id.values()),flush=True)
    assert seen==relevant,(seen-relevant,relevant-seen)
    assert vertices==sum(int(expected[uid]['vertices']) for uid in seen)
    print('INSTANCE_OK','linked' if args.linked else 'appended',len(seen),meshes,vertices,flush=True)

if __name__=='__main__':main()
