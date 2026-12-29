"""Render GLB takes on a headless, lit OpenGL stage. 24 fps, no audio."""
import sys,argparse,hashlib,json,os,subprocess,time,math
from pathlib import Path
from ledger import ROOT,table
from screen.render import Renderer
from screen.take import Clip,Draw
from screen.direct import plan
from profiles import get

def sha(path):
    with path.open('rb') as src:return hashlib.file_digest(src,'sha256').hexdigest()
def verify(movie,width,height,count):
    data=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(movie)]))
    s,=data['streams']
    assert s['codec_name']=='h264' and s['pix_fmt']=='yuv420p'
    assert (s['width'],s['height'])==(width,height)
    assert s['avg_frame_rate']=='24/1' and int(s['nb_frames'])==count
    assert abs(float(s['duration'])-count/24)<.005
def select(records,only):
    if not only:return list(records)
    chosen={}
    for key in only.split(','):
        more=[i for i in records if i.startswith(key)]
        assert more,key
        chosen.update(dict.fromkeys(more))
    return list(chosen)
def record(render,item,mode,args,ordinal):
    code=item['id']
    source=ROOT/item['glb']
    begin=time.monotonic();cpu=time.process_time()
    if mode=='skills':key=get()['strains'][code]['ability']
    else:key='Preview'
    name=code+'.mp4'
    movie=args.out/name;report=args.reports/(code+'.json')
    if args.resume and movie.exists() and report.exists():
        r=json.loads(report.read_text())
        if (r['glb_sha256']==item['sha256_glb'] and r['width']==args.width and r['height']==args.height
              and r['key']==key and r['samples']==args.samples and sha(movie)==r['sha256_video']):
            verify(movie,args.width,args.height,r['frames'])
            return
    assert sha(source)==item['sha256_glb']
    if mode=='prop':
        from screen.prop import PropClip,prop_plan
        clip=PropClip(source);draw=Draw(clip)
        cameras=prop_plan(draw,render.ratio)
    else:
        clip=Clip(source);draw=Draw(clip)
        cameras=plan(draw,render.ratio)
    render.load(draw)
    start,end=clip.span[key]
    part=args.out/('.'+name)
    cmd=['ffmpeg','-nostdin','-hide_banner','-v','error','-y','-threads','1',
         '-f','rawvideo','-pixel_format','rgb24','-video_size',str(args.width)+'x'+str(args.height),
         '-framerate','24','-i','pipe:0','-vf','vflip,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p',
         '-filter_threads','1','-an','-c:v','libx264','-preset','veryfast','-crf','15','-threads','1',
         '-g','24','-bf','2','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',
         '-metadata','title=Archive 16 · '+code+' · '+key,'-movflags','+faststart',str(part)]
    encoder=subprocess.Popen(cmd,stdin=subprocess.PIPE)
    print('GL_BEGIN',ordinal,code,key,start+1,end,args.width,args.samples,flush=True)
    raw=hashlib.sha256();distinct=set()
    try:
        for i in range(start,end):
            buf=render.draw(i,cameras[i],stage=mode!='prop')
            assert len(buf)==args.width*args.height*3
            raw.update(buf)
            distinct.add(hashlib.sha256(buf).digest())
            encoder.stdin.write(buf)
            if (i-start+1)%120==0:
                print('GL_FRAME',code,i+1,'/',end,round(time.monotonic()-begin,1),flush=True)
    finally:
        encoder.stdin.close();returncode=encoder.wait()
    if returncode:raise RuntimeError(('ffmpeg',returncode,code))
    assert len(distinct)>=(end-start)*.5,(code,len(distinct),end-start)
    verify(part,args.width,args.height,end-start)
    os.replace(part,movie)
    doc=dict(id=code,role=item['rig'],key=key,width=args.width,height=args.height,
          first=start+1,last=end,frames=end-start,fps=24,samples=args.samples,
          distinct=len(distinct),bytes=movie.stat().st_size,glb_sha256=item['sha256_glb'],
          sha256_frames=raw.hexdigest(),sha256_video=sha(movie))
    report.write_text(json.dumps(doc,ensure_ascii=False))
    print('GL_OK',ordinal,code,doc['frames'],'distinct',doc['distinct'],'wall',round(time.monotonic()-begin,3),
          'cpu',round(time.process_time()-cpu,3),'bytes',doc['bytes'],flush=True)
    render.clean()

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('mode',choices=['skills','full','prop'])
    ap.add_argument('--width',type=int,default=960)
    ap.add_argument('--height',type=int,default=720)
    ap.add_argument('--samples',type=int,default=4)
    ap.add_argument('--only',default='');ap.add_argument('--resume',action='store_true')
    ap.add_argument('--edition',type=Path)
    ap.add_argument('--arms',type=Path)
    ap.add_argument('--out',type=Path,required=True);ap.add_argument('--reports',type=Path,required=True)
    args=ap.parse_args()
    for d in (args.out,args.reports):d.mkdir(parents=True,exist_ok=True)
    from revision_set import performances
    if args.arms:
        from arm_updates import arm_rows,reports,local
        assert args.mode in ('prop','full') and not args.edition
        data=reports(args.arms)
        rows={r['id']:r for r in arm_rows(args.arms,data)}
        if args.mode=='prop':
            for key,row in rows.items():
                part=data[key]['files']['actionglb']
                row.update(glb=local(args.arms/part['path']),sha256_glb=part['sha256'],rig=key)
    else:
        assert args.mode!='prop'
        rows={r['id']:r for r in performances(args.edition,subset=bool(args.edition)) if args.mode=='full' or r['id'].startswith('V')}
    take=select(rows,args.only)
    r=Renderer(args.width,args.height,args.samples)
    t=time.monotonic()
    print('OPENGL',r.ctx.info['GL_RENDERER'],len(take),'scenes',flush=True)
    try:
        for i,code in enumerate(take,1):record(r,rows[code],args.mode,args,f'{i}/{len(take)}')
    finally:r.release()
    print('PLAYBACK_DONE',len(take),round(time.monotonic()-t,2),flush=True)
if __name__=='__main__':main()
