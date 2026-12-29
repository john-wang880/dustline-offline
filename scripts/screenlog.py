"""Probe every movie and correlate it with the source assets and render reports.

--decode checks a thumbnail of every encoded frame. Without --reports this
verifies a published ledger, so no pre-encode frames or render cache are needed.
"""
import argparse,csv,json,hashlib,os,re,subprocess
from pathlib import Path
from ledger import ROOT,read_rows,chap,table
from distribute import digest
from profiles import get

def verify(file,width,height,frames,decode):
    stream,=json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-of','json',str(file)]))['streams']
    assert (stream['codec_name'],stream['pix_fmt'],stream['width'],stream['height'])==('h264','yuv420p',width,height),file
    assert int(stream['nb_frames'])==frames and stream['avg_frame_rate']=='24/1',file
    assert abs(float(stream['duration'])-frames/24)<.002,file
    if decode:
        cmd=['ffmpeg','-nostdin','-loglevel','error','-xerror','-threads','1','-i',str(file),
             '-vf','scale=96:54:flags=area,format=gray','-filter_threads','1','-fps_mode','passthrough',
             '-an','-f','rawvideo','-threads','1','pipe:1']
        values=subprocess.check_output(cmd)
        pix=96*54
        assert len(values)==pix*frames,file
        seq=[values[k:k+pix] for k in range(0,len(values),pix)]
        # A held frame is possible. An empty movie or a lost subject is not.
        low=min(max(v)-min(v) for v in seq)
        assert low>=8 and len(set(seq))>=2,(file,low,len(set(seq)))
        if file.parent.name=='motion':assert seq[0]!=seq[16],file
    return file.stat().st_size

def expected(group,edition=None,arms=None):
    if arms:
        from arm_updates import reports
        if edition or group=='skills':raise ValueError('Select one source for the appropriate movie group')
        directory='actionglb' if group=='motion' else 'playback'
        for uid,r in reports(arms).items():
            glb=r['files'][directory]
            stop=48 if group=='motion' else r['held']['frames']
            yield uid,r['name'],arms/glb['path'],glb['sha256'],'Preview',1,stop
        return
    from revision_set import performances
    if edition and group=='motion':raise ValueError('Use a character movie group with --edition')
    if group=='motion':
        index={r['id']:r for r in read_rows()}
        for row in table('action.csv'):
            uid=row['id']
            path=ROOT/'action'/chap(index[uid]['group'])/row['file']
            yield uid,row['name'],path,row['sha256'],row['effect'],1,48
        return
    data={r['编号']:r['游戏资料词'] for r in table('actors.csv')}
    data.update({r['道具编号']:r['名称'] for r in table('equipped.csv')})
    skills=get()['strains']
    parts={(r['编号'],r['GLB动作名']):r for r in table('segments.csv')}
    for row in performances(edition,subset=bool(edition)):
        uid=row['id']
        if group=='skills':
            if uid not in skills:continue
            key=skills[uid]['ability'];part=parts[uid,key]
            first=int(part['起始帧']);last=int(part['结束帧'])
        else:
            key='Preview';first=1;last=int(row['frames'])
        yield uid,data[uid],ROOT/row['glb'],row['sha256_glb'],key,first,last

def report(path):
    with path.open(encoding='utf-8-sig') as file:return {r['id']:r for r in csv.DictReader(file)}

def check(args):
    group=args.group
    if args.edition:args.edition=args.edition.resolve(strict=True)
    if args.arms:args.arms=args.arms.resolve(strict=True)
    root=args.arms or args.edition or ROOT
    source=args.source or root/group
    target=args.out or root/'catalog'/(group+'.csv')
    cached=report(target) if target.exists() and (args.resume or not args.reports) else {}
    rows=[]
    all_movies=list(expected(group,args.edition,args.arms))
    if not args.arms:assert len(all_movies)==(8 if args.edition else {'cinema':295,'motion':334,'skills':8}[group])
    for uid,name,scene,original,key,first,last in all_movies:
        movie=source/(uid+'.mp4')
        info=args.reports/(uid+'.json') if args.reports else None
        if args.partial and (not movie.is_file() or info and not info.is_file()):continue
        assert digest(scene)==original,(uid,scene)
        count=last-first+1
        sha=digest(movie)
        if info:
            meta=json.loads(info.read_text())
            assert meta['id']==uid and meta['frames']==count and sha==meta['sha256_video'],uid
            if group=='motion' and not args.arms:
                assert meta['sha256_scene']==original and key==meta['effect'] and meta['name']==name
                seq=meta['reuse']
                assert len(seq)==count and seq[0]==seq[-1]==1 and seq[16]==17
                assert all(1<=m<=i+1 and seq[m-1]==m for i,m in enumerate(seq))
                distinct=meta['poses']
                assert distinct==len(set(seq))>=20,uid
            else:
                assert meta['glb_sha256']==original and meta['key']==key
                assert meta['first']==first and meta['last']==last and meta['fps']==24
                assert meta['bytes']==movie.stat().st_size
                distinct=meta['distinct']
                assert count*.5<=distinct<=count
        else:
            meta=cached[uid]
            assert meta['sha256']==sha,uid
            distinct=int(meta['distinct'])
        w=int(meta['width']);h=int(meta['height']);samples=int(meta['samples'])
        assert w>=320 and h>=180 and samples>=1
        assert re.fullmatch('[a-f0-9]{64}',meta['sha256_frames'])
        previous=cached.get(uid,{})
        reuse=args.resume and previous.get('sha256')==sha and previous.get('decoded')=='yes'
        decoded=reuse or args.decode
        size=movie.stat().st_size if reuse else verify(movie,w,h,count,args.decode)
        row=dict(id=uid,name=name,file=movie.name,source=scene.relative_to(ROOT).as_posix(),
                 clip=key,first=first,last=last,frames=count,fps=24,width=w,height=h,samples=samples,
                 distinct=distinct,bytes=size,sha256_source=original,sha256_frames=meta['sha256_frames'],
                 sha256=sha,decoded='yes' if decoded else 'no')
        if not info:assert all(meta[k]==str(v) for k,v in row.items() if k!='decoded'),uid
        rows.append(row)
        if len(rows)%25==0:print('CHECKPOINT',group,len(rows),uid,flush=True)
    if not rows:raise ValueError('No matching complete movies')
    assert len({r['sha256'] for r in rows})==len(rows)
    if not args.partial:assert len(rows)==len(all_movies)
    if args.reports:
        if args.partial and not args.out:raise ValueError('Use --out for intermediate files')
        target.parent.mkdir(exist_ok=True,parents=True)
        temp=target.with_suffix('.csv.tmp')
        with temp.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.DictWriter(f,list(rows[0]),lineterminator='\n');w.writeheader();w.writerows(rows)
        os.replace(temp,target)
    print('FILMS_OK',group,len(rows),'frames',sum(r['frames'] for r in rows),
           'bytes',sum(r['bytes'] for r in rows),'decoded',sum(r['decoded']=='yes' for r in rows),flush=True)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('group',choices=['motion','cinema','skills'])
    for k in ('reports','out','source','edition','arms'):p.add_argument('--'+k,type=Path)
    for k in ('partial','decode','resume'):p.add_argument('--'+k,action='store_true')
    check(p.parse_args())
