"""Reassemble the exported files from this checkout using only Python 3.9+."""
import argparse
import base64
import gzip
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import zlib

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
CHUNK = 1024 * 1024


def sha(data):
    return hashlib.sha256(data).hexdigest()


def file_digest(path):
    digest = hashlib.sha256()
    with path.open('rb') as source:
        for data in iter(lambda: source.read(CHUNK), b''):
            digest.update(data)
    return digest.hexdigest()


def inside(root, name):
    root = root.resolve()
    path = (root / name).resolve()
    if not path.is_relative_to(root) or path == root:
        raise ValueError(f'路径超出指定目录 {name}')
    return path


def load(name, expected):
    """The build machine keeps assembled videos and omits duplicate parts from its working tree."""
    disk = inside(ROOT, name)
    if disk.is_file():
        data = disk.read_bytes()
    elif name.startswith('delivery/volumes/') and (ROOT / '.git').exists():
        data = subprocess.check_output(['git', 'cat-file', 'blob', 'HEAD:' + name], cwd=ROOT)
    else:
        raise FileNotFoundError(name)
    if sha(data) != expected:
        raise ValueError(f'数据不匹配 {name}。请使用同一版的完整仓库。')
    return data


def sections(entry):
    if 'path' in entry:
        with inside(ROOT, entry['path']).open('rb') as source:
            yield from iter(lambda: source.read(CHUNK), b'')
    elif 'parts' in entry:
        for name, size, sig in entry['parts']:
            data = load(name, sig)
            if len(data) != size:
                raise ValueError(f'分卷大小不符 {name}')
            yield data
    else:
        path, sig, count = entry['zip']
        package = json.loads(gzip.decompress(load(path, sig)))
        if package['digest'] != entry['sha256'] or len(package['files']) != count:
            raise ValueError(f'分包清单不匹配 {path}')
        for header, name, content_sig, level, encoded_sig in package['files']:
            yield base64.b64decode(header, validate=True)
            data = load(name, content_sig)
            if level:
                compressor = zlib.compressobj(level, zlib.DEFLATED, -15)
                data = compressor.compress(data) + compressor.flush()
                if sha(data) != encoded_sig:
                    raise ValueError(f'{name} 压缩结果不匹配，请使用标准 CPython 和 zlib。')
            yield data
        yield base64.b64decode(package['tail'], validate=True)


def assemble(entry, output=None):
    h = hashlib.sha256()
    size = 0
    for block in sections(entry):
        h.update(block)
        size += len(block)
        if output is not None:
            output.write(block)
    if h.hexdigest() != entry['sha256'] or size != entry['size']:
        raise ValueError('恢复后的文件大小或 SHA-256 校验失败')


def restore(entry, target):
    if target.exists():
        if target.is_file() and file_digest(target) == entry['sha256']:
            return '已存在且校验通过'
        raise FileExistsError(f'保留已有文件 {target}。请另选输出目录。')
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as directory:
        staged = Path(directory) / 'restore.part'
        with staged.open('xb') as stream:
            assemble(entry, stream)
        if target.exists():
            raise FileExistsError(target)
        os.replace(staged, target)
    return '已恢复并校验'


def main():
    parser = argparse.ArgumentParser(description='Archive 16 离线备份恢复工具')
    parser.add_argument('files', nargs='*', help='交付文件名，省略时列出可用文件')
    parser.add_argument('--out', type=Path, default=ROOT.parent / 'Archive16-restored', help='输出目录')
    parser.add_argument('--all', action='store_true', help='处理所有文件')
    parser.add_argument('--verify', action='store_true', help='在内存中还原并校验，不写文件')
    args = parser.parse_args()
    records = json.loads((HERE / 'index.json').read_text(encoding='utf-8'))
    if args.all and args.files:
        parser.error('--all 和文件名只能选一种')
    if not args.files and not args.all and not args.verify:
        for key, row in records.items():
            print(f"{row['size']:>12,}  {key}")
        print('可加文件名恢复单件，或加 --verify 检查全部文件。')
        return 0
    selected = args.files or list(records)
    missing = [name for name in selected if name not in records]
    if missing:
        parser.error('未收录 ' + ', '.join(missing))
    errors = 0
    total = 0
    for key in selected:
        try:
            entry = records[key]
            if args.verify:
                assemble(entry)
                msg = '校验通过'
            else:
                msg = restore(entry, inside(args.out, key))
            total += entry['size']
            print(msg, key, flush=True)
        except (OSError, ValueError, KeyError, zlib.error, subprocess.CalledProcessError) as exc:
            errors += 1
            print('失败', key, exc, file=sys.stderr, flush=True)
    print(f'完成 {len(selected) - errors} 项，共 {total:,} 字节。失败 {errors} 项。')
    return int(errors > 0)


if __name__ == '__main__':
    sys.exit(main())
