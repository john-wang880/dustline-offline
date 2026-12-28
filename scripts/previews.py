"""Create compact transparent catalogue covers from locally rendered stills.

Requires ImageMagick 7 and Pillow. PNGs are checked before conversion.
"""
from pathlib import Path
import argparse, os, subprocess, csv, hashlib
from PIL import Image
from ledger import read_rows, ROOT

def check(path):
    with Image.open(path) as img:
        assert img.mode=='RGBA',(path,img.mode)
        opaque=img.getchannel('A')
        x,y,a,b=opaque.getbbox()
        edge=min(x,y,img.width-a,img.height-b)
        assert edge>=2,(path,'possible clipping',edge)
        assert opaque.getextrema()==(0,255),path
        extent=max((a-x)/img.width,(b-y)/img.height)
        assert extent>.45,(path,'under-filled',extent)
        return img.width,img.height,edge,round(extent,4)

def thumb(path,target,size,quality):
    cmd=['magick',str(path),'-strip','-filter','Lanczos','-thumbnail',f'{size}x{size}>',
         '-quality',str(quality),'-define','webp:alpha-quality=100','-define','webp:method=4',str(target)]
    subprocess.run(cmd,env={**os.environ,'MAGICK_THREAD_LIMIT':'1'},check=True)

def main():
    p=argparse.ArgumentParser()
    p.add_argument('source',type=Path)
    p.add_argument('--out',type=Path,default=ROOT/'renders')
    p.add_argument('--only',default='')
    p.add_argument('--size',type=int,default=1000)
    p.add_argument('--quality',type=int,default=90)
    p.add_argument('--resume',action='store_true')
    p.add_argument('--report',type=Path)
    params=p.parse_args()
    out=params.out
    out.mkdir(parents=True,exist_ok=True)
    results=[]
    for row in sorted(read_rows(),key=lambda item:item['id']):
        uid=row['id']
        if params.only and not any(uid.startswith(s) or s==row['group'] for s in params.only.split(',')):continue
        src=params.source/(uid+'.png')
        dst=out/(uid+'.webp')
        w,h,m,e=check(src)
        if not params.resume or not dst.is_file() or dst.stat().st_mtime<src.stat().st_mtime:
            thumb(src,dst,params.size,params.quality)
        a,b,edge,fill=check(dst)
        assert abs(a/b-w/h)<.02,uid
        results.append((uid,row['name'],w,h,m,e,a,b,hashlib.sha256(src.read_bytes()).hexdigest()))
        if len(results)%20==0:print('PREVIEWS',len(results),flush=True)
    if params.report:
        with params.report.open('w',encoding='utf-8-sig',newline='') as f:
            report=csv.writer(f,lineterminator='\n')
            report.writerow(['id','name','width','height','edge_px','fill','thumb_w','thumb_h','sha256_png'])
            report.writerows(results)
    assert results
    print('PREVIEWS_OK',len(results),'minimum border',min(v[4] for v in results),flush=True)
if __name__=='__main__':main()
