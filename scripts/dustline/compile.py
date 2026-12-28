"""Validate the optional visual layer against a local, unmodified game checkout."""
from pathlib import Path
import argparse,collections,csv,hashlib,io,json,os,re,sys,tempfile,zipfile
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from ledger import ROOT, table
from distribute import digest,check_zip

HERE=Path(__file__).resolve().parent
VIEW=ROOT/'integration/dustline'
GD=ROOT/'integration/godot'
STOCK=ROOT/'catalog/dustline.csv'
FILE=VIEW/'wardrobe.json'
LABELS=VIEW/'labels.json'
LOADOUT='ember frost carbine rifle comet jade pistol thunder axe knife grenade'.split()
MINI='A002 A012 A069 A113 A117 A120 A125 B001 B013 B036 C001 C035 C039 D002 D003 D010'.split()
PROFILES=['V%03d'%n for n in range(1,9)]
NOTES={'=':'同型','~':'同系列或变体','+':'同类演示','-':'沿用游戏外观'}
SLOT_NAMES={'A':'主武器','B':'副武器','C':'近战','D':'投掷'}
RELEASE='8f37b9ac0706efb7c94acac2a18f3d542f135831'

def read_slots(base):
    kit=(base/'loadouts.gd').read_text()
    text=(base/'catalog.gd').read_text()
    assert 'config/version="2.6.1"' in (base/'project.godot').read_text()
    core=kit.split('static var OPTIONS=[')[1].split('const BASES=')[0]
    categories=re.findall(r'\[("[^]]+")\]',core)
    labels=dict(re.findall(r'"([^"\n]+)":"([^"\n]+)"',kit.split('static var LABELS={')[1].split('}')[0]))
    entries={}
    for section,items in zip('ABCD',categories):
        for key in re.findall(r'"([^"]+)"',items):
            entries[key]=(section,labels[key])
    assert list(entries)==LOADOUT
    for piece in re.split(r'^const ',text,flags=re.M)[1:]:
        group=piece.split('=')[0]
        for line in re.findall(r'^\s*\[.*?\]',piece,re.M):
            vals=re.findall(r'"([^"]*)"',line)
            if group in ('PACKAGES','EDGES'):
                section=entries[vals[1]][0]
                label=vals[2]
            else:
                section={'PRIMARY':'A','SIDEARMS':'B','MELEE':'C','THROWS':'D'}[group]
                label=vals[1]
            assert vals[0] not in entries
            entries[vals[0]]=(section,label)
    assert len(entries)==196,len(entries)
    return entries

def build(base):
    entries=read_slots(base)
    models={r['道具编号']:r for r in table('equipped.csv')}
    pairs={}
    for line in (HERE/'visuals.txt').read_text().splitlines():
        for word in line.split('#',1)[0].split():
            key,target=word.split('=')
            assert key not in pairs
            pairs[key]=target
    assert set(pairs)==set(entries), set(entries)^set(pairs)
    ordered=sorted(entries,key=lambda k:entries[k][0])
    out=io.StringIO()
    wr=csv.writer(out,lineterminator='\n')
    wr.writerow(['装备键','原栏位','赤砂防线显示名','外观关系','素材编号','生死狙击资料词','人物代号','动作顺序','持械工程','动作文件','入门包有该模型'])
    mapping={}
    for key in ordered:
        slot,name=entries[key]
        item=pairs[key]
        kind=item[:1] if item[:1] in '~+-' else '='
        code=item.lstrip('~+-')
        assert code[:1]==slot or key in ['sunblade','mgl','claymore','warhammer','smoke'],(key,slot,code)
        if code:
            assert code in models,code
            data=models[code]
            fields=[data[x] for x in ['名称','本版代号','动作顺序','Blender工程','动画GLB']]
        else:
            assert kind=='-'
            fields=['']*5
        mapping[key]=dict(slot=slot,label=name,id=code,kind=kind)
        wr.writerow([key,SLOT_NAMES[slot],name,NOTES[kind],code,*fields,'是' if code in MINI else '否'])
    assert len(entries)==len(mapping)
    counts=collections.Counter(x['kind'] for x in mapping.values())
    print('DUST_SLOTS',len(mapping),dict(counts),'unique',len({x['id'] for x in mapping.values()}-{''}),flush=True)
    return {'schema':1,'source':RELEASE,'bindings':mapping},out.getvalue().encode('utf-8-sig')

