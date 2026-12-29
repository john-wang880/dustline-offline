"""Contact prints from unmodified Blender output, using the same IDs as the cast book."""
import argparse,os,math,subprocess,hashlib,tempfile,json
from pathlib import Path
from reportlab.pdfgen.canvas import Canvas
from reportlab.pdfbase.pdfmetrics import stringWidth
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
from ledger import ROOT,read_rows
from folio import fonts,MONO,B,R
from cast.roster import ROLES
from cast.strain import STRAINS,SCENES
from profiles import get
PLATES={
 'people': ('Operators','配套角色与持械姿态','CHARACTER   /   LOADOUT','角色代号下方列出查表词与演示道具。角色与武器按独立设计配对。'),
 'mutants': ('Mutants','终极变异  /  六种变异体与两种母体','ULTIMATE   /   CAST','每格标出游戏称呼、本版代号及主要技能。造型和服装为独立设计。'),
 'powers': ('Skills','终极变异  /  技能动作','ULTIMATE   /   SKILLS','按名称对照 2016 年的终极变异。动作与特效均由 Blender 独立制作。'),
 'extra': ('Transitions','终极变异  /  状态与攻击','ULTIMATE   /   ACTION','按下方帧号与片段名，在对应角色的动作文件中定位。')}
DETAIL=['濒危加速 · 暴走 6 秒','周围 8 米 · 减速 6 秒','普通目标 · 主副武器封锁 6 秒',
        '隐身 6 秒 · 不透明度 5%','正面减伤 · 按能量开合','传送至队友 · 双向治疗',
        '加速减伤 · 末段可进化','双束绿光 · 墙体可阻挡']
