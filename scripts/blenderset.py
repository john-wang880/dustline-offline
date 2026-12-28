"""Create the offline Blender panel and self-contained, native project packs."""
from pathlib import Path
import argparse, csv, hashlib, io, json, os, zipfile, tempfile
from ledger import ROOT, table, read_rows, chap
from distribute import digest, check_zip
from adaptor import PACKS
SOURCE = ROOT/'integration/blender'
INDEX = SOURCE/'archive16.json'
FOLDER='archive16/'
PARTS = ('__init__.py','library.py','panel.py','viewmodel.py','archive16.json','README.md')
SAMPLE = set(PACKS['starter'])

def build():
    source = {r['编号']:r for r in table('directory.csv')}
    singles = {r['id']:r for r in table('studio.csv')}
    gear = {r['id']:r for r in table('action.csv')}
    pair = {r['道具编号']:r for r in table('equipped.csv')}
    profiles = {r['编号']:r for r in table('actors.csv')}
    measurements = {r['编号']:r for r in table('gameplay.csv')}
    acts = {r['id']:r for r in table('performances.csv')}
    takes = {k:[] for k in acts}
    for r in table('segments.csv'):
        takes[r['编号']].append([r['GLB动作名'],r['动作名称'],int(r['起始帧']),int(r['结束帧'])])
    assert len(takes)==295 and sum(map(len,takes.values()))==2312
    files = {}
    def add(path,sha=None):
        assert (ROOT/path).is_file(),path
        if path in files:
            assert not sha or files[path]==sha
        else:
            files[path]=sha or digest(ROOT/path)
        return path
    primary = add('complete/Archive16.blend')
    records = {}
    for r in read_rows():
        uid = r['id']
        d = source[uid]
        book = add('library/'+d['Blender分册文件'])
        still = add(d['Blender单件路径'], singles[uid]['sha256'])
        effects = add('action/'+chap(r['group'])+'/'+gear[uid]['file'],gear[uid]['sha256'])
        assert Path(still).name == singles[uid]['file']
        data = dict(name=r['name'],section=r['group'],note=d['检索别名'],
                    term=d['资料用语'],year=str(r['period']),effect=gear[uid]['effect'],
                    paths={'model': [still,book,primary], 'fx': [effects]})
        if uid in pair:
            data.update(partner=pair[uid]['角色编号'],actor=pair[uid]['本版代号'])
        if uid in measurements:
            row=measurements[uid]
            data['stats']=[row[k] for k in ['弹种','弹匣','备弹','换弹秒','精准','无甲身伤']]
        records[uid] = data
    for uid,p in profiles.items():
        records[uid]=dict(name=p['本版代号'],section=p['归类'],term=p['游戏资料词'],
                          year=p['资料日期'][:4],note=p['造型方案'],effect=p['主要技能'],
                          partner=p['配套编号'],paths={})
    for uid,row in acts.items():
        path = add(row['blend'],row['sha256_blend'])
        grouped=records[uid]
        grouped['paths']['cast' if uid in profiles else 'gear']=[path]
        grouped['takes']=takes[uid]
    for uid, r in records.items():
        assert not r.get('partner') or r['partner'] in records,(uid,r.get('partner'))
        assert r['paths']
    assert len(records)==381 and len(files)==976
    return dict(version=1,files=files,records=records)

def write_text(index):
    return json.dumps(index,ensure_ascii=False,separators=(',',':'))+'\n'

def set_of_files(doc,subset):
    selected=sorted(SAMPLE if subset else doc['records'])
    paths=set()
    for uid in selected:
        for variants in doc['records'][uid]['paths'].values():
            paths.add(variants[0])
    assert len(paths)==(45 if subset else 963)
    return paths

def verify_sources(doc,subset=False):
    paths=sorted(set_of_files(doc,True) if subset else doc['files'])
    for i,p in enumerate(paths,1):
        if digest(ROOT/p)!=doc['files'][p]:
            raise ValueError(p+' differs from the recorded release')
        if i%100==0:print('VERIFIED',i,flush=True)
    print('NATIVE_FILES_OK',len(paths),flush=True)

def push_zip(target,fill,test):
    target.parent.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as directory:
        dest=Path(directory)/target.name
        with zipfile.ZipFile(dest,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=5) as z:
            fill(z)
        check_zip(dest)
        with zipfile.ZipFile(dest) as z:
            test(z)
        os.replace(dest,target)
    print('NATIVE_BUNDLE_OK',target.name, target.stat().st_size, digest(target),flush=True)

