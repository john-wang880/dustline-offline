"""Add two cosmetic rucksacks from the companion annex, keeping other blocks."""
import argparse
from hashlib import sha256
from pathlib import Path
from refresh_arms import Geometry, Pack, ROOT, assemble, merge


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('annex', type=Path)
    args = parser.parse_args()
    manifest = {name: dig for dig, name in (line.split(None, 1) for line in
                (args.annex / 'SHA256SUMS').read_text().splitlines())}
    pack = Pack()
    for item in ('F020', 'F021'):
        name = 'glb/' + item + '.glb'
        src = args.annex / name
        if sha256(src.read_bytes()).hexdigest() != manifest[name]:
            raise ValueError(name)
        info, raw = assemble(dict(id=item, shape='pack'), Geometry(src))
        if [p[0] for p in info['parts']] != ['r_body']:
            raise ValueError(info['parts'])
        pack.add(item, info, raw)
    source = ROOT / 'armory/efh.dlm'
    dest = source.with_suffix('.dlm.new')
    merge(source, pack, dest)
    dest.replace(source)


if __name__ == '__main__':
    main()
