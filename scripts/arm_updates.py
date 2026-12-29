"""Read the current prop studies, keeping each model, clip table and camera set together."""
from pathlib import Path
import argparse, json, base64, re
from ledger import ROOT, table
from distribute import digest, check_zip

FILES={'studio':'blend','action':'blend','equipped':'blend','foreground':'blend',
       'glb':'glb','actionglb':'glb','playback':'glb','foreglb':'glb','stills':'png','effects':'png'}

def read(source):
    return json.loads(source.read_text(encoding='utf-8'))

def local(path):
    return path.resolve(strict=True).relative_to(ROOT).as_posix()

def reports(folder,only=None,verify=False):
    if not folder:return {}
    folder=Path(folder).resolve(strict=True)
    folder.relative_to(ROOT)
    found={}
    for path in sorted((folder/'reports').glob('*.json')):
        uid=path.stem
        if not re.fullmatch('[A-F][0-9]{3}',uid):continue
        if only and uid not in only:continue
        r=read(path)
        h=r['held']
        assert uid==r['id']==h['id']==r['foreglb']['id'],uid
        assert r['edition']==2 and set(r['files'])==set(FILES),uid
        assert h['operator']==r['foreglb']['rig'],uid
        assert h['frames']==r['foreglb']['frames']==r['foreground']['camera_samples']//2,uid
        assert h['armature']==h['skin_bones']==r['foreglb']['joints']==55,uid
        assert h['frames']*2==r['foreglb']['camera_frames'] and r['foreglb']['pose_delta']==0,uid
        assert len(h['segments'])==r['foreglb']['takes']==h['clips']-1,uid
        assert r['files']['playback']['sha256']==r['foreglb']['source_sha256'],uid
        assert r['files']['foreglb']['sha256']==r['foreglb']['sha256'],uid
        for key,part in r['files'].items():
            assert part['path']==key+'/'+uid+'.'+FILES[key],(key,uid)
            source=folder/part['path']
            assert source.resolve(strict=True).is_relative_to(folder)
            assert source.stat().st_size==part['bytes'],source
            if verify:assert digest(source)==part['sha256'],source
        found[uid]=r
    assert found and (not only or set(found)==set(only)),(folder,only)
    return found

def arm_rows(folder,data=None):
    data=reports(folder) if data is None else data
    rows=[]
    for row in table('performances.csv'):
        uid=row['id']
        if uid not in data:continue
        r=data[uid]; h=r['held']
        assert row['rig']==h['operator'] and row['group']=='持械'
        assert int(row['bones'])==h['armature'] and int(row['segments'])==h['clips']-1
        row['frames']=str(h['frames'])
        row['skins']=str(h['meshes'])
        for key,file in [('blend','equipped'),('glb','playback')]:
            part=r['files'][file]
            row[key]=local(folder/part['path'])
            row[key+'_bytes']=str(part['bytes'])
            row['sha256_'+key]=part['sha256']
        rows.append(row)
    assert len(rows)==len(data)
    return rows

def segments(data,all_rows=False):
    """Validate stable clip keys and assemble the actual frame offsets of the new take."""
    order={uid:0 for uid in data}
    length={uid:0 for uid in data}
    result=[]
    for row in table('segments.csv'):
        uid=row['编号']
        if uid not in data:
            if all_rows:result.append(row)
            continue
        seg=data[uid]['held']['segments'][order[uid]]
        a,b=seg['start'],seg['end']
        assert row['GLB动作名']==seg['key'] and length[uid]+1==a<=b,(uid,seg)
        assert abs(seg['seconds']*24-(b-a))<=.50001,(uid,seg)
        row.update({'动作名称':seg['title'],'起始帧':str(a),'结束帧':str(b),
                    '帧数':str(b-a+1),'关键帧跨度秒':str(round((b-a)/24,4))})
        order[uid]+=1
        length[uid]=b
        result.append(row)
    for uid,n in length.items():assert n==data[uid]['held']['frames'],uid
    return result

