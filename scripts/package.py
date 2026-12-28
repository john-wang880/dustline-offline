"""Assemble the per-chapter Blender library and/or the all-in-one book.

Run in regular Python. Each file is created in an isolated Blender process,
reopened and verified. Run readback.py separately for the slower mesh audit.
"""
import argparse
import os
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

from ledger import CHAPTERS, ROOT, read_rows, chap


def assemble(executable, threads, out, source, group=None):
    out = out.resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    print('ASSEMBLING', out.name, flush=True)
    # Use the same volume for an atomic per-volume replacement.
    with TemporaryDirectory(dir=out.parent) as scratch:
        temp = Path(scratch) / out.name
        argv = [executable, '-b', '-t', str(threads), '--factory-startup',
                '--python-exit-code', '1', '--python', str(ROOT / 'scripts/shelf.py'), '--',
                '--thumbs', str(source), '--out', str(temp), '--verify']
        argv += ['--only', group] if group else ['--cover']
        subprocess.run(argv, check=True)
        if not temp.exists() or temp.stat().st_size < 100000:
            raise ValueError(f'Empty output {out.name}')
        os.replace(temp, out)
        table = Path(scratch) / 'blender_assets.cats.txt'
        os.replace(table, out.parent / table.name)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--blender', default='blender')
    p.add_argument('--threads', type=int, default=4)
    p.add_argument('--thumbs', type=Path, default=ROOT / 'renders')
    p.add_argument('--library', type=Path, default=ROOT / 'library')
    p.add_argument('--master', type=Path,
                   help='optional separate .blend with the 00 showcase and all chapters')
    p.add_argument('--only', default='',
                   help='comma-separated chapter names or numbers, e.g. 1,6,弓弩')
    p.add_argument('--master-only', action='store_true')
    args = p.parse_args()
    exe = shutil.which(args.blender)
    if not exe:
        p.error('Blender executable not found')
    if args.master_only and (not args.master or args.only):
        p.error('--master-only needs --master and no --only')
    if args.master and args.master.resolve().parent == args.library.resolve():
        p.error('Choose a separate location for the combined file to avoid duplicate catalog entries')
    groups = set()
    if not args.master_only:
        if args.only:
            for item in args.only.split(','):
                if item.isdigit() and 1 <= int(item) <= len(CHAPTERS):
                    groups.add(CHAPTERS[int(item)-1])
                elif item in CHAPTERS:
                    groups.add(item)
                else:
                    p.error('Unknown chapter '+item)
        else:
            groups.update(CHAPTERS)
    source = args.thumbs.resolve()
    missing = [r['id'] for r in read_rows() if (args.master or r['group'] in groups) and not
               any((source / (r['id']+ext)).is_file() for ext in ('.png','.webp'))]
    if missing:
        p.error('Missing thumbnail files for '+', '.join(missing))
    for group in CHAPTERS:
        if group in groups:
            assemble(exe, args.threads, args.library / (chap(group)+'.blend'), source, group)
    if args.master:
        assemble(exe, args.threads, args.master, source)
    print('ASSEMBLED', len(groups), 'chapters', int(bool(args.master)), 'combined')


if __name__ == '__main__':
    main()
