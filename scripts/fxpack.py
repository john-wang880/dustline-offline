"""Check actual Blender renders against the animated scenes and make WebP covers."""
import argparse,csv,hashlib,re
from pathlib import Path
from PIL import Image,ImageStat
from ledger import ROOT,table,read_rows,chap
from previews import thumb

def sha(f):
    with f.open('rb') as stream:return hashlib.file_digest(stream,'sha256').hexdigest()

def parse_logs(logs):
    entries=set()
    for f in logs:
        with f.open(encoding='utf-8',errors='replace') as stream:
            for line in stream:
                match=re.search(r'EFFECT_FRAME\s+(\w\d{3})\s+([0-9a-f]{64})\s+(\d+)\s+([0-9a-f]{64})',line)
                if match:entries.add(match.groups())
    assert entries,logs
    return entries

def verify_frame(file,path,key,logs,w,h):
    image_hash=sha(file)
    blend_hash=sha(path)
    uid=path.name[:4]
    assert (uid,blend_hash,str(key),image_hash) in logs, ('unmatched Blender log',uid,key)
    with Image.open(file) as im:
        assert im.mode=='RGB' and im.size==(w,h),(file,im.mode,im.size)
        assert max(ImageStat.Stat(im).stddev)>8,('flat frame',file)
    return image_hash,blend_hash

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('source',type=Path)
    p.add_argument('logs',type=Path,nargs='+')
    p.add_argument('--scenes',type=Path,default=ROOT/'action')
    p.add_argument('--out',type=Path,default=ROOT/'effects')
    p.add_argument('--report',type=Path,default=ROOT/'catalog'/'effect_renders.csv')
    p.add_argument('--resume',action='store_true')
    p.add_argument('--only',default='')
    p.add_argument('--width',type=int,default=1440)
    p.add_argument('--size',type=int,default=960)
    p.add_argument('--quality',type=int,default=91)
    a=p.parse_args()
    logs=parse_logs(a.logs)
    refs={o['id']:o for o in table('action.csv')}
    fx={o['编号']:o for o in table('fx.csv')}
    a.out.mkdir(parents=True,exist_ok=True)
    rows=[];seen=set()
    width=a.width;height=round(width*9/16)
    for r in read_rows():
        uid=r['id']
        if a.only and uid not in a.only.split(','):continue
        base=refs[uid]
        assert r['name']==base['name']==fx[uid]['名称']
        assert base['effect']==fx[uid]['特效名称']
        f=a.scenes/chap(r['group'])/base['file']
        file=a.source/(uid+'.png')
        key=int(base['peak'])
        digest,scene=verify_frame(file,f,key,logs,width,height)
        assert scene==base['sha256'],uid
        assert digest not in seen,uid
        seen.add(digest)
        dst=a.out/(uid+'.webp')
        if not a.resume or not dst.is_file() or dst.stat().st_mtime<file.stat().st_mtime:
            thumb(file,dst,a.size,a.quality)
        with Image.open(dst) as im:
            assert im.mode=='RGB' and im.size==(a.size,round(a.size*height/width))
            assert max(ImageStat.Stat(im).stddev)>7,uid
            w,h=im.size
        rows.append([uid,r['name'],base['effect'],key,width,height,w,h,scene,digest,sha(dst)])
        if len(rows)%25==0:print('VERIFIED_FX',len(rows),flush=True)
    assert len(rows)==(len(a.only.split(',')) if a.only else len(refs))
    with a.report.open('w',encoding='utf-8-sig',newline='') as out:
        writer=csv.writer(out,lineterminator='\n')
        writer.writerow('id name effect frame width height web_width web_height sha256_blend sha256_png sha256_webp'.split())
        writer.writerows(rows)
    print('EFFECT_PNG_OK',len(rows),'styles',len(set(r[2] for r in rows)),flush=True)
if __name__=='__main__':main()