TEAL='#77E2CA'; GOLD='#F6BF82';WHITE='#F3F7F8';LIGHT='#B1C1CF';BG='#0D141D'
def sha(path):
    with path.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def make(args,folder):
    mode=args.mode
    name,title,kicker,note=PLATES[mode]
    if args.edition:
        assert mode!='people' and args.edition.resolve().is_relative_to(ROOT)
        name+='-II'
        kicker+='    /    II'
        if mode=='mutants':
            note='六种变异体与两种母体均为独立造型。每格列出 2016 年模式称呼、本版代号、技能与操作。'
    people=mode=='people';power=mode in ('powers','extra')
    ids=list(ROLES) if people else (['S%03d'%i for i in range(1,9)] if mode=='extra' else list(STRAINS))
    data=get()['strains'];weapons={r['id']:r for r in read_rows()}
    cols=args.cols or (5 if people else 2 if power else 4)
    rows=math.ceil(len(ids)/cols)
    cw=args.cell or (812 if people else 1440 if power else 1104)
    ph=round(cw*(.75 if power else 1.25))
    scale=(cw/(875 if people else 1200 if power else 1090))*(.78 if power and cols==2 else 1)
    u=lambda x:round(x*scale,2)
    margin=u(77);gap=u(21);header=u(294);bottom=u(125)
    base=u(156);ch=ph+base
    w=margin*2+cols*cw+(cols-1)*gap;h=header+rows*ch+(rows-1)*gap+bottom
    path=folder/'lineup.pdf'
    c=Canvas(str(path),pagesize=(w,h),initialFontName=R,initialFontSize=9,pageCompression=1,invariant=1)
    def txt(x,y,s,sz=35,color=WHITE,font=R,end=False,mx=0):
        fs=u(sz)
        if mx:fs=min(fs,fs*mx/stringWidth(s,font,fs))
        c.setFont(font,fs)
        c.setFillColor(HexColor(color))
        (c.drawRightString if end else c.drawString)(x,h-y,s)
        return stringWidth(s,font,fs)
    def rect(x,y,a,b,tint):
        c.setFillColor(HexColor(tint));c.rect(x,h-y-b,a,b,fill=1,stroke=0)
    rect(0,0,w,h,BG)
    rect(margin,u(54),u(13),u(129),TEAL)
    txt(margin+u(44),u(90),'ARCHIVE  16     /     '+kicker,35,TEAL,MONO)
    txt(margin+u(41),u(180),title,78,WHITE,B,mx=w-margin*2-u(610))
    txt(w-margin,u(112),f'{len(ids):02}',90,TEAL,MONO,True)
    txt(w-margin,u(180),'2016   /   12',44,LIGHT,MONO,True)
    txt(margin,u(253),note,36,LIGHT,R,mx=w-margin*2-u(410))
    txt(w-margin,u(253),'BLENDER     24 FPS',32,LIGHT,MONO,True)
    for n,uid in enumerate(ids):
        x=margin+(n%cols)*(gap+cw);y=header+(n//cols)*(gap+ch)
        source=args.source/(uid+'.png')
        audit=json.loads(source.with_suffix('.json').read_text())
        assert sha(source)==audit['png'] and sha(ROOT/audit['source'])==audit['scene'],uid
        if args.edition:
            assert (ROOT/audit['source']).parent==args.edition.resolve()/'cast'
        image=ImageReader(str(source))
        iw,ih=image.getSize()
        assert abs(ih/iw-ph/cw)<.003
        c.drawImage(image,x,h-y-ph,cw,ph)
        y+=ph
        actor=uid if people else Path(audit['source']).stem
        accent=TEAL if people or actor<'V007' else GOLD
        rect(x,y,cw,base,'#1A2936')
        rect(x,y,u(8),base,accent)
        if people:
            r=ROLES[uid];main=r.name
            sub='索引  '+r.ref+'    /    '+r.prop+'   '+weapons[r.prop]['name']
            tag='P  +  W'
        else:
            r=data[actor];main=r['term']
            tag=r['alias'] if not power else SCENES.get(audit['key'],{'heavy':'双镰重击','light':'爪击','run':'奔跑'}.get(audit['key'],''))
            if mode=='powers':sub=DETAIL[n]
            elif mode=='extra':sub='F %03d    /    %s    ·    %s'%(audit['frame'],audit['key'],r['alias'])
            else:sub=r['input']+'    /    '+r['caption']
        dx=txt(x+u(34),y+u(68),actor,43,accent,MONO)+u(57)
        tw=txt(x+cw-u(34),y+u(68),tag,32,LIGHT,MONO if people else B,True,mx=cw*.39)
        txt(x+dx,y+u(68),main,51,WHITE,B,mx=cw-dx-u(74)-tw)
        maxwidth=cw-u(63)
        if mode=='powers':
            tw=txt(x+cw-u(34),y+u(128),'F %03d'%audit['frame'],32,accent,MONO,True)
            maxwidth-=tw+u(29)
        txt(x+u(34),y+u(128),sub,35,LIGHT,R,mx=maxwidth)
    if people:
        x=w-margin-cw;y=h-bottom-ch
        rect(x,y,cw,ch,'#172432')
        txt(x+u(45),y+u(109),'INDEX    /    39',42,TEAL,MONO)
        txt(x+u(42),y+u(230),'在工程中定位',59,WHITE,B)
        for k,(a,b) in enumerate([('cast','P 编号 · 独立角色'),('equipped','武器编号 · 持械动作'),
                                 ('repertory','P 编号 · 角色动画 GLB'),('playback','武器编号 · 持械动画 GLB')]):
            txt(x+u(46),y+u(392+178*k),a,48,TEAL,MONO)
            txt(x+u(46),y+u(460+178*k),b,38,LIGHT)
    foot='《生死狙击》初代网页游戏名称对照。画面取自独立制作的三维工程。'
    if power:foot='F 表示 Blender 时间线帧号。动作展示经过压缩，状态时长以试算表为准。'
    txt(margin,h-u(49),foot,35,LIGHT,R,mx=w-margin*2-u(590))
    txt(w-margin,h-u(49),'ARCHIVE 16    /    '+name.upper(),34,TEAL,MONO,True)
    c.showPage();c.save()
    dest=args.out/('Archive16-'+name+'.jpg')
    subprocess.run(['pdftoppm','-r','72','-singlefile','-jpeg','-jpegopt','quality=96,optimize=y',
                    str(path),str(folder/'full')],check=True)
    os.replace(folder/'full.jpg',dest)
    print('CAST_PLATE_OK',dest,len(ids),round(w),round(h),dest.stat().st_size)
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('mode',choices=PLATES)
    ap.add_argument('--source',type=Path,required=True);ap.add_argument('--out',type=Path,required=True)
    ap.add_argument('--edition',type=Path,help='Use the second set of original creatures')
    ap.add_argument('--cols',type=int);ap.add_argument('--cell',type=int)
    args=ap.parse_args();args.out.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.out) as tmp:
        folder=Path(tmp)
        symbols=Path(__file__).read_text()+(ROOT/'catalog/mutants.csv').read_text()+(ROOT/'scripts/cast/roster.py').read_text()
        symbols+=(ROOT/'scripts/cast/strain.py').read_text()
        fonts(folder,Path('/usr/share/fonts/opentype/noto'),
              Path('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf'),symbols)
        make(args,folder)
if __name__=='__main__':main()

