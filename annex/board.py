"""Typeset the two-view contact sheet from the native scene renders."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from register import META
from functools import lru_cache

@lru_cache(None)
def face(size,bold):
    path=Path('/usr/share/fonts/opentype/noto')/('NotoSansCJK-Bold.ttc' if bold else 'NotoSansCJK-Regular.ttc')
    return ImageFont.truetype(str(path),size,index=2)


def diagram(root,destination):
    ink='#132833'
    label='#4d626e'
    teal='#13686d'
    paper='#f5f4f0'
    ice='#e5ebeb'
    pearl='#c5dbe0'
    width,height=2400,1570+658*((len(META)-3)//2)
    board=Image.new('RGB',(width,height),paper)
    pen=ImageDraw.Draw(board)
    def text(x,y,s,size,paint=ink,bold=False,right=False):
        pen.text((x,y),s,paint,font=face(size,bold),anchor='rm' if right else 'lm')
    pen.rectangle([0,0,width,159],fill=ink)
    for j in range(3):
        top=49+8*j
        x=77+j*22
        pen.polygon([(x,114),(x+22,top),(x+37,top),(x+15,114)],fill='#ffb67c')
    text(187,78,'附录增补',64,'#ffffff',True)
    text(479,84,'随身挂件、机甲效果与场内目标',34,pearl)
    text(width-76,80,'A R C H I V E    1 6     /     2 0 1 6',32,'#ffcb96',True,True)
    for k,(uid,(title,group,kind,art,fx,_,_)) in enumerate(META.items()):
        left=70+1150*(k%2)
        if k==len(META)-1 and k%2==0:left=(width-1104)//2
        top=199+658*(k//2)
        right=left+1104
        text(left,top+33,uid,36,teal,True)
        text(left+134,top+29,title,39,ink,True)
        text(right,top+33,kind,28,label,False,True)
        for index,key in enumerate(['renders','effects']):
            x=left+index*552
            y=top+90
            bg=ink if index else ice
            pen.rectangle([x,y,x+551,y+512],fill=bg)
            picture=Image.open(root/key/(uid+'.png')).convert('RGBA')
            assert picture.getpixel((0,0))[3]==0
            bounds=picture.getbbox()
            assert bounds and min(bounds[:2])>=2 and bounds[2]<picture.width-2 and bounds[3]<picture.height-2
            photo=picture.crop(bounds)
            photo.thumbnail((494,404),Image.Resampling.LANCZOS)
            board.paste(photo,(x+(552-photo.width)//2,y+22+(406-photo.height)//2),photo)
            color='#fbcb99' if index else teal
            tone=pearl if index else label
            text(x+27,y+472,('第 17 帧' if index else art),25,color,True)
            text(x+524,y+472,fx if index else '静态外观',25,tone,False,True)
    pen.line((70,height-73,width-70,height-73),fill='#bccacc',width=2)
    text(70,height-39,'原创三维展件     /     使用资料名称检索',24,label)
    text(width-70,height-40,'BLEND     +     GLB        /        24 FPS        /        48 帧',24,label,True,True)
    board.save(destination,'JPEG',quality=94,subsampling=0,optimize=True)


if __name__=='__main__':
    from register import ROOT
    diagram(ROOT,ROOT/'Annex.jpg')
