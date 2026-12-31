"""Bake Archive16 foreglb first-person takes to the existing Dustline armory.

Python 3.10+, numpy and either the system libzstd or python-zstandard.
Run after forge.py, cast.py and grips.py. No Blender or external programs
are run from the input folder. See README for the binary layout.
"""
import argparse
import csv
import ctypes as ct
import ctypes.util
import hashlib
import json
import math
from pathlib import Path
import struct

import numpy as np

TYPES = {5120:'i1', 5121:'u1', 5122:'<i2', 5123:'<u2', 5125:'<u4', 5126:'<f4'}
WIDTH = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4, MAT4=16)
FPS = 24
GROUPS = {'P':'people', 'A':'a', 'B':'bcd', 'C':'bcd', 'D':'bcd', 'E':'efh'}


def encode(obj):
    return json.dumps(obj, ensure_ascii=False, separators=(',', ':'), allow_nan=False).encode()


try:
    import zstandard
except ImportError:
    lib = ct.CDLL(ctypes.util.find_library('zstd'))
    ptr, size, num = ct.c_void_p, ct.c_size_t, ct.c_int
    def function(name, ret, *args):
        f = getattr(lib, 'ZSTD_'+name)
        f.argtypes, f.restype = list(args), ret
        return f
    _bound = function('compressBound', size, size)
    _create = function('createCCtx', ptr)
    _free = function('freeCCtx', size, ptr)
    _param = function('CCtx_setParameter', size, ptr, num, num)
    _compress = function('compress2', size, ptr, ptr, size, ptr, size)
    _decompress = function('decompress', size, ptr, size, ptr, size)
    def compress(data):
        ctx = _create()
        try:
            _param(ctx, 100, 11)  # ZSTD_c_compressionLevel
            _param(ctx, 201, 1)   # ZSTD_c_checksumFlag
            cap = _bound(len(data))
            tmp = ct.create_string_buffer(cap)
            n = _compress(ctx, tmp, cap, data, len(data))
            if n > cap:
                raise ValueError('zstd compression failed')
            return tmp.raw[:n]
        finally:
            _free(ctx)
    def decompress(data, n):
        tmp = ct.create_string_buffer(n)
        if _decompress(tmp, n, data, len(data)) != n:
            raise ValueError('invalid zstd block')
        return tmp.raw
else:
    compress = zstandard.ZstdCompressor(level=11, write_checksum=True).compress
    decompress = zstandard.ZstdDecompressor().decompress


