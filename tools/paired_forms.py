"""Fit edition II models to their unlocked forms.

Keep animated parts in their original index ranges. Only the rune, hub
and flame layers come from the old upgrades. For joined weapons recover
the two attachment transforms from the matching blade surfaces, retract
the ends inside the central collar and keep the original lock.
"""
from collections import defaultdict

import numpy as np

from forge import Geometry, pack_mesh


def pieces(model):
    result = {}

    def visit(i, shift):
        node = model.src['nodes'][i]
        assert not {'rotation','scale','matrix'}.intersection(node)
        shift = shift + np.array(node.get('translation',(0,0,0)),dtype='f')
        for child in node.get('children',[]):
            visit(child, shift)
        if 'mesh' not in node:
            return
        name = node['name'][5:]
        assert name not in result
        result[name] = [(v+shift,n,c,idx) for v,n,c,idx,_ in model.surfaces(node)]
    for idx in model.src['scenes'][0]['nodes']:
        visit(idx, np.zeros(3,dtype='f'))
    return result


def hinge(first, second):
    """Rotation and translation of corresponding triangle corners."""
    def corners(surfaces):
        return np.vstack([p[idx.reshape(-1)] for p,_,_,idx in surfaces]).astype(float)
    a,b = map(corners,(first,second))
    assert a.shape == b.shape
    left,right = a.mean(0),b.mean(0)
    u,_,vt = np.linalg.svd((a-left).T @ (b-right))
    turn = u @ vt
    shift = right - left @ turn
    assert np.linalg.det(turn) > .99999
    assert np.max(np.abs(a @ turn + shift - b)) < .00005
    # Round away platform-dependent SVD noise before mesh quantization.
    return np.round(turn,7), np.round(shift,7)


def compose(layers, paired, pistol=False):
    groups = defaultdict(list)
    bounds = {}
    for label,chunks in layers.items():
        tag = 'l_body' if paired and label.startswith('左 ') else 'r_body'
        if pistol:
            if label.startswith('配刃 '):
                tag = 'l_body'
            elif '匣底饰盖' in label:
                tag = 'r_mag'
            elif '套筒' in label:
                tag = 'r_bolt'
        elif label == '嵌线弹匣':
            tag = 'r_mag'
        groups[tag].extend(chunks)
        points = np.vstack([p[0] for p in chunks])
        box = np.stack((points.min(0),points.max(0)))
        bounds[label] = box.astype(float).round(5).ravel().tolist()
    meta = {'bounds':bounds,'parts':[]}
    buffers = []
    for tag,parts in groups.items():
        n,ni,body = pack_mesh(parts)
        meta['parts'].append([tag,n,ni])
        buffers.append(body)
    return meta,b''.join(buffers)


def refit(root, modern, base, output):
    def load(code):
        return pieces(Geometry(root/'glb'/(code+'.glb')))
    split = load('C035')
    joined = load('H001')
    fresh = pieces(modern)
    assert compose(fresh,True)==base
    connected = {}
    for side,end in [('右 ','上半 '),('左 ','下半 ')]:
        rot,pos = hinge(split[side+'弯月刃'],joined[end+'弯月刃'])
        for name,parts in fresh.items():
            if not name.startswith(side) or '回收尾锥' in name:
                continue
            connected[end+name[2:]] = [(p@rot+pos,n@rot,c,idx) for p,n,c,idx in parts]
    connected['合体中环'] = joined['合体中环']
    assert len(connected)==9
    for rank in range(4):
        for linked in [False,True]:
            if not linked and not rank:
                continue
            code = 'H001' if rank==0 else 'H%03d'%((6 if linked else 3)+rank)
            additions = {name:parts for name,parts in load(code).items() if '特效 · ' in name}
            assert len(additions)==rank*2, (code,additions.keys())
            info,body = compose({**(connected if linked else fresh),**additions},not linked)
            output.add(code,info,body)


def viper(root, modern, base, output):
    """A moving feed, slide and separate fang share the new grip tracks."""
    fresh = pieces(modern)
    assert compose(fresh,True,True)==base
    for code,num in [('H019',1),('H020',2),('H021',4)]:
        source = pieces(Geometry(root/'glb'/(code+'.glb')))
        layers = {k:v for k,v in source.items() if '特效 · ' in k or '潜能 · ' in k}
        assert len(layers)==num, code
        info,body = compose({**fresh,**layers},True,True)
        output.add(code,info,body)


def focus(root, modern, base, output):
    """Keep the separate slide, focus ring, wings and magazine. Add only
    the rank decorations. A full charge lights the inlaid strips."""
    fresh = pieces(modern)
    assert compose(fresh, False) == base
    lit = {}
    for name, chunks in fresh.items():
        lit[name] = []
        for v, n, paint, ix in chunks:
            coat = paint.copy()
            luminous = coat[:, 5] > 0.
            coat[luminous, :3] = np.minimum(coat[luminous, :3] * [1.22, 1.10, 1.19], 1.)
            coat[luminous, 5] *= 1.48
            lit[name].append((v, n, coat, ix))
    for rank in range(4):
        for charged in [False, True]:
            if not rank and not charged:
                continue
            code = 'H002' if not rank else 'H%03d' % ((12 if charged else 9) + rank)
            original = pieces(Geometry(root/'glb'/(code+'.glb')))
            additions = {k:v for k,v in original.items() if k.startswith(('特效 · ', '潜能 · '))}
            assert len(additions) == (0, 1, 2, 4)[rank], code
            info, body = compose({**(lit if charged else fresh), **additions}, False)
            output.add(code, info, body)
