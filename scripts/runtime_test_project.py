"""Materialize a release layout for Godot tests. Never run the editor on the source GLBs.

The Python tests below consume GLBs read-only, outside the res:// tree. The local
hard links keep repeated QA passes affordable. Use adaptor.py --zip to distribute.
"""
from pathlib import Path
import argparse
import os
import shutil

import adaptor
from ledger import ROOT
from distribute import digest


def prepare(dest,edition,arms,scene,copy):
    out=dest.resolve()
    if out.is_relative_to(ROOT) or ROOT.is_relative_to(out):
        raise ValueError('Choose an unused directory outside the repository.')
    doc=adaptor.build()
    remap=adaptor.replacements(doc,edition,arms)
    out.mkdir(parents=True,exist_ok=False)
    project=out/'integration/godot'
    ignore=shutil.ignore_patterns('.godot','*.uid','*.import','armory.json','*.tmp','*~')
    shutil.copytree(adaptor.DEST,project,ignore=ignore)
    (project/'armory.json').write_text(adaptor.text(doc),encoding='utf-8')
    config=project/'project.godot'
    config.write_text(config.read_text(encoding='utf-8').replace('res://studio.tscn','res://'+scene+'.tscn'),encoding='utf-8')
    total=0
    for row in doc['items'].values():
        for k in ('animation','still'):
            if k not in row:continue
            rel=row[k]
            path=remap.get(rel,ROOT/rel)
            assert digest(path)==row[k+'_sha'],path
            target=out/rel
            assert target.resolve().is_relative_to(out)
            target.parent.mkdir(parents=True,exist_ok=True)
            if copy:shutil.copyfile(path,target)
            else:os.link(path,target)
            total+=1
    print('GODOT_STAGE_OK',project,len(doc['items']),total,len(remap),'replaced',','.join(
        k for k,v in doc['items'].items() if v.get('edition')==2))


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--edition',type=Path)
    p.add_argument('--arms',type=Path)
    p.add_argument('--scene',choices=('studio','range/range','trial/trial'),default='range/range')
    p.add_argument('--copy',action='store_true',help='Use independent GLBs if testing writes to them.')
    prepare(**{('dest' if k=='out' else k):v for k,v in vars(p.parse_args()).items()})
