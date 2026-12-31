"""Verify the Windows launcher's one-time import using throwaway SOL fixtures."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile


def sample(value):
    payload = (b'TCSO\0\4' + bytes(5) + b'\tDustline9' + bytes(3) + b'\3'
               + b'\x0fversion\4\1\0\7map\4' + bytes([value, 0]))
    return b'\0\xbf' + len(payload).to_bytes(4, 'big') + payload


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('program', type=Path)
    p.add_argument('--wine', help='Wine executable for a non-Windows test host')
    a = p.parse_args()
    base = ([a.wine] if a.wine else []) + [str(a.program.resolve())]
    with tempfile.TemporaryDirectory() as folder:
        def check(name, expect):
            subprocess.run(base+[name, 'yes' if expect else 'no'], cwd=folder, check=True)

        def root(name):
            return Path(folder, name, 'saves', 'localhost')

        def make(path, data, stamp):
            path.parent.mkdir(exist_ok=True, parents=True)
            path.write_bytes(data)
            os.utime(path, (1600000000 + stamp,)*2)
            return path

        name = 'Dustline9.sol'
        check('empty', False)
        old = Path('Dustline.swf', name)
        r = root('old')
        make(r / 'first' / old, sample(1), 1)
        make(r / 'empty' / old, b'', 5)
        make(r / 'wrong' / old, sample(2).replace(b'Dustline9', b'NotAGame9'), 6)
        make(r / 'truncated' / old, sample(3)[:-1], 7)
        make(r / 'copy' / 'Game.swf' / name, sample(4), 8)
        make(r / 'bad' / old, b'x' * 150, 9)
        make(r / '中文 路径' / 'vn' / old, sample(6), 2)
        preserved = {f: f.read_bytes() for f in r.rglob('*.sol')}
        check('old', True)
        assert (r/name).read_bytes() == sample(6)
        make(r/'later'/old, sample(7), 10)
        check('old', False)
        assert (r/name).read_bytes() == sample(6)
        assert all(f.read_bytes()==raw for f,raw in preserved.items())
        r = root('existing')
        make(r/name, b'untouched', 1)
        make(r/'sub'/old, sample(5), 2)
        check('existing', False)
        assert (r/name).read_bytes() == b'untouched'
        r = root('invalid')
        make(r/'sub'/old, sample(4)[:20], 1)
        check('invalid', False)
        assert not (r/name).exists()
    print('5 isolated profile cases passed')


if __name__ == '__main__':
    main()
