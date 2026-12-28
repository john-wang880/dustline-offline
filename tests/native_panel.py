"""Exercise the add-on from its source tree or extracted installer in a disposable Blender."""
from pathlib import Path
import sys, argparse, importlib.util, csv, json
from mathutils import Vector
import bpy

ROOT = Path(__file__).resolve().parents[1]
ap = argparse.ArgumentParser(description=__doc__)
ap.add_argument('--package',type=Path,default=ROOT/'integration/blender')
ap.add_argument('--folder',type=Path,default=ROOT)
ap.add_argument('--full',type=Path,help='Write the complete append audit')
ap.add_argument('--starter',action='store_true')
ap.add_argument('--save',type=Path)
a = ap.parse_args(sys.argv[sys.argv.index('--')+1:])
assert not bpy.data.filepath, 'Start Blender using --factory-startup'
spec = importlib.util.spec_from_file_location("archive16",a.package.resolve()/'__init__.py')
addon = importlib.util.module_from_spec(spec)
sys.modules["archive16"] = addon
spec.loader.exec_module(addon)
lib=addon.library
bpy.ops.wm.read_factory_settings(use_empty=True)


def end(op):
    assert op=={'FINISHED'},op


def trial():
    start=bpy.context.scene
    start.name="Local Work"
    start.frame_start = 7
    start.frame_end = 170
    start.render.fps = 30
    start.cursor.location=Vector((3,4,0.65))
    start.use_preview_range=True
    start.frame_preview_start=24
    start.frame_preview_end=60
    start.frame_set(34,subframe=0.5)
    p = bpy.context.window_manager.archive16
    p.folder=str(a.folder.resolve())
    end(bpy.ops.archive16.refresh())
    stock=lib.storage(p.folder)
    assert len(stock.available)==(21 if a.starter else 381)
    assert stock.path==a.folder.resolve()
    assert lib.resolve_base(str(a.folder/'cast'))==stock.path
    assert lib.resolve_base(str(a.folder/'studio/01_Rifles'))==stock.path
    assert stock.search("AK-47")[0]=='A002'
    assert stock.search("Ａ００２","A")==['A002']
    assert stock.search("AK47 2013","A")[0]=='A002'
    assert stock.search("终极母体","V")==['V008']
    p.query = "A002"
    assert addon.panel.inputs(p)[2:]==("A002","model")
    end(bpy.ops.archive16.choose(uid="A002",variant="gear"))
    end(bpy.ops.archive16.append())
    first = bpy.context.active_object
    assert first['archive16_variant']=='gear'
    assert bpy.context.scene==start
    assert not start.camera
    assert all(o.type!='CAMERA' for o in start.objects)
    assert (first.matrix_world.translation-start.cursor.location).length<1e-5
    assert start.frame_current==34 and abs(start.frame_subframe-.5)<1e-5
    assert start.render.fps==30 and start.frame_end==170
    assert (start.frame_preview_start,start.frame_preview_end)==(24,60)
    end(bpy.ops.archive16.preview(uid="A002",variant="gear",key="reload"))
    assert (start.frame_preview_start,start.frame_preview_end,start.frame_current)==(56,115,56)
    end(bpy.ops.archive16.preview(uid="A002",variant="gear",key="shoot"))
    assert (start.frame_preview_start,start.frame_preview_end,start.frame_current)==(36,55,36)
    end(bpy.ops.archive16.preview(key="reset"))
    assert (start.frame_preview_start,start.frame_preview_end,start.frame_current)==(24,60,34)
    assert start.use_preview_range and abs(start.frame_subframe-.5)<1e-5
    assert (start.frame_start,start.frame_end,start.render.fps)==(7,170,30)
    end(bpy.ops.archive16.append(uid="A002",variant="gear"))
    second=bpy.context.active_object
    assert first!=second
    a1,a2=([o for o in start.objects if o.type=='ARMATURE' and lib.anchor_for(o)==anchor][0] for anchor in (first,second))
    assert a1.data!=a2.data and a1.animation_data.action!=a2.animation_data.action
    p.at_cursor=False
    end(bpy.ops.archive16.append(uid="V004",variant="cast"))
    last = bpy.context.active_object
    assert last.location.length<0.00001
    end(bpy.ops.archive16.from_selection())
    assert p.uid=="V004" and p.variant=="cast"
    end(bpy.ops.archive16.preview(uid="V004",variant="cast",key="*",frame=474))
    assert start.frame_current==474
    end(bpy.ops.archive16.preview(key="reset"))
    assert start.frame_current==34
    for uid,kind in [('V008','cast'),('A002','fx'),('A002','model'),('C035','gear')]:
        end(bpy.ops.archive16.append(uid=uid,variant=kind,new_scene=True))
        incoming=bpy.context.scene
        assert incoming!=start and lib.has_asset(incoming,uid,kind)
        assert incoming.camera and incoming.camera.type=='CAMERA'
        assert len([o for o in incoming.objects if o.type=='LIGHT'])>0
        if kind=='fx':
            end(bpy.ops.archive16.preview(uid=uid,variant=kind,key='*',frame=17))
            assert incoming.frame_current==17 and incoming.frame_preview_end==48
        bpy.context.window.scene=start
    count = 5
    if addon.bl_info['version']>=(1,1,0):
        for uid in ['A002','C035','D010']:
            end(bpy.ops.archive16.append(uid=uid,variant="gear",use_foreground=True))
            incoming=bpy.context.scene
            count+=1
            assert incoming!=start and incoming["archive16_fps"]
            assert incoming.render.film_transparent and incoming.camera.get("archive16_slot")=="hip"
            arms=[o for o in incoming.objects if o.type=='MESH' and o.name.startswith('P') and not o.hide_render]
            assert len(arms)==4
            assert all(o.name[5:7] in {'04','05'} for o in arms)
            end(bpy.ops.archive16.lens(slot="aim"))
            assert incoming.camera.get("archive16_slot")=="aim"
            end(bpy.ops.archive16.lens(slot="hip"))
            if uid=="A002":
                eye=incoming.camera.matrix_world.translation.copy()
                incoming.frame_set(83)
                assert (incoming.camera.matrix_world.translation-eye).length>.1
                incoming.frame_set(115)
                assert (incoming.camera.matrix_world.translation-eye).length<1e-5
            bpy.context.window.scene=start
        assert not start.camera and start.render.fps==30 and start.frame_current==34
    assert len(bpy.data.scenes)==count
    print("LIBS_AT_APPEND",[(f.name,len(f.users_id),f.users) for f in bpy.data.libraries],flush=True)
    assert all(not f.users_id for f in bpy.data.libraries)
    assert len(start.collection.children)==3
    end(bpy.ops.archive16.choose(page=1))
    assert p.page==1
    if not a.starter:
        assert stock.search("英雄","E")
        assert len(stock.search("","V"))==8
    if a.save:
        a.save.parent.mkdir(parents=True,exist_ok=True)
        end(bpy.ops.wm.save_as_mainfile(filepath=str(a.save.resolve()),compress=True,check_existing=False))
        end(bpy.ops.wm.open_mainfile(filepath=str(a.save.resolve()),load_ui=False,use_scripts=False))
        orig=bpy.data.scenes["Local Work"]
        print("LIBS_REOPENED",[(f.name,len(f.users_id),f.users) for f in bpy.data.libraries],flush=True)
        assert len(bpy.data.libraries)==0
        assert len(orig.collection.children)==3
        assert len(bpy.data.scenes)==count
        assert sum(bool(s.get('archive16_fps')) for s in bpy.data.scenes)==count-5
        assert len([o for o in orig.objects if o.get("archive16_id")=="A002"])==2
        assert all(lib.anchor_for(o) for o in orig.objects)
    print("PANEL_TRIAL_OK",len(stock.available),"ids",len(bpy.data.scenes),"scenes",flush=True)


