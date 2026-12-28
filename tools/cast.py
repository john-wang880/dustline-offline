"""Pack the connected human roster and a compact, shared motion library.

Usage: python3 tools/cast.py /path/to/Archive16
Requires NumPy, zstandard and meshoptimizer 0.2.30a0. Reads glTF binary
buffers and tabular data only. No Blender or Python at game runtime.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import meshoptimizer as mo
import numpy as np

from forge import ROOT, Bank, Geometry, pack_mesh, rows


def rvec(values):
    return np.round(np.array(values, float), 7).tolist()


def skeleton(g):
    src = g.src
    joints = src['skins'][0]['joints']
    assert len(joints) == 55
    parents = {child: i for i, k in enumerate(joints)
               for child in src['nodes'][k].get('children', [])}
    names, tree, rests = [], [], []
    for k in joints:
        node = src['nodes'][k]
        names.append(node['name'])
        parent = parents.get(k, -1)
        assert parent < len(rests)
        tree.append(parent)
        assert np.allclose(node.get('scale', [1, 1, 1]), 1., atol=1e-5)
        rests.append(rvec(node.get('translation', [0]*3) + node.get('rotation', [0, 0, 0, 1])))
    return names, tree, rests


def clips(g, names, selection):
    """One track per local joint plus an animated hip offset in rig space."""
    src = g.src
    nodes = src['nodes']
    rest = skeleton(g)[2]
    weapon = next((n for n in nodes if 'Weapon' in n.get('name', '')), None)
    for anim in src['animations']:
        name = anim['name']
        if name not in selection:
            continue
        tracks = {}
        times = g.accessor(anim['samplers'][0]['input']).ravel()
        assert np.allclose(np.diff(times), 1/24., atol=.0001)
        for channel in anim['channels']:
            sample = anim['samplers'][channel['sampler']]
            prop = channel['target']['path']
            j = nodes[channel['target']['node']]['name']
            if prop not in ('rotation', 'translation') or j not in names:
                continue
            values = g.accessor(sample['output'])
            assert len(values) == len(times)
            tracks[j, prop] = values.astype('f')
        assert skeleton(g)[0] == names
        hips = tracks['Hips', 'translation'] - np.array(rest[1][:3], dtype='f')
        arrays = [hips]
        for i, j in enumerate(names):
            if j != 'Hips':
                assert np.abs(tracks[j, 'translation'] - rest[i][:3]).max() < .0001
            q = tracks[j, 'rotation']
            assert np.abs(np.linalg.norm(q, axis=1)-1).max() < .0001
            arrays.append(q)
        if weapon:
            ch = next(ch for ch in anim['channels'] if nodes[ch['target']['node']]==weapon and ch['target']['path']=='rotation')
            arrays.append(g.accessor(anim['samplers'][ch['sampler']]['output']))
        mat = np.column_stack(arrays).astype('<f4')
        assert np.all(np.isfinite(mat))
        yield name, len(mat), mat.shape[1], mat.tobytes()


def actor(g):
    pieces = []
    for node in g.src['nodes']:
        if 'skin' not in node: continue
        for pos, normal, rgb, idx, attrs in g.surfaces(node):
            j = g.accessor(attrs['JOINTS_0'])
            w = g.accessor(attrs['WEIGHTS_0'])
            assert np.max(j)<55 and np.max(abs(w.sum(axis=1)-1))<1.e-4
            pieces.append((pos, normal, rgb, idx, j, w))
    n, length, block = pack_mesh(pieces, rigged=True)
    vertices = np.frombuffer(block, '<f4', 3*n).reshape(-1, 3)
    faces = np.frombuffer(block, '<u4', length, 48*n)
    # Preserve a full-resolution indexed mesh up close. Distant layers
    # reuse existing, weighted vertices and do not duplicate armatures.
    levels = []
    out = np.empty_like(faces)
    for limit in (13600, 4050):
        size = mo.simplify_sloppy(out, faces, vertices, target_index_count=limit*3, target_error=.035)
        assert 0<size<length and size%3==0 and out[:size].max()<n
        levels.append(size)
        block += out[:size].tobytes()
    return {'n':n,'ix':length,'lod':levels,'rest':skeleton(g)[2]}, block


def main(source, out):
    pack = Bank(out/'people.dlm')
    reference = Geometry(source/'repertory/P001.glb')
    names, tree, rest = skeleton(reference)
    body = {'names':names, 'parents':tree, 'clips':{}, 'handles':{}}
    data = bytearray()
    for path, selected, prefix in [
        ('repertory/P001', ['idle','walk','run','jump','low','hit','guard','down'], ''),
        ('playback/A002', ['draw','aim','shoot','reload','rest'], 'rifle_'),
        ('playback/C001', ['draw','aim','power','slash','rest'], 'sword_')
    ]:
        g = Geometry(source/(path+'.glb'))
        for name, count, stride, values in clips(g,names,selected):
            body['clips'][prefix+name] = [len(data), count, stride]
            data.extend(values)
        if prefix:
            gun = next(n for n in g.src['nodes'] if 'Weapon' in n['name'])
            body['handles'][prefix[:-1]] = rvec(gun['translation'])
    pack.add('P000',body,data)
    labels = {}
    for entry in rows(source/'catalog/actors.csv'):
        key = entry['编号']
        if not key.startswith('P'):
            continue
        g = Geometry(source/entry['动画GLB'])
        s = skeleton(g)
        assert (names,tree)==s[:2]
        info, data = actor(g)
        labels[key] = entry['本版代号']
        pack.add(key,info,data)
        print(key, labels[key], info['n'], info['ix']//3, info['lod'], flush=True)
    assert len(labels)==39
    pack.write()
    (out/'roster.gd').write_text('extends RefCounted\n# Generated by tools/cast.py\nconst NAMES='+json.dumps(labels,ensure_ascii=False,separators=(',',':'))+'\n',encoding='utf-8')


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('source',type=Path)
    cli.add_argument('--out',type=Path,default=ROOT/'armory')
    args=cli.parse_args()
    main(args.source,args.out)
