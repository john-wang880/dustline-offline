"""Compile the user's Archive16 glTF pieces for the offline game.

Run this with Python 3.11+, NumPy and zstandard. Each file holds separately
seekable Zstandard blocks so the locker never loads the whole catalogue.
The source geometry stays in metres, Y up and +X along the barrel.
"""
from __future__ import annotations

import argparse
import csv
import json
import struct
from collections import defaultdict
from pathlib import Path

import numpy as np
import zstandard as zstd

ROOT = Path(__file__).resolve().parents[1]
TYPES = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
COUNTS = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)


class Geometry:
    def __init__(self, path):
        raw = path.read_bytes()
        magic, version, size, n, tag = struct.unpack_from('<4sIII4s', raw)
        assert magic == b'glTF' and version == 2 and len(raw) == size and tag == b'JSON'
        self.src = json.loads(raw[20:20+n])
        self.data = memoryview(raw)[28+n:]
        self.shades = [self.material(m) for m in self.src['materials']]

    def accessor(self, idx):
        a = self.src['accessors'][idx]
        view = self.src['bufferViews'][a['bufferView']]
        z = np.dtype(TYPES[a['componentType']])
        columns = COUNTS[a['type']]
        stride = view.get('byteStride', z.itemsize * columns)
        return np.ndarray((a['count'], columns), dtype=z, buffer=self.data,
                          offset=view.get('byteOffset', 0)+a.get('byteOffset', 0),
                          strides=(stride, z.itemsize))

    def material(self, mat):
        pbr = mat['pbrMetallicRoughness']
        rgb = np.array(pbr['baseColorFactor'][:3])
        srgb = np.where(rgb < .0031308, rgb * 12.92, 1.055 * rgb**(1/2.4) - .055)
        emission = max(mat.get('emissiveFactor', [0]))
        emission *= mat.get('extensions', {}).get('KHR_materials_emissive_strength', {}).get('emissiveStrength', 1)
        attrs = [*srgb, pbr.get('metallicFactor', 1), pbr.get('roughnessFactor', 1), min(1, emission/3)]
        return np.rint(np.array(attrs) * 255).astype('f') / 255

    def surfaces(self, node):
        for part in self.src['meshes'][node['mesh']]['primitives']:
            a = part['attributes']
            assert part.get('mode', 4) == 4
            pos = self.accessor(a['POSITION'])
            norm = self.accessor(a['NORMAL'])
            mat = np.broadcast_to(self.shades[part['material']], (len(pos), 6))
            # Godot uses clockwise front faces.
            idx = self.accessor(part['indices']).reshape(-1, 3)[:, [0, 2, 1]].astype('<i4')
            yield pos, norm, mat, idx, a


def pack_mesh(segments, rigged=False):
    offset = 0
    tris, fields = [], []
    for pos, normals, shade, triangles, *skin in segments:
        tris.append(triangles+offset)
        fields.append(np.column_stack([pos, normals, shade, *skin]))
        offset += len(pos)
    data = np.vstack(fields).astype('<f4', copy=False)
    triangles = np.vstack(tris).astype('<i4', copy=False)
    # Remove seams that differed only in the unused texture channel.
    # Grid steps are < 0.04 mm for positions and < 0.06 degrees for normals.
    for col, scale in [(slice(3), 32768), (slice(3, 6), 2048)]:
        data[:, col] = np.rint(data[:, col] * scale) / scale
    assert np.isfinite(data).all()
    token = np.ascontiguousarray(data).view('V%d' % (data.shape[1] * 4)).reshape(-1)
    _, idx, undo = np.unique(token, return_index=True, return_inverse=True)
    # Reorder by first appearance to keep the vertex cache hot.
    order = np.argsort(idx)
    data = data[idx[order]]
    remap = np.empty(len(order), dtype='<i4')
    remap[order] = np.arange(len(order))
    triangles = remap[undo.reshape(-1)[triangles]]
    arrays = [data[:, :3], data[:, 3:6], data[:, 6:10], data[:, 10:12], triangles]
    if rigged:
        arrays += [data[:, 12:16].astype('<i4'), data[:, 16:20]]
    body = b''.join(x.tobytes(order='C') for x in arrays)
    return len(data), triangles.size, body


