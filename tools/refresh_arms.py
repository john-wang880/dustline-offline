"""Overlay a matched static model, action rig and foreground performance.

Run after forge, cast, grips and first_person. Only data files are read from
the edition directory. The ordinary muzzle marker is retained independently
of the longer decorative animation. Existing unrelated compressed records
are copied verbatim. Reapplying the same edition is idempotent.
"""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import struct
import tempfile

import numpy as np

from first_person import GLB, Pack, Takes, decompress
from forge import Geometry, assemble

ROOT = Path(__file__).resolve().parents[1]
# Offset in the shoot segment, zero based. The final pulse drives the real
# single-shot recoil. The viewer retains the full performance, including FX.
PULSES = {
    'A001': [3, 5, 8, 10, 12],
    'A040': [3, 7, 11],
    'A051': [3, 5, 8, 10, 12],
    'A061': [3],
    'A086': [3, 7, 12],
    'A125': [24],
    'B003': [3],
    'B010': [3],
    'B013': [3, 11],
    'A002': [3, 6, 9, 11],
    'A009': [7],
    'A012': [3, 6, 8, 11],
    'A091': [7],
    'A117': [7],
    'A093': [3, 5, 8, 10, 12],
    'A034': [3, 5, 8, 10, 12],
    'A069': [3, 5, 8, 10, 13],
    'A097': [3, 9],
    'A113': [3, 6, 8, 11],
    'A120': [3, 5, 8, 10, 12],
    'B036': [3, 8, 13],
}
LEFT_PULSES = {'A040':[5, 9, 13], 'A061':[11], 'A086':[5, 10], 'B010':[9], 'B013':[7]}
ITEMS = sorted([*PULSES, 'C032', 'D002', 'D016', 'C002', 'C021', 'C025', 'C035', 'D001', 'D010'])


def rows(path):
    with path.open(encoding='utf-8-sig', newline='') as file:
        return list(csv.DictReader(file))


def records(path):
    data = path.read_bytes()
    magic, n = struct.unpack('<4sI', data[:8])
    assert magic == b'DLM3'
    table = json.loads(data[8:8+n])
    buf = memoryview(data)[8+n:]
    for key, (pos, length, raw_size, info) in table.items():
        assert 0 <= pos and pos+length <= len(buf)
        yield key, (info, raw_size, buf[pos:pos+length])


def merge(source, pack, dest):
    merged = Pack()
    for key, (info, size, block) in records(source):
        if key in pack.table:
            pos, n, size, info = pack.table[key]
            block = memoryview(pack.buffer)[pos:pos+n]
        merged.table[key] = [len(merged.buffer), len(block), size, info]
        merged.buffer.extend(block)
    for key in sorted(set(pack.table)-set(merged.table)):
        pos, n, size, info = pack.table[key]
        merged.table[key] = [len(merged.buffer), n, size, info]
        merged.buffer.extend(memoryview(pack.buffer)[pos:pos+n])
    merged.save(dest)


def static_placements(src, model, sections, grip):
    # Edition II stores each mesh around its own pivot. A stationary
    # submesh can use its index range within the matching weapon bank.
    # An animated submesh must keep its own origin, axis and keyframes.
    info, raw = model
    geometry = {}
    offset = 0
    for part, count, ni in info['parts']:
        xyz = np.frombuffer(raw, '<f4', count*3, offset).reshape(-1,3)
        index = np.frombuffer(raw, '<i4', ni, offset+48*count)
        geometry[part] = xyz[index]
        offset += 48*count + 4*ni
    assert offset == len(raw)
    fixed, used, styles, checked = [], set(), {}, set()
    carrier = next(i for i, n in enumerate(src.nodes) if n['name'].endswith(('主手 · Weapon','右 · Weapon','手枪 · Weapon')))
    for i, node in enumerate(src.nodes):
        if 'mesh' not in node or 'skin' in node:
            continue
        label = node['name'][5:]
        if src.key=='A125' and label in ('StringA','StringB','交叉副弦'):
            # Animated full-length strings replace the static bowstring pieces.
            if label.startswith('String'):
                checked.add('弓弦 · '+label)
            continue
        if label not in sections:
            styles[i] = 2 if src.key.startswith('C') or label.startswith('配刃 ') else 3
            continue
        checked.add(label)
        part, begin, size = sections[label]
        seat = grip[part[0]]['frame']
        pos = geometry[part][begin:begin+size] @ np.reshape(seat[:9], (3,3)) + seat[9:]
        trans, rotation, scale = src.trs(i)
        point = src.tris(node).reshape(-1,3)
        # Authored geometry and the first local rest sample must match,
        # including animated segments with an independent pivot.
        assert pos.shape == point.shape, (src.key,label,pos.shape,point.shape)
        if any((i, k) in src.tracks for k in ('translation','rotation','scale')):
            continue
        if not (np.allclose(rotation, [0,0,0,1]) and np.allclose(scale,1.)):
            continue
        error = float(np.max(np.abs(pos-(point+trans[0]))))
        if error >= .00005:
            # Different primitive ordering is allowed only if both bounds
            # agree. Preserve an independent mesh for an ambiguous mapping.
            for fn in (np.max,np.min):
                assert np.allclose(fn(pos,axis=0),fn(point,axis=0)+trans[0],atol=.00005), (src.key,label,error)
            continue
        parent = src.parents[i]
        fixed.append([part, parent, begin, size])
        used.add(i)
    assert checked == set(sections), (src.key, checked ^ set(sections))
    assert (fixed or src.key.startswith('D')) and styles, src.key
    spans = []
    # Add a body segment first to keep the common right-hand carrier at
    # index 49. The detachable feed follows it at index 50.
    for part, parent, begin, count in sorted(fixed, key=lambda p: (p[1]!=carrier,p[0],p[2])):
        if spans and spans[-1][:2]==[part,parent] and sum(spans[-1][2:])==begin:
            spans[-1][3] += count
        else:
            spans.append([part,parent,begin,count])
    return (spans,used), styles, carrier


