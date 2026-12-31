#!/usr/bin/env python3
"""Bake the original Dustline maps into native Stage3D buffers.

Run with Python 3, numpy, scipy and Pillow. harbor, pass and quarry use
the original GLB files directly. Rebuilding city, depot or fort also needs
Godot 4 to extract the old procedural source meshes. The resulting assets
are read by AS3 directly. There is no engine dependency at runtime.
"""
from argparse import ArgumentParser
from collections import defaultdict
from functools import lru_cache
from pathlib import Path
import json
import struct
import time

import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates

from level_data import ROOT, TARGET, SPECS, LEGACY, metadata
from level_extract import Mesh, read_procedural
from level_trim import details
from level_light import Sun
import field_sites

SKY, WATER, SNOW = 15, 16, 17
MOTION = ('Beacon', 'Pilot', 'Hoist_L', 'Hoist_R', 'Pennants', 'Orrery', 'Fan')
FINISHES = ['flat', 'seaworn_stone_tiles', 'plaster_stone_wall_01',
            'sandstone_blocks_05', 'weathered_brown_planks', 'wood_planks_dirt',
            'concrete_wall_007', 'cliff_side', 'metal_plate_02', 'worn_corrugated_iron',
            'white_sandstone_blocks_02', 'plastered_wall_05', 'sandstone_blocks_08',
            'stone_tiles_02', 'glow']
STRIDE = np.dtype([('pos', '<f4', 3), ('uv', '<f4', 2), ('colour', 'u1', 4)])


