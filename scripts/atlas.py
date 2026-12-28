"""Typeset Blender renders as labelled high-resolution model plates.

Example: python3 scripts/atlas.py --source renders --out .local/posters
The source can be a workshop PNG folder or the project's compact WebP folder.
"""
import argparse, math, os, subprocess, tempfile
from pathlib import Path
from reportlab.pdfgen.canvas import Canvas
from reportlab.pdfbase.pdfmetrics import stringWidth
from reportlab.lib.utils import ImageReader
from reportlab.lib.colors import HexColor
from ledger import ROOT, read_rows, CHAPTERS
from folio import fonts, MONO, B, R

HIGHLIGHTS = [
 'A002','A012','A001','A022',
 'A033','A034','A069','A120',
 'A113','A097','A125','B036',
 'C002','C035','D001','D010'
]
FX_HIGHLIGHTS = [
 'A002','A069','A117',
 'A113','A120','A097',
 'B036','A125','C002',
 'C035','D010','D016'
]
BG='#101923'
PAPER='#F0F5F2'
QUIET='#BBCBD3'
TEAL='#7AE3CB'
GOLD='#FFD183'
RULE='#384858'
COLORS=[TEAL,'#9FCEED','#F3C480','#AABEF6','#F0B39B','#AAE1CB','#E4BCFF','#FFB09B',GOLD,'#A9C9FA',TEAL,'#CFB6FD']

