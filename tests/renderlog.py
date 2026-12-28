"""Match Blender COUNT and saved file records against canonical mesh counts.

Pass a directory of final PNGs and one or more logs produced with workshop.py.
Raw session logs and absolute paths are never written to the repository.
"""
from pathlib import Path
import argparse, csv, hashlib, re, sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from ledger import table


def digest(p):
    with p.open('rb') as f:
        return hashlib.file_digest(f,'sha256').hexdigest()


def records(log):
    known={}
    with log.open(encoding='utf-8',errors='replace') as f:
        for line in f:
            if m:=re.fullmatch(r'COUNT ([A-Z]\d{3}) · (.+) (\d+) (\d+) \(.+\)\s*',line):
                uid,name,n,v=m.groups()
                known[uid]=(name,int(n),int(v))
            if m:=re.fullmatch(r"Saved: '(.+/([A-Z]\d{3})\.png)'\s*",line):
                p,uid=m.groups()
                if uid in known:
                    yield uid,Path(p),known.pop(uid)


def run():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('png',type=Path)
    p.add_argument('logs',nargs='+',type=Path)
    p.add_argument('--partial',action='store_true')
    p.add_argument('--check-report',type=Path)
    args=p.parse_args()
    library={r['id']:(r['name'],int(r['parts']),int(r['vertices'])) for r in table('components.csv')}
    have={f.stem:f for f in args.png.glob('*.png')}
    assert have and have.keys()<=library.keys()
    if not args.partial:assert have.keys()==library.keys(),sorted(library.keys()-have.keys())
    logs={}
    for log in args.logs:
        for k,path,data in records(log):
            if k in have and path.exists():
                logs.setdefault(k,[]).append((path,data))
    issued={}
    if args.check_report:
        with args.check_report.open(encoding='utf-8-sig') as f:
            issued={r['id']:r['sha256_png'] for r in csv.DictReader(f)}
        assert issued.keys()==have.keys()
    distinct=set()
    errors=[]
    for k,file in sorted(have.items()):
        sha=digest(file)
        assert sha not in distinct,(k,'duplicated image')
        distinct.add(sha)
        if issued:assert issued[k]==sha,k
        evidence=[(path.parent.name,data) for path,data in logs.get(k,[]) if digest(path)==sha]
        if library[k] not in [r[1] for r in evidence]:
            errors.append((k,library[k],evidence))
    if errors:
        for entry in errors:print('MISMATCH',entry)
        raise ValueError(f'{len(errors)} unmatched results')
    print('RENDERLOG_OK',len(distinct),'references',len(library))

if __name__=='__main__':run()