class GLB:
    def __init__(self, raw, row):
        if hashlib.sha256(raw).hexdigest() != row['sha256']:
            raise ValueError('digest mismatch for '+row['id'])
        magic, version, total, n, tag = struct.unpack_from('<4sIII4s', raw)
        assert magic == b'glTF' and version == 2 and total == len(raw) and tag == b'JSON'
        length, tag = struct.unpack_from('<I4s', raw, 20+n)
        assert tag == b'BIN\x00' and n+28+length == total
        self.g = g = json.loads(raw[20:20+n])
        self.bin = memoryview(raw)[28+n:]
        self.nodes, self.skin = g['nodes'], g['skins'][0]
        self.parents = {ch:i for i, node in enumerate(self.nodes) for ch in node.get('children', [])}
        self.key, self.rig = row['id'], row['rig']
        asset = g['asset']['extras']
        assert self.key == asset['id'] and self.rig == self.skin['name'][:4]
        assert asset['fps'] == FPS and asset['foreground'] and self.key[0] in 'ABCDE'
        self.frames = int(row['frames'])
        self.takes = [{k:t[k] for k in ['key','title','start','end']} for t in asset['takes']]
        assert self.takes[-1]['end'] == self.frames
        self.tracks = {}
        anim = next(a for a in g['animations'] if a['name']=='Preview')
        samplers = anim['samplers']
        times = np.arange(self.frames)/FPS
        checked = set()
        for ch in anim['channels']:
            s, target = samplers[ch['sampler']], ch['target']
            assert s.get('interpolation', 'LINEAR') == 'LINEAR'
            if s['input'] not in checked:
                assert np.allclose(self.acc(s['input']).ravel(), times, atol=1.e-6)
                checked.add(s['input'])
            self.tracks[target['node'],target['path']] = self.acc(s['output']).astype(float)
        assert len(self.skin['joints']) == 55 and len(g['cameras']) == 2

    def acc(self, i):
        a = self.g['accessors'][i]
        view = self.g['bufferViews'][a['bufferView']]
        typ, dim = np.dtype(TYPES[a['componentType']]), WIDTH[a['type']]
        stride = view.get('byteStride', typ.itemsize*dim)
        return np.ndarray((a['count'], dim), typ, self.bin, view.get('byteOffset',0)+a.get('byteOffset',0),
                          strides=(stride, typ.itemsize))

    def faces(self, node):
        for p in self.g['meshes'][node['mesh']]['primitives']:
            a = p['attributes']
            assert p.get('mode', 4)==4
            yield self.acc(a['POSITION']), self.acc(a['NORMAL']), self.acc(p['indices']).reshape((-1,3))[:,[0,2,1]], p['material']

    def tris(self, node):
        return np.concatenate([p[t] for p, _, t, _ in self.faces(node)])

    def trs(self, i):
        node = self.nodes[i]
        assert 'matrix' not in node
        return [self.tracks.get((i,k), np.array([node.get(k,default)], float)) for k,default in
                [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]]

    def fov(self, ci):
        cam = self.g['cameras'][ci]
        f = np.full((self.frames, 1), math.degrees(cam['perspective']['yfov']))
        ext = cam.get('extras', {})
        if 'verticalFovDegrees' in ext:
            start, data = ext['firstFrame']-1, ext['verticalFovDegrees']
            f[start:start+len(data),0] = data
        return f


