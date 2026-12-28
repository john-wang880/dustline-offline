"""Render the posed 3D geometry in each action file, then encode silent H.264."""
from pathlib import Path
import argparse, csv, json, sys, subprocess, tempfile, os, time, hashlib
import bpy
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ledger import ROOT,read_rows,table,chap
from render_effects import sha

def pose(scene):
    # A still pose may be held over several frames. Matching transforms and
    # evaluated light powers can share an actual rendered frame.
    parts=[]
    for o in scene.objects:
        if o.type=='MESH' and o.scale.length==0:continue
        energy=o.data.energy if o.type=='LIGHT' else None
        if energy==0:continue
        parts.append((o.name,energy,tuple(v for row in o.matrix_world for v in row)))
    return tuple(parts)

def check_video(p,width,height,count=48):
    probe=['ffprobe','-v','error','-show_streams','-of','json',str(p)]
    stream,=json.loads(subprocess.check_output(probe))['streams']
    assert stream['codec_name']=='h264' and stream['pix_fmt']=='yuv420p'
    assert (stream['width'],stream['height'])==(width,height)
    assert int(stream['nb_frames'])==count and stream['avg_frame_rate']=='24/1'
    assert abs(float(stream['duration'])-count/24)<.002

def encode(tmp,output,width,height):
    part=output.with_name('.'+output.name)
    cmd=['ffmpeg','-v','error','-y','-framerate','24','-start_number','1',
         '-i',str(tmp/'%03d.png'),'-frames:v','48','-an','-pix_fmt','yuv420p',
         '-c:v','libx264','-crf','15','-preset','medium','-threads','2',
         '-movflags','+faststart',str(part)]
    subprocess.run(cmd,check=True)
    check_video(part,width,height)
    os.replace(part,output)

def render(uid,path,output,width,samples,threads,temp):
    height=width*9//16
    bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
    sc=bpy.context.scene
    assert sc['模型编号']==uid and sc.frame_end==48 and sc.frame_start==1
    assert not sc.render.use_motion_blur and not sc.cycles.use_animated_seed
    assert not list(bpy.data.libraries) and sc.render.fps==24
    sc.render.resolution_x=width
    sc.render.resolution_y=height
    sc.render.resolution_percentage=100
    sc.render.image_settings.color_mode='RGB'
    sc.render.image_settings.compression=12
    sc.render.use_persistent_data=True
    sc.render.threads_mode='FIXED';sc.render.threads=threads
    sc.cycles.use_denoising=True
    sc.cycles.samples=samples
    cached={};map_to=[]
    with tempfile.TemporaryDirectory(dir=temp) as folder:
        td=Path(folder)
        for f in range(1,49):
            sc.frame_set(f)
            key=pose(sc)
            file=td/f'{f:03d}.png'
            if key in cached:
                os.link(td/f'{cached[key]:03d}.png',file)
            else:
                sc.render.filepath=str(file)
                bpy.ops.render.render(write_still=True)
                assert file.stat().st_size>4096
                cached[key]=f
            map_to.append(cached[key])
        assert len(set(map_to))>=20 and map_to[0]==map_to[-1],(uid,map_to)
        frameproof=[sha(td/f'{f:03d}.png') for f in range(1,49)]
        assert frameproof[0]==frameproof[-1] and frameproof[0]!=frameproof[16]
        encode(td,output,width,height)
        return map_to,hashlib.sha256(''.join(frameproof).encode()).hexdigest()

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out',type=Path,default=ROOT/'motion')
    ap.add_argument('--scenes',type=Path,default=ROOT/'action')
    ap.add_argument('--logs',type=Path,required=True)
    ap.add_argument('--width',type=int,default=768)
    ap.add_argument('--samples',type=int,default=3)
    ap.add_argument('--threads',type=int,default=4)
    ap.add_argument('--only',default='')
    ap.add_argument('--first',default='')
    ap.add_argument('--resume',action='store_true')
    a=ap.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    width=a.width
    assert not width%32 and a.samples>=1
    a.out=a.out.resolve()
    a.out.mkdir(exist_ok=True,parents=True)
    a.logs=a.logs.resolve()
    a.logs.mkdir(exist_ok=True,parents=True)
    profiles={r['id']:r for r in table('action.csv')}
    rows={r['id']:r for r in read_rows()}
    select=a.only.split(',') if a.only else list(rows)
    order=list(dict.fromkeys((a.first.split(',') if a.first else [])+select))
    begin=time.monotonic()
    for i,k in enumerate(order):
        started=time.monotonic()
        base=profiles[k];row=rows[k]
        path=a.scenes.resolve()/chap(row['group'])/base['file']
        vid=a.out/(k+'.mp4')
        rec=a.logs/(k+'.json')
        digest=sha(path)
        assert digest==base['sha256']
        if a.resume and vid.exists() and rec.exists():
            prev=json.loads(rec.read_text())
            if prev['sha256_scene']==digest and prev['sha256_video']==sha(vid) and prev['width']==a.width and prev['samples']>=a.samples:
                check_video(vid,width,width*9//16)
                continue
        poses,proof=render(k,path,vid,a.width,a.samples,a.threads,a.logs)
        record=dict(id=k,name=row['name'],effect=base['effect'],width=width,height=width*9//16,
              samples=a.samples,frames=len(poses),poses=len(set(poses)),sha256_scene=digest,
              sha256_frames=proof,sha256_video=sha(vid),reuse=poses)
        part=rec.with_suffix('.partial')
        part.write_text(json.dumps(record,ensure_ascii=False))
        os.replace(part,rec)
        print('MOTION_OK',k,i+1,'poses',len(set(poses)),'seconds',round(time.monotonic()-started,2),
              'total',round(time.monotonic()-begin,2),flush=True)
    print('MOTION_DONE',len(order),flush=True)
if __name__=='__main__':main()
