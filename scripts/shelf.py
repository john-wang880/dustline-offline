"""Package individual collection assets into portable Blender sheets."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.realpath(__file__)))
from workshop import *
from collections import defaultdict
from math import ceil,sqrt
from finishes import srgb
import finishes
import numpy as np

from ledger import CHAPTERS, SLUGS, CATALOGS, chap, pages, evidence, synonyms, parents, addresses, original

def uv_project(mesh):
    """Pack a non-overlapping planar chart per face. All UV fit in a single tile per mesh."""
    n=len(mesh.polygons)
    if n==0:return
    nv=len(mesh.vertices);nl=len(mesh.loops)
    v=np.empty(nv*3,np.float32);mesh.vertices.foreach_get('co',v);v=v.reshape(-1,3)
    norms=np.empty(n*3,np.float32);mesh.polygons.foreach_get('normal',norms);norms=norms.reshape(-1,3)
    starts=np.empty(n,np.int32);mesh.polygons.foreach_get('loop_start',starts)
    ids=np.empty(nl,np.int32);mesh.loops.foreach_get('vertex_index',ids)
    count=np.diff(np.append(starts,nl))
    fidx=np.repeat(np.arange(n),count)
    edges=v[ids[starts+1]]-v[ids[starts]]
    u=edges/np.maximum(np.linalg.norm(edges,axis=1)[:,None],1e-10)
    proj=np.stack((u,np.cross(norms,u)),axis=1)
    points=np.einsum('ijk,ik->ij',proj[fidx],v[ids])
    minimum=np.minimum.reduceat(points,starts,axis=0)
    span=np.maximum.reduceat(points,starts,axis=0)-minimum
    # Rotate narrow islands to keep most shelves filled.
    flip=span[:,1]>span[:,0]
    uv=points-minimum[fidx]
    uv[flip[fidx]]=uv[flip[fidx]]@np.array([[0,-1],[1,0]],np.float32)
    uv[:,1]+=np.where(flip,span[:,0],0)[fidx]
    dim=np.sort(span,axis=1)[:,::-1]
    target=max(np.sqrt(np.prod(dim,axis=1).sum())*1.12,dim[:,0].max()*1.02,.00001)
    gap=min(target*.005,target/(17*sqrt(n)))
    padded=dim+gap*2
    x,y,high,maxx=0,0,0,target
    off=np.zeros((n,2),np.float32)
    order=np.argsort(-padded[:,1],kind='stable')
    sizes=padded.tolist()
    for j in order:
        w,h=sizes[j]
        if x>0 and x+w>target:
            x=0;y+=high;high=0
        off[j]=x+gap,y+gap
        x+=w;maxx=max(x,maxx);high=max(h,high)
    uv=(uv+off[fidx])/max(maxx,y+high)
    layer=mesh.uv_layers.new(name='Panels')
    layer.data.foreach_set('uv',uv.astype(np.float32).ravel())

def color(name,col):
    m=bpy.data.materials.new(name)
    m.diffuse_color=srgb(col);m.use_nodes=True
    nt=m.node_tree
    p=nt.nodes.new('ShaderNodeEmission')
    p.inputs['Color'].default_value=srgb(col)
    nt.links.new(p.outputs[0],nt.nodes.get('Material Output').inputs[0])
    nt.nodes.remove(nt.nodes.get('Principled BSDF'))
    return m

def background(ob):
    # Gallery decor is visible to the camera only. Keep it out of reflections.
    ob.hide_select=True
    ob.visible_glossy=False
    ob.visible_diffuse=False
    ob.visible_shadow=False
    ob.visible_transmission=False
    ob.visible_volume_scatter=False
    return ob

def art_resources():
    global font,paints
    font=bpy.data.fonts.load(str(ROOT/'resources'/'Labels.otf'))
    font.pack()
    font.filepath="//Labels.otf"
    paints=[color('展板 '+str(i),c) for i,c in enumerate(('101c28','94a6b4','253747','ecf1f3','82ecce','aabcd0','ffcc77','bdccd5','3d5164'))]

def text_on(collection,x,z,txt,size,col=3,align='LEFT',y=1.468):
    cu=bpy.data.curves.new('标签 '+txt[:35],'FONT')
    cu.body=txt;cu.font=font;cu.size=size;cu.align_x=align;cu.align_y='CENTER'
    cu.materials.append(paints[col]);cu.resolution_u=3
    ob=bpy.data.objects.new('· '+txt[:40],cu);collection.objects.link(ob)
    ob.location=(x,y,z)
    ob.rotation_euler[0]=pi/2
    return background(ob)

def screen_style():
    for screen in bpy.data.screens:
        for a in screen.areas:
            if a.type=='VIEW_3D':
                sp=a.spaces.active
                sp.overlay.show_overlays=False
                sp.show_gizmo=False
                sp.shading.type='SOLID'
                sp.shading.light='STUDIO'
                sp.shading.color_type='MATERIAL'
                sp.shading.show_object_outline=False
                sp.shading.show_cavity=True
                sp.shading.cavity_type='BOTH'
                sp.shading.curvature_ridge_factor=1.4
                sp.shading.curvature_valley_factor=1.2
                sp.shading.show_specular_highlight=True
                sp.clip_start=.001;sp.clip_end=500;sp.lens=50
                r=sp.region_3d
                r.view_distance=5.23
                r.view_location=(0,0,0)
                r.view_rotation=Quaternion((1,0,0),pi/2)
                r.view_perspective='ORTHO'
            elif a.type=='OUTLINER':
                a.spaces.active.show_restrict_column_select=True

def asset(coll,row,thumbdir):
    coll.asset_mark()
    ad=coll.asset_data
    ad.catalog_id=CATALOGS[row['group']]
    proof=evidence(row)
    date=f" · 资料 {proof['date']}" if proof else ""
    family=parents(row)
    extra=' · '+row['note'] if row['note'] else ''
    ad.description=f"{row['name']} | {row['group']} · {row['period']}{date}{extra} | 原创静态道具"
    ad.author='Dustline · Archive 16'
    for tag in sorted(set([row['id'],row['group'],row['slot'],row['period'],row['shape'],row['finish'],row['name'],row['evidence'],*synonyms(row),*family])):
        ad.tags.new(tag)
    coll['ID']=row['id'];coll['来源']=row['source']
    coll['名称']=row['name'];coll['日期依据']=row['evidence']
    coll['期别']=str(row['period'])
    if row['note']:coll['补充说明']=row['note']
    if family:
        coll['关联条目']=' / '.join(family)
        coll['原款日期']=original(row)['date']
        coll['原款出处']=original(row)['url']
    if proof:
        coll['检索别名']=' / '.join(synonyms(row))
        coll['资料日期']=proof['date']
        coll['日期旁证']=proof['url']
        coll['旁证类型']=proof['evidence']
        coll['资料中的词语']=proof['term']
    if thumbdir:
        path=thumbdir/(row['id']+'.png')
        if not path.exists():path=thumbdir/(row['id']+'.webp')
        if path.exists():
            with bpy.context.temp_override(id=coll):
                result=bpy.ops.ed.lib_id_load_custom_preview(filepath=str(path))
            assert 'FINISHED' in result,result

def board(scene,objects,title,index,subtitle,mode=False,columns=4,rows=4):
    """An orthographic tray. Background is a separate, non-selectable collection."""
    W,H=6.46,3.71
    layout=bpy.data.collections.new('00 · 展板与标签')
    layout.hide_select=True
    scene.collection.children.link(layout)
    v=[];f=[];mat=[]
    def plane(x,z,w,h,c=1,y=.31,d=.018):
        d=min(d,w*.5,h*.5)
        pos=len(v)
        if not d:corners=[(0,0),(w,0),(w,h),(0,h)]
        else:corners=[(0,d),(d,0),(w-d,0),(w,d),(w,h-d),(w-d,h),(d,h),(0,h-d)]
        for xx,zz in corners:v.append((x+xx,y+1.21,z+zz))
        f.append(tuple(range(pos,len(v))));mat.append(c)
    L=-W/2
    plane(-5,-3,10,6,0,.365,0)
    plane(L,-H/2,W,H,0,.35,.028)
    plane(L+.109,1.520,.084,.211,4,.31,.008)
    text_on(layout,L+.257,1.637,title,.174,3)
    text_on(layout,3.11,1.652,'ARCHIVE   /   16        +        '+index,.094,4,'RIGHT')
    text_on(layout,L+.266,1.486,subtitle,.065,5)
    text_on(layout,3.10,1.497,'BLENDER      /      COLLECTIONS',.061,5,'RIGHT')
    step=(W-.18)/columns
    line=3.148/rows
    target=bpy.data.collections.new('01 · 资产实例' if mode else '01 · 可编辑模型')
    scene.collection.children.link(target)
    for i,(row,coll,root,objs) in enumerate(objects):
        colcount=min(columns,len(objects)-columns*(i//columns))
        x=L+.105+((i%columns)+(columns-colcount)*.5)*step
        z=1.392-line*(i//columns+1)
        w=step-.034;h=line-.034
        plane(x,z,w,h,2,.324,.024)
        light_finish=row['finish'] in {'lunar','silver','moon','nickel','ice','ivory','lilac','candy','halo','floral','diamond'}
        plane(x,z+.151,w,h-.151,8 if light_finish else 1,.308,.021)
        # Registration marks at two opposing corners.
        for xx,zz,sign in ((x+.038,z+h-.038,1),(x+w-.038,z+.19,-1)):
            plane(xx if sign>0 else xx-.057,zz,.057,.005,7,.295,0)
            plane(xx if sign>0 else xx-.005,zz-.048 if sign>0 else zz,.005,.05,7,.295,0)
        plane(x+.040,z+.043,.015,.064,4 if row['evidence']!='待核' else 6,.294,0)
        text_on(layout,x+.079,z+.082,row['id'],.074,4 if row['evidence']!='待核' else 6)
        text_on(layout,x+.292,z+.081,row['name'],.082,3)
        text_on(layout,x+w-.046,z+.080,str(row['period']),.06,5,'RIGHT')
        mi,ma=bounds(objs)
        middle=(mi+ma)/2;extent=ma-mi
        ratio=min((w-.139)/extent.x,(h-.231)/extent.z)
        point=g.A((x+w/2,0,z+.151+(h-.151)*.5))
        assert extent.y*ratio/2<1.44,('depth',row['id'])
        if mode:
            ob=bpy.data.objects.new('◎ '+row['id']+' '+row['name'],None)
            ob.instance_type='COLLECTION';ob.instance_collection=coll
            ob.empty_display_size=.013
            ob.location=point-middle*ratio
            ob.scale=(ratio/root.scale.x,)*3
            target.objects.link(ob)
        else:
            target.children.link(coll)
            root.location=point-middle*ratio
            root.scale=(ratio,)*3
            coll.instance_offset=root.location
            root['展板缩放']=ratio
    mesh=bpy.data.meshes.new('分隔与底板')
    mesh.from_pydata(v,[],f)
    for m in paints:mesh.materials.append(m)
    mesh.polygons.foreach_set('material_index',mat)
    board=bpy.data.objects.new("装帧 · 隐藏 00 集合可移除",mesh)
    background(board);layout.objects.link(board)
    cam,lights=studio(scene,8,2400,1400)
    cam.location=(0,-12,0);aim(cam,(0,0,0))
    cam.data.ortho_scale=6.55
    cam.data.passepartout_alpha=1
    for ob in lights.objects:
        if ob.type=='LIGHT':
            ob.location*=4.67
            ob.data.energy*=20.4
            ob.data.size*=4.7;ob.data.size_y*=4.7
        ob.hide_select=True
    scene.view_settings.view_transform="AgX"
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.render.film_transparent=False
    scene['条目数']=len(objects)
    scene['用法']='切换场景浏览分组，切换 00 集合可隐藏标签。资产浏览器可拖出单件。'
    bpy.context.view_layer.update()


def make_group(group,records,skip,templates):
    trays=list(pages(records))
    for j,data in enumerate(trays):
        idx=CHAPTERS.index(group)+1
        label=f'{idx:02d}   {group}   /   {j+1:02d}'
        page=bpy.data.scenes.new(label)
        n=len(data)
        col=4 if n in (7,8,10,11,12) else min(3,n) if n!=4 else 2
        line=ceil(n/col)
        board(page,data,group,f'{j+1:02d}  /  {len(trays):02d}',f'{SLUGS[idx-1].upper()}      +      {len(records):02d}   MODELS',columns=col,rows=line)
        templates.append(page)

def save_book(rows,path,thumbdir=None,verify=False,hero=False,pic=None,project_uv=True):
    t=time.monotonic()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    live=bpy.context.scene
    live.name='00   展厅'
    art_resources()
    all_data=[];by_group=defaultdict(list)
    for row in rows:
        coll,root,objs=build(row)
        if project_uv:
            for h,o in objs:uv_project(o.data)
        live.collection.children.link(coll)
        all_data.append((row,coll,root,objs))
        by_group[row['group']].append(all_data[-1])
        if len(all_data)%10==0:print('MODELS',len(all_data),'sec',round(time.monotonic()-t,1),flush=True)
    bpy.context.view_layer.update()
    lookup=addresses(rows)
    for row,coll,root,objs in all_data:
        uid=row['id']
        key,page=lookup[uid]
        coll['分册']=key+'.blend'
        coll['场景']=f"{key[:2]}   {row['group']}   /   {page:02d}"
        mi,ma=bounds(objs)
        if min(ma-mi)<.0001:raise ValueError(row)
        root['原始包围盒']=tuple(float(n) for n in ma-mi)
        asset(coll,row,thumbdir)
    scenes=[]
    for group in CHAPTERS:
        if by_group[group]:make_group(group,by_group[group],0,scenes)
    if hero:
        chosen=['A002','A120','A022','A069','A125','B036','C002','C035','D010']
        if len(rows)<12:chosen=[a[0]['id'] for a in all_data][:9]
        filterids={p[0]['id']:p for p in all_data}
        showcase=[filterids[k] for k in chosen if k in filterids]
        if not showcase:showcase=all_data[:9]
        board(live,showcase,'武器陈列厅','2016',f'ARCHIVE   +   {len(all_data)}  MODELS',True,3,ceil(len(showcase)/3))
    for _,coll,root,objs in all_data:
        edit_origins(root,objs)
        live.collection.children.unlink(coll)
    bpy.context.window.scene=live if hero else scenes[0]
    if not hero:bpy.data.scenes.remove(live)
    screen_style()
    guide=bpy.data.texts.new('阅读说明.txt')
    guide.write('初代页游武器资料 · 原创静态模型\n\n'
        '通过顶部场景下拉菜单切换分组。00 展厅（若有）采用集合实例。其他分组页里的网格都可以直接编辑。\n'
        '在大纲里关闭每页的 00 集合即可隐藏展板。需要网格和选中轮廓时按 Shift+Alt+Z 或开启右上角的显示叠加层。\n'
        '按小键盘句号聚焦所选对象，按小键盘 / 隔离选择。按 Z 可以切换材质预览。\n'
        '每件道具的同名空物体是根节点。展板按格子缩放，选中根节点后 Alt+S 还原道具比例，Alt+G 回到原点。\n'
        '模型按视觉比例制作，未校准实物尺寸。每个主要部件为一张网格。编辑模式下将鼠标指向小零件，按 L 可选中连通部分。\n'
        '左右手、组合件和各部件都已设置独立旋转中心。集合已标记为资产，可在资产浏览器的当前文件中按编号或中文名搜索。\n'
        '图鉴和活动记录只用于识别条目。涂装、纹饰及特殊枪体为独立设计。\n')
    guide.write('\n当前文件编号与页码详见文本「分册与页码.txt」。\n')
    directory=bpy.data.texts.new('分册与页码.txt')
    directory.write('编号    模型名称    场景    分册文件    检索别名\n\n')
    for row,coll,root,objs in sorted(all_data,key=lambda v:v[0]['id']):
        directory.write("    ".join([row['id'],row['name'],coll['场景'],coll['分册'],' / '.join(synonyms(row))])+'\n')
    guide.write('\n'+'\n'.join(f"{row['id']}   {row['name']}   {row['group']}   {row['source']}" for row in rows))
    more=bpy.data.texts.new('别名与出处.txt')
    more.write('页面日期为一条公开资料的日期，并非首发日期。附加形态另列基础款的出处。\n\n')
    for row in rows:
        ref=evidence(row)
        more.write(f"{row['id']}   {row['name']}   {row['evidence']}   {row['note']}\n")
        if ref:
            more.write(f"    {ref['date']}  {ref['evidence']}   {ref['title']}\n    {ref['url']}\n")
            if ref['evidence'] in ('模式资料','形态资料'):
                more.write('    索引词    '+ref['term']+'\n')
            if original(row):
                more.write('    基础款    '+original(row)['date']+'    '+original(row)['url']+'\n')
            if synonyms(row):more.write('    检索名    '+' / '.join(synonyms(row))+'\n')
    notes=bpy.data.texts.new('收录口径.md')
    notes.write((ROOT/'catalog'/'README.md').read_text(encoding='utf-8')+'\n')
    notes.write((ROOT/'catalog'/'boundary.md').read_text(encoding='utf-8'))
    ofl=bpy.data.texts.new('OFL.txt');ofl.write((ROOT/'resources/OFL.txt').read_text())
    for sc in bpy.data.scenes:
        sc.render.filepath='//renders/'+sc.name
        sc.render.resolution_percentage=100
    path.parent.mkdir(exist_ok=True,parents=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=str(path),compress=True,check_existing=False)
    print('SAVED',path,len(rows),len(bpy.data.meshes),len(bpy.data.objects),round(path.stat().st_size/1e6,2),'MB',round(time.monotonic()-t,2),'sec',flush=True)
    if verify:
        bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=True)
        assets=[c for c in bpy.data.collections if c.asset_data]
        assert sorted(c.get('ID') for c in assets)==sorted(r['id'] for r in rows)
        assert all(any(o.type=='MESH' for o in c.objects) for c in assets)
        if thumbdir:assert all(c.preview and min(c.preview.image_size)>0 for c in assets)
        assert bpy.data.texts.get('分册与页码.txt')
        assert all(f.packed_file for f in bpy.data.fonts if f.name!='Bfont' and not f.filepath=='<builtin>')
        print('VERIFIED',len(assets),'assets',len(bpy.data.scenes),'scenes',sum(c.preview is not None and c.preview.image_size[0]>0 for c in assets),'thumbs',flush=True)
    if pic:
        bpy.context.scene.render.resolution_x=1650
        bpy.context.scene.render.resolution_y=965
        bpy.context.scene.cycles.samples=4
        bpy.context.scene.render.filepath=str(pic.resolve())
        bpy.ops.render.render(write_still=True)

def cat_file(path):
    txt='''# Blender Asset Catalog Definition File
VERSION 1

'''
    txt+=''.join(f'{CATALOGS[g]}:{i+1:02d} {g}:{g}\n' for i,g in enumerate(CHAPTERS))
    (path/'blender_assets.cats.txt').write_text(txt,encoding='utf-8')

def run():
    ap=argparse.ArgumentParser()
    ap.add_argument('--only',default='')
    ap.add_argument('--out',type=Path,default=ROOT/'library'/'Collection.blend')
    ap.add_argument('--thumbs',type=Path,default=ROOT/'renders')
    ap.add_argument('--picture',type=Path)
    ap.add_argument('--cover',action='store_true')
    ap.add_argument('--verify',action='store_true')
    ap.add_argument('--no-uv',action='store_true')
    args=ap.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    ids=args.only.split(',')
    rows=[r for r in read_rows() if not args.only or r['id'] in ids or r['group'] in ids]
    assert rows
    save_book(rows,args.out.resolve(),args.thumbs.resolve(),args.verify,args.cover,args.picture,not args.no_uv)
    cat_file(args.out.resolve().parent)

if __name__=="__main__":run()

