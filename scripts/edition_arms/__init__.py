"""Original relief, moving ornaments and motion graphics on the Archive 16 rig."""
from importlib import import_module
from dataclasses import dataclass
from pathlib import Path

import bpy
from mathutils import Matrix, Vector
import finishes
from singles import configure_scene,bounds,uv_project
from cast.binding import ITEMS
from cast.bake import anode
from .loom import Design, display, performance, g, motion, V, ZERO

DESIGNS={'A069':'storm','A113':'drake','A034':'ice','A120':'halo','A097':'rift',
         'A002':'common_ak','A012':'common_m4','A009':'moor','A093':'tyrant','C035':'twins',
         'C032':'saw','B003':'nickel','B013':'eclipse','D001':'orbit','D010':'lantern',
         'C002':'monsoon','B036':'viper','A117':'equinox','A125':'selene','A086':'shoal',
         'C021':'pendulum','C025':'prism','A091':'mirage','D016':'winter','D002':'beacon',
         'B010':'estuary','A040':'glacier','A061':'hound','A001':'bamboo','A051':'dune',
         'A015':'canvas','A089':'cedar','A083':'malachite','B038':'brindle'}
# C038 is reserved for comet.py. Keep its lens data but exclude this
# unfinished study from the default batch until its module exists.

def draft(uid,animated,attached=False):
    module=import_module('.'+DESIGNS[uid],__name__)
    d=Design(uid,animated)
    d.attached=attached
    d.title=module.TITLE
    module.draw(d)
    assert set(d.tracks)<={key for _,key in g.state.parts}
    return d

def models(d,collection):
    pairs=g.make_meshes(collection,d.uid)
    for _,o in pairs:
        uv_project(o.data)
        o['工艺']=d.title
        for mat in o.data.materials:
            name=mat.name.split(' · ')[0]
            if name.startswith('glow_') or name in ('line','light'):mat.cycles.emission_sampling='NONE'
            if name.startswith('glow_'):
                node=mat.node_tree.nodes.get('Principled BSDF')
                node.inputs['Emission Strength'].default_value={'glow_a':1.6,'glow_b':2.6,'glow_c':4.8}.get(name,2.)
    if d.patterns:
        from .patina import coat
        coat(pairs,d)
    return pairs

def center(o):
    return (V(o.bound_box[0])+V(o.bound_box[6]))*50

def assemble(pairs,d,tools,fx,beats=None,root=None,mount=None):
    """Place on static pivots or restore the original hand-local coordinate system."""
    base=mount.matrix if mount else Matrix.Identity(4)
    scale=base.to_scale()[0]
    for _,o in pairs:
        name=o['部件']
        track=d.tracks.get(name)
        if track and track.effect:
            tools.objects.unlink(o)
            fx.objects.link(o)
            o['动态层']=True
        if mount:
            slot=track.socket if track else ('Feed' if name==mount.mag else
                'Slide' if name=='侧柄' else 'Spare' if name.startswith('备用箭 · ') else 'Weapon')
            o.parent=mount.nodes[slot]
        else:
            o.parent=root
        c=V(track.pivot) if track and track.pivot is not None else center(o)
        o.data.transform(base.to_3x3().to_4x4()@Matrix.Translation(-c*.01))
        if base.to_3x3().determinant()<0:
            # Inverse transforms of mirrored display pairs reverse winding.
            o.data.flip_normals()
        o.data.update()
        pivot=Matrix.Translation(base@c)
        o.location=pivot.translation*.01
        if track and track.pose and beats:
            frames=[track.pose(b) for b in beats]
            matrices=[]
            for delta,vis in frames:
                delta.translation=base.to_3x3()@delta.translation
                matrices.append(pivot@delta)
            anode(o,range(1,len(beats)+1),matrices,[vis for _,vis in frames])

