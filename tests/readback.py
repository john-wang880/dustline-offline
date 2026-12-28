"""Reopen Blender libraries. Validate the packaged data, not just the generator."""
from pathlib import Path
import sys, argparse, csv, json
import numpy as np
import bpy
from mathutils import Vector
BASE=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(BASE/'scripts'))
from shelf import CATALOGS, CHAPTERS, chap, read_rows
from ledger import evidence, synonyms, parents, addresses, original

def data(items,field,size=1,dtype=np.int32):
    a=np.empty(len(items)*size,dtype=dtype)
    items.foreach_get(field,a)
    return a.reshape(-1,size) if size>1 else a

def verify_mesh(obj,deep):
    mesh=obj.data
    assert mesh.polygons and mesh.edges and len(mesh.vertices)>3,obj.name
    assert len(mesh.materials) and all(mesh.materials),obj.name
    assert len(mesh.uv_layers)>=1,obj.name
    vert=data(mesh.vertices,'co',3,np.float32)
    assert np.isfinite(vert).all(),obj.name
    uv=mesh.uv_layers.active
    coords=data(uv.data,'uv',2,np.float32)
    assert len(coords)==len(mesh.loops)
    assert np.isfinite(coords).all() and coords.min()>=-1e-5 and coords.max()<=1.00001,obj.name
    if deep:
        assert not mesh.validate(verbose=False,clean_customdata=False),obj.name
        # Two opposite uses per undirected edge are required on each closed solid.
        edges=data(mesh.edges,'vertices',2)
        ids=data(mesh.loops,'edge_index')
        indices=data(mesh.loops,'vertex_index')
        degree=np.bincount(ids,minlength=len(edges))
        assert np.all(degree==2),(obj.name,'edge degree',degree.min(),degree.max())
        balance=np.bincount(ids,weights=(edges[ids,0]==indices))
        assert np.all(balance==1),(obj.name,'edge direction')
        areas=data(mesh.polygons,'area',1,np.float32)
        assert np.isfinite(areas).all() and areas.min()>0,(obj.name,'face area',areas.min())
        mesh.calc_loop_triangles()
        tri=data(mesh.loop_triangles,'vertices',3)
        abc=vert[tri].astype(np.float64)
        edges=np.cross(abc[:,1]-abc[:,0],abc[:,2]-abc[:,0])
        assert np.all(np.einsum('ij,ij->i',edges,edges)>0),(obj.name,'zero-area triangle')
        # The generator appends independent closed solids in order. Restore
        # those contiguous ranges from connectivity, including mirrored parts.
        edge_pairs=data(mesh.edges,'vertices',2)
        last=np.arange(len(vert),dtype=np.int32)
        np.maximum.at(last,edge_pairs.min(1),edge_pairs.max(1))
        end=np.flatnonzero(np.maximum.accumulate(last)==np.arange(len(vert)))
        assert len(end)==int(obj['实体数']),(obj.name,'islands',len(end),obj['实体数'])
        solid_ids=np.searchsorted(end,tri[:,0])
        assert np.all(np.searchsorted(end,tri)==solid_ids[:,None]),obj.name
        volume6=np.bincount(solid_ids,weights=np.einsum('ij,ij->i',edges,abc[:,0]))
        assert (volume6>0).all(),(obj.name,'signed volume',np.flatnonzero(volume6<=0)[:8])
        uvmin=coords.min(0);uvmax=coords.max(0)
        assert (uvmax-uvmin).min()>1e-6,(obj.name,'uv extent')
        assert (data(mesh.polygons,'material_index')<len(mesh.materials)).all(),obj.name
    return len(mesh.vertices),len(mesh.polygons),len(mesh.loops)-2*len(mesh.polygons)