def plate(args,folder,which,items,cols):
    fx=which.startswith('Effects')
    feature=which in ('Highlights','Effects')
    main=which=='Weapons'
    cw=(1216 if fx else 1100) if feature else 780
    ch=(790 if fx else 665) if feature else (516 if fx else 416)
    gap=20 if feature else 14
    m=76 if feature else 85
    rows=math.ceil(len(items)/cols)
    top=320 if feature else 374
    foot=115 if feature else 125
    width=m*2+cols*cw+(cols-1)*gap
    height=top+rows*ch+(rows-1)*gap+foot
    group='精选武器' if feature else '常规武器' if main else '模式装备与附加形态'
    if fx:group='原创特效展示' if feature else '特效分镜'
    panel=folder/'sheet.pdf'
    c=Canvas(str(panel),pagesize=(width,height),pageCompression=1,invariant=1,
             initialFontName=R,initialFontSize=10)
    def text(x,y,label,size,font=B,col=PAPER,align='left',limit=0):
        if limit:
            size=min(size,size*limit/stringWidth(label,font,size))
        c.setFont(font,size)
        c.setFillColor(HexColor(col))
        getattr(c,{'left':'drawString','center':'drawCentredString','right':'drawRightString'}[align])(x,height-y,label)
        return stringWidth(label,font,size)
    def rect(x,y,w,h,color):
        c.setFillColor(HexColor(color))
        c.rect(x,height-y-h,w,h,stroke=0,fill=1)
    def art(x,y,item):
        uid=item['id']
        path=args.source/(uid+'.png')
        if not path.exists():path=args.source/(uid+'.webp')
        src=ImageReader(str(path))
        if fx:
            h=cw*9/16
            c.drawImage(src,x,height-y-h,cw,h)
            return
        w,h=src.getSize()
        aw=cw-(68 if feature else 38)
        ah=ch-(140 if feature else 92)
        scale=min(aw/w,ah/h)
        px=x+(cw-w*scale)/2
        py=y+(ah-h*scale)/2+(24 if feature else 14)
        c.drawImage(src,px,height-py-h*scale,w*scale,h*scale,mask='auto')
    rect(0,0,width,height,BG)
    rect(m,62,18,135,TEAL)
    text(m+57,102,'ARCHIVE   /   16       BLENDER    MODEL    INDEX',39,MONO,TEAL)
    text(m+52,196,'《生死狙击》武器索引与 Blender 特效' if fx else '《生死狙击》初代页游武器对照',80)
    text(width-m,113,f'{len(items):03d}',92,MONO,TEAL,'right')
    text(width-m,190,group,49,B,PAPER,'right')
    rect(m,239,width-2*m,3,RULE)
    if feature:
        text(m,290,'独立制作的 Blender 模型与光效。下方名称用于查找对应的游戏武器。' if fx else '编号与 Blender 工程及对照表一致。图中为独立制作的模型，名称对应游戏中的款式。',35,R,QUIET)
        text(width-m,290,'2013   —   2016',36,MONO,QUIET,'right')
    else:
        text(m,312,'按分册排列，图下为模型编号和对应名称。图片来自独立制作的 Blender 工程。',42,R,QUIET)
        text(width-m,312,'资料截止  2016.12.31',42,B,QUIET,'right')
    for n,item in enumerate(items):
        x=m+(n%cols)*(cw+gap);y=top+(n//cols)*(ch+gap)
        k=CHAPTERS.index(item['group'])
        accent=COLORS[k]
        rect(x,y,cw,ch,'#202D3B')
        base=ch-(107 if feature else 77)
        rect(x,y,cw,base,'#35485A' if n%cols%2==0 else '#364A5B')
        rect(x+22,y+23,40,3,'#648398')
        rect(x+22,y+23,3,24,'#648398')
        rect(x+cw-62,y+base-25,40,3,'#648398')
        rect(x+cw-25,y+base-47,3,25,'#648398')
        art(x,y,item)
        fs=48 if feature else 36
        fs2=36 if feature else 27
        ty=y+ch-(36 if feature else 25)
        rect(x,y+base,7,ch-base,accent)
        left=x+(35 if feature else 25)
        d=text(left,ty,item['id'],fs-4,MONO,accent)
        gw=text(x+cw-27,ty,item['group'],fs2,R,QUIET,'right')
        ax=left+d+(33 if feature else 22)
        text(ax,ty,item['name'],fs,B,PAPER,limit=x+cw-gw-ax-42)
    fy=height-foot+70
    lower='双持按套计，双形态与分阶段外观另见附表。' if main else '各件以独立比例展示。编号为本库索引。' if feature else '含模式内装备、随身道具与常规武器的附加形态。部分名称依据资料中的外观或用途归纳。'
    if fx:lower='01 为模型集合，02 为特效集合。画面取自第 17 帧。展示光效不代表额外的游戏技能。'
    text(m,fy,lower,35,R,QUIET)
    text(width-m,fy,'ARCHIVE   16     /     '+which.upper(),36,MONO,TEAL,'right')
    c.showPage()
    c.save()
    # Rasterize the laid-out page once. Retain the unmodified Blender originals.
    dst=folder/'page'
    subprocess.run(['pdftoppm','-r','72','-singlefile','-jpeg','-jpegopt','quality=96,optimize=y',
                    str(panel),str(dst)],check=True)
    dest=args.out/('Archive16-'+which+'.jpg')
    os.replace(dst.with_suffix('.jpg'),dest)
    print('PLATE_OK',dest.name,len(items),width,height,dest.stat().st_size,flush=True)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,default=ROOT/'.local/posters')
    p.add_argument('--source',type=Path,default=ROOT/'renders')
    p.add_argument('--only',default='',choices=['','Highlights','Weapons','Appendix','Effects','EffectsWeapons','EffectsAppendix'])
    args=p.parse_args()
    args.out.mkdir(exist_ok=True,parents=True)
    data={r['id']:r for r in read_rows()}
    bygroup=sorted(data.values(),key=lambda r:(CHAPTERS.index(r['group']),r['id']))
    with tempfile.TemporaryDirectory(dir=args.out) as tmp:
        folder=Path(tmp)
        fonts(folder,Path('/usr/share/fonts/opentype/noto'),
              Path('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'),Path(__file__).read_text())
        base=[('Effects',[data[k] for k in FX_HIGHLIGHTS],3),
              ('EffectsWeapons',[r for r in bygroup if r['id'][0] in 'ABCD'],8),
              ('EffectsAppendix',[r for r in bygroup if r['id'][0] not in 'ABCD'],8)] if args.only.startswith('Effects') else [('Highlights',[data[k] for k in HIGHLIGHTS],4),
                            ('Weapons',[r for r in bygroup if r['id'][0] in 'ABCD'],8),
                            ('Appendix',[r for r in bygroup if r['id'][0] not in 'ABCD'],8)]
        for key,seq,cols in base:
            if not args.only or args.only==key:plate(args,folder,key,seq,cols)

if __name__=='__main__':main()