def kick(root,beats):
    frames=[g.transform(-3.29*b.hit,0,1.2*b.hit,ry=-3.55*b.hit+1.05*b.charge)
            for b in beats]
    anode(root,range(1,len(beats)+1),frames)

def fit(scene,pairs):
    """Fit all five display cameras for the entire two-second motion."""
    cameras=[o for o in scene.objects if o.type=='CAMERA']
    points=[]
    # Axis-aligned boxes grow too large when a nearly spherical ring turns.
    # Keep the true world positions of rotating sparks for each framing test.
    clouds=[]
    cache={}
    if scene['编号'] in ('D001','D010','C021','C025','D002','D016'):
        import numpy as np
        for _,obj in pairs:
            if obj.get('动态层'):
                xyz=np.empty(len(obj.data.vertices)*3,dtype=np.float32)
                obj.data.vertices.foreach_get('co',xyz)
                cache[obj]=xyz.reshape(-1,3)
    for f in range(1,scene.frame_end+1):
        scene.frame_set(f)
        for _,o in pairs:
            if max(o.scale)<.0001:continue
            if o in cache:
                m=np.asarray(o.matrix_world,dtype=np.float32)
                clouds.append(cache[o]@m[:3,:3].T+m[:3,3])
            else:
                points.extend(o.matrix_world@V(p) for p in o.bound_box)
    if clouds:cloud=np.concatenate(clouds)
    ratio=scene.render.resolution_x/scene.render.resolution_y
    for cam in cameras:
        q=cam.rotation_euler.to_quaternion()
        rot=q.inverted()
        verts=[rot@v for v in points]
        if clouds:
            screen=cloud@np.asarray(rot.to_matrix(),dtype=np.float32).T
            verts.extend((V(screen.min(axis=0)),V(screen.max(axis=0))))
        low=V(min(v) for v in zip(*verts))
        high=V(max(v) for v in zip(*verts))
        mid=(low+high)*.5
        span=high-low
        mid.z=(rot@cam.location).z
        cam.location=q@mid
        cam.data.ortho_scale=max(span.x,span.y*ratio)*1.093/min(1,ratio)
    scene.frame_set(17)

@dataclass
class Study:
    uid: str
    scene: object
    root: object
    collection: object
    effects: object
    pairs: list

    def report(self):
        meshes=[o for _,o in self.pairs if not o.get('动态层')]
        return {'meshes':len(meshes),'moving':sum(o.animation_data is not None for o in meshes),
           'effects':len(self.pairs)-len(meshes),'vertices':sum(len(o.data.vertices) for o in meshes),
           'triangles':sum(len(o.data.loop_triangles) for o in meshes),'work':self.root['工艺']}

def build_static(uid):
    return studio(uid,False)

def build_fx(uid):
    return studio(uid,True)

