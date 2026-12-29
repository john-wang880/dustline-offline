"""Merge selected replacement performances without changing the original ledger.

IDs, skeletons, clip keys and time codes are compatibility contracts. Updated
geometry, cameras and materials must always travel with the new file hashes.
Paths returned here are relative to the repository root, even for edition 02.
"""
from pathlib import Path
import argparse, csv, json
from ledger import ROOT, table
from distribute import digest

FORMS=tuple('V%03d'%i for i in range(1,9))

def load(path):
    return json.loads(path.read_text(encoding='utf-8'))

def dump_csv(path,rows):
    assert rows,path
    path.parent.mkdir(parents=True,exist_ok=True)
    with path.open('w',newline='',encoding='utf-8-sig') as stream:
        writer=csv.DictWriter(stream,fieldnames=list(rows[0]),lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)

def edited(folder):
    if folder is None:return {}
    folder=Path(folder).resolve(strict=True)
    folder.relative_to(ROOT)
    rows={}
    for uid in FORMS:
        row=load(folder/'reports'/(uid+'.json'))
        assert row['id']==uid and row['edition']==2,uid
        rows[uid]=row
    return rows

def altered_paths(folder,report):
    uid=report['id']
    return {
        'blend':(folder/'cast'/(uid+'.blend')).relative_to(ROOT).as_posix(),
        'glb':(folder/'repertory'/(uid+'.glb')).relative_to(ROOT).as_posix(),
        'blend_bytes':str(report['size']),'glb_bytes':str(report['glb_size']),
        'sha256_blend':report['sha256'],'sha256_glb':report['sha256_glb'],
        'skins':str(report['meshes'])
    }

def performances(edition=None, *, subset=False):
    """Return compatible rows in the same order as performances.csv."""
    if edition is None:
        assert not subset
        return table('performances.csv')
    folder=Path(edition).resolve()
    reports=edited(folder)
    spans={uid:[] for uid in reports}
    for take in table('segments.csv'):
        uid=take['编号']
        if uid in spans:
            spans[uid].append((take['GLB动作名'],int(take['起始帧']),int(take['结束帧'])))
    result=[]
    for item in table('performances.csv'):
        uid=item['id']
        if uid not in reports:
            if not subset:result.append(item)
            continue
        r=reports[uid]
        assert item['rig']==uid and int(item['frames'])==r['frames'],uid
        assert int(item['bones'])==r['armature']==r['skin_bones'],uid
        assert len(r['segments'])==int(item['segments'])==r['clips']-1,uid
        assert [(t['key'],t['start'],t['end']) for t in r['segments']]==spans[uid],uid
        item.update(altered_paths(folder,r))
        result.append(item)
    assert set(reports)<={r['id'] for r in result}
    return result

def actors(edition=None, *, subset=False):
    reports=edited(edition)
    rows=[]
    for row in table('actors.csv'):
        uid=row['编号']
        if uid in reports:
            rec=reports[uid]
            paths=altered_paths(Path(edition).resolve(),rec)
            assert rec['term']==row['游戏资料词'] and rec['name']==row['本版代号']
            row.update({'造型方案':rec['statement'],'蒙皮网格':str(rec['meshes']),
                        '技能部件':str(rec['fx_parts']),'Blender工程':paths['blend'],'动画GLB':paths['glb']})
        elif subset:continue
        rows.append(row)
    return rows

def mutants(edition=None):
    rows=table('mutants.csv')
    for uid,report in edited(edition).items():
        item,=[r for r in rows if r['编号']==uid]
        item['外观要点']=report['statement']
    return rows

def cameras(edition=None,base=None):
    main=ROOT/'catalog'
    lenses=load(main/'lenses.json')
    tracks=load(base or main/'follow.json')
    if edition:
        cat=Path(edition)/'catalog'
        for data,file in [(lenses,'lenses.json'),(tracks,'follow.json')]:
            updated=load(cat/file)
            assert set(updated)==set(FORMS),file
            data.update(updated)
    return lenses,tracks

def comparison(folder):
    with (folder/'reports/cast_check.csv').open(encoding='utf-8-sig') as stream:
        data=list(csv.DictReader(stream))
    assert [r['id'] for r in data]==list(FORMS)
    return data

def export(folder):
    folder=folder.resolve(strict=True)
    cat=folder/'catalog'
    result=performances(folder,subset=True)
    reports=edited(folder)
    for r in result:
        for key in ('blend','glb'):
            file=ROOT/r[key]
            assert digest(file)==r['sha256_'+key],file
            assert file.stat().st_size==int(r[key+'_bytes']),file
    actors_ii=actors(folder,subset=True)
    takes=[r for r in table('segments.csv') if r['编号'] in FORMS]
    for name,rows in [('performances',result),('actors',actors_ii),('segments',takes),
                      ('mutants',mutants(folder))]:
        dump_csv(cat/(name+'.csv'),rows)
    if (folder/'reports/cast_check.csv').exists():
        verified=comparison(folder)
        for row in verified:
            r=reports[row['id']]
            assert r['frames']==int(row['frames']) and r['armature']==int(row['joints'])
            assert r['fx_parts']==int(row['moving_objects'])==int(row['active_skill_objects'])
        dump_csv(cat/'scene_compare.csv',verified)
    print('REVISIONS_OK',len(result),'subjects',len(takes),'clips',
          sum(int(r['frames']) for r in result),'frames',
          sum(r['fx_parts'] for r in reports.values()),'effects')

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder',type=Path)
    export(parser.parse_args().folder)
