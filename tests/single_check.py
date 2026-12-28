"""Reopen individual .blends, check mesh fidelity and all orthographic views."""
import argparse, hashlib, sys, csv
from pathlib import Path
import bpy
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
sys.path[:0]=[str(ROOT/'tests'),str(ROOT/'scripts')]
from ledger import read_rows, addresses, chap, table, CATALOGS, synonyms, evidence, parents
from singles import filename,VIEWS
from readback import verify_mesh,data


def verify(path,row,address,ref,deep):
    uid=row['id']
    assert path.is_file(),path
    bpy.ops.wm.open_mainfile(filepath=str(path.resolve()),load_ui=True)
    assert len(bpy.data.scenes)==1 and not bpy.data.libraries,uid
    s=bpy.context.scene
    view=bpy.context.view_layer
    view.update()
    deps=bpy.context.evaluated_depsgraph_get()
    assert s['编号']==uid and s.camera.name==VIEWS[0]
    assert s.render.film_transparent and s.world.use_nodes
    assert s.render.engine=='CYCLES'
    assert all(t.name=='阅读说明.txt' for t in bpy.data.texts)
    text=bpy.data.texts['阅读说明.txt'].as_string()
    assert evidence(row)['url'] in text
    assert all(i.source!='FILE' or i.packed_file for i in bpy.data.images)
    assets=[c for c in bpy.data.collections if c.asset_data]
    assert len(assets)==1
    c=assets[0]
    chapter,index=address
    page=f"{chapter[:2]}   {row['group']}   /   {index:02d}"
    assert c['ID']==uid and c['场景']==page and c['分册']==chapter+'.blend' and page in text
    assert c.asset_data.catalog_id==CATALOGS[row['group']]
    assert c.preview and min(c.preview.image_size)>0,uid
    assert {row['name'],uid,*parents(row),*synonyms(row)}.issubset(t.name for t in c.asset_data.tags)
    root,=[o for o in c.objects if o.parent is None]
    assert root.type=='EMPTY' and root['id']==uid
    assert view.objects.active==root and root.select_get(),uid
    assert np.allclose(np.array(root.matrix_world),np.eye(4)),uid
    assert not root.animation_data and all(not o.animation_data for o in c.objects)
    assert not any(o.type in ('LIGHT','CAMERA') for o in c.objects)
    assert c.instance_offset.length<1e-6
    lights=[o for o in s.objects if o.type=='LIGHT']
    assert len(lights)==5 and all(o.data.energy>0 and not o.hide_render for o in lights)
    cams={o.name:o for o in s.objects if o.type=='CAMERA'}
    assert set(cams)==set(VIEWS)
    scene_meshes=[o for o in s.objects if o.type=='MESH']
    assert len(scene_meshes)==len(bpy.data.meshes)==int(ref['parts'])
    v=f=t=solids=0
    world=[]
    for ob in scene_meshes:
        assert ob.name in c.objects and ob['目录编号']==uid
        assert not ob.hide_render and not ob.hide_get()
        a,b,d=verify_mesh(ob,deep)
        v+=a;f+=b;t+=d;solids+=ob['实体数']
        M=np.array(ob.matrix_world)
        assert np.allclose(M[:3,:3],np.eye(3))
        pos=data(ob.data.vertices,'co',3,np.float32)
        world.append(pos+M[:3,3])
    points=np.vstack(world)
    for name,qty in [('vertices',v),('faces',f),('triangles',t),('solids',solids)]:
        if name in ref:assert int(ref[name])==qty,(uid,name,ref[name],qty)
    assert np.allclose(points.max(0)-points.min(0),root['原始包围盒'],atol=2e-5)
    w,h=s.render.resolution_x,s.render.resolution_y
    margins=[]
    for label,cam in cams.items():
        assert cam.data.type=='ORTHO'
        M=cam.calc_matrix_camera(deps,x=w,y=h) @ cam.matrix_world.inverted()
        m=np.array(M)
        ndc=points @ m[:3,:3].T + m[:3,3]
        assert np.isfinite(ndc).all()
        low,high=ndc.min(0),ndc.max(0)
        assert min(low)>-1 and max(high)<1,(uid,label,low,high)
        wmax=max(high[0]-low[0],high[1]-low[1])
        assert wmax>.80,(uid,label,wmax)
        margins.append((1-max(abs(ndc[:,:2]).max(0)))/2)
    return [uid,row['name'],path.name,len(scene_meshes),v,t,len(cams),round(min(margins),5),
            path.stat().st_size,hashlib.sha256(path.read_bytes()).hexdigest()]


def main():
    p=argparse.ArgumentParser()
    p.add_argument('directory',type=Path)
    p.add_argument('--only',default='')
    p.add_argument('--deep',action='store_true')
    p.add_argument('--out',type=Path)
    p.add_argument('--ref',default='components.csv')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    refs={r['id']:r for r in table(args.ref)}
    rows=read_rows()
    lookup=addresses(rows)
    selected=set(args.only.split(','))
    entries=[]
    for r in rows:
        if args.only and not (r['id'] in selected or r['group'] in selected):continue
        file=args.directory/chap(r['group'])/filename(r)
        entries.append(verify(file,r,lookup[r['id']],refs[r['id']],args.deep))
        if len(entries)%20==0:print('ENTRIES',len(entries),flush=True)
    assert entries
    if not args.only:
        assert len(list(args.directory.rglob('*.blend')))==len(rows)==len(entries)
    if args.out:
        with args.out.open('w',encoding='utf-8-sig',newline='') as out:
            report=csv.writer(out,lineterminator='\n')
            report.writerow('id name file parts vertices triangles cameras margin bytes sha256'.split())
            report.writerows(entries)
    print('SINGLES_OK',len(entries),'cameras',sum(v[6] for v in entries),
          'minimum margin',min(v[7] for v in entries),flush=True)
if __name__=='__main__':main()
