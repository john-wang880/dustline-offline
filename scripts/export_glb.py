"""Export the original editable hierarchy as individual portable, static GLB files.

Run from Blender, or from a Python environment with a matching bpy module.
This pass starts from the drafting space, without the gallery layout or lights.
"""
from pathlib import Path
import sys, time, argparse
sys.path.insert(0,str(Path(__file__).resolve().parent))
from shelf import ROOT, read_rows, build, bounds, edit_origins, uv_project
import bpy

def portable_materials(obs):
    """Retain PBR and emission. Shader-only woodgrain and bump stay in .blend."""
    for m in {m for _,ob in obs for m in ob.data.materials}:
        node = m.node_tree.nodes.get('Principled BSDF')
        if not node:
            raise RuntimeError(m.name)
        for channel in ('Base Color','Normal'):
            port = node.inputs[channel]
            for link in list(port.links):
                m.node_tree.links.remove(link)
        node.inputs['Base Color'].default_value=m.diffuse_color

def deliver(row,output):
    scene=bpy.context.scene
    coll,root,objects=build(row)
    scene.collection.children.link(coll)
    bpy.context.view_layer.update()
    lo,hi=bounds(objects)
    root['原始包围盒']=tuple(float(x) for x in hi-lo)
    root['axis']='glTF +X forward, +Y up'
    root['款式说明']='视觉比例，静态外观道具'
    for _,ob in objects:
        uv_project(ob.data)
    edit_origins(root,objects)
    portable_materials(objects)
    bpy.context.view_layer.update()
    target=output/(row['id']+'.glb')
    pending=target.with_name('.'+target.stem+'.tmp.glb')
    state=bpy.ops.export_scene.gltf(
        filepath=str(pending),check_existing=False,export_format='GLB',
        export_yup=True,export_extras=True,export_texcoords=True,
        export_normals=True,export_materials='EXPORT',export_animations=False,
        export_cameras=False,export_lights=False,export_skins=False,
        export_morph=False,export_apply=False,use_active_scene=True)
    if 'FINISHED' not in state or pending.stat().st_size<1024:
        raise RuntimeError(target)
    pending.replace(target)
    n=len(objects)
    meshes=[ob.data for _,ob in objects]
    for ob in list(coll.objects):
        bpy.data.objects.remove(ob,do_unlink=True)
    bpy.data.collections.remove(coll)
    for mesh in meshes:
        if not mesh.users:
            bpy.data.meshes.remove(mesh)
    return n,target.stat().st_size

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=ROOT/'glb')
    p.add_argument('--only',default='',help='ID, ID prefix or group, comma separated')
    p.add_argument('--resume',action='store_true')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    out=args.out.resolve()
    out.mkdir(parents=True,exist_ok=True)
    sel=set(filter(None,args.only.split(',')))
    rows=[r for r in read_rows() if not sel or r['group'] in sel or any(r['id'].startswith(k) for k in sel)]
    assert rows,'No matches found'
    bpy.ops.wm.read_factory_settings(use_empty=True)
    t=time.monotonic()
    total=0
    for i,row in enumerate(rows,1):
        dest=out/(row['id']+'.glb')
        if args.resume and dest.is_file():
            total+=dest.stat().st_size
            continue
        parts,size=deliver(row,out)
        total+=size
        print('GLB',row['id'],row['name'],parts,'parts',size,'bytes',f'{i}/{len(rows)}',flush=True)
    print('EXPORTED',len(rows),'GLBs',round(total/1e6,2),'MB in',round(time.monotonic()-t,2),'sec',flush=True)
if __name__=='__main__':main()
