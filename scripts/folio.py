"""Illustrated, searchable A4 checklist with one page per Blender scene.

Requires reportlab, fontTools, Pillow and the OFL Noto Sans CJK SC family.
Source pictures are stills from workshop.py, never third-party game images.
"""
from pathlib import Path
from math import ceil
from tempfile import TemporaryDirectory
from collections import Counter
import argparse,os,sys
from PIL import Image
from reportlab import rl_config
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen.canvas import Canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4,landscape
from reportlab.lib.utils import ImageReader
from ledger import ROOT,table,chap,read_rows,CHAPTERS,pages,parents,evidence,addresses

rl_config.useA85=0
W,H=landscape(A4)
M=30
INK='#142639'
MUTED='#495D6A'
DARK='#0B1927'
TEAL='#006C62'
MINT='#70E7CF'
WHITE='#FFFFFF'
ICE='#F1F6F6'
LINE='#CDDBDE'
GOLD='#FFC671'
MONO='Number'
B='Title'
R='Text'
HEX=HexColor

def fonts(folder,noto,mono,additional_text=''):
    from fontTools.ttLib import TTFont as Face
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.cu2quPen import Cu2QuPen
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    text=additional_text+Path(__file__).read_text('utf-8')+(ROOT/'catalog/armory.csv').read_text('utf-8-sig')
    chars=set(ord(c) for c in text if ord(c)>126)|set(range(32,127))
    # Convert the small set of used CFF outlines to TrueType quadratics. Give
    # the derivative a new family name and retain the OFL metadata.
    for role,weight in [(B,'Bold'),(R,'Regular')]:
        face=Face(noto/f'NotoSansCJK-{weight}.ttc',fontNumber=2,lazy=True)
        font=FontBuilder(face['head'].unitsPerEm,isTTF=True)
        cmap=face.getBestCmap()
        included={ch:cmap[ch] for ch in sorted(chars) if ch in cmap}
        order=['.notdef',*dict.fromkeys(included.values())]
        glyphs=face.getGlyphSet()
        outlines={}
        metrics={}
        for name in order:
            pen=TTGlyphPen(None)
            glyphs[name].draw(Cu2QuPen(pen,1.0,reverse_direction=True))
            outlines[name]=pen.glyph()
            metrics[name]=face['hmtx'][name]
        font.setupGlyphOrder(order)
        font.setupCharacterMap(included)
        font.setupGlyf(outlines)
        font.setupHorizontalMetrics(metrics)
        font.setupHorizontalHeader(ascent=880,descent=-120)
        family='Archive Folio'
        font.setupNameTable(dict(familyName=family,styleName=weight,uniqueFontIdentifier=family+weight,
            fullName=family+' '+weight,psName='ArchiveFolio-'+weight,version='Version 1.0',
            copyright='Based on Noto Sans CJK, Copyright 2014-2021 Adobe',
            licenseDescription='SIL Open Font License, Version 1.1',
            licenseInfoURL='https://openfontlicense.org/'))
        font.setupOS2(sTypoAscender=880,sTypoDescender=-120,usWinAscent=1160,usWinDescent=288,
                      usWeightClass=700 if role==B else 400,fsType=0)
        font.setupPost()
        file=folder/(role+'.ttf')
        font.save(file)
        face.close()
        pdfmetrics.registerFont(TTFont(role,str(file)))
    pdfmetrics.registerFont(TTFont(MONO,str(mono)))