def read_scene(name, folder=ROOT / 'arenas'):
    raw = (folder / (name + '.glb')).read_bytes()
    tag, version, size, n, tag1 = struct.unpack_from('<4sIII4s', raw)
    assert (tag, version, size, tag1) == (b'glTF', 2, len(raw), b'JSON')
    glb = json.loads(raw[20:20+n])
    payload = memoryview(raw)[28+n:]

    def field(index):
        a = glb['accessors'][index]
        b = glb['bufferViews'][a['bufferView']]
        fmt = np.dtype({5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']])
        count = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)[a['type']]
        offset = b.get('byteOffset', 0) + a.get('byteOffset', 0)
        stride = b.get('byteStride', fmt.itemsize*count)
        data = np.ndarray((a['count'], count), fmt, payload, offset, (stride, fmt.itemsize))
        return data.astype(np.float32)/np.iinfo(fmt).max if a.get('normalized') else data

    parts = []
    for node in glb['nodes']:
        assert not set(node).intersection(('scale', 'rotation', 'matrix', 'children')), node
        for p in glb['meshes'][node['mesh']]['primitives']:
            a = p['attributes']
            label = glb['materials'][p['material']]['name']
            code = int(label[2:4])
            assert label.startswith('DL') and 0 <= code <= 14
            assert FINISHES[code] == label[5:]
            xyz = field(a['POSITION'])
            if 'translation' in node:
                xyz = xyz + np.asarray(node['translation'], np.float32)
            parts.append(Mesh(node['name'], code, xyz, field(a['NORMAL']),
                              field(a['COLOR_0'])[:, :3], field(a['TEXCOORD_0']),
                              field(a['TEXCOORD_1']), field(p['indices']).reshape(-1, 3),
                              tuple(node.get('translation', (0., 0., 0.)))))
    return parts


def noise(u, v, seed=347, layers=5):
    rng = np.random.default_rng(seed)
    signal = np.zeros_like(u)
    for i in range(layers):
        grid = rng.normal(0., 1., (128, 128))
        signal += map_coordinates(grid, (u*(2**i), v*(2**i)), order=3,
                                  mode='grid-wrap')*(.52**i)
    return signal


def polar_sky(azimuth, elevation, east, up, south, moon):
    """Curtains of light and a cold lunar halo. All fields wrap at north."""
    # Place the low twilight layer behind the snow line. Keep the darkest
    # strip just above it, so the curtains read at normal player pitch.
    dawn = np.exp(-np.maximum(elevation+.055, 0.)*5.9)
    sky = (np.array([5., 14., 46.]) + dawn[..., None]*[128., 159., 175.]
           + up[..., None]*[4., 7., 7.])
    storm = noise(east*5.72, south*5.72, 83, 4)
    sky += ((.75+storm*.54)*np.exp(-((elevation-.085)/.178)**2))[..., None]*[19., 28., 44.]
    rng = np.random.default_rng(324155)
    stars = rng.random(up.shape)
    light = np.clip((stars-.996)/.004, 0., 1.)**2*.84
    sky += (light*np.clip(2.9*(up-.133), 0., 1.)*np.cos(elevation))[..., None]*[192., 197., 210.]
    for i in (0, 1):
        # The draped lower boundary and the vertical striations travel
        # together on a spherical field, including across the UV seam.
        phase = azimuth-.15*elevation+i*.7
        x, z = np.sin(phase), np.cos(phase)
        fold = noise(x*3.15, z*3.15, 933+i, 4)
        low = .252+.094*np.cos(phase*3.-.69*np.sin(phase*2))+.048*fold
        v = elevation - low - i*.27
        shafts = noise(26.*x, 26.*z, 152+i, 4)
        gain = np.clip(.71+.225*shafts+.138*fold, .1, 1.26)
        wave = .61+.39*np.sin(phase*2.-.63+i)
        mask = (gain*wave*np.exp(-np.maximum(v, 0.)*6.25)
                *np.clip((v+.018)*26., 0., 1.)*np.clip(2.4*(1.-up), 0., 1.))
        sky += mask[..., None]*([34., 207., 138.] if not i else [57., 91., 139.])
        sky += (mask*np.maximum(v, 0.)*4.)[..., None]*[60., 14., 106.]
    cosine = np.clip(east*moon[0]+np.sin(elevation)*moon[1]+south*moon[2], 0., 1.)
    halo = .2*cosine**15+.31*cosine**208+.5*cosine**1970+np.clip((cosine-.9991)*4200.,0.,1.)
    sky += halo[..., None]*[183., 218., 253.]
    return Image.fromarray(np.uint8(np.clip(sky, 0., 255.)))


def atmosphere(name, sun, panorama=0):
    """Stage3D dome or Z-up Blender equirectangular image of the same sky."""
    if panorama:
        v, u = (np.mgrid[:panorama, :2*panorama]+.5)/panorama
        a = (.75-.5*u)*2*np.pi
        e = (.5-v)*np.pi
    else:
        size = 512
        v, u = (np.mgrid[:size, :size]+.5)/size
        a = u*2*np.pi
        e = (1.-v*1.30)*np.pi/2
    up = np.maximum(.001, np.sin(e))
    east = np.sin(a)*np.cos(e)
    south = np.cos(a)*np.cos(e)
    if name == 'aurora':
        return polar_sky(a, e, east, up, south, sun)
    palette = {'city': 'pass', 'depot': 'harbor', 'fort': 'pass', 'astrolabe': 'pass'}.get(name, name)
    day = {'harbor': [36, 125, 210], 'pass': [48, 132, 198], 'quarry': [37, 93, 162]}[palette]
    air = {'harbor': [232, 225, 205], 'pass': [255, 225, 185], 'quarry': [194, 207, 213]}[palette]
    zenith = np.clip(.08+up**.635*1.17, 0., 1.)[..., None]
    sky = np.array(air)*(1.-zenith) + np.array(day)*zenith
    depth = 1.45/(up+.092)
    layer = noise(east*depth, south*depth, 743 if name == 'pass' else {'city': 117, 'fort': 414, 'astrolabe': 4775, 'depot': 208}.get(name, 84), 6)
    wisps = noise(east*depth*3, south*depth*1.5, 228, 3)
    cloud = np.clip((layer-.24)*.66 + .137*wisps, 0., 1.)
    cloud = cloud * cloud*(3.-2.*cloud)
    cloud *= np.clip((up-.028)*5.9, 0., 1.)
    cloud *= .68 if name != 'quarry' else .79
    sky += (np.array([250, 249, 239])-sky)*cloud[..., None]
    shine = np.clip(east*sun[0]+up*sun[1]+south*sun[2], 0., 1.)
    sky += (shine**14*.27 + shine**180*.63 + shine**3300*1.1)[..., None]*[255, 233, 173]
    return Image.fromarray(np.uint8(np.clip(sky, 0., 255.)))


def snow():
    """Tiled refrozen snow: wind ripples, dry crust and grains of grit."""
    # Horizontal / vertical sampling wraps over each octave. Keep some
    # contrast at quarter resolution on the lighter graphics preset.
    v, u = (np.mgrid[:512, :512]+.5)/512
    grain = np.random.default_rng(8683)
    relief = noise(u*128/16., v*128/32., 1011, 3)
    ridge = noise(v*128/8.+relief*.35, u*128/2., 6362, 3)
    fleck = noise(v*128, u*128, 5620, 2)
    # The wind pulls the crest gradually along the first lattice axis.
    wave = np.sin((v*17+u*5)*2*np.pi+2.52*relief+.74*ridge)
    drift = np.clip((relief+.54)*1.82, 0., 1.)
    crushed = np.clip((fleck-1.47)*1.21, 0., 1.)
    ice = 172.+drift*22.+relief*4.+ridge*3.58+wave*4.59+fleck*4.
    ice -= (crushed*.61+grain.uniform(size=u.shape)**29)*39.*(1.-drift*.7)
    ice += grain.normal(size=u.shape)*7.
    finish = ice[...,None]*[1., .987, .942] + (1.-drift)[...,None]*[-11., -7., 0.]
    return Image.fromarray(np.uint8(np.clip(finish, 0., 255.)))


def waves():
    v, u = np.mgrid[:256, :256]/256.
    n = noise(u*128, v*128, 39, 3)
    n += .35*noise(np.sin(u*2*np.pi)*4, np.cos(v*2*np.pi)*15, 56)
    sea = np.array([38., 149., 178.])+n[..., None]*[14., 19., 20.]
    sea += (np.maximum(n-1.3, 0.)**2)[..., None]*36.
    return Image.fromarray(np.uint8(np.clip(sea, 0., 255.)))


def sky_geometry():
    # Ring vertices at the seam deliberately share positions but not UVs.
    v, u = np.mgrid[0:1:23j, 0:1:65j]
    a = u*2*np.pi
    e = (1.-v*1.30)*np.pi/2
    xyz = np.stack((np.sin(a)*np.cos(e), np.sin(e), np.cos(a)*np.cos(e)), axis=-1)
    t = np.arange(u.size).reshape(u.shape)[:-1, :-1].ravel()
    d = u.shape[1]
    tri = np.vstack((np.stack((t, t+1, t+d+1), axis=-1),
                     np.stack((t, t+d+1, t+d), axis=-1)))
    return vertices(xyz.reshape(-1, 3), np.column_stack([u.ravel(), v.ravel()]), 1.), tri


def write_finish(out, code, im):
    """Ruffle's desktop Stage3D path only accepts uploads at mip level 0.
    Supply a second independently filtered texture to fade to at distance.
    """
    out.write(struct.pack('<HH', code, im.width))
    out.write(im.convert('RGBA').tobytes('raw', 'BGRA'))
    if code not in (0, SKY):
        detail = im.width//4
        small = im.resize((detail, detail), Image.Resampling.BOX)
        out.write(small.convert('RGBA').tobytes('raw', 'BGRA'))


def write_common(destination):
    target = destination / 'common.bin'
    pending = target.with_suffix('.bin.tmp')
    with pending.open('wb') as out:
        out.write(struct.pack('<4sI', b'DLM1', 14))
        write_finish(out, 0, Image.new('RGB', (2, 2), 'white'))
        for code in range(1, 14):
            with Image.open(ROOT / 'textures' / (FINISHES[code]+'.jpg')) as src:
                side = 512
                write_finish(out, code, src.resize((side, side), Image.Resampling.LANCZOS))
    pending.replace(target)
    print(f"Shared finishes: {target.stat().st_size/1048576:.2f} MiB", flush=True)


def vertices(pos, uv, rgb):
    # VertexBuffer3D: xyz float3, uv float2, normalised tint BYTES_4.
    v = np.empty(len(pos), STRIDE)
    v['pos'] = pos
    v['uv'] = uv
    v['colour'][:, :3] = np.rint(np.clip(rgb, 0., 2.)*127.5)
    v['colour'][:, 3] = 255
    return v


@lru_cache(maxsize=16)
def distant_colour(code):
    if code in (0, 14):
        return 1.
    with Image.open(ROOT / 'textures' / (FINISHES[code]+'.jpg')) as src:
        return np.asarray(src.convert('RGB').resize((1, 1), Image.Resampling.BOX))[0, 0]/255.


def add_motion(parts, sun, info, chunks):
    # Each moving landmark keeps the pivot from the original Blender node.
    # Bake the average finish into the colour so each requires just one draw.
    for kind in MOTION:
        batch = [p for p in parts if p.label == kind]
        if not batch:
            continue
        points, faces, offset = [], [], 0
        for part in batch:
            rgb = sun.colour(part)*distant_colour(part.mat)
            wave = np.zeros_like(part.uv)
            if kind == 'Pennants':
                # The fabric is fixed at U=0. A precomputed phase and reach
                # replace the UVs in this untextured batch.
                reach = np.clip(part.uv[:, 0], 0., 1.)
                wave[:, 0] = part.pos[:, 0]+part.pos[:, 2]*.416-9.36*reach+part.uv[:, 1]*.52
                wave[:, 1] = reach
            points.append(vertices(part.pos, wave, rgb))
            faces.append(part.tri.astype(np.int32)+offset)
            offset += len(part.pos)
        assert offset < 65536
        idx = np.concatenate(faces).astype('<u2').ravel()
        count = len(idx)//3
        info.setdefault('motions', []).append(dict(chunk=len(chunks), kind=kind, pivot=batch[0].pivot))
        chunks.append((0, np.concatenate(points), idx, count, count))


def prepare(parts, sun, info, plaques):
    buckets = defaultdict(list)
    for part in parts:
        if part.label in MOTION:
            continue
        if part.label == 'Ocean':
            buckets[WATER].append((vertices(part.pos, part.pos[:, (0, 2)]/[12., 5.], 1.), part.tri))
            continue
        if part.label == 'Ground':
            color = sun.finish_ground(part)
        else:
            color = sun.colour(part)
        tri = part.tri
        mat = 0 if part.mat == 14 else part.mat
        uv = part.uv if mat else np.zeros_like(part.uv)
        if part.label == 'Ground' and info['id'] == 'aurora':
            mat = SNOW
            uv = part.pos[:, (0, 2)]/[7.93, 7.17]
            color *= np.array([.687, .684, .641])
        v = vertices(part.pos, uv, color)
        if part.label != 'Ground':
            p = part.pos[tri]
            ab, ac = p[:, 1]-p[:, 0], p[:, 2]-p[:, 0]
            face = np.cross(ab, ac)
            area = np.linalg.norm(face, axis=1)*.5
            mid = np.mean(p, axis=1)
            dist = np.max(np.abs(mid[:, (0, 2)]) - info['extents'], axis=1)
            # Drop subpixel bolts in the backdrop. Preserve narrow cables
            # and all the lettering and silhouette pieces on playable props.
            span = np.maximum(np.linalg.norm(ab, axis=1), np.linalg.norm(ac, axis=1))
            keep = (area >= np.where(dist > 2.5, .017, .00009 if mat == 0 else .0007)) | (span > .34)
            keep &= (p[:, :, 1].max(axis=1) > .0001) | (dist > 0.)
            # A triangle with the entire playable space behind its plane
            # can never face the viewer. Remove only these exterior faces,
            # leaving a wide margin for airborne and elevated viewpoints.
            wx, wz = info['extents']
            bound = np.array([wx+1., 12., wz+1.])
            reach = (np.abs(face)*bound).sum(axis=1)
            keep &= (face*(mid-[0., 11., 0.])).sum(axis=1) <= reach
            if part.label.startswith('01 · Old customs') and mat == 11:
                top = (part.normal[tri[:, 0], 1] > .999) & (mid[:, 1] > 3.6)
                if top.any():
                    roof = v.copy()
                    roof['uv'] *= 1.37
                    roof['colour'][:, :3] = (roof['colour'][:, :3]*.8).astype(np.uint8)
                    buckets[6].append((roof, tri[top & keep]))
                    keep &= ~top
            tri = tri[keep]
        if len(tri):
            buckets[mat].append((v, tri))
    trim = details(info, plaques)
    if trim:
        p, rgb, tri = trim
        buckets[0].append((vertices(p, np.zeros((len(p), 2)), rgb), tri))
    buckets[SKY].append(sky_geometry())
    return buckets


def sectors(verts, faces, material):
    """Keep each draw in one contiguous part of the arena.

    Split along the wider distribution of triangle centres. Giving metal
    trim, panels and crate frames smaller bounds lets the viewer cull them
    sooner without fragmenting broad walls or the continuous ground.
    """
    budget = 4608 if material in (0, 4, 8) else 7168
    if len(faces) <= budget:
        yield faces
        return
    centers = verts['pos'][faces].mean(axis=1)[:, (0, 2)]

    def split(ids, count):
        if count <= 1:
            # Keep neighbouring faces together within each section.
            yield faces[np.sort(ids)]
            return
        coords = centers[ids]
        axis = np.argmax(np.var(coords, axis=0))
        ordered = ids[np.argsort(coords[:, axis], kind='stable')]
        left = count//2
        cut = len(ids)*left//count
        yield from split(ordered[:cut], left)
        yield from split(ordered[cut:], count-left)

    yield from split(np.arange(len(faces)), (len(faces)+budget-1)//budget)


def meshes(groups):
    # Opaque walls first: fine trim and background surfaces hidden behind
    # them can then fail the depth test before either texture is sampled.
    for code in sorted(groups, key=lambda c: (c not in (2, 3, 6, 9, 10, 11), c)):
        pieces = groups[code]
        verts = np.concatenate([v for v, _ in pieces])
        offset = np.cumsum([0]+[len(v) for v, _ in pieces[:-1]])
        tri = np.concatenate([t.astype(np.int32)+int(i) for (_, t), i in zip(pieces, offset)])
        for section in sectors(verts, tri, code):
            # Short index prefixes are medium/far variants. They reference
            # the exact same vertices as the close version.
            pts = verts['pos'][section]
            ab, ac = pts[:, 1]-pts[:, 0], pts[:, 2]-pts[:, 0]
            area = np.linalg.norm(np.cross(ab, ac), axis=1)*.5
            span = np.maximum(np.linalg.norm(ab, axis=1), np.linalg.norm(ac, axis=1))
            detail = np.where((area >= .036) | (span > .63), 0,
                              np.where((area >= .007) | (span > .31), 1, 2))
            if code in (SKY, WATER, SNOW, 7):
                detail[:] = 0
            elif code in (1, 13):
                # Never decimate the continuous, irregular shadow mesh.
                detail[(np.abs(pts[:, :, 1]) < .0001).all(axis=1)] = 0
            section = section[np.argsort(detail, kind='stable')]
            medium = np.count_nonzero(detail < 2)
            far = np.count_nonzero(detail == 0)
            # Welding identical loop corners preserves material and UV seams.
            refs, local = np.unique(section.ravel(), return_inverse=True)
            v = verts[refs]
            _, sel, index = np.unique(v.view('V24'), return_index=True, return_inverse=True)
            # Store vertices in first-use order. A distant sector then
            # visits one compact prefix of both GPU buffers.
            index = index[local].ravel()
            first = np.full(len(sel), len(index))
            np.minimum.at(first, index, np.arange(len(index)))
            order = np.argsort(first)
            v = v[sel[order]]
            remap = np.empty(len(order), dtype='<u2')
            remap[order] = np.arange(len(order))
            idx = remap[index]
            assert len(v) < 65536 and idx.max() < len(v)
            yield code, v, idx, medium, far


def bake(name, destination, generated=None):
    t = time.monotonic()
    if name in field_sites.SCENES:
        if generated:
            info, parts, plaques = field_sites.load(name, generated, read_scene)
        else:
            info, parts, plaques = field_sites.generate(name, read_scene)
    elif name in LEGACY:
        info, parts, plaques = read_procedural(name)
    else:
        info, parts, plaques = metadata(name), read_scene(name), []
    sun = Sun(info, parts)
    groups = prepare(parts, sun, info, plaques)
    chunks = list(meshes(groups))
    add_motion(parts, sun, info, chunks)
    data = json.dumps(info, ensure_ascii=False, separators=(',', ':')).encode('utf8')
    data += b' ' * (-len(data) % 4)
    tmp = destination / (name+'.bin.tmp')
    with tmp.open('wb') as out:
        out.write(struct.pack('<4sI', b'DLV1', len(data)))
        out.write(data)
        out.write(struct.pack('<I', 1+(WATER in groups)+(SNOW in groups)))
        write_finish(out, SKY, atmosphere(name, sun.unit))
        if WATER in groups:
            write_finish(out, WATER, waves())
        if SNOW in groups:
            write_finish(out, SNOW, snow())
        out.write(struct.pack('<I', len(chunks)))
        for code, v, idx, medium, far in chunks:
            out.write(struct.pack('<HHIHH6f', code, len(v), len(idx), medium, far, *v['pos'].min(axis=0),
                                  *v['pos'].max(axis=0)))
            out.write(v.tobytes())
            out.write(idx.tobytes())
            out.write(bytes(-idx.nbytes % 4))
    final = destination / (name+'.bin')
    tmp.replace(final)
    triangles = sum(len(i)//3 for _, _, i, _, _ in chunks)
    print(f'{name}: {triangles:,} triangles / {len(chunks)} batches / '
          f'{final.stat().st_size/1048576:.2f} MiB / {time.monotonic()-t:.1f}s', flush=True)


if __name__ == '__main__':
    cli = ArgumentParser(description=__doc__)
    cli.add_argument('maps', nargs='*', help='harbor pass quarry city depot fort astrolabe aurora (all by default)')
    cli.add_argument('--out', type=Path, default=TARGET)
    args = cli.parse_args()
    available = [*SPECS, *LEGACY, *field_sites.SCENES]
    for key in args.maps:
        if key not in available:
            cli.error(f'Unknown map: {key}')
    args.out.mkdir(exist_ok=True, parents=True)
    write_common(args.out)
    for key in args.maps or available:
        bake(key, args.out)
