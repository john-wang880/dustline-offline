"""Produce a second, optional set of original prop studies beside the earlier set."""
import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from edition_arms import DESIGNS,export
from edition_arms.output import TARGETS

def main(argv):
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--ids',default=','.join(DESIGNS))
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('--targets',default=','.join(TARGETS),
                        help='Comma-separated directory names or static,fx,held,first')
    parser.add_argument('--width',type=int,default=1600)
    parser.add_argument('--samples',type=int,default=24)
    args=parser.parse_args(argv)
    ids=list(dict.fromkeys(args.ids.split(',')))
    if set(ids)-set(DESIGNS):parser.error('Unknown ID')
    if args.width<128 or args.samples<1:parser.error('Invalid render settings')
    for uid in ids:
        export(uid,args.out,args.targets,width=args.width,samples=args.samples)

if __name__=='__main__':
    main(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:])