def assemble(entry, glb, sections=None):
    groups = defaultdict(list)
    offsets = defaultdict(int)
    mounts = {}
    def visit(i, offset):
        n = glb.src['nodes'][i]
        assert 'scale' not in n and 'rotation' not in n and 'matrix' not in n
        offset = offset + np.array(n.get('translation', (0, 0, 0)), dtype='f')
        for child in n.get('children', []):
            visit(child, offset)
        if 'mesh' not in n:
            return
        part = n['name'][5:]
        side = 'l' if part.startswith(('左 ', '配刃 ')) else 'r'
        name = part.split(' ', 1)[-1] if part.startswith(('左 ', '右 ', '手枪 ', '配刃 ')) else part
        label = 'body'
        if entry['id'][0] in 'ABHE':
            if (any(tag in name for tag in ('弹匣', '弹鼓', '弹箱', '供弹箱', '螺旋筒', '钢质弯匣', '后置匣套', '匣底饰盖'))
                    and not (entry['id']=='A093' and name=='弹匣座')):
                label = 'mag'
            elif '套筒' in name or name in ('滑套', '拉柄', '枪机', '枪机饰件') or (entry['id']=='A009' and name=='侧柄'):
                label = 'bolt'
            elif '枪托' in name:
                label = 'stock'
            elif entry['shape']=='rotary' and any(t in name for t in ('管','旋','箍','前端')):
                label = 'rotor'
            elif '主箭' in name or '弓弦' in name:
                label = 'arrow'
        ls, rs = [], []
        key = side+'_'+label
        begin = offsets[key]
        for p, normal, color, idx, _ in glb.surfaces(n):
            xyz = p+offset
            groups[key].append((xyz, normal, color, idx))
            offsets[key] += idx.size
            ls.append(xyz.min(0))
            rs.append(xyz.max(0))
        if sections is not None:
            assert part not in sections
            sections[part] = (key, begin, offsets[key]-begin)
        limits = np.stack([np.min(ls, axis=0), np.max(rs, axis=0)])
        mounts[part] = limits.astype(float).round(5).ravel().tolist()

    for root in glb.src['scenes'][0]['nodes']:
        visit(root, np.zeros(3, dtype='f'))
    header = {'bounds':mounts, 'parts':[]}
    buffers = []
    for key, segments in groups.items():
        count, indices, payload = pack_mesh(segments)
        header['parts'].append([key, count, indices])
        buffers.append(payload)
    return header, b''.join(buffers)


class Bank:
    def __init__(self, file):
        self.buffer = bytearray()
        self.table = {}
        self.file = file
        self.zip = zstd.ZstdCompressor(level=12, write_checksum=True)

    def add(self, key, info, data):
        block = self.zip.compress(data)
        self.table[key] = [len(self.buffer), len(block), len(data), info]
        self.buffer.extend(block)

    def write(self):
        directory = json.dumps(self.table, separators=(',', ':'), ensure_ascii=False).encode()
        with self.file.open('wb') as f:
            f.write(struct.pack('<4sI', b'DLM3', len(directory)))
            f.write(directory)
            f.write(self.buffer)
        print(self.file.name, len(self.table), self.file.stat().st_size, flush=True)


def rows(path):
    with path.open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('source', type=Path)
    parser.add_argument('--out', type=Path, default=ROOT / 'armory')
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    entries = rows(args.source/'catalog/armory.csv')
    assert len(entries)==334
    for group in ['A','BCD','EFH']:
        pack = Bank(args.out/(group.lower()+'.dlm'))
        for item in entries:
            key = item['id']
            if key[0] not in group:
                continue
            mesh = Geometry(args.source/f'glb/{key}.glb')
            pack.add(key,*assemble(item,mesh))
        pack.write()
