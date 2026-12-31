"""Read Blender take metadata without modifying source files. Run with Blender -b."""
import argparse
from pathlib import Path
import sys
import json
import csv

import bpy

ROOT=Path(__file__).resolve().parents[2]

def inspect(uid,where):
    result=[]
    for key in ('equipped','foreground'):
        path=where/key/(uid+'.blend')
        bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
        scene=bpy.context.scene
        takes=json.loads(scene['段落'])
        rate=scene.render.fps/scene.render.fps_base
        assert rate==24 and scene.frame_start==1 and scene.frame_end==takes[-1]['end']
        assert scene.get('模型编号',uid)==uid
        cameras=sorted(c.name[:2] for c in scene.objects if c.type=='CAMERA')
        if key=='foreground':assert {'07','08'}<=set(cameras)
        result.append(takes)
    assert result[0]==result[1],uid
    return result[0]

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',required=True,type=Path)
    parser.add_argument('--edition',type=Path,default=ROOT)
    parser.add_argument('--ids')
    args=parser.parse_args(sys.argv[sys.argv.index('--')+1:])
    items=list(csv.DictReader((ROOT/'catalog/gameplay.csv').open(encoding='utf-8-sig')))
    ids=args.ids.split(',') if args.ids else [r['编号'] for r in items]
    assert set(ids)<={r['编号'] for r in items}
    args.out.parent.mkdir(parents=True,exist_ok=True)
    with args.out.open('w',encoding='utf-8') as fd:
        for uid in ids:
            row={'id':uid,'takes':inspect(uid,args.edition)}
            print(json.dumps(row,ensure_ascii=False,separators=(',',':')),file=fd,flush=True)
    print('Paired native takes checked',len(ids))

if __name__=='__main__':
    main()
