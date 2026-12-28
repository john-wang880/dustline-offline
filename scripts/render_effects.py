"""Render stills or frame ranges from the saved, self-contained effect files."""
from pathlib import Path
import sys, argparse, hashlib, os, time
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ledger import ROOT, read_rows, chap

def sha(f):
    with f.open('rb') as handle:return hashlib.file_digest(handle,'sha256').hexdigest()

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--scenes',type=Path,default=ROOT/'action')
    ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--only',default='')
    ap.add_argument('--width',type=int,default=1440)
    ap.add_argument('--samples',type=int,default=12)
    ap.add_argument('--frames',default='17',help='17 or a start-end inclusive range such as 1-48')
    ap.add_argument('--resume',action='store_true')
    ap.add_argument('--denoise',action='store_true')
    ap.add_argument('--threads',type=int,default=0)
    args=ap.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    base=args.scenes.resolve();target=args.out.resolve()
    target.mkdir(exist_ok=True,parents=True)
    by_id={r['id']:r for r in read_rows()}
    select=args.only.split(',') if args.only else list(by_id)
    keyfr=args.frames.split('-')
    frames=list(range(int(keyfr[0]),int(keyfr[-1])+1))
    assert frames and 1<=min(frames)<=max(frames)<=48
    begin=time.monotonic();count=0
    for uid in select:
        row=by_id[uid]
        path=base/chap(row['group'])/(uid+' FX.blend')
        if not path.is_file():raise FileNotFoundError(path)
        def framefile(i):return target/(uid+'.png' if frames==[17] else f'{uid}-{i:03d}.png')
        files=[(i,framefile(i)) for i in frames]
        if args.resume:files=[(i,f) for i,f in files if not f.exists() or f.stat().st_mtime<path.stat().st_mtime]
        if not files:continue
        bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
        scene=bpy.context.scene
        assert scene['模型编号']==uid and scene.camera and not list(bpy.data.libraries)
        scene.render.resolution_x=args.width
        scene.render.resolution_y=round(args.width*9/16)
        scene.render.resolution_percentage=100
        scene.render.image_settings.color_mode='RGB'
        scene.render.use_persistent_data=len(files)>1
        if args.threads:
            scene.render.threads_mode='FIXED';scene.render.threads=args.threads
        scene.cycles.use_denoising=args.denoise
        scene.cycles.samples=args.samples
        scene.render.image_settings.compression=18
        digest=sha(path)
        for i,dst in files:
            partial=dst.with_name('.'+dst.name)
            scene.frame_set(i)
            scene.render.filepath=str(partial)
            bpy.ops.render.render(write_still=True)
            assert partial.stat().st_size>4096
            os.replace(partial,dst)
            print('EFFECT_FRAME',uid,digest,i,sha(dst),flush=True)
            count+=1
    print('RENDER_EFFECTS_DONE',count,round(time.monotonic()-begin,2),flush=True)

if __name__=='__main__':main()
