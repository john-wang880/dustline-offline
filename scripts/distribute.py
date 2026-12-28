"""Build and validate standalone local downloads. No remote operations."""
from pathlib import Path
import argparse, csv, hashlib, os, subprocess, tempfile, zipfile
from ledger import ROOT, read_rows, chap, table

INDEX_FILES=['README.md','armory.csv','period_sources.csv','appendix_sources.csv',
             'boundary.md','coverage.json','index.csv','source_check.csv','distinct.csv','secondary.csv','extra_index.csv','directory.csv','surfaces.csv','mapping.csv']


def digest(file):
    with file.open('rb') as stream:
        return hashlib.file_digest(stream,'sha256').hexdigest()


def check_zip(path):
    count=0
    with zipfile.ZipFile(path) as z:
        files=z.namelist()
        assert len(files)==len(set(files)) and files
        assert not any(Path(n).is_absolute() or '..' in Path(n).parts for n in files)
        assert z.testzip() is None
        count=len(files)
    print('ZIP_OK',path.name,count,'entries',path.stat().st_size,'bytes',flush=True)


def guide(fmt,n):
    first=f'初代页游武器资料 · 静态原创道具  /  {n} 件\n\n'
    info={
      'glb':'在 glb 文件夹按编号查找单件模型。导入 Blender 或 Godot 后可单独操作各部件。\n'
            '二进制 glTF 采用 +X 向前、+Y 向上，包含颜色、金属度、粗糙度、自发光和 UV。\n'
            '程序木纹、微凹凸与影棚灯光保留在原生 Blender 版。\n'
            '使用离线 HTML 图鉴时，在详情页选择本包解压后的 glb 文件夹。\n',
      'png':'在 png 文件夹按编号查找透明背景产品图。每张图由 Blender 单独构图并渲染。\n'
            '长宽随道具轮廓调整，像素尺寸与校验值见 catalog/renders.csv。\n',
      'singles':'用 Blender 4.3 或较新版本，按分册进入 studio 文件夹下的子目录。\n'
            '每个文件含一个已标记为资产的模型集合、五台静态相机、五盏影棚灯。\n'
            '可将整个 studio 目录设为 Blender 资产库，或按编号和名称打开独立文件。\n'
            '同名根节点位于原点，缩放为 1。按 F12 渲染透明背景产品图。\n'
            '在场景属性切换相机。相机与灯光默认在视口中隐藏，渲染时可用。\n'
            '所有视角都已按模型包围范围布置。单件校验记录见 catalog/studio.csv。\n',
      'library':'打开 library 文件夹中的任一分册，切换顶部场景列表即可翻页。\n'
            '将 library 文件夹注册为资产库即可按分类浏览。选用分册库或单件库其中一套，避免出现重复项。\n'
            '展板按形状缩放，选中道具同名空物体，Alt+S 可清除展示缩放，Alt+G 可回到原点。\n'
            '场景相机、展示板和灯光都独立于单件模型。配套中文字体已内嵌。\n'
    }
    return first+info[fmt]+'\n编号与范围\n\n' + (
        'A 主武器，B 副武器，C 近战武器，D 投掷武器。\n'
        'E 模式装备，F 随身道具，H 附加形态。附录与常规武器分开统计。\n'
        '先打开 catalog/directory.csv 查看对应分册、场景、文件与页码，日期记录见 period_sources.csv 和 appendix_sources.csv。\n'
        '武器名称用于检索早期页游资料。外观、网格与材质独立创作，美术比例未按实物尺寸校准。\n'
        '历史资料统计至 2016 年 12 月 31 日，无法排除未公开或已下架的活动条目。\n')


def pack(kind,source,report,destination):
    rows=read_rows()
    uids={r['id'] for r in rows}
    with zipfile.ZipFile(destination,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
        def put(p,name,store=False):
            method=zipfile.ZIP_STORED if store else zipfile.ZIP_DEFLATED
            z.write(p,'Archive16/'+name,compress_type=method)
        z.writestr('Archive16/打开方法.txt',guide(kind,len(rows)).encode('utf-8-sig'))
        for f in INDEX_FILES:put(ROOT/'catalog'/f,'catalog/'+f)
        if kind=='library':
            put(ROOT/'resources/OFL.txt','catalog/OFL.txt')
            put(ROOT/'catalog/components.csv','catalog/components.csv')
            put(source/'blender_assets.cats.txt','library/blender_assets.cats.txt')
            for slug in sorted({chap(r['group']) for r in rows}):
                file=source/(slug+'.blend')
                put(file,'library/'+file.name,True)
            return
        if kind=='glb':
            put(ROOT/'catalog/khronos.json','catalog/khronos.json')
        if kind=='singles':
            put(source/'blender_assets.cats.txt','studio/blender_assets.cats.txt')
        target_table={'png':'renders.csv','singles':'studio.csv','glb':'glb.csv'}[kind]
        put(report,'catalog/'+target_table)
        with report.open(encoding='utf-8-sig') as stream:
            details={r['id']:r for r in csv.DictReader(stream)}
        assert set(details)==uids
        paths=set()
        for r in rows:
            uid=r['id']
            meta=details[uid]
            if kind=='singles':
                p=source/chap(r['group'])/meta['file']
                arc='studio/'+p.relative_to(source).as_posix()
            else:
                p=source/(uid+'.'+kind)
                arc=kind+'/'+p.name
            assert meta['name']==r['name']
            sha=meta['sha256_png' if kind=='png' else 'sha256']
            if digest(p)!=sha:raise ValueError('Checksum mismatch '+str(p))
            put(p,arc,kind!='glb')
            paths.add(arc)
        if len(paths)!=len(uids):raise ValueError('Missing entries')


def project(destination):
    # Only archived paths tracked by this repository; git credentials and
    # unrelated workspace files are never exported.
    dirty=subprocess.check_output(['git','status','--porcelain'],cwd=ROOT)
    if dirty:raise ValueError('Commit the finished project before archiving HEAD')
    subprocess.run(['git','archive','--format=zip','-5','--prefix=Archive16/',
                    '-o',str(destination.resolve()),'HEAD'],cwd=ROOT,check=True)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('kind',choices=['png','glb','library','singles','project','verify'])
    p.add_argument('--source',type=Path)
    p.add_argument('--report',type=Path)
    p.add_argument('--out',type=Path,required=True)
    args=p.parse_args()
    target=args.out.resolve()
    if args.kind=='verify':
        check_zip(target)
        return
    file_source=args.source or ROOT/args.kind
    if args.kind in {'singles','png'} and (not args.report or not args.source):
        p.error('Specify the source directory and audit file')
    report=args.report or ROOT/'catalog/glb.csv'
    target.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmpdir:
        archive=Path(tmpdir)/target.name
        if args.kind=='project':project(archive)
        else:pack(args.kind,file_source,report,archive)
        check_zip(archive)
        os.replace(archive,target)


if __name__=='__main__':main()
