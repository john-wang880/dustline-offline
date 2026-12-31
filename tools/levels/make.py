"""Run with Blender 4.3 or later. Usage is in tools/levels/README.md."""
from pathlib import Path
import sys
import argparse
sys.path.insert(0,str(Path(__file__).parent))
parser=argparse.ArgumentParser()
parser.add_argument('sites',nargs='+',choices=['pass','quarry','harbor','astrolabe','aurora'])
parser.add_argument('--blends',type=Path)
parser.add_argument('--out',type=Path,help='Only change the generated GLB and collision directory')
parser.add_argument('--quick',action='store_true',help='Skip vertex occlusion for layout iteration.')
args=parser.parse_args(sys.argv[sys.argv.index('--')+1:])
if args.blends: args.blends.mkdir(exist_ok=True,parents=True)
if args.out:
    import kiln
    kiln.ART=args.out.resolve()
for name in args.sites:
    site=__import__({'pass':'citadel','quarry':'works','harbor':'harbor','astrolabe':'astrolabe','aurora':'aurora'}[name]).create()
    path=args.blends/('Dustline-'+name+'.blend') if args.blends else None
    site.build(path,args.quick)
    del site
