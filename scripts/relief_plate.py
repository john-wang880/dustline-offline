"""Lay out 3D beauty and effects renders next to their catalogue entries."""
from pathlib import Path
import argparse,hashlib,json,os,subprocess,tempfile
from ledger import ROOT,table
from distribute import digest
from folio import fonts,B,R,MONO,Canvas,ImageReader,HEX
from reportlab.pdfbase.pdfmetrics import stringWidth

def draw(folder,ids,out,work,edition,num,proof):
    stats={row['编号']:row for row in table('gameplay.csv')}
    reports=folder/'reports'
    if proof and (folder/'out'/'reports').is_dir():reports=folder/'out'/'reports'
    data={uid:json.loads((reports/(uid+'.json')).read_text()) for uid in ids}
    fonts(work,Path('/usr/share/fonts/opentype/noto'),Path('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'),
          Path(__file__).read_text()+json.dumps(data,ensure_ascii=False)+json.dumps([stats[k] for k in ids],ensure_ascii=False))
    w=2330;step=740;h=311+step*len(ids)+108
    paper=work/'board.pdf'
    c=Canvas(str(paper),pagesize=(w,h),initialFontName=R,initialFontSize=28,invariant=1)
    ink='#EDF3F6';neutral='#A4BCCA';teal='#76E3CD';gold='#F5C180'
    def text(x,y,body,size=32,color=ink,font=R,right=False,width=None):
        if width:
            size=min(size,size*width/max(1,stringWidth(body,font,size)))
            assert size>=19,body
        c.setFillColor(HEX(color));c.setFont(font,size)
        (c.drawRightString if right else c.drawString)(x,h-y,body)
    def band(x,y,a,b,clr):
        c.setFillColor(HEX(clr));c.rect(x,h-y-b,a,b,stroke=0,fill=1)
    def stamp(path,x,y,sw,sh):
        image=ImageReader(str(path));a,b=image.getSize()
        z=min(sw/a,sh/b);aa=a*z;bb=b*z
        c.drawImage(image,x+(sw-aa)/2,h-y-sh+(sh-bb)/2,aa,bb,mask='auto')
    band(0,0,w,h,'#0B131D')
    band(78,54,12,128,teal)
    text(120,90,'ARCHIVE 16     /     ARMORY     /     ED. '+edition,34,teal,MONO)
    text(118,180,'武器外观与动态特效',76,ink,B)
    text(w-80,106,f'{num:02d}   /   {len(ids):02d} ITEMS',46,teal,MONO,True)
    text(w-80,174,'Blender 试片' if proof else 'Blender 成片',35,neutral,B,True)
    text(80,269,'01    独立模型   /   图鉴对照',34,teal,B)
    text(1190,269,'02    特效帧   /   动态部件',34,gold,B)
    for i,uid in enumerate(ids):
        top=306+step*i;row=stats[uid];d=data[uid]
        assert d['id']==uid and d['name']==row['名称']
        band(78,top,2174,step-23,'#131E29')
        band(1171,top,1081,step-23,'#101C29')
        band(78,top,2174,104,'#1A2936')
        band(78,top,9,104,teal if i%2==0 else gold)
        text(113,top+65,uid,39,teal,MONO)
        text(265,top+68,row['名称'],47,ink,B,width=470)
        text(765,top+64,d['static']['work'],34,neutral,B,width=371)
        text(1200,top+64,row['分类']+'   /   '+row['右键'],33,gold,B,width=503)
        desc=f"{row['弹匣']} + {row['备弹']}    基础弹量" if row['弹匣'] else '近战   /   不耗弹'
        if row['分类']=='投掷武器':desc='单件投掷   /   用后耗尽'
        if uid=='C032':desc='持续锯击   /   停用回充'
        text(2211,top+64,desc,32,neutral,R,True,430)
        for col,group in enumerate(('stills','effects')):
            path=folder/group/(uid+'.png')
            if not proof:assert digest(path)==d['files'][group]['sha256']
            stamp(path,101+1091*col,top+113,1044,581)
    y=h-54
    text(79,y,'《生死狙击》初代页游武器名称用作资料索引。模型、纹饰和效果均为独立设计。',28,neutral,R)
    text(w-79,y,'24 FPS     /     '+edition+'-'+str(num).zfill(2),28,teal,MONO,True)
    c.showPage();c.save()
    subprocess.run(['pdftoppm','-scale-to-x',str(2330 if proof else 4176),'-scale-to-y','-1',
        '-singlefile','-jpeg','-jpegopt','quality=96,optimize=y',str(paper),str(work/'board')],check=True)
    os.replace(work/'board.jpg',out)
    print('ARM_PLATE_OK',len(ids),out,out.stat().st_size,digest(out),flush=True)
if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--source',type=Path,default=ROOT/'editions/02/arms')
    ap.add_argument('--ids',required=True)
    ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--number',type=int,default=1)
    ap.add_argument('--proof',action='store_true',help='Accept independent proof images at reduced size')
    a=ap.parse_args();a.out.parent.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=a.out.parent) as work:
        draw(a.source,a.ids.split(','),a.out,Path(work),'02',a.number,a.proof)
