"""Produce a separate Blender studio scene for each prop, with unscaled pivots.

Run with Blender in background mode. Output is kept outside library/ so a
user can register either folder in the Asset Browser without seeing duplicates.
"""
from pathlib import Path
import sys, re, argparse
import bpy
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ledger import ROOT, read_rows, chap, addresses, evidence, original, synonyms, parents
from shelf import uv_project, asset, screen_style, cat_file
from workshop import build, bounds, edit_origins, studio, frame
import finishes

VIEWS = ('01 · 展示','02 · 正面','03 · 反面','04 · 俯视','05 · 后侧')


def filename(row):
    name = re.sub(r'[/\\:*?"<>|\x00-\x1f]', '_', row['name']).rstrip('. ')
    return row['id']+' '+name+'.blend'


def configure_scene(s, root, objects, bounds_min, bounds_max, row):
    size = bounds_max - bounds_min
    center = (bounds_min + bounds_max) / 2
    span = max(size)
    ratio = max(.65,min(3.65,size.x/(size.z+.25*size.y+.08*size.x)))
    w = round(2250*min(1,ratio**.56))
    h = round(w/ratio)
    cam,lights = studio(s,48,w,h)
    cam.name=VIEWS[0]
    cam.data.name=cam.name
    # Locations and energies scale together so all items render consistently
    # without scaling the mesh or altering the author's origin.
    for ob in lights.objects:
        if ob.type != 'LIGHT':continue
        ob.location=ob.location*span + center
        data=ob.data
        data.size*=span
        data.size_y*=span
        data.energy*=span**2
    main_dir=(.61,-1,.39) if row['slot'] in ('投掷武器','随身道具') else (.43,-1,.26)
    directions=[main_dir,(0,-1,0),(0,1,0),(0,-.0001,1),(-.68,1,.28)]
    for i,(key,axis) in enumerate(zip(VIEWS,directions)):
        if i==0: c=cam
        else:
            c=cam.copy()
            c.data=cam.data.copy()
            c.name=key
            c.data.name=key
            lights.objects.link(c)
        frame(root,objects,c,s,direction=axis,pad=1.115)
        c.location=c.location*span + center
        c.data.ortho_scale*=span
        c.data.display_size=span*.08
        c.data.clip_start=.0003
        c.data.clip_end=50
    root.scale=(1,1,1)
    root.location=(0,0,0)
    s.camera=cam
    s.render.filepath='//renders/'+row['id']
    s.render.resolution_percentage=100
    s.render.film_transparent=True
    # Keep the studio available to render, while the viewport is for editing.
    for ob in lights.objects:
        if ob.type=='LIGHT':ob.hide_select=True
        ob.hide_set(True)
    screen_style()
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type!='VIEW_3D':continue
            sp=area.spaces.active
            sp.show_gizmo=True
            sp.clip_start=.0002
            rv=sp.region_3d
            rv.view_perspective='ORTHO'
            rv.view_location=center
            rv.view_rotation=cam.rotation_euler.to_quaternion()
            rv.view_distance=max(size.x*.98,1.65*size.z,size.y*1.39)
    bpy.context.view_layer.update()


def describe(s, row, coll, root, page):
    uid=row['id']
    title=uid+' · '+row['name']
    s.name=title
    s['编号']=uid
    s['分类']=row['group']
    s['页码']=page
    s['说明']='保留原始美术比例。场景相机 01 至 05 提供五种静态视角。'
    coll['分册']=chap(row['group'])+'.blend'
    coll['场景']=page
    root['使用说明']='本文件的根节点位于原点，未作展板缩放。'
    txt=bpy.data.texts.new('阅读说明.txt')
    txt.write(title+'\n\n')
    txt.write('独立设计的静态道具。使用历史名称归档。特殊外观、铭牌与纹样为本库独立创作。\n'
              '美术比例未按实物尺寸校准。本文件不含动作、外链模型或执行脚本。\n\n'
              '模型集合可以在资产浏览器直接拖用，场景灯光和相机独立于该集合。\n'
              '选中同名空物体可移动整件道具。双持与组合件另有下级空物体。\n'
              '选择部件可单独编辑。在编辑模式中，将鼠标移至某个零件，按 L 选择相连部分。\n'
              '开启显示叠加层即可查看网格轮廓。按 Z 可切换显示方式。按 F12 渲染透明背景产品图。\n'
              '场景属性中的相机可以换成正面、反面、俯视或后侧。灯光和相机在视口中默认隐藏。\n\n')
    txt.write('合并版场景    '+page+'\n')
    txt.write('分册    '+coll['分册']+'\n')
    if parents(row):txt.write('所属编号    '+' / '.join(parents(row))+'\n')
    if synonyms(row):txt.write('检索别名    '+' / '.join(synonyms(row))+'\n')
    if row['note']:txt.write('补充    '+row['note']+'\n')
    txt.write('\n资料页日期不一定是武器发行日。模式及形态资料只说明相应的模式或状态。\n')
    txt.write('主表入口    '+row['source']+'\n')
    for src in (evidence(row),original(row)):
        if src:
            txt.write(f"{src['date']}    {src['evidence']}    {src['title']}\n{src['url']}\n")


def save(row, out, thumbs, address):
    uid=row['id']
    if not any((thumbs/(uid+ext)).is_file() for ext in ('.png','.webp')):
        raise FileNotFoundError(uid)
    finishes._registry.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    scene=bpy.context.scene
    coll,root,objects=build(row)
    scene.collection.children.link(coll)
    bpy.context.view_layer.update()
    for _,ob in objects:uv_project(ob.data)
    low,high=bounds(objects)
    root['原始包围盒']=tuple(high-low)
    asset(coll,row,thumbs)
    chapter,index=address
    page=f"{chapter[:2]}   {row['group']}   /   {index:02d}"
    describe(scene,row,coll,root,page)
    configure_scene(scene,root,objects,low,high,row)
    edit_origins(root,objects)
    out.parent.mkdir(parents=True,exist_ok=True)
    bpy.context.view_layer.update()
    bpy.context.view_layer.objects.active=root
    root.select_set(True)
    assert all(a.type not in {'LIGHT','CAMERA'} for a in coll.objects)
    assert coll.preview and min(coll.preview.image_size)>0
    assert (root.scale-Vector((1,1,1))).length<1e-6
    assert root.location.length<1e-6
    state=bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True,check_existing=False)
    if 'FINISHED' not in state:raise RuntimeError(uid)
    print('SINGLE',uid,len(objects),out.stat().st_size,flush=True)


def main():
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=ROOT/'.local/singles')
    p.add_argument('--thumbs',type=Path,default=ROOT/'renders')
    p.add_argument('--only',default='', help='comma separated IDs or chapter names')
    p.add_argument('--resume',action='store_true')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    data=read_rows()
    selected=set(args.only.split(','))
    table=addresses(data)
    out=args.out.resolve()
    out.mkdir(exist_ok=True,parents=True)
    cat_file(out)
    count=0
    for row in data:
        if args.only and row['id'] not in selected and row['group'] not in selected:continue
        target=out/chap(row['group'])/filename(row)
        if not args.resume or not target.exists():
            save(row,target,args.thumbs.resolve(),table[row['id']])
        count+=1
    if not count:raise ValueError('No matching entries')
    print('SINGLES_DONE',count,flush=True)


if __name__=='__main__':main()
