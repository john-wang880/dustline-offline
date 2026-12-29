#!/usr/bin/env python3
"""Build the standalone skill lights from a pinned local archive.

Requires NumPy and either Python zstandard or system libzstd. Nothing is
checked out, imported from the supplied archive, downloaded or executed.
Only the exact allowlisted world-rooted FX nodes enter the output packet.
"""

import argparse
import csv
import ctypes as ct
import ctypes.util
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
REV = '380ad0b075370e30bfee19b8a35de9d5141ca5a3'
DIGESTS = {
    'V001': '19e3f6d64f8de9f22cfee2c66919e61c8700668307c231f912697f5eb936f62e',
    'V002': '6a9bb37e5a527b3265d94043446fb1a9fee3cb3e343918a458622c5d2225646a',
    'V003': 'f038d8840d4e77b7b4a69b053d10b7f694c90af104934f3e6d01d09fa2811f2a',
    'V005': '92b0ea2119c04f4513f283879ffa23de69faaf65572ed0b0d0fa68ef92f67515',
    'V006': 'a2d5042026bc48720795e5313922325bb1d3b0f5bb93174ec469142e013400b9',
    'V007': '9fea7c3e7da5fede4736f77ab3f000979c67341afb61760be65e8a89119ae577',
    'V008': '4c313891ff1703fcaafb41a68e0313cff05cd7f452f0f3af7c0d527fafd7cf27',
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read_glb(code, archive):
    require(code in DIGESTS, 'Unexpected source asset')
    env = dict(os.environ, GIT_NO_LAZY_FETCH='1', GIT_TERMINAL_PROMPT='0',
               GIT_OPTIONAL_LOCKS='0', GIT_ALLOW_PROTOCOL='')
    path = f'{REV}:editions/02/repertory/{code}.glb'
    raw = subprocess.check_output(
        ['git', '-C', str(archive), 'show', '--no-ext-diff', '--no-textconv', path], env=env
    )
    require(hashlib.sha256(raw).hexdigest()==DIGESTS[code], f'Incorrect local source for {code}')
    tag, version, size, n, name = struct.unpack_from('<4sIII4s', raw)
    require(tag==b'glTF' and version==2 and size==len(raw) and name==b'JSON', 'Bad GLB header')
    doc = json.loads(raw[20:20+n])
    length, chunk = struct.unpack_from('<I4s', raw, 20+n)
    require(chunk==b'BIN\x00' and len(raw)==28+n+length, 'Bad GLB data chunk')
    return doc, memoryview(raw)[28+n:]


def encode(obj):
    return json.dumps(obj, ensure_ascii=False, separators=(',', ':'), allow_nan=False).encode()


try:
    import zstandard
except ImportError:
    library = ctypes.util.find_library('zstd')
    if not library:
        raise ImportError('Install zstandard or provide libzstd on this system')
    lib = ct.CDLL(library)
    ptr, size, num = ct.c_void_p, ct.c_size_t, ct.c_int
    def function(name, ret, *args):
        f = getattr(lib, 'ZSTD_'+name)
        f.argtypes, f.restype = list(args), ret
        return f
    _bound = function('compressBound', size, size)
    _create = function('createCCtx', ptr)
    _free = function('freeCCtx', size, ptr)
    _param = function('CCtx_setParameter', size, ptr, num, num)
    _error = function('isError', ct.c_uint, size)
    _compress = function('compress2', size, ptr, ptr, size, ptr, size)
    _decompress = function('decompress', size, ptr, size, ptr, size)
    def compress(data):
        ctx = _create()
        require(ctx, "Cannot allocate compressor")
        try:
            require(not _error(_param(ctx, 100, 11)), 'Invalid zstd compression level')
            require(not _error(_param(ctx, 201, 1)), 'Cannot enable zstd checksum')
            cap = _bound(len(data))
            tmp = ct.create_string_buffer(cap)
            n = _compress(ctx, tmp, cap, data, len(data))
            if _error(n) or n > cap:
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


class Pack:
    def __init__(self):
        self.table = {}
        self.buffer = bytearray()

    def add(self, key, header, raw):
        require(key not in self.table, 'Duplicate packet key')
        chunk = compress(raw)
        require(decompress(chunk, len(raw))==raw, 'Invalid zstd round trip')
        self.table[key] = [len(self.buffer), len(chunk), len(raw), header]
        self.buffer.extend(chunk)
        return len(chunk)

    def serialize(self):
        blob = encode(self.table)
        return struct.pack('<4sI', b'DLM3', len(blob)) + blob + self.buffer


# Take, intended inspection frame, exact node number and display name.
# No anatomy, attached hardware or skeleton is included.
LIST = {
    'whirl': ('V001', 'whirl', 459, {14:'蹬地尾流.R', 17:'蹬地尾流.L'}),
    'howl': ('V002', 'howl', 517, {12:'环向声压 1', 14:'环向声压 2', 16:'环向声压 3'}),
    'snare': ('V003', 'snare', 484, {14:'伞状捕网'}),
    'block': ('V005', 'block', 513, {12:'前盾 · 弧面', 14:'前盾 · 受击火花',
                                      15:'前盾 · 衍波 1', 16:'前盾 · 衍波 2'}),
    'gate_out': ('V006', 'gate', 466, {12:'绯环 · 出发', 13:'绯瓣 · 出发', 14:'治疗点 · 出发'}),
    'gate_in': ('V006', 'gate', 466, {15:'绯环 · 抵达', 16:'绯瓣 · 抵达', 17:'治疗点 · 抵达'}),
    'ward': ('V007', 'ward', 507, {8:'母体护盾 · 透光层', 9:'母体护盾 · 双弧',
                                   10:'母体护盾 · 锁环'}),
    'evolve': ('V008', 'evolve', 514, {8:'激变 · 地裂', 9:'激变 · 熔流 1', 10:'激变 · 熔流 2'}),
    'beam': ('V008', 'beam', 596, {30:'平行射线 · 甲', 31:'平行射线 · 乙', 32:'膛口光压',
                                   33:'脉冲环 1', 34:'脉冲环 2', 35:'脉冲环 3'}),
}


# Whole source clips, inclusive, at 24 frames per second. The output trims
# non-displaying heads and tails after checking the pinned clip metadata.
RANGES = {
    'whirl': (440, 479), 'howl': (490, 534), 'snare': (454, 495),
    'block': (490, 532), 'gate': (437, 493), 'ward': (490, 531),
    'evolve': (490, 541), 'beam': (567, 621),
}


def rotation(q):
    q = q / np.linalg.norm(q, axis=-1, keepdims=True)
    x,y,z,w = np.moveaxis(q,-1,0)
    m = np.empty(q.shape[:-1]+(3,3))
    m[...,0,0] = 1-2*(y*y+z*z)
    m[...,0,1] = 2*(x*y-w*z)
    m[...,0,2] = 2*(x*z+w*y)
    m[...,1,0] = 2*(x*y+w*z)
    m[...,1,1] = 1-2*(x*x+z*z)
    m[...,1,2] = 2*(y*z-w*x)
    m[...,2,0] = 2*(x*z-w*y)
    m[...,2,1] = 2*(y*z+w*x)
    m[...,2,2] = 1-2*(x*x+y*y)
    return m


def numeric(g, data, idx):
    a = g['accessors'][idx]
    v = g['bufferViews'][a['bufferView']]
    require('sparse' not in a and not a.get('normalized') and v['buffer']==0, f'Unsupported accessor {idx}')
    typ = np.dtype({5123:'<u2', 5125:'<u4', 5126:'<f4'}[a['componentType']])
    width = {'SCALAR':1, 'VEC2':2, 'VEC3':3, 'VEC4':4}[a['type']]
    stride = v.get('byteStride', typ.itemsize*width)
    offset = v.get('byteOffset',0)+a.get('byteOffset',0)
    array = np.ndarray((a['count'],width),dtype=typ,buffer=data,offset=offset,strides=(stride,typ.itemsize))
    require(np.isfinite(array).all(), f'Non-finite values in accessor {idx}')
    return array


def geometry(g, data, node):
    mesh = g['meshes'][node['mesh']]
    require(mesh['name']==node['name'] and 'weights' not in mesh, f'Expected a standalone rigid mesh for {node["name"]}')
    surfaces = []
    for p in mesh['primitives']:
        attr = p['attributes']
        require(p.get('mode',4)==4 and 'targets' not in p, 'Only rigid triangles are allowed')
        require(set(attr).issubset({'POSITION','NORMAL','TEXCOORD_0'}), 'Skinning and external mesh inputs are excluded')
        xyz = numeric(g,data,attr['POSITION']).copy()
        normals = numeric(g,data,attr['NORMAL']).copy()
        ix = numeric(g,data,p['indices']).reshape(-1,3).astype('<i4')
        require(ix.max()<len(xyz) and ix.min()>=0 and len(normals)==len(xyz), 'Invalid triangle indices or normals')
        material = g['materials'][p['material']]
        require(' FX ' in material['name'], 'Only FX material channels are allowed')
        surfaces.append((xyz,normals,ix,material))
    return surfaces


class Layer:
    def __init__(self, g, data, code, take, frame_range, num, name):
        self.num, self.title = num, name
        full = f'{code} FX {num:02d} · {name}'
        found = [(i,n) for i,n in enumerate(g['nodes']) if n.get('name','')==full]
        require(len(found)==1, f'Expected exactly one {full}')
        idx, node = found[0]
        require(node['extras']['设计编号']==code+' FX' and node['extras']['动作']==take, f'Unexpected animation or design ID for {full}')
        require(not set(node).intersection({'skin','children','matrix','weights'}), 'Skinning and external mesh inputs are excluded')
        require(all(idx not in n.get('children',[]) for n in g['nodes']), 'FX must be independent root nodes')
        require(idx in g['scenes'][g['scene']]['nodes'], 'FX must be independent root nodes')
        self.surfaces = geometry(g,data,node)
        self.xyz = np.vstack([p[0] for p in self.surfaces])
        self.frames = frame_range
        count = len(self.frames)
        defaults = {'translation':[0.,0.,0.], 'rotation':[0.,0.,0.,1.], 'scale':[1.,1.,1.]}
        tracks = {k:np.tile(node.get(k,d),(count,1)).astype('d') for k,d in defaults.items()}
        anim, = [a for a in g['animations'] if a['name']==take]
        for channel in anim['channels']:
            target = channel['target']
            if target['node'] != idx:
                continue
            prop = target['path']
            sampler = anim['samplers'][channel['sampler']]
            require(prop in tracks and sampler.get('interpolation','LINEAR')=='LINEAR', f'Unexpected channel type for {full}')
            times = numeric(g,data,sampler['input']).ravel()
            require(np.allclose(times,np.arange(count)/24.), f'{full} must have 24 Hz keyframes')
            tracks[prop] = numeric(g,data,sampler['output']).astype('d')
        self.t = tracks['translation']
        self.q = tracks['rotation']
        self.q = unit(self.q)
        self.s = tracks['scale']
        self.r = rotation(self.q)
        self.active = np.max(abs(self.s),axis=1)>.0005
        self.live = frame_range[self.active]
        require(len(self.live)>0, f'No active frames for {full}')

    def points(self,frame):
        i = frame - self.frames[0]
        return (self.xyz*self.s[i]) @ self.r[i].T + self.t[i]


def read(archive):
    result = {}
    for code in sorted(DIGESTS):
        g, data = read_glb(code,archive)
        require(g['asset']['extras']['fps']==24, f'Expected a 24 Hz source for {code}')
        for k, (owner,take,inspect,titles) in LIST.items():
            if code != owner:
                continue
            desc, = [d for d in g['asset']['extras']['takes'] if d['key']==take]
            require((desc['start'],desc['end'])==RANGES[take], f'Unexpected frame range in {code}/{take}')
            frames = np.arange(desc['start'],desc['end']+1)
            layers = [Layer(g,data,code,take,frames,i,n) for i,n in titles.items()]
            result[k] = (inspect,layers)
        del g, data
    return result


def directions(xyz, normals, faces):
    # Join coincident vertices before measuring cross sections. The shortest
    # edges mostly span a tube or ribbon, while long edges follow its path.
    points, inverse = np.unique(np.round(xyz.astype('d'),5),axis=0,return_inverse=True)
    reverse = inverse.ravel()
    triangles = reverse[faces]
    edges = np.vstack((triangles[:,[0,1]],triangles[:,[1,2]],triangles[:,[2,0]]))
    edges = np.unique(np.sort(edges,axis=1),axis=0)
    a,b = edges.T
    raw = points[a]-points[b]
    dist = np.sum(raw*raw,axis=1,keepdims=True)
    offsets = raw / np.maximum(2e-7,dist)
    sums = np.zeros_like(points)
    np.add.at(sums,a,offsets)
    np.add.at(sums,b,-offsets)
    outward = sums[reverse]
    weight = np.linalg.norm(outward,axis=1,keepdims=True)
    return np.where(weight>.001,outward/np.maximum(.001,weight),normals)


ROLES = {
    'whirl': ('tail','tail'),
    'howl': ('wave','wave','wave'),
    'snare': ('web',),
    'block': ('face','spark','ripple','ripple'),
    'gate_out': ('ring','petals','aid'),
    'gate_in': ('ring','petals','aid'),
    'ward': ('dome','arcs','lock'),
    'evolve': ('crack','flow','flow'),
    'beam': ('left','right','muzzle','pulse','pulse','pulse'),
}
HOLD = {'ward':[507,519], 'block':[507,521]}


def unit(v):
    norms = np.linalg.norm(v, axis=-1, keepdims=True)
    require((norms>1e-8).all(), 'Cannot normalize a zero direction or quaternion')
    return v/norms


def quats(bases):
    """Convert rotation matrices to a continuous x,y,z,w track."""
    result = []
    for a in bases:
        q = np.zeros(4)
        trace = np.trace(a)
        if trace>0:
            q[3] = .5*np.sqrt(1.+trace)
            for i in range(3):
                j,k = (i+1)%3,(i+2)%3
                q[i] = (a[k,j]-a[j,k])/(4.*q[3])
        else:
            i = int(np.argmax(np.diag(a)))
            j,k = (i+1)%3,(i+2)%3
            q[i] = .5*np.sqrt(1.+a[i,i]-a[j,j]-a[k,k])
            q[j] = (a[i,j]+a[j,i])/(4.*q[i])
            q[k] = (a[i,k]+a[k,i])/(4.*q[i])
            q[3] = (a[k,j]-a[j,k])/(4.*q[i])
        if result and q @ result[-1] < 0:
            q = -q
        result.append(q)
    result = unit(np.array(result))
    require(np.max(np.abs(rotation(result)-bases))<1e-6, 'Rotation matrix reconstruction failed')
    return result


def palette(material):
    pbr = material['pbrMetallicRoughness']
    base = np.asarray(pbr['baseColorFactor'])
    power = material.get('extensions',{}).get('KHR_materials_emissive_strength',{}).get('emissiveStrength',1.)
    source = np.asarray(material.get('emissiveFactor',[0.,0.,0.]))
    rgb = np.clip(.83*base[:3] + .17*source, 0., 1.)
    srgb = np.where(rgb<.0031308, rgb*12.92, 1.055*rgb**(1/2.4)-.055)
    # Bake only primitive color, opacity, energy and surface class. Nothing
    # in this format can reference a texture, scene, script or skin.
    energy = min(1., float(np.max(source))*power/4.)
    name = material['name'].split(' FX ')[1]
    # Thin tubes can be far below one pixel on a gameplay camera. Give
    # the back lattice and broad translucent pane independent weights.
    width = {'mist':0., 'pane':0., 'aura':.65, 'core':1.04, 'heat':.9,
             'edge':.78, 'dust':.68, 'gold':.88, 'wash':.78}.get(name,.8)
    alpha = {'mist':.046,'pane':.072,'aura':.36,'wash':.25,'edge':.51}.get(name,base[3])
    color = np.rint(np.r_[srgb, alpha]*255.)/255.
    return [*color, round(energy,3), width]


def mesh_bytes(layer):
    vertices, indices, count = [], [], 0
    for xyz,normals,triangles,mat in layer.surfaces:
        values = np.tile(palette(mat), (len(xyz),1))
        positions = np.round(xyz.astype('d'),5)
        if values[0,5]>0:
            normals = directions(xyz,normals,triangles)
        norm = np.rint(normals*511.)/511.
        chunk = np.hstack((positions,norm,values)).astype('<f4')
        chunk[chunk==0.] = 0.
        vertices.append(chunk)
        indices.append(triangles[:,[0,2,1]]+count)
        count += len(xyz)
    points = np.vstack(vertices)
    triangles = np.vstack(indices)
    # Merge exact duplicates at UV seams. The source uses flat material
    # colors on every permitted mesh so no unreferenced UV is needed.
    unique, inverse = np.unique(points,return_inverse=True,axis=0)
    remap = inverse.ravel()[triangles].astype('<i4')
    require(remap.min()>=0 and remap.max()<len(unique), 'Remapped index out of bounds')
    require(np.max(np.abs(points[triangles]-unique[remap]))==0, 'Vertex deduplication changed the triangle data')
    raw = b''.join(unique[:,i:j].tobytes() for i,j in ((0,3),(3,6),(6,10),(10,12))) + remap.tobytes()
    return raw,[len(unique),int(remap.size)]


def prepare_beam(layers):
    # The source ports sit on a diagonal. Project their separation into
    # the plane of emission and align that vector with local +X (left).
    left, right = layers[:2]
    middle = (left.t+right.t)*.5
    z = unit(left.r[:,:,1]+right.r[:,:,1])
    side = left.t-right.t
    lateral = side-z*(side*z).sum(axis=1,keepdims=True)
    usable = np.linalg.norm(lateral,axis=1)>.0001
    lateral[~usable] = [1.,0.,0.]
    y = unit(np.cross(z,lateral))
    x = np.cross(y,z)
    inv = np.stack((x,y,z),axis=1)
    for i,layer in enumerate(layers):
        layer.t = (inv @ (layer.t-middle)[:,:,None])[:,:,0]
        layer.r = inv @ layer.r
        if i < 2:
            # Straighten each core to hit the requested game endpoint.
            axis = np.tile([0.,0.,1.], (len(z),1))
            width = layer.r[:,:,0].copy()
            width[:,2] = 0.
            width = unit(width)
            layer.r = np.stack((width,axis,np.cross(width,axis)),axis=2)
            layer.t[:] = 0.
        layer.q = quats(layer.r)
    return round(float(left.xyz[:,1].max()),5)


def prepare(key,peak,layers):
    first = max(int(layers[0].frames[0]), min(int(l.live.min()) for l in layers)-1)
    last = min(int(layers[0].frames[-1]), max(int(l.live.max()) for l in layers)+1)
    require(first<peak<last, f'Inspection frame outside active range for {key}')
    clip = slice(first-layers[0].frames[0],last-layers[0].frames[0]+1)
    head = layers[0]
    at = peak-head.frames[0]
    meta = {'first':first,'last':last,'peak':peak,'parts':[]}
    if key in HOLD:
        meta['hold'] = HOLD[key]
    if key == 'beam':
        meta['length'] = prepare_beam(layers)
    elif key == 'ward':
        # Recenter the foot ring and the two raised shells independently.
        for layer in layers:
            layer.t[:,[0,2]] -= layer.t[at,[0,2]]
    elif key == 'block':
        # A game-controlled stance replaces the baked standing-to-crouched
        # drop. Keep the wrist deployment, recoil and retraction.
        drop = np.minimum(head.t[:,1]-.99, 0.)
        origin = np.array([head.t[at,0],0.,head.t[at,2]])
        for layer in layers:
            layer.t -= origin
            layer.t[:,1] -= drop
    elif key == 'snare':
        require(head.live.min() >= 475, 'Reject attached snare')
        head.t -= head.t[at].copy()
    elif key in ('howl','gate_out','gate_in','evolve'):
        origin = np.array([head.t[at,0],0.,head.t[at,2]])
        for layer in layers:
            layer.t -= origin
    if key == 'howl':
        radius = max(np.linalg.norm(l.points(f)[:,[0,2]],axis=1).max() for l in layers for f in l.live)
    elif key in ('ward','gate_in','gate_out','evolve'):
        radius = np.linalg.norm(head.points(peak)[:,[0,2]],axis=1).max()
    elif key == 'snare':
        radius = np.linalg.norm(head.points(peak)[:,:2],axis=1).max()
    elif key == 'block':
        radius = np.ptp(head.points(peak)[:,0])*.5
    elif key == 'whirl':
        radius = max(np.max(abs(l.points(peak)[:,0])) for l in layers)
    else:
        radius = 0.
    meta['radius'] = round(float(radius),5)
    return meta,clip


def build(archive):
    bank = Pack()
    geometry = {}
    records = []
    for key,(peak,layers) in read(archive).items():
        code,take,_,_ = LIST[key]
        meta,clip = prepare(key,peak,layers)
        data = bytearray()
        require(len(ROLES[key])==len(layers), f'Incorrect layer count for {key}')
        for layer,role in zip(layers,ROLES[key]):
            raw,desc = mesh_bytes(layer)
            digest = hashlib.sha256(raw).digest()
            if digest not in geometry:
                tag = 'g%02d'%len(geometry)
                bank.add(tag,desc,raw)
                geometry[digest] = tag
            tag = geometry[digest]
            meta['parts'].append([tag,role,len(data)//4])
            track = np.hstack((layer.t,layer.q,layer.s))[clip].astype('<f4')
            require(np.isfinite(track).all() and abs(track[:,7:]).max()<10, f'Invalid transform for {key}/{role}')
            data.extend(track.tobytes())
            records.append(dict(key=key, take=take, source=code, fx=layer.num, title=layer.title,
                                role=role, mesh=tag, vertices=desc[0], triangles=desc[1]//3,
                                active_first=int(layer.live[0]),active_last=int(layer.live[-1]),
                                first=meta['first'],peak=meta['peak'],last=meta['last'],
                                radius=meta['radius'], length=meta.get('length','')))
        bank.add(key,meta,bytes(data))
        print(key,meta['first'],meta['last'], 'nominal radius',meta['radius'])
    require(len(records)==28 and len(geometry)==22, 'Unexpected number of light meshes')
    return bank.serialize(), records


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--archive', required=True, type=Path, help='Existing local Git object store')
    parser.add_argument('--out', type=Path, default=ROOT/'armory/skill_fx.dlm')
    parser.add_argument('--report', type=Path, help='Optional layer inventory CSV')
    parser.add_argument('--check', action='store_true', help='Compare a rebuilt packet without replacing it')
    args = parser.parse_args()
    if args.report and args.report.resolve()==args.out.resolve():
        parser.error('--out and --report must refer to different files')
    packet, records = build(args.archive)
    if args.check:
        require(args.out.read_bytes()==packet, 'Packet differs from the local rebuild')
    else:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        args.out.write_bytes(packet)
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        with args.report.open('w', encoding='utf-8-sig', newline='') as f:
            writer = csv.DictWriter(f, fieldnames=records[0].keys(), lineterminator='\n')
            writer.writeheader()
            writer.writerows(records)
    print('verified' if args.check else 'wrote', args.out, len(packet), 'bytes')
    print(len(records), 'layers across', len(LIST), 'effects')


if __name__ == '__main__':
    main()