def checked_file(data, key, kind, files):
    row = files[key,kind]
    path = data/row['path']
    assert path.resolve().is_relative_to(data.resolve()) and path.suffix == '.glb'
    raw = path.read_bytes()
    if len(raw) != int(row['bytes']) or hashlib.sha256(raw).hexdigest()!=row['sha256']:
        raise ValueError(f'{key} {kind} does not match the edition manifest')
    return path


def bake(data, base, output, ids, forms=None):
    files = {(r['id'],r['asset']):r for r in rows(data/'catalog/files.csv')}
    catalog = {r['id']:r for r in rows(data/'catalog/foreglb.csv')}
    kit = {}
    for line in (base/'tables.gd').read_text(encoding='utf8').splitlines():
        if line.lstrip().startswith('"'):
            k, v = line.strip().split(':', 1)
            kit[json.loads(k)] = json.loads(v.rstrip(','))
    motion = dict(records(base/'fp_motion.dlm'))
    bake = Takes(base)
    statics = {'a.dlm':Pack(), 'bcd.dlm':Pack()}
    for key in ids:
        row = catalog[key]
        raw = checked_file(data,key,'foreglb',files).read_bytes()
        src = GLB(raw,row)
        geometry = Geometry(checked_file(data,key,'glb',files))
        if key=='B036':
            # The paired still spreads the pistol and fang an extra
            # 10.37 mm vertically. Each live hand already has a grip.
            for node in geometry.src['nodes']:
                if node['name'][5:] in ('· 手枪','· 配刃'):
                    node.pop('translation',None)
        sections = {}
        model = assemble(dict(id=key, shape=kit[key]['shape']), geometry, sections)
        statics['a.dlm' if key[0]=='A' else 'bcd.dlm'].add(key,*model)
        if key in ('C035','B036','A117'):
            from paired_forms import refit, viper, focus
            upgrades = statics.setdefault('efh.dlm',Pack())
            fit = {'C035':refit, 'B036':viper, 'A117':focus}[key]
            fit(forms or data.parents[2], geometry, model, upgrades)
        grip = bake.lib.frames[key]
        fixed, styles, carrier = static_placements(src,model,sections,grip)
        markers = []
        if key in PULSES:
            _, n, block = motion[key]
            prior = decompress(bytes(block), n)
            offset = 4+struct.unpack('<I',prior[:4])[0]
            extras = json.loads(prior[4:offset])['extras']
            flashes = [e[0] for e in extras if e[2]==1]
            assert len(flashes) == 1 + int(key in LEFT_PULSES)
            start = next(t['start'] for t in src.takes if t['key'] in ('shoot','pull'))
            extra = []
            if key in ('A093','A051','A086'):
                aux = next(t for t in src.takes if t['key']=='alt')
                where = grip['r']['tip']
                if key!='A086':
                    port_name = '下挂五束' if key=='A093' else '下挂散焰'
                    port = next(i for i in styles if port_name in src.nodes[i]['name'])
                    where = src.trs(port)[0][0]
                extra.append((aux['start'],aux['end'],where,[aux['start']+13]))
            markers.append((carrier,flashes[0],grip['r']['tip'],[start+i for i in PULSES[key]],extra))
            if key in LEFT_PULSES:
                left = next(i for i,node in enumerate(src.nodes) if node['name'].endswith('左 · Weapon'))
                markers.append((left,flashes[1],grip['l']['tip'],[start+i for i in LEFT_PULSES[key]],[]))
        mounts = bake.bake(src,row,placement=fixed,markers=markers,styles=styles,named=True,anchor=carrier)
        header = bake.motion.table[key][3]
        header['edition'] = 2
        header['source'] = row['sha256']
        header['model'] = files[key,'glb']['sha256']
        header['emitters'] = len(styles)
        if key == 'A117':
            # The last six zoom frames already fold the vanes back in.
            hold = next(t['end'] for t in src.takes if t['key']=='zoom') - 6
            names = ['刻度焦环','翼刺 -1 0','翼刺 -1 1','翼刺 1 0','翼刺 1 1','计时冠']
            header['focused'] = dict(frame=hold, mounts=[mounts[n] for n in names])
        if key == 'A097':
            hold = next(t['start'] for t in src.takes if t['key']=='skill') + 16
            names = ['天幕 右','天幕 左','浮岩 1','浮岩 2','浮岩 3']
            header['primed'] = dict(frame=hold, mounts=[mounts[n] for n in names])
    output.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output) as work:
        stage = Path(work)
        packs = {**statics, 'fp_detail.dlm':bake.detail, 'fp_motion.dlm':bake.motion}
        for name, pack in packs.items():
            merge(base/name,pack,stage/name)
            for key,(info,n,block) in records(stage/name):
                if key not in pack.table:
                    continue
                assert len(decompress(bytes(block),n))==n
        for name in packs:
            (stage/name).replace(output/name)


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('data',type=Path,help='editions/02/arms')
    ap.add_argument('--base',type=Path,default=ROOT/'armory')
    ap.add_argument('--output',type=Path,default=ROOT/'armory')
    ap.add_argument('--ids',nargs='+',choices=ITEMS,default=ITEMS)
    ap.add_argument('--forms',type=Path,help='source root containing glb/H001 and other original upgrades')
    opt = ap.parse_args()
    bake(opt.data,opt.base,opt.output,opt.ids,opt.forms)