class Book:
    def __init__(self,path,source,rows):
        self.c=Canvas(str(path),pagesize=(W,H),pageCompression=1,invariant=1,
                      initialFontName=R,initialFontSize=10)
        self.c.setTitle('初代页游武器核对册 | Archive 16')
        self.c.setSubject('2013-2016 公开资料年表与原创 Blender 静态道具')
        self.c.setAuthor('Archive 16')
        self.source=source
        self.rows=rows
        self.items={r['id']:r for r in rows}
        self.detail={r['id']:r for r in table('components.csv')}
        self.address=addresses(rows)
        self.books={g:list(pages([r for r in rows if r['group']==g])) for g in CHAPTERS}
        self.numbers={};n=3
        for group,trays in self.books.items():
            self.numbers[group]=n
            n+=len(trays)
        self.total=n-1
        self.names=set()

    def rect(self,x,y,w,h,color,r=0):
        self.c.setFillColor(HEX(color))
        self.c.roundRect(x,H-y-h,w,h,r,fill=1,stroke=0)

    def line(self,x,y,x2,y2,color=LINE,th=.55):
        self.c.setStrokeColor(HEX(color))
        self.c.setLineWidth(th)
        self.c.line(x,H-y,x2,H-y2)

    def text(self,x,y,s,sz,font=R,c=INK,align='left',maxw=None):
        missing=[v for v in s if ord(v) not in pdfmetrics.getFont(font).face.charToGlyph]
        if missing:raise ValueError((s,missing))
        if maxw:
            sz=min(sz,sz*maxw/max(.01,pdfmetrics.stringWidth(s,font,sz)))
        width=pdfmetrics.stringWidth(s,font,sz)
        if align=='right':x-=width
        elif align=='center':x-=width/2
        if x<-.01 or x+width>W+.01 or y>H or y<0:raise ValueError((x,y,s))
        self.c.setFillColor(HEX(c))
        self.c.setFont(font,sz)
        self.c.drawString(x,H-y,s)
        return x,width

    def polygon(self,pts,color):
        self.c.setFillColor(HEX(color))
        p=self.c.beginPath()
        p.moveTo(pts[0][0],H-pts[0][1])
        for x,y in pts[1:]:p.lineTo(x,H-y)
        p.close()
        self.c.drawPath(p,stroke=0,fill=1)

    def brand(self,x,y,night=False,scale=1):
        a,b=(MINT,WHITE) if night else (TEAL,INK)
        for i,d in enumerate((0,11,23)):
            p=[(0,22),(13,0),(20,0),(7,22)] if i<2 else [(0,22),(7,10),(14,22)]
            self.polygon([(x+(xx+d)*scale,y+yy*scale) for xx,yy in p],a if i<2 else b)
        self.text(x+48*scale,y+17.6*scale,'ARCHIVE',18.4*scale,MONO,b)
        self.text(x+135*scale,y+17.6*scale,'16',18.4*scale,MONO,a)

    def image(self,uid,x,y,w,h):
        file=next((self.source/(uid+ext) for ext in ('.webp','.png') if (self.source/(uid+ext)).is_file()),None)
        if not file:raise FileNotFoundError(uid)
        with Image.open(file) as im:
            assert im.mode=='RGBA'
            a,b,c,d=im.getchannel('A').getbbox()
            f=min(w/(c-a),h/(d-b))
            tx=x+(w-(c-a)*f)*.5-a*f
            ty=y+(h-(d-b)*f)*.5-b*f
            rw=im.width*f
            rh=im.height*f
        self.c.drawImage(ImageReader(str(file)),tx,H-ty-rh,width=rw,height=rh,mask='auto')

    def link(self,key,x,y,w,h):
        self.c.linkRect('',key,(x,H-y-h,x+w,H-y),relative=0,thickness=0)

    def home(self,x,y):
        self.rect(x,y,66,20,ICE,3)
        self.text(x+33,y+13.4,'返回目录',9.3,B,TEAL,'center')
        self.link('toc',x,y,66,20)

    def footer(self,num,t):
        self.line(M,H-35,W-M,H-35)
        self.brand(M,H-23.7,scale=.51)
        self.text(M+102,H-14.7,t,8.6,R,MUTED)
        self.text(W-M,H-14.8,f'{num:02d} / {self.total:02d}',9.4,MONO,TEAL,'right')

    def cover(self):
        c=self.c
        c.bookmarkPage('cover')
        c.addOutlineEntry('封面','cover',level=0)
        self.rect(0,0,W,H,DARK)
        self.polygon([(353,0),(W,0),(W,349),(151,349)],'#102334')
        self.polygon([(716,0),(W,0),(W,349),(514,349)],'#14293A')
        self.brand(M,28,True,.90)
        self.text(W-M,44,'2013  /  2014  /  2015  /  2016',11.2,MONO,MINT,'right')
        self.line(M,69,W-M,69,'#325065')
        self.text(M,106,'生死狙击 1    /    初代页游资料',12.6,B,MINT)
        self.text(M,162,'武器核对册',45.5,B,WHITE)
        self.text(M,198,'按分册和场景查找 Blender 道具',13.1,R,'#D5E2E7')
        self.text(M,237,'原创静态模型',11.2,B,WHITE)
        self.text(M,256,'历史资料截至 2016 年 12 月 31 日',9.7,R,'#B8CFD8')
        self.rect(M,285,118,28,MINT,3)
        self.text(M+12,303,'打开分册目录',10,B,DARK)
        self.line(M+91,299,M+105,299,DARK,1.1)
        self.line(M+101,295,M+105,299,DARK,1.1)
        self.line(M+101,303,M+105,299,DARK,1.1)
        self.link('toc',M,285,118,28)
        self.image('A120',294,90,W-315,197)
        self.text(W-M,313,'A120    /    圣光骑士',11.1,B,WHITE,'right')
        self.link('itemA120',294,80,W-315,249)
        self.rect(0,348,W,H-348,WHITE)
        w=(W-2*M-24)/3
        for j,uid in enumerate(['A139','C040','D010']):
            x=M+j*(w+12)
            self.rect(x,370,w,123,ICE,4)
            self.image(uid,x+11,381,w-22,77)
            self.text(x+11,480,uid,10.4,MONO,TEAL)
            self.text(x+50,480,self.items[uid]['name'],10.6,B)
            self.link('item'+uid,x,370,w,123)
        count=sum(r['id'][0] in 'ABCD' for r in self.rows)
        self.text(M,533,f'{count} 款常规武器   /   {len(self.rows)-count} 项附录   /   {len(self.rows)} 件模型',13.3,B)
        self.text(W-M,533,'点击封面道具可跳至对应页面',10.3,R,TEAL,'right')
        self.footer(1,'历史名称仅用于检索。造型和纹饰独立创作，比例按画面调整。')
        c.showPage()

    def toc(self):
        c=self.c
        c.bookmarkPage('toc')
        c.addOutlineEntry('分册目录','toc',level=0)
        self.brand(M,24,scale=.76)
        self.text(W-M,37,'ARCHIVE 16     /     COLLECTION INDEX',10,MONO,TEAL,'right')
        self.line(M,54,W-M,54)
        self.text(M,95,'分册目录',27,B)
        self.text(W-M,95,'点击分册名跳转。每页对应一个 Blender 场景。',11,R,MUTED,'right')
        w=(W-2*M-28)/2
        for col,title in enumerate(['主武器','副武器、近战、投掷与附录']):
            x=M+col*(w+28)
            self.rect(x,118,w,29,INK)
            self.text(x+11,137,title,10.3,B,WHITE)
            self.text(x+w-84,137,'件数',9.2,B,WHITE,'right')
            self.text(x+w-13,137,'册页',9.2,B,WHITE,'right')
            for i,group in enumerate(CHAPTERS[6*col:6*(col+1)]):
                y=147+i*42
                if i%2==0:self.rect(x,y,w,42,ICE)
                number=self.numbers[group]
                slabs=self.books[group]
                num=sum(len(tr) for tr in slabs)
                end=number+len(slabs)-1
                show=f'{number:02d}' if number==end else f'{number:02d}-{end:02d}'
                self.text(x+11,y+25,chap(group)[:2],11.3,MONO,TEAL)
                self.text(x+42,y+25,group,12.2,B,INK)
                self.text(x+121,y+25,chap(group)+'.blend',8.4,MONO,MUTED)
                self.text(x+w-84,y+25,str(num),11.1,MONO,INK,'right')
                self.text(x+w-13,y+25,show,10.4,MONO,TEAL,'right')
                self.link(chap(group),x,y,w,42)
                self.line(x,y+42,x+w,y+42,LINE,.45)
        self.rect(M,420,W-2*M,121,ICE,4)
        self.rect(M,420,3,121,TEAL)
        n=Counter(r['evidence'] for r in self.rows)
        self.text(M+17,444,'怎样核对',12.2,B,TEAL)
        tips=[
            '先按编号找模型。页眉给出分册文件及场景号，也可在合并版中打开同名场景。',
            '核对后勾选道具右上角，在支持表单的阅读器中另存。点击资料日期可在联网时查看原文。',
            f'常规武器含图鉴 {n["图鉴"]} 款、公告等资料补录 {n["补录"]} 款。附录另列 {n["旁证"]} 项装备道具和 {n["形态"]} 个附加形态。',
            '日期指所引资料的页面日期。公开记录可能遗漏下架活动款和未公开物品。'
        ]
        for i,txt in enumerate(tips):
            self.text(M+17,466+i*19,txt,10.2,R,INK)
        self.footer(2,'图鉴索引与公告来源详见工程内的 catalog 文件夹。')
        c.showPage()

    def mark(self,uid,x,y):
        assert uid not in self.names
        self.names.add(uid)
        self.c.acroForm.checkbox(name=uid,tooltip=uid,x=x,y=H-y-10.5,
            size=10.5,checked=False,buttonStyle='check',borderWidth=.8,
            borderColor=HEX('#78909F'),fillColor=HEX(WHITE),textColor=HEX(TEAL),
            forceBorder=False,fieldFlags='',annotationFlags='print')

    def card(self,row,x,y,w,h):
        uid=row['id']
        self.c.bookmarkPage('item'+uid)
        ref=evidence(row)
        self.rect(x,y,w,h,ICE,3)
        self.text(x+9,y+15.4,uid,9.2,MONO,TEAL)
        self.text(x+43,y+15.8,row['name'],10.8,B,INK,maxw=w-72)
        self.mark(uid,x+w-20,y+6.6)
        self.image(uid,x+10,y+24,w-20,h-45)
        date=ref['date']
        element={'图鉴':'图鉴','补录':'补录','旁证':'道具','形态':'原型'}[row['evidence']]
        prefix='原型 '+parents(row)[-1] if parents(row) else element+'  /  '+str(self.detail[uid]['parts'])+' 个部件'
        self.text(x+9,y+h-7.6,prefix,7.8,R,MUTED)
        a,b=self.text(x+w-9,y+h-7.6,date,7.9,MONO,TEAL,'right')
        self.line(a,y+h-5.8,a+b,y+h-5.8,'#7CB9B0',.55)
        self.c.linkURL(ref['url'],(a-3,H-y-h+2,a+b+2,H-y-h+17),relative=0,thickness=0)

    def sheet(self,group,page,data):
        c=self.c
        slug=chap(group)
        if page==0:
            c.bookmarkPage(slug)
            c.addOutlineEntry(slug[:2]+'  '+group,slug,level=0)
        key=slug+str(page)
        c.bookmarkPage(key)
        c.addOutlineEntry(group+'  /  '+str(page+1).zfill(2),key,level=1)
        number=self.numbers[group]+page
        self.rect(M,22,34,34,INK,4)
        self.text(M+17,44.8,slug[:2],15,MONO,MINT,'center')
        self.text(M+47,47.7,group,23.1,B,INK)
        self.text(M+167,34,slug+'.blend',9.6,MONO,TEAL)
        self.text(M+167,50,f'场景    {slug[:2]}   {group}   /   {page+1:02d}',9.6,R,MUTED)
        self.text(W-M-90,43,f'本册   {page+1:02d} / {len(self.books[group]):02d}     ·     本页   {len(data):02d} 件',10,R,MUTED,'right')
        self.home(W-M-66,29)
        self.line(M,69,W-M,69)
        gutter=8
        top=81
        columns=3
        if len(data)<=4:columns=2
        elif len(data) in (7,8) or (group in ('近战武器','投掷武器','随身道具','模式装备','副武器','附加形态') and len(data)>=10):
            columns=4
        lines=ceil(len(data)/columns)
        h=(H-top-47-(lines-1)*gutter)/lines
        start=0
        for i in range(lines):
            count=len(data)//lines+int(i<len(data)%lines)
            width=(W-2*M-(count-1)*gutter)/count
            y=top+i*(h+gutter)
            for j in range(count):
                row=data[start+j]
                assert self.address[row['id']]==(slug,page+1)
                self.card(row,M+j*(width+gutter),y,width,h)
            start+=count
        label='点击日期查阅资料。方框用于记录核对进度。'
        if group=='附加形态':label='形态单列，可按原型编号找到基础款。日期对应形态或潜能资料。'
        elif group in ('模式装备','随身道具'):label='附录中的部分名称为描述用语。日期对应道具或相关模式资料。'
        self.footer(number,label)
        c.showPage()

    def write(self):
        self.cover()
        self.toc()
        for group,trays in self.books.items():
            for p,data in enumerate(trays):self.sheet(group,p,data)
            print('SECTION',group,len(self.names),flush=True)
        assert self.names==set(self.items)
        self.c.save()

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out',type=Path,default=ROOT/'.local/Archive16-Checklist.pdf')
    ap.add_argument('--source',type=Path,default=ROOT/'renders')
    ap.add_argument('--noto',type=Path,default=Path('/usr/share/fonts/opentype/noto'))
    ap.add_argument('--mono',type=Path,default=Path('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'))
    args=ap.parse_args()
    args.out.parent.mkdir(exist_ok=True,parents=True)
    with TemporaryDirectory(dir=args.out.parent) as folder:
        target=Path(folder)/args.out.name
        fonts(Path(folder),args.noto,args.mono)
        book=Book(target,args.source,read_rows())
        book.write()
        os.replace(target,args.out)
    print('FOLIO_OK',book.total,'pages,',len(book.names),'checkboxes,',args.out.stat().st_size,'bytes')

if __name__=='__main__':main()
