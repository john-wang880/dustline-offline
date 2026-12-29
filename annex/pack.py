"""Verify the checked-in annex and optionally distribute it as a single ZIP.

The --refresh step is for maintainers after a rebuild. Packing a checked-in
release needs only Python's standard library and never rewrites the sources.
"""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import struct
import sys
import tempfile
import zipfile
sys.dont_write_bytecode=True
from register import ROOT, META, SOURCES, filenames, sha, sheet

OTHER = ['README.md','Annex.jpg','index.csv','sources.csv','validation.json',
         'khronos-static.json','khronos-motion.json']
NAMES = OTHER + [name for uid in META for name in filenames(uid)]
HASHES = 'SHA256SUMS'
PREFIX = 'Archive16/annex/'


def refresh():
    from board import diagram
    rows = []
    for uid,(term,group,kind,art,fx,_,reason) in META.items():
        rows.append([uid,term,group,kind,art,fx,reason,*filenames(uid)])
    sheet(ROOT/'index.csv',['编号','资料检索名','分类','用途','本版造型','本版动效','区分依据',
          '静态工程','静态 GLB','动作工程','带动作 GLB','透明外观','透明动效'],rows)
    sheet(ROOT/'sources.csv',['编号','资料日期','检索词','出处','能确认的内容'],SOURCES)
    diagram(ROOT,ROOT/'Annex.jpg')
    verify_files()
    (ROOT/HASHES).write_text(''.join(sha(ROOT/name)+'  '+name+'\n' for name in NAMES),
                              encoding='utf-8')


def verify_files():
    for name in NAMES:
        f=ROOT/name
        if not f.is_file() or f.is_symlink() or f.stat().st_size<128:
            raise ValueError(f'Invalid or missing file {f}')
    for name in ('khronos-static.json','khronos-motion.json'):
        k=json.loads((ROOT/name).read_text(encoding='utf-8'))
        assert k['files']==len(META) and k['errors']==k['warnings']==0,k
    report=json.loads((ROOT/'validation.json').read_text(encoding='utf-8'))
    assert {(entry['id'],entry['mode']) for entry in report}=={
        (uid,key) for uid in META for key in ['static','FX']}
    assert len(report)==2*len(META)
    for entry in report:
        motion=entry['mode']=='FX'
        assert entry['max_transform_error']<1e-5 and entry['loop_error']<1e-5
        assert entry['sampled_frames']==(48 if motion else 1)
        for i,field in enumerate(['blend_sha256','glb_sha256']):
            key=filenames(entry['id'])[int(motion)*2+i]
            assert sha(ROOT/key)==entry[field],f'Stale validation for {key}'
    with (ROOT/'index.csv').open(encoding='utf-8-sig') as f:
        rows=list(csv.reader(f))[1:]
        assert {r[0] for r in rows}==set(META)
        for row in rows:
            assert tuple(row[-6:])==filenames(row[0])
            assert row[1]==META[row[0]][0]
    with (ROOT/'sources.csv').open(encoding='utf-8-sig') as f:
        assert list(map(tuple,list(csv.reader(f))[1:]))==SOURCES
    for uid in META:
        for name in filenames(uid)[4:]:
            data=(ROOT/name).read_bytes()
            assert data.startswith(b'\x89PNG\r\n\x1a\n')
            width,height,depth,color=struct.unpack_from('>IIBB',data,16)
            assert min(width,height)>=900 and (depth,color)==(8,6)
    total=sum((ROOT/name).stat().st_size for name in NAMES)
    assert total<120*1000*1000,total
    print('ANNEX_FILES',len(META),len(NAMES)+1,'files',total,'bytes')


def checksums():
    actual={name:sha(ROOT/name) for name in NAMES}
    declared={}
    for line in (ROOT/HASHES).read_text(encoding='utf-8').splitlines():
        value,filename=line.split('  ',1)
        declared[filename]=value
    if actual!=declared:
        raise ValueError('Manifest does not match artifacts. Recheck the build before releasing.')
    return {**actual,HASHES:sha(ROOT/HASHES)}


def package(target):
    sources=checksums()
    target=target.resolve()
    if target.suffix.lower()!='.zip':raise ValueError('Expected .zip')
    target.parent.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        output=Path(tmp)/target.name
        with zipfile.ZipFile(output,'w') as z:
            for name in sources:
                info=zipfile.ZipInfo(PREFIX+name)
                info.external_attr=0o100644<<16
                info.compress_type=(zipfile.ZIP_STORED if name.endswith(('.blend','.jpg','.png'))
                                    else zipfile.ZIP_DEFLATED)
                z.writestr(info,(ROOT/name).read_bytes(),compresslevel=5)
        with zipfile.ZipFile(output) as z:
            assert sorted(z.namelist())==sorted(PREFIX+k for k in sources)
            for name,expected in sources.items():
                assert hashlib.sha256(z.read(PREFIX+name)).hexdigest()==expected,name
        os.replace(output,target)
    print('ANNEX_ZIP_OK',target,target.stat().st_size,sha(target))


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--refresh',action='store_true')
    parser.add_argument('--out',type=Path)
    args=parser.parse_args()
    if args.refresh:refresh()
    else:verify_files()
    checksums()
    if args.out:package(args.out)
