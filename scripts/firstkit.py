"""Build the smaller paired .blend and .glb first-person studio kits."""
import argparse,csv,hashlib,io,json,os,shutil,tempfile,zipfile
from pathlib import Path
from ledger import ROOT,table
from distribute import digest,check_zip
from adaptor import PACKS

THIS=ROOT/'integration/firstperson'
STAGE=ROOT/'integration/dustline'
MINI={key for key in PACKS['starter'] if key[0] in 'ABCD'}
ALL={r['道具编号'] for r in table('equipped.csv')}
assert len(MINI)==12 and len(ALL)==248


def select(rows,ids,field='id'):
    return [r for r in rows if r[field] in ids]


def ledger(path):
    with path.open(encoding='utf-8-sig') as s:
        return list(csv.DictReader(s))


def pages(rows):
    out=io.StringIO()
    t=csv.DictWriter(out,rows[0].keys(),lineterminator='\n')
    t.writeheader()
    t.writerows(rows)
    return out.getvalue().encode('utf-8-sig')


def manifest(glbs,studies=None):
    from arm_updates import segments
    studies=studies or {}
    profiles=json.loads((STAGE/'framing.json').read_text())
    categories={r['道具编号']:r['类别'] for r in table('equipped.csv')}
    items={r['id']:dict(title=r['name'],category=categories[r['id']],sha256=r['sha256'],frames=int(r['frames']),
            rig=r['rig'],profile=profiles[r['id']],clips=[]) for r in glbs}
    for uid,r in studies.items():
        if uid not in items:continue
        assert items[uid]['sha256']==r['foreglb']['sha256'] and items[uid]['frames']==r['held']['frames'],uid
        if 'framing' in r['foreglb']:
            profile=r['foreglb']['framing']
            assert list(profile.keys()) and all(len(profile[k])==6 for k in ('hip','aim','load'))
            items[uid]['profile']=profile
    for s in segments(studies,all_rows=True):
        if s['编号'] in items:
            items[s['编号']]['clips'].append(dict(key=s['GLB动作名'],title=s['动作名称'],start=int(s['起始帧']),end=int(s['结束帧'])))
    return json.dumps(dict(version=1,fps=24,items=items),ensure_ascii=False,separators=(',',':'))+'\n'


def sample_docs(glbs,studies=None):
    yield 'fp/manifest.json',manifest(glbs,studies).encode()
    for name in ('project.godot','preview.gd','preview.tscn','fp/hands.gd','fp/README.md','Studio.otf','OFL.txt'):
        yield name,(THIS/name).read_bytes()
    yield 'fp/finish.gd',(STAGE/'finish.gd').read_bytes()
    for filename in sorted((STAGE/'finish').glob('*')):
        if filename.suffix in ('.png','.json'):
            yield 'fp/finish/'+filename.name,filename.read_bytes()
    yield 'fp/finish/.gdignore',b''


def source_files(check=False):
    """Populate the local Godot project with its generated files only."""
    rows=sorted(table('foreglb.csv'),key=lambda r:r['id'])
    assert {r['id'] for r in rows}==ALL
    count=0
    for rel,body in sample_docs(rows):
        if rel not in ('fp/manifest.json','fp/finish.gd') and not rel.startswith('fp/finish/'):continue
        dest=THIS/rel
        if check:assert dest.read_bytes()==body,dest
        else:
            dest.parent.mkdir(parents=True,exist_ok=True)
            if not dest.is_file() or dest.read_bytes()!=body:dest.write_bytes(body)
        count+=1
    print('FIRSTPERSON_PROJECT',len(rows),'items',count,'generated files')