def audit(path,rows,deep=False):
    bpy.ops.wm.open_mainfile(filepath=str(path.resolve()),load_ui=True)
    assets={c.get('ID'):c for c in bpy.data.collections if c.asset_data}
    assert sorted(assets)==sorted(r['id'] for r in rows),path
    assert len(assets)==sum(c.asset_data is not None for c in bpy.data.collections)
    assert not list(bpy.data.libraries)
    assert all(f.packed_file for f in bpy.data.fonts if f.filepath!='<builtin>' and f.name!='Bfont'),path
    assert bpy.data.texts.get('阅读说明.txt') and bpy.data.texts.get('OFL.txt')
    assert bpy.data.texts.get('别名与出处.txt') and bpy.data.texts.get('收录口径.md')
    for scene in bpy.data.scenes:
        assert scene.camera and scene.camera.data.type=='ORTHO'
        assert any(c.name.startswith('00 · 展板') for c in scene.collection.children)
        assert any(c.name.startswith('01 · ') for c in scene.collection.children)
    by_id={r['id']:r for r in rows}
    locations=addresses(rows)
    table=bpy.data.texts['分册与页码.txt'].as_string()
    index=[]
    for uid,c in sorted(assets.items()):
        r=by_id[uid]
        assert c.asset_data.catalog_id==CATALOGS[r['group']],uid
        file,page=locations[uid]
        sc=f"{file[:2]}   {r['group']}   /   {page:02d}"
        assert c['场景']==sc and c['分册']==file+'.blend',uid
        assert uid+'    '+r['name']+'    '+sc in table,uid
        assert bpy.data.scenes[sc].objects.get(uid+' · '+r['name']),uid
        assert c.get('名称')==r['name'] and c.get('来源')==r['source'],uid
        assert c.preview and min(c.preview.image_size)>0,uid
        tags=set(t.name for t in c.asset_data.tags)
        assert {r['name'],r['group'],r['id']}.issubset(tags),uid
        assert set(synonyms(r)+parents(r)).issubset(tags),uid
        if ref:=evidence(r):
            assert c['资料日期']==ref['date'] and c['日期旁证']==ref['url'],uid
            assert c['资料中的词语']==ref['term'],uid
        if base:=original(r):assert c['原款日期']==base['date'] and c['原款出处']==base['url'],uid
        roots=[o for o in c.objects if not o.parent]
        assert len(roots)==1 and roots[0].type=='EMPTY',uid
        root=roots[0]
        assert root['id']==uid and root['shape']==r['shape']
        assert (c.instance_offset-root.location).length<.00001,uid
        assert root.scale.x>0 and max(root.scale)-min(root.scale)<1e-5,uid
        subs=[o for o in c.objects if o.parent and o.type=='EMPTY']
        features=set(r['features'].split())
        expected=6 if 'sixfold' in features else 3 if 'triple' in features else 2
        if features & {'pair','joined','triple','sixfold'} or r['shape']=='viper':
            assert len(subs)==expected,(uid,'groups',len(subs))
            assert all(any(o.type=='MESH' and o.parent==sub for o in c.objects) for sub in subs)
            for i,item in enumerate(subs):
                assert all((item.location-other.location).length>.00001 for other in subs[:i]),(uid,'pivot')
        parts=[o for o in c.objects if o.type=='MESH']
        assert len(parts)>0,uid
        v=p=t=solids=0
        minimum=np.full(3,np.inf);maximum=-minimum
        materials=set()
        for ob in parts:
            assert ob['目录编号']==uid and ob.get('部件'),(uid,ob.name)
            assert ob.parent and ob.parent in [root,*subs],(uid,ob.name)
            assert ob.data.users==1 and ob.get('实体数',0)>0,(uid,ob.name)
            a,b,d=verify_mesh(ob,deep)
            v+=a;p+=b;t+=d;solids+=ob['实体数']
            materials.update(m.name for m in ob.data.materials)
            loc=ob.location.copy()
            if ob.parent!=root:loc+=ob.parent.location
            coords=data(ob.data.vertices,'co',3,np.float32)
            minimum=np.minimum(minimum,coords.min(0)+loc)
            maximum=np.maximum(maximum,coords.max(0)+loc)
            assert np.abs(coords.max(0)+coords.min(0)).max()<.00005,(uid,ob.name,'origin')
        assert np.allclose(maximum-minimum,root['原始包围盒'],atol=2e-5),uid
        lo=np.array(root.location)+minimum*np.array(root.scale)
        hi=np.array(root.location)+maximum*np.array(root.scale)
        assert lo[0]>-3.23 and hi[0]<3.23 and lo[2]>-1.77 and hi[2]<1.41 and hi[1]<1.45,(uid,lo,hi)
        assert len(materials)>=2,uid
        if uid=='C025':
            rainbow=next(ob for ob in parts if ob['部件']=='八色光带')
            assert len({m.name for m in rainbow.data.materials if m.name.startswith('glow_')})==8
        if uid in ('A110','A125'):
            assert all(any(tip in ob['部件'] for ob in parts) for tip in ('穿透箭头','冰霜箭头','备用箭夹'))
        index.append(dict(id=uid,name=r['name'],group=r['group'],parts=len(parts),groups=len(subs),
                          solids=solids,materials=len(materials),vertices=v,faces=p,triangles=t))
    print('CHECKED',path.name,'assets',len(assets),'scenes',len(bpy.data.scenes),'vertices',sum(o['vertices'] for o in index),flush=True)
    return index

def main():
    p=argparse.ArgumentParser()
    p.add_argument('file',type=Path)
    p.add_argument('--deep',action='store_true')
    p.add_argument('--out',type=Path)
    p.add_argument('--only',default='')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    selected=set(args.only.split(','))
    rows=[r for r in read_rows() if not args.only or r['group'] in selected or r['id'] in selected]
    checked=[]
    if args.file.is_dir():
        for group in CHAPTERS:
            items=[r for r in rows if r['group']==group]
            if items:checked+=audit(args.file/(chap(group)+'.blend'),items,args.deep)
    else:
        checked=audit(args.file,rows,args.deep)
    assert sorted(i['id'] for i in checked)==sorted(r['id'] for r in rows)
    if args.out:
        with args.out.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.DictWriter(f,fieldnames=checked[0],lineterminator='\n')
            w.writeheader()
            w.writerows(sorted(checked,key=lambda a:a['id']))
    print('PASSED',len(checked),{k:sum(i[k] for i in checked) for k in ('parts','solids','vertices','faces','triangles')},flush=True)
if __name__=='__main__':main()