class Library:
    def __init__(self, folder):
        self.folder = folder
        self.tables = {}
        self.hands = {}
        self.frames = {}
        for line in (folder/'grips.gd').read_text(encoding='utf8').splitlines():
            if line.lstrip().startswith('"'):
                k, v = line.strip().split(':', 1)
                self.frames[json.loads(k)] = json.loads(v.rstrip(','))
        self.body, _ = self.read('P000')

    def read(self, key):
        group = GROUPS[key[0]]
        with (self.folder/(group+'.dlm')).open('rb') as f:
            if group not in self.tables:
                magic, n = struct.unpack('<4sI', f.read(8))
                assert magic == b'DLM3'
                self.tables[group] = (json.loads(f.read(n)), 8+n)
            table, start = self.tables[group]
            pos, length, n, info = table[key]
            f.seek(start+pos)
            return info, decompress(f.read(length), n)

    def skin(self, src):
        ids = src.skin['joints']
        assert [src.nodes[i]['name'] for i in ids] == self.body['names']
        key = src.rig
        if key not in self.hands:
            info, raw = self.read(key)
            n = info['n']
            rest = np.array([src.nodes[i].get('translation',[0]*3)+src.nodes[i].get('rotation',[0,0,0,1]) for i in ids])
            assert np.max(abs(np.array(info['rest'])-rest)) < 2.e-6
            xyz = np.frombuffer(raw, '<f4', 3*n).reshape(-1, 3)
            idx = np.frombuffer(raw, '<i4', info['ix'], 48*n).reshape(-1, 3)
            # All four arm meshes were emitted together by cast.py. Store only
            # their contiguous vertex and triangle ranges. Verify every triangle.
            arms = np.concatenate([src.tris(n) for n in src.nodes if 'skin' in n])
            candidates = np.flatnonzero(np.max(abs(xyz[idx[:,0]]-arms[0,0]), axis=1) < 2.e-5)
            begin = next(int(i) for i in candidates if i+len(arms)<=len(idx) and
                         np.max(abs(xyz[idx[i:i+len(arms)]]-arms)) < 2.e-5)
            used = idx[begin:begin+len(arms)]
            first, last = int(used.min()), int(used.max())
            bones = np.frombuffer(raw,'<i4',4*n,48*n+info['ix']*4).reshape(-1,4)[first:last+1]
            assert bones.max() < 47
            self.hands[key] = [first, last-first+1, begin*3, len(arms)*3]
        return self.hands[key]

    def mount(self, src):
        # A DLM body and its feed need not agree with the joint assignments in
        # a take. Match the original named meshes against the indexed triangles
        # and split an index range at any joint boundary (e.g. A001 mag well).
        if src.key not in self.frames:
            return [], set()
        info, raw = self.read(src.key)
        bounds = list(info['bounds'])
        names = {n['name'][5:]:i for i,n in enumerate(src.nodes) if 'mesh' in n and 'skin' not in n}
        spans, used, offset = [], set(), 0
        for part, n, ix in info['parts']:
            coord = np.frombuffer(raw, '<f4', 3*n, offset).reshape(-1,3)
            t = np.frombuffer(raw, '<i4', ix, offset+48*n).reshape(-1,3)
            offset += n*48+ix*4
            if part[0] not in self.frames[src.key]:
                continue
            m = self.frames[src.key][part[0]]['frame']
            p = (coord @ np.reshape(m[:9],(3,3)) + m[9:])[t]
            cursor = 0
            for name in bounds:
                side = 'l' if name.startswith(('左 ', '配刃 ')) else 'r'
                i = names.get(name)
                if side != part[0] or i is None or i in used:
                    continue
                node = src.nodes[i]
                if any(k in node or (i,k) in src.tracks for k in ('translation','rotation','scale')):
                    continue
                raw_count = sum(src.g['accessors'][s['indices']]['count'] for s in src.g['meshes'][node['mesh']]['primitives'])//3
                region = p[cursor:cursor+raw_count]
                if len(region) != raw_count:
                    continue
                target = src.tris(node)
                # Mirroring a paired prop can change the tessellation diagonal.
                # Validate the complete vertex cloud as well as the bounds.
                if np.max(abs(region-target)) >= 5.e-5:
                    if (np.max(abs(region.min(axis=(0,1))-target.min(axis=(0,1))))>=5.e-5 or
                        np.max(abs(region.max(axis=(0,1))-target.max(axis=(0,1))))>=5.e-5):
                        continue
                    a = {tuple(x) for x in np.rint(region.reshape(-1,3)*1000).astype(int)}
                    b = {tuple(x) for x in np.rint(target.reshape(-1,3)*1000).astype(int)}
                    if len(a & b) < .85*max(len(a),len(b)):
                        continue
                parent = src.parents.get(i, -1)
                if spans and spans[-1][0] == part and spans[-1][1] == parent:
                    spans[-1][3] += raw_count*3
                else:
                    spans.append([part, parent, cursor*3, raw_count*3])
                used.add(i)
                cursor += raw_count
                if cursor == len(t): break
        return spans, used


class Pack:
    def __init__(self):
        self.table = {}
        self.buffer = bytearray()

    def add(self, key, header, raw):
        chunk = compress(raw)
        self.table[key] = [len(self.buffer), len(chunk), len(raw), header]
        self.buffer.extend(chunk)
        return len(chunk)

    def save(self, path):
        blob = encode(self.table)
        with path.open('wb') as f:
            f.write(struct.pack('<4sI', b'DLM3', len(blob)))
            f.write(blob)
            f.write(self.buffer)
        print(path.name, len(self.table), path.stat().st_size, flush=True)


def shade(mat):
    pbr = mat.get('pbrMetallicRoughness', {})
    rgb = np.array(pbr.get('baseColorFactor', [1]*4)[:3])
    srgb = np.where(rgb<.0031308, rgb*12.92, 1.055*rgb**(1/2.4)-.055)
    emit = max(mat.get('emissiveFactor', [0]))
    emit *= mat.get('extensions', {}).get('KHR_materials_emissive_strength',{}).get('emissiveStrength',1)
    return [*srgb, pbr.get('metallicFactor',1), pbr.get('roughnessFactor',1), min(1.,emit/3)]


