"""Reload saved native scenes and compare actual poses with independent GLB samples."""
from pathlib import Path
import sys,argparse,time,json,math,csv
import bpy,numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from ledger import ROOT,table
from sampler import Clip
from mathutils import Vector,Matrix
def run(row,deep):
    code=row['id'];t0=time.monotonic()
    clip=Clip(ROOT/row['glb'])
    bpy.ops.wm.open_mainfile(filepath=str(ROOT/row['blend']),load_ui=False)
    scene=bpy.context.scene;arm,=[o for o in scene.objects if o.type=='ARMATURE']
    cameras=[o for o in scene.objects if o.type=='CAMERA']
    assert int(row['bones'])==len(arm.pose.bones)
    assert scene.frame_start==1 and scene.frame_end==clip.length==int(row['frames'])
    assert scene.render.fps==24 and len(cameras)>=5
    assert [k.frame for k in sorted(scene.timeline_markers,key=lambda k:k.frame)]==[r['start'] for r in clip.takes]
    assert json.loads(scene['段落'])==clip.takes
    assert scene.camera is not None and arm.animation_data.action
    assert len([o for o in scene.objects if o.type=='MESH' and o.parent==arm and o.modifiers.get('Skin')])==int(row['skins'])
    names=['Root','Head','Hips','Hand.L','Hand.R','Foot.L','Foot.R']
    if code.startswith('V'):names+=['Jaw','Crown']
    if row.get('edition'):names=[b.name for b in arm.pose.bones]
    selected=[(b.name,b,clip.names[b.name]) for b in arm.pose.bones if b.name in names]
    assert len(selected)==len(names)
    fx=[o for o in scene.objects if o.type=='MESH' and o.name.startswith(code+' FX ')]
    if row.get('prop'):
        fx=[o for o in scene.objects if o.type=='MESH' and o.get('动态层')]
        assert fx and all(o.name in clip.names for o in fx)
    if code.startswith('V'):
        assert len(fx)>=4 and len(cameras)==6
        assert all(o.data.color_attributes.get('Weather') for o in scene.objects if o.type=='MESH' and o.parent==arm)
    local=[(obj.name,obj,clip.names[obj.name]) for obj in scene.objects if obj.name in clip.names
           and (obj in fx or obj.type=='EMPTY' and obj.animation_data or row.get('prop') and obj.type=='MESH' and obj.animation_data)]
    assert local or code.startswith('P')
    if code.startswith('V'):assert len(local)==len(fx)
    if code=='V004':
        fades=[m.node_tree.nodes['Principled BSDF'].inputs['Alpha'] for m in bpy.data.materials if m.get('blink')]
        assert len(fades)>10
    frames=range(clip.length) if deep else sorted({j for a,b in clip.span.values() for j in (a,(a+b-1)//2,b-1)})
    trans=np.zeros((len(frames),len(selected)+len(local),3),dtype=np.float32)
    ref=clip.world[np.array(frames)[:,None],np.array([j for _,_,j in selected+local])[None,:],:3,3]
    ref=ref[:,:,[0,2,1]];ref[:,:,1]*=-1
    fixed=arm.matrix_world
    vis=set()
    sizes=np.zeros((len(frames),len(local),3),dtype=np.float32)
    for k,i in enumerate(frames):
        scene.frame_set(i+1)
        for j,(_,b,index) in enumerate(selected):trans[k,j]=tuple(fixed@b.head)
        for j,(name,obj,index) in enumerate(local):
            v=obj.matrix_world
            trans[k,j+len(selected)]=tuple(v.translation)
            sizes[k,j]=tuple(map(abs,v.to_scale()))
            if obj in fx and min(sizes[k,j])>.00002:
                if not row.get('prop'):
                    assert any(clip.span[a][0]<=i<clip.span[a][1] for a in obj['动作'].split()),(code,name,i)
                else:
                    assert 0<i<clip.length-1,(code,name,i)
                vis.add(name)
        if code=='V004':
            assert max(abs(v.default_value-clip.opacity[i]) for v in fades)<.0001,(i,clip.opacity[i],fades[0].default_value)
    if deep:assert len(vis)==len(fx)
    error=np.linalg.norm(trans-ref,axis=2)
    e=float(np.max(error))
    at=np.unravel_index(np.argmax(error),error.shape)
    err=0.
    if local:
        compare=clip.world[np.array(frames)[:,None],np.array([j for _,_,j in local])[None,:],:3,:3]
        scl=np.linalg.norm(compare,axis=2)[:,:,[0,2,1]]
        err=float(np.max(np.abs(scl-sizes)))
    print('CAST_VERIFY',code,len(frames),'joints',len(selected),'objects',len(local),'max',e,err,'time',round(time.monotonic()-t0,2),flush=True)
    assert e<.00008,(code,frames[at[0]]+1,(selected+local)[at[1]][0],trans[at],ref[at],e)
    assert err<.0003,(code,err)
    return [code,len(frames),len(selected),len(local),len(cameras),len(vis),format(e,'.8g'),format(err,'.8g')]
def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--only',default='')
    ap.add_argument('--edition',type=Path,help='Read a separate set of cast/, repertory/ and reports/')
    ap.add_argument('--arms',type=Path)
    ap.add_argument('--out',type=Path)
    ap.add_argument('--deep',action='store_true')
    a=ap.parse_args(sys.argv[sys.argv.index('--')+1:])
    found=[];rows=table('performances.csv')
    if a.edition:
        import hashlib
        root=a.edition.resolve()
        rows=[]
        for source in sorted((root/'reports').glob('V???.json')):
            data=json.loads(source.read_text())
            uid=data['id']
            assert uid==source.stem
            native=root/'cast'/(uid+'.blend')
            bundle=root/'repertory'/(uid+'.glb')
            assert data['sha256']==hashlib.sha256(native.read_bytes()).hexdigest()
            assert data['sha256_glb']==hashlib.sha256(bundle.read_bytes()).hexdigest()
            rows.append(dict(id=uid,bones=data['armature'],skins=data['meshes'],frames=data['frames'],
                             blend=native,glb=bundle,edition=data['edition']))
    if a.arms:
        from arm_updates import reports,arm_rows
        assert not a.edition
        rows=arm_rows(a.arms,reports(a.arms,verify=True))
        for row in rows:row.update(edition=2,prop=True)
    for row in rows:
        if a.only and not any(row['id'].startswith(q) for q in a.only.split(',')):continue
        found.append(run(row,a.deep))
    if not found:raise ValueError('Empty selection')
    if a.out:
        with a.out.open('w',encoding='utf-8-sig') as f:
            w=csv.writer(f,lineterminator='\n')
            w.writerow('id frames joints moving_objects cameras active_skill_objects peak_position_error_m peak_scale_error'.split())
            w.writerows(found)
    print('ALL_CAST_OK',len(found),sum(r[1] for r in found),'samples',sum(r[1]*(r[2]+r[3]) for r in found),
          'transforms',max(float(r[-2]) for r in found),max(float(r[-1]) for r in found))
if __name__=='__main__':main()