def js(obj):
    return json.dumps(obj,ensure_ascii=False,indent=1)+'\n'

def labels():
    props={row['道具编号']:row for row in table('equipped.csv')}
    return {row['编号']:dict(names=row['检索别名'],year=row['期别'],alias=props[row['编号']]['本版代号'])
            for row in table('directory.csv') if row['编号'] in props}

def previews(folder,codes):
    for code in sorted(codes):
        if code[0]=='V':continue
        for directory,tail in (('renders',''),('effects','-fx')):
            source=ROOT/directory/(code+'.webp')
            yield source,folder+code+tail+'.webp'

def pack(target,mode):
    from adaptor import ledger
    data=json.loads((GD/'armory.json').read_text())
    weapons=sorted(k for k,r in data['items'].items() if r['type']=='equipped')
    if mode=='mini':
        keys=MINI+PROFILES
    else:
        keys=weapons+PROFILES
    data=ledger(data,','.join(keys))
    # Only the assets used by this optional renderer belong in the map.
    for entry in data['items'].values():
        entry.pop('still',None)
        entry.pop('still_sha',None)
    files={r['animation']:r['animation_sha'] for r in data['items'].values()}
    assert len(files)==(24 if mode=='mini' else 256)
    data={k:data[k] for k in ('format_version','fps','items')}
    stub='archive16/'
    target.parent.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as temp:
        build=Path(temp)/target.name
        with zipfile.ZipFile(build,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=3) as z:
            for name in ('wardrobe.json','labels.json','picker.gd','dustline.tscn','dustline.gd','hands.gd','finish.gd','foreground.gd','framing.json','infection.gd','notice.gd','README.md'):
                z.write(VIEW/name,stub+name)
            maps=sorted((VIEW/'finish').glob('*.png'))
            assert len(maps)==12
            for m in maps+[VIEW/'finish/tiles.json']:
                z.write(m,stub+'finish/'+m.name)
            z.writestr(stub+'finish/.gdignore','')
            z.writestr(stub+'previews/.gdignore','')
            for source,filename in previews(stub+'previews/',keys):
                z.write(source,filename)
            z.write(STOCK,stub+'dustline.csv')
            z.write(GD/'archive_actor.gd',stub+'archive_actor.gd')
            z.write(GD/'trial/presentation.gd',stub+'trial/presentation.gd')
            z.write(VIEW/'Layer.otf',stub+'Layer.otf')
            z.write(VIEW/'OFL.txt',stub+'OFL.txt')
            z.writestr(stub+'armory.json',js(data))
            if mode!='link':
                z.writestr(stub+'models/.gdignore','')
                for i,(entry,sha) in enumerate(files.items(),1):
                    assert digest(ROOT/entry)==sha
                    z.write(ROOT/entry,stub+'models/'+entry)
                    if not i%40:print('DUST_MODELS',i,flush=True)
        check_zip(build)
        with zipfile.ZipFile(build) as z:
            if mode!='link':
                for entry,sha in files.items():
                    with z.open(stub+'models/'+entry) as f:assert hashlib.file_digest(f,'sha256').hexdigest()==sha
            assert json.loads(z.read(stub+'armory.json'))==data
            assert not any(n.startswith('/') or '..' in n or not n.startswith(stub) for n in z.namelist())
        os.replace(build,target)
    print('DUST_PACK_OK',mode,len(files),target.stat().st_size,digest(target),flush=True)

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('base',type=Path,help='Unmodified checkout of the Dustline game')
    p.add_argument('--check',action='store_true')
    p.add_argument('--mode',choices=['link','mini','full'],default='link')
    p.add_argument('--out',type=Path)
    a=p.parse_args()
    data,rows=build(a.base)
    if a.check or a.out:
        assert FILE.read_text()==js(data)
        assert LABELS.read_text()==js(labels())
        assert STOCK.read_bytes()==rows
    else:
        FILE.write_text(js(data));STOCK.write_bytes(rows)
        LABELS.write_text(js(labels()))
    if a.out:pack(a.out,a.mode)
if __name__=='__main__':main()