def detail_mesh(src, node):
    # Only animated accessories, effects and parts absent from the armory.
    # Match ModelBank.unpack exactly so runtime allocation stays native.
    fields, indices, size = [], [], 0
    for p, normal, tri, mat in src.faces(node):
        tint = np.broadcast_to(shade(src.g['materials'][mat]), (len(p),6))
        fields.append(np.column_stack((p,normal,tint)))
        indices.append(tri.astype('<i4') + size)
        size += len(p)
    data = np.vstack(fields).astype('<f4')
    data[:,:3] = np.round(data[:,:3]*32768)/32768
    data[:,3:6] = np.round(data[:,3:6]*1024)/1024
    data[:,6:] = np.round(data[:,6:]*255)/255
    tri = np.vstack(indices).astype('<i4')
    raw = b''.join(x.tobytes(order='C') for x in (data[:,:3],data[:,3:6],data[:,6:10],data[:,10:12],tri))
    return raw, (size, tri.size)


class Takes:
    def __init__(self, armory):
        self.lib = Library(armory)
        self.motion = Pack()
        self.detail = Pack()
        self.known = {}

    def bake(self, src, row, *, placement=None, markers=(), styles=None, named=False, anchor=None):
        arm_ranges = self.lib.skin(src)
        mounts, used = placement if placement is not None else self.lib.mount(src)
        nodes, tracks, blocks, offsets = [], {}, [], {}
        values = 0
        def save(arr, grid):
            nonlocal values
            assert np.isfinite(arr).all()
            p = (np.rint(arr*grid)/grid).astype('<f4')
            if np.all(p == p[0]): p = p[:1]
            p[p==0] = 0
            key = (p.shape, p.tobytes())
            if key in offsets: return offsets[key]
            off = values if len(p)>1 else -1-values
            offsets[key] = off
            values += p.size
            blocks.append(key[1])
            return off

        def add(i, bone=-1):
            if i<0: return -1
            if i in tracks: return tracks[i]
            parent = src.parents.get(i, -1)
            if bone==0:
                if parent>=0:
                    for a,b in zip(src.trs(parent), [[0]*3,[0,0,0,1],[1]*3]):
                        assert np.allclose(a,b,atol=1e-6)
                parent = -1
            t, q, s = src.trs(i)
            # q and -q are identical rotations. Store a continuous sign to
            # avoid changing the interpolation arc or wasting constant tracks.
            q = q/np.linalg.norm(q,axis=1,keepdims=True)
            q[1:] *= np.cumprod(np.where((q[:-1]*q[1:]).sum(axis=1)<0,-1,1))[:,None]
            if 'mesh' in src.nodes[i] and np.max(s) > .005:
                hidden = np.max(abs(s),axis=1)<.0001
                if len(hidden)==src.frames and hidden.any():
                    # Keep the adjacent authored transform when a scale is
                    # fading in/out. Only discard fully invisible samples.
                    off = hidden.copy()
                    off[:-1] &= hidden[1:]
                    off[1:] &= hidden[:-1]
                    if len(t)==len(off): t[off]=0
                    if len(q)==len(off): q[off]=[0,0,0,1]
            if bone>=0: assert np.allclose(s,1,atol=.0001)
            p = add(parent)
            tracks[i] = len(nodes)
            position = save(t, 65536)
            rotation = save(q, 32768)
            scale = save(s, 32768)
            nodes.append([p, position, rotation, scale])
            return tracks[i]

        for k,i in enumerate(src.skin['joints'][:47]):
            assert add(i,k) == k
        cams = []
        for ci in [0,1]:
            i = next(i for i,node in enumerate(src.nodes) if node.get('camera')==ci)
            assert src.nodes[i]['name'].startswith('0'+str(7+ci))
            cam = src.g['cameras'][ci]
            cams.append([add(i),save(src.fov(ci),1024),cam['perspective']['znear']])
        if anchor is not None:
            # A projectile with no static sections still needs a stable
            # carrier to detect its final frame attached to the wrist.
            assert add(anchor) == 49
        mounts = [[part,add(parent),start,ix] for part,parent,start,ix in mounts]
        details, extra_names = [], []
        for lane, marker in enumerate(markers):
            # The decorative rings and shards have independent, multi-frame
            # timing. Keep a short light at the actual muzzle for the tracer.
            carrier, flash, tip, pulses, extra = marker
            parent = add(carrier)
            assert (lane == 0 and parent == 49) or (lane == 1 and parent > 49)
            scale = np.zeros((src.frames,3),float)
            scale[np.asarray(pulses)-1] = 1.
            if src.key=='A125':
                # The bow marker spans three samples around the string release.
                peak, = pulses
                scale[peak-2:peak+1] = np.array([[.097229],[.7916565],[.5138855]])
            position = np.array([tip])
            if extra:
                # The underslung barrel moves with the same grip but has
                # a different exit point throughout its own firing take.
                position = np.repeat(position,src.frames,axis=0)
                for lo,hi,where,frames in extra:
                    position[lo-1:hi] = where
                    scale[np.asarray(frames)-1] = 1.
            details.append([flash,len(nodes),1])
            nodes.append([parent,save(position,65536),
                          save(np.array([[0,0,0,1]]),32768),save(scale,32768)])
        for i,node in enumerate(src.nodes):
            if 'mesh' not in node or 'skin' in node or i in used: continue
            raw, shape = detail_mesh(src, node)
            digest = hashlib.sha256(raw).digest()
            if digest not in self.known:
                name = 'v'+digest.hex()[:24] if named else str(len(self.known))
                self.known[digest] = name
                self.detail.add(name,shape,raw)
            label = node['name'][5:]
            effect = 1 if label.startswith('Shot') else 2 if label.startswith('Sweep') else 0
            if styles: effect = styles.get(i,effect)
            details.append([self.known[digest],add(i),effect])
            extra_names.append(label)
        ads = nodes[cams[0][0]]!=nodes[cams[1][0]] or cams[0][1]!=cams[1][1]
        meta = dict(rig=src.rig, frames=src.frames, clips=src.takes, ads=ads, title=row['name'])
        blob = encode(dict(arms=arm_ranges, joints=nodes, cameras=cams, parts=mounts, extras=details))
        data = struct.pack('<I', len(blob))+blob+b''.join(blocks)
        size = self.motion.add(src.key, meta, data)
        print(src.key, src.rig, src.frames, size, len(used), len(mounts), extra_names, flush=True)
        return {label:len(mounts)+len(details)-len(extra_names)+i for i,label in enumerate(extra_names)}

    def save(self, output):
        output.mkdir(parents=True,exist_ok=True)
        self.motion.save(output/'fp_motion.dlm')
        self.detail.save(output/'fp_detail.dlm')


def rows(path):
    with path.open(encoding='utf-8-sig',newline='') as f:
        return list(csv.DictReader(f))


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('source',type=Path)
    cli.add_argument('--armory',type=Path,default=Path(__file__).resolve().parents[1]/'armory')
    cli.add_argument('--out',type=Path)
    cli.add_argument('--ids',nargs='*')
    args = cli.parse_args()
    stage = Takes(args.armory)
    for row in rows(args.source/'catalog/foreglb.csv'):
        if args.ids and row['id'] not in args.ids: continue
        assert row['id'][0] in 'ABCDE' and len(row['id'])==4 and row['id'][1:].isdigit()
        src = GLB((args.source/'foreglb'/(row['id']+'.glb')).read_bytes(),row)
        stage.bake(src,row)
    stage.save(args.out or args.armory)
