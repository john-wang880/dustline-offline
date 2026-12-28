"""Render selected static pages directly from a saved Blender archive."""
import bpy,sys,argparse
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]

def run():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('file',type=Path)
    p.add_argument('--pages',default='00',help='00 for the cover, or comma-separated asset IDs')
    p.add_argument('--out',type=Path,default=ROOT/'.local/boards')
    p.add_argument('--samples',type=int,default=14)
    p.add_argument('--width',type=int,default=2400)
    p.add_argument('--denoise',action='store_true')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:])
    out=args.out.resolve()
    out.mkdir(exist_ok=True,parents=True)
    bpy.ops.wm.open_mainfile(filepath=str(args.file.resolve()),load_ui=False)
    by_id={c.get('ID'):c.get('场景') for c in bpy.data.collections if c.asset_data}
    listing={}
    for uid in args.pages.split(','):
        name='00   展厅' if uid=='00' else by_id[uid]
        assert name in bpy.data.scenes,(uid,name)
        listing.setdefault(name,uid)
    for name,key in listing.items():
        scene=bpy.data.scenes[name]
        bpy.context.window.scene=scene
        bpy.context.view_layer.update()
        assert scene.camera and scene['条目数']>0
        scale=args.width/scene.render.resolution_x
        scene.render.resolution_y=round(scale*scene.render.resolution_y)
        scene.render.resolution_x=args.width
        scene.render.resolution_percentage=100
        scene.cycles.samples=args.samples
        scene.cycles.use_denoising=args.denoise
        scene.render.image_settings.file_format='PNG'
        scene.render.image_settings.color_mode='RGB'
        output=out/(key+'.png')
        scene.render.filepath=str(output)
        bpy.ops.render.render(write_still=True,scene=scene.name)
        print('RENDERED',name,scene['条目数'],output.stat().st_size,flush=True)

if __name__=='__main__':run()
