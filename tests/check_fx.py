"""Read animated .blend files and check the evaluated instance, camera, FX and tracks."""
from pathlib import Path
import sys,csv,hashlib,argparse,math
import bpy
from mathutils import Vector
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from ledger import ROOT,read_rows,table,chap
from vfx import profile, STYLE_NAMES, KEY, NFR, object_points

def digest(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()

def ndc_bounds(pts,mat,s):
    # Transform to camera space then map the orthographic film to [0,1].
    M=np.asarray(mat,dtype=np.float64)
    p=pts @ M[:3,:3].T+M[:3,3]
    assert np.isfinite(p).all()
    assert p[:,2].max()<-s.camera.data.clip_start and p[:,2].min()>-s.camera.data.clip_end
    scale=s.camera.data.ortho_scale
    ratio=s.render.resolution_x/s.render.resolution_y
    xy=p[:,:2]*np.array([1/scale,ratio/scale])+.5
    return min(np.min(xy),1-np.max(xy))

def check(p,row,record,meta,full):
    uid=row['id']
    bpy.ops.wm.open_mainfile(filepath=str(p),load_ui=False,use_scripts=False)
    sc=bpy.context.scene
    kind,theme=profile(row)
    assert sc['模型编号']==uid and sc['特效类型']==kind==meta['特效编号'] and meta['色彩']==theme
    assert sc['特效名称']==STYLE_NAMES[kind]==meta['特效名称'] and meta['名称']==row['name']
    assert sc.frame_start==1 and sc.frame_end==NFR and sc.render.fps==24 and sc.frame_current==KEY
    assert sc.camera and sc.camera.data.type=='ORTHO' and sc.use_nodes
    assert [n.type for n in sc.node_tree.nodes].count('GLARE')==2
    assert sc.timeline_markers['主效果'].frame==KEY
    assert not list(bpy.data.libraries) and len(bpy.data.scenes)==1
    assert [t.name for t in bpy.data.texts]==['特效与静态物件.txt']
    inst,=[o for o in sc.objects if o.instance_type=='COLLECTION']
    asset=inst.instance_collection
    assert asset.asset_data and asset['ID']==uid
    assert not list(asset.children) and asset.preview and min(asset.preview.image_size)>1
    origin,=[o for o in asset.objects if o.parent is None]
    assert origin['id']==uid and origin.location.length<1.e-6
    fx,=[c for c in sc.collection.children if c.name.startswith('02 · ')]
    assert not fx.hide_render
    parts=[ob for ob in fx.objects if ob.type=='MESH']
    assert len(parts)>=2 and all(ob.animation_data and ob.animation_data.action for ob in parts)
    for ob in list(sc.objects)+list(asset.objects):
        assert not ob.animation_data or not ob.animation_data.drivers,uid
    for o in parts:
        assert o.data.polygons and len(o.data.materials)>0 and not o.hide_render and not o.hide_get()
        assert not o.data.validate(verbose=False,clean_customdata=False),(uid,o.name)
        for m in o.data.materials:
            assert m.use_nodes and any(n.type=='EMISSION' for n in m.node_tree.nodes)
        assert all(math.isfinite(x) for v in o.data.vertices for x in v.co)
    dep=bpy.context.evaluated_depsgraph_get()
    embedded=[i.object.original.name for i in dep.object_instances if i.is_instance and i.object.type=='MESH']
    assert len(embedded)==int(record['parts']),uid
    obj=[o for o in asset.objects if o.type=='MESH']
    assert sum(len(o.data.vertices) for o in obj)==int(record['vertices']),uid
    expected=sum(len(o.data.loops)-2*len(o.data.polygons) for o in obj)
    assert expected==int(record['triangles'])
    assert all(o.data.uv_layers.active for o in obj)
    # Check intervals through the motion. Particles may leave the image in
    # their decay frames, but the model must always stay inside the frame.
    points=np.array([p for _,_,group in object_points(asset) for p in group])
    frames=range(1,NFR+1) if full else [1,8,17,21,24,31,NFR]
    margin=1;glow=1
    for frame in frames:
        sc.frame_set(frame)
        camera=sc.camera.matrix_world.inverted()
        pose=inst.matrix_world.copy()
        margin=min(margin,ndc_bounds(points,camera@pose,sc))
        if frame==1:first=pose.copy()
        if frame==NFR:assert np.allclose(first,pose,atol=1.e-6)
        if frame in (1,NFR):
            assert max(ob.scale.length for ob in parts)==0,(uid,frame)
            assert all(o.data.energy==0 for o in fx.objects if o.type=='LIGHT')
        if frame==KEY:
            assert min(ob.scale.length for ob in parts)>.1
            assert not np.allclose(np.array(first),np.array(pose))
            glow=min(ndc_bounds(np.array([v.co for v in ob.data.vertices]),camera@ob.matrix_world,sc) for ob in parts)
    assert margin>0 and glow>.019,(uid,margin,glow)
    return [uid,row['name'],p.name,meta['特效名称'],len(parts),len(bpy.data.actions),NFR,KEY,
            record['parts'],record['triangles'],f'{margin:.5f}',f'{glow:.5f}',digest(p)]

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--source',type=Path,default=ROOT/'action')
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--full',action='store_true')
    p.add_argument('--only',default='')
    p.add_argument('--resume',type=Path)
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    rows=read_rows()
    panels={r['编号']:r for r in table('fx.csv')}
    reference={r['id']:r for r in table('components.csv')}
    head=['id','name','file','effect','fx_parts','actions','frames','peak','model_parts','triangles',
          'min_model_margin','min_effect_margin','sha256']
    done={}
    if args.resume:
        with args.resume.open(encoding='utf-8-sig') as stream:
            done={l[0]:l for l in list(csv.reader(stream))[1:]}
    with args.out.open('w',encoding='utf-8-sig',newline='') as stream:
        w=csv.writer(stream,lineterminator='\n')
        w.writerow(head)
        n=0
        for row in rows:
            uid=row['id']
            if args.only and uid not in args.only.split(','):continue
            f=args.source.resolve()/chap(row['group'])/(uid+' FX.blend')
            if uid in done and done[uid][-1]==digest(f):result=done[uid]
            else:result=check(f,row,reference[uid],panels[uid],args.full)
            w.writerow(result);stream.flush()
            n+=1
            if n%20==0:print('FX_READ',n,flush=True)
        assert n==len(args.only.split(',') if args.only else rows)
    print('FX_CHECKED',n,'all frames' if args.full else 'sampled frames',flush=True)
if __name__=='__main__':main()