def audit():
    folder=lib.Storage(str(a.folder.resolve()))
    all_rows=[]
    base=bpy.context.scene
    base.cursor.location=(0.487,1.218,0.15)
    offset=base.cursor.location.copy()
    for index,(uid,row) in enumerate(lib.INDEX.items()):
        if a.starter and uid not in folder.available:
            continue
        for style in row["paths"]:
            assert style in folder.available[uid],(uid,style)
            anchor,container = lib.append_asset(bpy.context,folder,uid,style)
            objects=list(container.all_objects)
            assert len(objects)==len(base.objects) and len(objects)>1
            assert all(lib.anchor_for(o)==anchor for o in objects)
            assert all(o.type!="CAMERA" for o in objects)
            assert (anchor.matrix_world.translation-offset).length<1e-5
            rigs=[o for o in objects if o.type=='ARMATURE']
            skinned=[o for o in objects if o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)]
            inst=[o for o in objects if o.instance_collection]
            animated=[o for o in objects if o.animation_data and o.animation_data.action]
            cuts=lib.spans(uid,style)
            if style=='model':
                assert not rigs and not cuts and not animated
                assert len(anchor.children)==1
                pivot=anchor.children[0]
                assert pivot.type=='EMPTY' and pivot.location.length<1e-6
                assert (pivot.scale-Vector((1,1,1))).length<1e-6
                assert any(o.type=='MESH' for o in objects)
            if style=='fx':
                assert inst and animated and lib.cuts(uid,style,'*')==(1,48)
                assert all(o.instance_collection.all_objects for o in inst)
            if style in ('gear','cast'):
                assert len(rigs)==1 and len(skinned)>5 and animated and cuts
                assert rigs[0].animation_data.action
                action=rigs[0].animation_data.action
                assert tuple(map(round,action.frame_range))==(1,cuts[-1][3])
                assert len(rigs[0].pose.bones)>35
                for obj in skinned:
                    assert all(m.object==rigs[0] for m in obj.modifiers if m.type=="ARMATURE")
            # The whole assembly, including independent FX and hand mounts, follows
            # the same empty. Compare before and after a translation in mid-action.
            frame = 17 if style=='fx' else round((1+cuts[-1][3])*.5) if cuts else 1
            base.frame_set(frame)
            before=[o.matrix_world.translation.copy() for o in objects]
            shift=Vector((-1.25,2.625,0.875))
            anchor.location+=shift
            bpy.context.view_layer.update()
            residual=max((o.matrix_world.translation-v-shift).length for o,v in zip(objects,before))
            assert residual<0.00001,(uid,style,residual)
            assert all(not f.users_id for f in bpy.data.libraries)
            all_rows.append([uid,style,len(container.children),len(objects),len(rigs),len(skinned),len(animated),
                             len(inst),len(cuts),frame,format(residual,'.8g'),anchor['archive16_sha256']])
            bpy.context.scene.collection.children.unlink(container)
            bpy.data.orphans_purge(do_recursive=True)
            bpy.context.view_layer.update()
            assert not base.objects
            if len(all_rows)%32==0:print('PANEL',len(all_rows),uid,style,flush=True)
        if index%40==39:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            base=bpy.context.scene
            base.cursor.location=offset
    assert len(all_rows)==(45 if a.starter else 963)
    a.full.parent.mkdir(parents=True,exist_ok=True)
    with a.full.open('w',encoding='utf-8-sig',newline='') as f:
        w=csv.writer(f,lineterminator='\n')
        w.writerow('编号 类型 集合 对象 骨架 蒙皮 动画对象 实例 片段 取样帧 整体移动最大误差 SHA256'.split())
        w.writerows(all_rows)
    print('NATIVE_AUDIT_OK',len(all_rows),'sources',sum(x[8] for x in all_rows),'takes',
          sum(x[3] for x in all_rows),'objects',max(float(x[-2]) for x in all_rows),'max.error',flush=True)


if a.full:
    audit()
else:
    addon.register()
    try:
        trial()
    finally:
        addon.unregister()
