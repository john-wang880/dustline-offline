"""Verify face-corner positions, UV and base materials across Blender and GLB.

Open the actual Blender delivery. Undo the gallery layout at the asset root,
apply the Blender/glTF axis conversion and compare every exported primitive.
Use with --only A002,B003 for a quick sample.
"""
from pathlib import Path
import argparse,csv,re,sys
import numpy as np
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from glb_check import ROOT,load_glb,TYPES,WIDTH
from readback import data
from ledger import read_rows,CHAPTERS,chap,table

def accessor(doc,buf,idx):
    a=doc['accessors'][idx];v=doc['bufferViews'][a['bufferView']]
    width=WIDTH[a['type']];dtype=np.dtype(TYPES[a['componentType']])
    offset=a.get('byteOffset',0)+v.get('byteOffset',0)
    return np.ndarray(buffer=buf,dtype=dtype,shape=(a['count'],width),offset=offset,
                      strides=(v.get('byteStride',width*dtype.itemsize),dtype.itemsize))

def clean(name):
    return re.sub(r'[.][0-9]{3}$','',name)

def locate(doc):
    parts={}
    def visit(i,offset):
        node=doc['nodes'][i]
        assert not set(node).intersection(['scale','matrix','rotation'])
        pos=offset+node.get('translation',[0,0,0])
        if 'mesh' in node:
            assert node['name'] not in parts
            parts[node['name']]=(pos,doc['meshes'][node['mesh']])
        for n in node.get('children',[]):visit(n,pos)
    for n in doc['scenes'][0]['nodes']:visit(n,np.zeros(3))
    return parts

def compare(c,glbs):
    uid=c['ID']
    doc,buf=load_glb(glbs/(uid+'.glb'))
    meshes=locate(doc)
    [root]=[o for o in c.objects if o.parent is None]
    source=[obj for obj in c.objects if obj.type=='MESH']
    assert len(meshes)==len(source) and root['id']==uid
    worstPos=worstUV=worstPaint=0.
    triangles=primitives=0
    for o in source:
        origin,item=meshes[o.name]
        coord=np.array(o.location,dtype=np.float64)
        parent=o.parent
        while parent!=root:
            assert parent.parent and parent.scale[:]==(1,1,1)
            coord+=np.array(parent.location)
            parent=parent.parent
        coord=coord[[0,2,1]]*[1,1,-1]
        mesh=o.data
        mesh.calc_loop_triangles()
        expectedPos=data(mesh.vertices,'co',3,np.float32).astype(np.float64)
        expectedPos=expectedPos[:,[0,2,1]]*[1.,1.,-1.]+coord
        expectedUV=data(mesh.uv_layers.active.data,'uv',2,np.float32)
        expectedUV[:,1]=1.-expectedUV[:,1]
        triVerts=data(mesh.loop_triangles,'vertices',3)
        triLoops=data(mesh.loop_triangles,'loops',3)
        triMats=data(mesh.loop_triangles,'material_index')
        active=set(np.unique(triMats))
        for prim in item['primitives']:
            target=doc['materials'][prim['material']]
            [mid]=[j for j in active if clean(mesh.materials[j].name)==clean(target['name'])]
            active.remove(mid)
            mat=mesh.materials[mid]
            pbr=target['pbrMetallicRoughness']
            pbrValues=[*pbr.get('baseColorFactor',[1.]*4),pbr.get('metallicFactor',1),pbr.get('roughnessFactor',1)]
            original=[*mat.diffuse_color,mat.metallic,mat.roughness]
            paintError=float(np.max(np.abs(np.array(pbrValues)-original)))
            assert paintError<2e-5,(uid,mat.name,paintError,pbrValues,original)
            worstPaint=max(worstPaint,paintError)
            tris=accessor(doc,buf,prim['indices']).reshape(-1,3)
            attrs=prim['attributes']
            actual=accessor(doc,buf,attrs['POSITION'])[tris].astype(np.float64)+origin
            uv=accessor(doc,buf,attrs['TEXCOORD_0'])[tris]
            mask=triMats==mid
            assert len(tris)==np.count_nonzero(mask),(uid,o.name,len(tris),mask.sum())
            dx=float(np.max(np.abs(expectedPos[triVerts[mask]]-actual)))
            dt=float(np.max(np.abs(expectedUV[triLoops[mask]]-uv)))
            if dx>=2e-5 or dt>=2e-5:raise AssertionError((uid,o.name,mat.name,dx,dt))
            worstPos=max(worstPos,dx);worstUV=max(worstUV,dt)
            triangles+=len(tris);primitives+=1
        assert not active,(uid,active)
    return dict(id=uid,name=root['name'],parts=len(source),primitives=primitives,
                triangles=triangles,max_position_error=worstPos,max_uv_error=worstUV,
                max_pbr_error=worstPaint)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('blend',type=Path)
    p.add_argument('--glb',type=Path,default=ROOT/'glb')
    p.add_argument('--only',default='')
    p.add_argument('--out',type=Path)
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    items=read_rows()
    subset=args.only.split(',')
    selected={r['id'] for r in items if not args.only or r['id'] in subset or r['group'] in subset}
    counts={r['id']:r for r in table('components.csv')}
    assert selected
    records=[]
    for path in ([args.blend] if args.blend.is_file() else sorted(args.blend.rglob('*.blend'))):
        bpy.ops.wm.open_mainfile(filepath=str(path.resolve()),load_ui=False)
        for c in bpy.data.collections:
            if not c.asset_data or c.get('ID') not in selected:continue
            check=compare(c,args.glb)
            uid=check['id']
            assert int(counts[uid]['triangles'])==check['triangles']
            records.append(check)
            if len(records)%25==0:print('MATCHED',len(records),flush=True)
    assert len(records)==len(selected) and {r['id'] for r in records}==selected
    if args.out:
        with args.out.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.DictWriter(f,fieldnames=records[0],lineterminator='\n')
            w.writeheader();w.writerows(sorted(records,key=lambda r:r['id']))
    print('SURFACES_OK',len(records),'triangles',sum(r['triangles'] for r in records),
          'errors',*[max(r[k] for r in records) for k in ('max_position_error','max_uv_error','max_pbr_error')])

if __name__=='__main__':main()
