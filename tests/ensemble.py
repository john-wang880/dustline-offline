"""Re-open the self-contained nine-scene gallery. Compare NLA to the original poses."""
from pathlib import Path
import bpy,sys,math,json,argparse,collections
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from ultimate import PEAK,META,SPANS,timetable
from equip import sha

def posed(rig,fx):
    # On the first frame after switching scenes, the original datablock can
    # retain its last display pose. Sample the actual dependency graph.
    graph=bpy.context.evaluated_depsgraph_get()
    pose=rig.evaluated_get(graph).pose
    # Omit only the added platform placement, never the original motion.
    return np.asarray([b.matrix for b in pose.bones]+[o.evaluated_get(graph).matrix_basis for o in fx],dtype=np.float64)
def check(path,deep):
    bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=True,use_scripts=False)
    master=bpy.context.scene
    assert master.name.startswith('00 · ') and master.frame_current==110 and master.frame_end==660
    assert master.render.fps==24 and len(bpy.data.scenes)==9
    assert not [f for f in bpy.data.fonts if f.filepath not in ('','<builtin>') and not f.packed_file]
    assert not [p for p in bpy.utils.blend_paths(packed=False,local=False) if p],list(set(bpy.utils.blend_paths(packed=False)))[:4]
    assert '许可 · OFL' in bpy.data.texts
    assert not any(x.library for x in bpy.data.objects)
    assert len([x for x in master.objects if x.type=='ARMATURE'])==8
    assert len([x for x in master.objects if x.type=='CAMERA'])==5
    assert len([x for x in master.objects if x.type=='FONT'])==27
    data=json.loads(master['角色映射'])
    assert list(data)==list(PEAK)
    poses={};actual={};all_frames=set()
    for uid,info in data.items():
        source=bpy.data.scenes[info['source']]
        assert info['sha256']==META[uid]['sha256_blend']
        assert source.frame_end==int(META[uid]['frames'])
        assert source['技能参考帧']==PEAK[uid]==info['peak']
        assert len(source.timeline_markers)==int(META[uid]['segments'])
        assert len([x for x in source.objects if x.type=='CAMERA'])==6
        assert np.array_equal(info['plan'],timetable(uid))
        rig,=[x for x in source.objects if x.type=='ARMATURE']
        assert rig.animation_data.action and len(rig.pose.bones)==65
        fx=sorted(list(source.collection.children)[1].objects,key=lambda x:x.name)
        assert len(fx)>=6 and all(o.animation_data.action for o in fx)
        samples={}
        bpy.context.window.scene=source
        for target,solo in info['plan']:
            if deep or target in (1,94,151,440,461,495,539,660):
                source.frame_set(solo)
                samples[target]=posed(rig,fx)
        group_rig=master.objects['同屏 · '+rig.name]
        group_fx=[master.objects['同屏 · '+o.name] for o in fx]
        for a,b in [(rig,group_rig)]+list(zip(fx,group_fx)):
            assert a.data==b.data and a.animation_data.action==b.animation_data.nla_tracks[0].strips[0].action
            assert b.parent.name=='定位 · '+uid
        for obj in list(source.collection.children)[0].objects:
            if obj.type!='MESH':continue
            copy=master.objects['同屏 · '+obj.name]
            assert copy.parent==group_rig and copy.data==obj.data
            assert next(m.object for m in copy.modifiers if m.type=='ARMATURE')==group_rig
        actual[uid]=(group_rig,group_fx)
        poses[uid]=samples
        all_frames.update(samples)
        print('SOURCE',uid,len(samples),len(fx),flush=True)
    bpy.context.window.scene=master
    peak=0.;count=0;seen=set()
    for frame in sorted(all_frames):
        master.frame_set(frame)
        for uid,(rig,fx) in actual.items():
            if frame not in poses[uid]:continue
            val=posed(rig,fx)
            diff=np.abs(val-poses[uid][frame])
            bad=np.unravel_index(np.argmax(diff),diff.shape)
            peak=max(peak,np.max(diff))
            count+=len(val)
            assert diff.max()<.00012,(uid,frame,bad,diff.max(),val[bad],poses[uid][frame][bad])
            if frame==461:
                assert any(max(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).scale)>.025 for o in fx),uid
                seen.add(uid)
    assert len(seen)==8
    print('ENSEMBLE_OK',len(poses),'poses',sum(map(len,poses.values())),'matrices',count,'peak',peak,'sha256',sha(path),flush=True)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('file',type=Path);p.add_argument('--deep',action='store_true')
    p.add_argument('--edition',type=Path)
    a=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    from ultimate import set_edition
    set_edition(a.edition)
    check(a.file.resolve(),a.deep)