def prepare(args):
    from edition_index import chosen, source as local_folder
    from arm_updates import segments, equipped
    folder=local_folder(args.arms)
    revised=chosen(folder,args.arm_ids)
    ids=MINI if args.mini else ALL
    if args.studies_only:
        assert revised and not args.mini
        ids=set(revised)
    revisions={u:r for u,r in revised.items() if u in ids}
    overrides={}
    if revisions and args.blend_list:
        report=folder/'catalog/foreground.csv'
        for row in ledger(report):
            if row['id'] in revisions:
                overrides[row['id']]=row
        assert set(overrides)==set(revisions),'Run forearms.py --verify --arms before packaging'
    charts={}
    shots={}
    for base,report,name in [(args.blend,args.blend_list,'foreground'),(args.glb,args.glb_list,'foreglb')]:
        if not report:continue
        charts[name]=sorted(select(ledger(report),ids),key=lambda r:r['id'])
        assert {r['id'] for r in charts[name]}==ids
        for row in charts[name]:
            uid=row['id']
            if uid in revisions:
                rec=revisions[uid]
                fields=overrides[uid] if name=='foreground' else rec['foreglb']
                row.update({k:fields[k] for k in row})
                assert row['sha256']==rec['files'][name]['sha256']
                assert int(row['frames'])==rec['held']['frames'],uid
                assert row['source_sha256']==rec['files']['equipped' if name=='foreground' else 'playback']['sha256']
                source=folder/rec['files'][name]['path']
            else:source=base/Path(row['path']).name
            assert row['path']==name+'/'+source.name and source.stem==uid,source
            assert digest(source)==row['sha256'],source
            shots[row['path']]=(source,row['sha256'])
    target=args.out
    if args.sample_only:
        assert not args.blend_list and 'foreglb' in charts
        shots={}
    if not (args.sample_only or args.sample):
        assert len(charts)==2
    assert charts and target.suffix=='.zip'
    target.parent.mkdir(parents=True,exist_ok=True)
    root='Archive16/'
    with tempfile.TemporaryDirectory(dir=target.parent) as temp:
        path=Path(temp)/target.name
        with zipfile.ZipFile(path,'w',zipfile.ZIP_DEFLATED,compresslevel=3) as z:
            guide=(THIS/'README.md').read_text()
            if args.sample_only or args.sample:
                for name,content in sample_docs(charts['foreglb'],revisions):
                    z.writestr(root+'FirstPerson/'+name,content)
                intro=(THIS/'fp/README.md').read_text()
                guide=(intro if args.sample_only else (guide+'\n\n'+intro))
            if revisions:
                guide=('本包使用第二版配套镜头的条目为 '+ '、'.join(sorted(revisions))+'。\n\n'
                       '帧段表与当前模型一起更新。使用包内的目录与动作清单可以保持同步。\n\n'+guide)
            z.writestr(root+'使用说明.md',guide.encode('utf-8-sig'))
            for name,rows in charts.items():
                z.writestr(root+'catalog/'+name+'.csv',pages(rows))
            z.writestr(root+'catalog/segments.csv',pages(select(segments(revisions,all_rows=True),ids,'编号')))
            z.writestr(root+'catalog/firstperson.csv',
                pages([{k:v for k,v in r.items() if k not in ('Blender工程','动画GLB')} for r in
                       select(equipped(folder,revisions,all_rows=True),ids,'道具编号')]))
            for name,(source,sha) in shots.items():
                z.write(source,root+name,compress_type=zipfile.ZIP_STORED if name.endswith('.blend') else zipfile.ZIP_DEFLATED)
        check_zip(path)
        with zipfile.ZipFile(path) as z:
            for name,(source,sha) in shots.items():
                with z.open(root+name) as entry:assert hashlib.file_digest(entry,'sha256').hexdigest()==sha
        os.replace(path,target)
    print('ARMS_ZIP_OK',len(ids),len(shots),target.name,digest(target),flush=True)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--blend',type=Path)
    p.add_argument('--blend-list',type=Path)
    p.add_argument('--glb',type=Path)
    p.add_argument('--glb-list',type=Path)
    p.add_argument('--mini',action='store_true')
    p.add_argument('--arms',type=Path,help='Use matching first-person study replacements')
    p.add_argument('--arm-ids',help='Comma-separated subset of compatible replacements')
    p.add_argument('--studies-only',action='store_true',help='Distribute the replacements only')
    p.add_argument('--sample',action='store_true')
    p.add_argument('--sample-only',action='store_true')
    p.add_argument('--out',type=Path)
    p.add_argument('--project',action='store_true',help='Rebuild in-repository Godot demo support files')
    p.add_argument('--check',action='store_true',help='Check existing in-repository project files')
    args=p.parse_args()
    if args.check or args.project:source_files(check=args.check)
    elif not args.out or not args.glb_list or not args.glb:p.error('need --out, --glb and --glb-list for ZIP mode')
    else:prepare(args)
