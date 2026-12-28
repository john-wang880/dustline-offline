"""Offline entry bundles for a user who only needs the interactive tools."""
from pathlib import Path
import argparse,hashlib,os,tempfile,zipfile
from ledger import ROOT
from distribute import check_zip,digest

def build(kind,html,dst):
    assert kind in ('Mutants','Weapons')
    cast=kind=='Mutants'
    name='Archive16/'+('终极变异.html' if cast else '武器图鉴.html')
    text='完整解压后用近期版本的 Chrome、Edge、Firefox 打开同级 HTML 文件。\n'
    if cast:
        text+='含八种终极变异条目。可离线转动三维模型、还原视角、换镜头、拖动帧号和导出画面。\n点 GLB 即可保存该条目的骨架和分段动画。缺少 WebGL 2 时可以查看技能短片。\n'
        text+='按数字键输入帧号前请先点底部的帧号框。母体护盾可看 V007 的第 507 帧。\n'
        tables=['mutants','mutation','segments','performances','actors','cast_sources']
        mode='mutants';manual='mutation'
    else:
        text+='含 334 件道具的外观图与特效图，其中 12 件有内置视频，240 款常规武器可以试用。\n单文件版只内置图像、示例短片和试算数据。若需要实时三维，请另取本分支 glb 文件夹，在查看器内选择它。\n'
        tables=['mapping','functions','gameplay','panel','panel_forms','damage','studies','directory','mutants','segments']
        mode='single';manual='controls'
    text+='游戏称呼仅作资料索引，模型、表面和动画均为独立设计。试算包含估值。\n'
    text+='工程分支 https://github.com/john-wang880/dustline-offline/tree/backup/armory-2016\n'
    assert ('"mode":"'+mode+'"').encode() in html.read_bytes()
    dst.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dst.parent) as tmp:
        out=Path(tmp)/dst.name
        with zipfile.ZipFile(out,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=4) as z:
            def put(name,buf):
                info=zipfile.ZipInfo(name,date_time=(2016,12,31,0,0,0))
                info.compress_type=zipfile.ZIP_DEFLATED
                info.external_attr=0o100644<<16
                z.writestr(info,buf,compresslevel=4)
            put(name,html.read_bytes())
            put('Archive16/打开方法.txt',text.encode('utf-8-sig'))
            for key in tables:
                path=ROOT/'catalog'/(key+('.json' if key=='mutation' else '.csv'))
                put('Archive16/catalog/'+path.name,path.read_bytes())
            docs=(ROOT/'docs'/(manual+'.md')).read_text()
            if not cast:
                put('Archive16/catalog/measurements.tsv',(ROOT/'catalog/measurements.tsv').read_bytes())
                put('Archive16/docs/mutation.md',(ROOT/'docs/mutation.md').read_bytes())
                docs=docs.replace('[index.html](../index.html)','[武器图鉴.html](../武器图鉴.html)')
                docs=docs.replace('](../scripts/rules.py)','](https://github.com/john-wang880/dustline-offline/blob/backup/armory-2016/scripts/rules.py)')
            put('Archive16/docs/'+manual+'.md',docs.encode('utf-8'))
        check_zip(out)
        with zipfile.ZipFile(out) as z:
            assert hashlib.sha256(z.read(name)).hexdigest()==digest(html)
            assert out.stat().st_size<50*1024*1024
        os.replace(out,dst)
    print('QUICKSTART_OK',kind,dst,dst.stat().st_size,digest(dst),flush=True)
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--mutants',type=Path)
    p.add_argument('--weapons',type=Path)
    p.add_argument('--out',type=Path,default=ROOT/'docs')
    a=p.parse_args()
    for key,f in [('Mutants',a.mutants),('Weapons',a.weapons)]:
        if f:build(key,f,a.out/('Archive16-'+key+'-Viewer.zip'))
