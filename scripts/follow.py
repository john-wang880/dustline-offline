"""Compact offline tracks for the WebGL action player.

Frame order matches GLB Preview. The only precomputed values are framing,
camera orientation and the position and colour of a flash on the hands.
All geometry and bone transforms are read from the actual file by the client.
"""
from pathlib import Path
import argparse,hashlib,base64,json,math,sys,os,time
import numpy as np
from ledger import ROOT,table
from screen.take import Draw,Clip
from screen.direct import plan
from distribute import digest
def track(source):
    clip=Clip(source)
    draw=Draw(clip)
    cams=plan(draw,4/3)
    values=[]
    for i,c in enumerate(cams):
        direction=c.direction()
        yaw=math.atan2(direction[0],direction[2])
        pitch=math.asin(direction[1])
        values.append([yaw,pitch,*c.center,c.height,*draw.light_sources[i]])
    channels=np.array(values,dtype=np.float64)
    assert channels.shape==(clip.length,13)
    short=np.rint(channels*2048.)
    assert np.isfinite(short).all() and np.abs(short).max()<32768,(source,np.abs(channels).max())
    return base64.b64encode(short.astype('<i2').tobytes()).decode('ascii')
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--edition',type=Path)
    ap.add_argument('--arms',type=Path)
    ap.add_argument('--only',default='')
    ap.add_argument('--resume',action='store_true')
    a=ap.parse_args()
    old=json.loads(a.out.read_text()) if a.resume and a.out.exists() else {}
    from revision_set import performances
    if a.arms:
        assert not a.edition
        from arm_updates import arm_rows
        rows=arm_rows(a.arms)
    else:rows=performances(a.edition,subset=bool(a.edition))
    a.out.parent.mkdir(parents=True,exist_ok=True)
    order='V008 V007 V001 V002 V003 V004 V005 V006 A002 C035 D010 P001 A117 A120'.split()
    rows.sort(key=lambda r:order.index(r['id']) if r['id'] in order else len(order))
    def save():
        part=a.out.with_suffix('.part')
        part.write_text(json.dumps(cache,ensure_ascii=False,indent=1)+'\n')
        os.replace(part,a.out)
    cache={}
    begin=time.monotonic()
    for row in rows:
        uid=row['id']
        if a.only and not any(uid.startswith(v) for v in a.only.split(',')):continue
        source=ROOT/row['glb']
        assert digest(source)==row['sha256_glb']
        if old.get(uid,{}).get('source')==row['sha256_glb']:
            entry=old[uid]
        else:
            entry={'source':row['sha256_glb'],'frames':track(source)}
        assert len(base64.b64decode(entry['frames']))==26*int(row['frames'])
        cache[uid]=entry
        if len(cache)%20==0 or len(cache)==8:
            save();print('TRACK',len(cache),uid,round(time.monotonic()-begin,2),flush=True)
    assert cache
    save()
    print('TRACK_OK',len(cache),a.out.stat().st_size,flush=True)
if __name__=='__main__':main()