def equipped(folder,data,all_rows=False):
    result=[]
    for row in table('equipped.csv'):
        uid=row['道具编号']
        if uid in data:
            h=data[uid]['held']
            assert row['角色编号']==h['operator'] and row['名称']==h['name']
            row.update({'动作顺序':' / '.join(t['title'] for t in h['segments']),
                        '总帧数':str(h['frames']),'预览秒':str(round(h['frames']/24,3)),
                        'Blender工程':local(folder/'equipped'/(uid+'.blend')),
                        '动画GLB':local(folder/'playback'/(uid+'.glb'))})
        elif not all_rows:continue
        result.append(row)
    assert all_rows or len(result)==len(data)
    return result

def cameras(folder,data):
    cat=folder/'catalog'
    optics=read(cat/'lenses.json')
    tracks=read(cat/'follow.json')
    for uid,r in data.items():
        h=r['held']
        assert len(optics[uid]['lenses'])==h['cameras'] and optics[uid]['reference']==h['preview']
        assert tracks[uid]['source']==r['files']['playback']['sha256']
        assert len(base64.b64decode(tracks[uid]['frames'],validate=True))==26*h['frames']
    return tuple({u:source[u] for u in data} for source in (optics,tracks))

def make(folder,thumbs,skip_cameras):
    from revision_set import dump_csv
    data=reports(folder,verify=True)
    cat=folder/'catalog'
    cat.mkdir(parents=True,exist_ok=True)
    listing=[]; meta=[]; front=[]
    for uid,r in data.items():
        h=r['held']; s=r['static']; e=r['fx']
        listing.append({'编号':uid,'游戏资料词':r['name'],'本版工艺':s['work'],
                       '静态网格':s['meshes'],'三角面':s['triangles'],'独立发光对象':e['effects'],
                       '活动结构':e['moving'],'角色编号':h['operator'],'全身与前景的帧数':h['frames'],
                       '分段数':len(h['segments']),'摄影机样本':r['foreglb']['camera_frames'],
                       '前景姿态误差':r['foreglb']['pose_delta'],'资料链接':r['source']})
        for key in FILES:
            part=r['files'][key]
            meta.append({'id':uid,'asset':key,**part})
        # Optics overrides are nested records and live in the per-item report.
        # Keep the tabular mesh ledger uniform for calibrated and standard assets.
        clip={k:v for k,v in r['foreglb'].items() if k!='framing'}
        front.append({**clip,'path':local(folder/clip['path'])})
        if thumbs:
            from previews import check,thumb
            for key,out in [('stills','renders'),('effects','flashes')]:
                src=folder/r['files'][key]['path']
                dest=folder/out/(uid+'.webp')
                dest.parent.mkdir(exist_ok=True)
                w,ht,edge,fill=check(src)
                if not dest.is_file() or src.stat().st_mtime>dest.stat().st_mtime:
                    thumb(src,dest,1120,91)
                x,y,_,_=check(dest)
                assert max(w,ht)>=1440 and abs(x/y-w/ht)<.02,uid
    if not skip_cameras:cameras(folder,data)
    for name,rows in [('segments',segments(data)),('equipped',equipped(folder,data)),
                      ('performances',arm_rows(folder,data)),('inventory',listing),
                      ('files',meta),('foreglb',front)]:dump_csv(cat/(name+'.csv'),rows)
    print('ARM_EDITION_OK',len(listing),'models',len(meta),'files',
          sum(v['全身与前景的帧数'] for v in listing),'frames',
          sum(v['分段数'] for v in listing),'clips',flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('folder',type=Path)
    p.add_argument('--thumbs',action='store_true')
    p.add_argument('--skip-cameras',action='store_true')
    a=p.parse_args()
    make(a.folder.resolve(),a.thumbs,a.skip_cameras)