def studio(uid,animated):
    finishes._registry.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    scene=bpy.context.scene
    d=draft(uid,animated)
    row=ITEMS[uid]
    title=uid+' · '+row['name']+' / '+d.title
    scene.name=title
    scene['编号']=uid
    scene['资料链接']=row['source']
    scene['第二版']=d.title
    tools=bpy.data.collections.new('01 · '+title)
    scene.collection.children.link(tools)
    tools['ID']=uid
    root=bpy.data.objects.new(title,None)
    tools.objects.link(root)
    root.empty_display_size=.016
    for key,v in row.items():root[key]=v
    root['工艺']=d.title
    root['axis']='glTF +X forward, +Y up'
    pairs=models(d,tools)
    bpy.context.view_layer.update()
    sculpts=[(h,o) for h,o in pairs if not (o['部件'] in d.tracks and d.tracks[o['部件']].effect)]
    low,high=bounds(sculpts)
    root['原始包围盒']=tuple(high-low)
    configure_scene(scene,root,sculpts,low,high,row)
    scene.render.fps=24
    scene.render.fps_base=1.
    scene.frame_start=1
    scene.frame_end=48 if animated else 1
    fx=None
    beats=None
    if animated:
        fx=bpy.data.collections.new('02 · 动态光效')
        scene.collection.children.link(fx)
        beats=display()
    if len(d.mounts)==1:
        assemble(pairs,d,tools,fx,beats,root)
    else:
        for m in d.mounts:
            child=bpy.data.objects.new(uid+' · '+m.label,None)
            child.empty_display_size=.012
            tools.objects.link(child)
            child.parent=root
            # Viper's sidearm is staged above the knife. The other pairs
            # place the right-hand member lower in their display layouts.
            sign=-m.side if uid=='B036' else m.side
            offset=1.037*sign if uid=='B036' else 0.
            child.location.z=offset*.01
            if beats:
                track=[g.transform(0,0,offset+sign*b.charge*2.41,ry=9.31*b.charge) for b in beats]
                anode(child,range(1,len(beats)+1),track)
            assemble([(h,o) for h,o in pairs if h==m.label],d,tools,fx,beats,child)
    text=bpy.data.texts.new('说明.txt')
    text.write(title+'\n\n独立创作的三维道具，名称用于历史检索。局部造型与表面工艺均为原创。\n'
               '各部件已分组并展开 UV。移动同名根节点即可整件移位。按 F12 渲染透明背景。\n')
    if animated:
        scene.render.resolution_y=round(scene.render.resolution_x*9/16)
        kick(root,beats)
        for name,f in [('开始',1),('蓄势',10),('高光',17),('余辉',25),('复位',40)]:
            scene.timeline_markers.new(name,frame=f)
        fit(scene,pairs)
        text.write('24 帧每秒，共两秒。17 帧是主效果。动画和发光实体分层，可以分别编辑。\n')
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA'
    else:
        tools.asset_mark()
        tools.asset_data.description=title+' · 原创静态外观道具'
        for tag in (uid,row['group'],row['name'],'第二版'):tools.asset_data.tags.new(tag)
    text.write('\n'+row['source']+'\n')
    bpy.context.view_layer.objects.active=root
    root.select_set(True)
    bpy.context.view_layer.update()
    return Study(uid,scene,root,tools,fx,pairs)

def dress(book,samples,tools,fx):
    """Call once on a fresh equip.create result. Preserve rig and pivotal tracks."""
    uid=book.main.uid
    d=draft(uid,True,attached=True)
    if hasattr(d,'attach_tracks'):d.attach_tracks(book,samples)
    for m,expected in zip(book.mounts,d.mounts,strict=True):
        assert m.mag==expected.mag and m.matrix==expected.matrix
        for key in ('tip','support','center'):
            assert (getattr(m,key)-getattr(expected,key)).length<1e-6
    decorative={m.nodes['Feed'] for m in book.mounts if m.mag=='装饰底匣'}
    for o in list(tools.objects):
        if o.type=='MESH' and (o.get('目录编号')==uid or o.parent in decorative):
            bpy.data.objects.remove(o,do_unlink=True)
    for o in list(fx.objects):
        if o.type=='MESH' and o.name.startswith((uid+' Shot',uid+' Sweep',uid+' Ring','A117 蓄力')):
            bpy.data.objects.remove(o,do_unlink=True)
    if uid=='A093':
        from .tyrant import lower_cue
        lower_cue(fx,book,samples)
    if uid in ('A051','A083'):
        from .dune import lamp
        lamp(fx,book,samples)
    pairs=models(d,tools)
    bpy.context.view_layer.update()
    for m in book.mounts:
        beats=performance(m,book,samples)
        assemble([(h,o) for h,o in pairs if h==m.label],d,tools,fx,beats,mount=m)
    bpy.context.scene['第二版']=d.title
    bpy.context.scene.frame_set(bpy.context.scene.frame_current)
    return pairs

def export(uid,root,targets=None,**options):
    from .output import export as run
    return run(uid,Path(root).resolve(),targets,**options)