def extension(doc,thumbbase,target,partial=False):
    ids=set(doc['records'])
    more={k for k in ids if k[0]!='P'}
    def pack(z):
        for source in PARTS:
            z.write(SOURCE/source,FOLDER+source)
        z.write(ROOT/'integration/dustline/framing.json',FOLDER+'framing.json')
        for group,collection in [('thumbs',ids),('glow',more)]:
            for k in sorted(collection):
                file=thumbbase/group/(k+'.webp')
                if partial and not file.is_file():continue
                z.write(file,FOLDER+group+'/'+file.name,compress_type=zipfile.ZIP_STORED)
    def check(z):
        assert z.read(FOLDER+'archive16.json').decode()==write_text(doc)
        if not partial:
            assert len(z.namelist())==len(PARTS)+1+len(ids)+len(more)
        assert len(json.loads(z.read(FOLDER+'framing.json')))==248
        for name in z.namelist():
            raw=z.read(name)
            if name.endswith('.webp'):assert raw[:4]==b'RIFF' and raw[8:12]==b'WEBP'
            if name.endswith('.py'):compile(raw,name,'exec')
    push_zip(target,pack,check)

def native(doc,plugin_file,target,starter):
    prefix='Archive16/'
    inc=set_of_files(doc,starter)
    selected=SAMPLE if starter else set(doc['records'])
    help_text=('本包提供 12 款武器、独立人物 P001、6 种普通变异体和 2 种母体。' if starter else
        '本包提供 334 套单件、334 套特效、248 套持械、39 套人物和 8 套终极变异，共 963 个独立工程。')
    help_text+='''
完整解压。Blender 4.3 可直接打开下列任意工程。
studio 是单件武器，action 是 48 帧光效，equipped 是持械，cast 是独立人物和变异体。
例如 equipped/A002.blend 是可编辑的 AK47 持械与装填动作，cast/V008.blend 是终极母体。

要在已有场景里取用，可安装附带的 Archive16-Tools.zip。
偏好设置 → 插件 → 右上菜单 → 从磁盘安装，选中内层 ZIP，启用 Archive 16。
在 3D 视图按 N，点 Archive 16，把根目录指向解压后的 Archive16 文件夹。
在搜索框输入编号或名称，选择版本，点击「加入当前场景」或「作为新场景」。
已选择「持械」时点「新建第一人称场景」，可用 07 和 08 两个机位预览并渲染透明背景图。\n只有在明确点按钮时才会改变场景、预览区间或帧号。详见 Blender使用说明.md。
来源术语供历史检索，模型、技能表现和动作独立制作。数据包含试算。'''
    def fill(z):
        def include(what,name):z.write(what,prefix+name,compress_type=zipfile.ZIP_STORED)
        for p in sorted(inc):
            include(ROOT/p,p)
        include(plugin_file,'Archive16-Tools.zip')
        z.write(SOURCE/'README.md',prefix+'Blender使用说明.md')
        z.writestr(prefix+'打开方法.txt',help_text.encode('utf-8-sig'))
        for name in ('directory','mapping','fx','segments','equipped','actors','gameplay','functions','mutants','performances'):
            rows=table(name+'.csv')
            buf=io.StringIO()
            keys=list(rows[0])
            writer=csv.DictWriter(buf,keys,lineterminator='\n')
            writer.writeheader()
            for row in rows:
                if row[keys[0]] in selected:writer.writerow(row)
            z.writestr(prefix+'catalog/'+name+'.csv',buf.getvalue().encode('utf-8-sig'))
        z.writestr(prefix+'SHA256SUMS.txt',''.join(doc['files'][p]+'  '+p+'\n' for p in sorted(inc)))
    def check(z):
        for p in sorted(inc):
            with z.open(prefix+p) as f:assert hashlib.file_digest(f,'sha256').hexdigest()==doc['files'][p],p
        assert hashlib.sha256(z.read(prefix+'Archive16-Tools.zip')).hexdigest()==digest(plugin_file)
    push_zip(target,fill,check)

if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--check',action='store_true')
    ap.add_argument('--verify',action='store_true')
    ap.add_argument('--partial',action='store_true')
    ap.add_argument('--images',type=Path)
    ap.add_argument('--addon',type=Path)
    ap.add_argument('--starter',type=Path)
    ap.add_argument('--full',type=Path)
    opts=ap.parse_args()
    doc=build()
    if opts.check or opts.addon or opts.verify:
        assert INDEX.read_text()==write_text(doc)
    else:
        INDEX.write_text(write_text(doc))
    print('NATIVE_INDEX_OK',len(doc['records']),len(doc['files']),digest(INDEX),flush=True)
    if opts.verify:verify_sources(doc)
    if opts.images and opts.addon:extension(doc,opts.images,opts.addon,opts.partial)
    for key in ('starter','full'):
        if getattr(opts,key):native(doc,opts.addon,getattr(opts,key),key=='starter')
