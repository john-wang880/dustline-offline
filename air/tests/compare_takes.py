"""Compare an unmodified interleaved data set to a pose-indexed pack."""
from collections import Counter
from pathlib import Path
import argparse
import json
import sys
import zlib

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"tools"))
from pose_pages import restore


def records(root):
    meta=json.loads((root/"kit.json").read_bytes())
    banks=[(root/name).read_bytes() for name in meta["banks"]]

    def get(ref):
        i,start,length=ref
        return zlib.decompress(banks[i][start:start+length])

    pages=[get(ref) for ref in meta.get("poses", [])]
    for name,ref in sorted(meta["rigs"].items()):
        yield ("rig", name), {}, get(ref)
    for name,item in sorted(meta["weapons"].items()):
        raw=restore(item, get(item["block"]), pages)
        yield ("item", name), {k:v for k,v in item.items() if k!="block"}, raw


def compare(previous, current):
    counts=Counter()
    for before,after in zip(records(previous), records(current), strict=True):
        key,meta,raw=before
        if key[0]=="item" and key[1].startswith("D") and "shell" not in meta and "shell" in after[1]:
            # New render-only metadata, validated by package_win and shell_checks.
            # Compare every original attribute, mesh byte and motion sample.
            meta["shell"]=after[1]["shell"]
            counts["new shell pivots"]+=1
        if after[0]!=key or after[1]!=meta or after[2]!=raw:
            raise ValueError(f"changed data for {key}")
        counts[key[0]]+=1
        counts["frames"]+=meta.get("frames",0)
        counts["bytes"]+=len(raw)
    if not counts["bytes"]:
        raise ValueError("empty comparison")
    print("Original records identical",dict(counts))


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("previous", type=Path)
    parser.add_argument("current", type=Path)
    args=parser.parse_args()
    compare(args.previous,args.current)
