"""Optional source adapter for the three earlier, procedural arenas.

The generated DLV1 files carry the resulting mesh and gameplay surfaces.
The headless source tool is not part of the Stage3D runtime.
"""
from dataclasses import dataclass
from pathlib import Path
import io
import json
import os
import struct
import subprocess
import tempfile
import zlib

import numpy as np

from level_data import ROOT, procedural_data


@dataclass
class Mesh:
    label: str
    mat: int
    pos: np.ndarray
    normal: np.ndarray
    tint: np.ndarray
    uv: np.ndarray
    lux: np.ndarray
    tri: np.ndarray
    pivot: tuple = (0., 0., 0.)


def split_faces(part, bounds):
    """Subdivide bare walls for light interpolation, leaving fine trim alone."""
    vertex = np.column_stack((part.pos, part.normal, part.tint, part.uv))
    tris = part.tri
    for _ in range(3):
        points = vertex[tris, :3]
        mid = points.mean(axis=1)
        area2 = np.linalg.norm(np.cross(points[:, 1]-points[:, 0],
                                        points[:, 2]-points[:, 0]), axis=1)
        refine = ((area2 > 2.8) & (mid[:, 1] < 11.) &
                  (np.abs(mid[:, (0, 2)]) < np.asarray(bounds)+4.).all(axis=1))
        if not refine.any():
            break
        a, b, c = tris[refine].T
        ab, bc, ca = np.arange(len(a)*3).reshape(3, -1) + len(vertex)
        vertex = np.vstack((vertex, (vertex[a]+vertex[b])*.5, (vertex[b]+vertex[c])*.5,
                            (vertex[c]+vertex[a])*.5))
        tris = np.vstack((tris[~refine], np.column_stack((a, ab, ca)), np.column_stack((ab, b, bc)),
                          np.column_stack((ca, bc, c)), np.column_stack((ab, bc, ca))))
    part.pos, part.normal, part.tint, part.uv = np.split(vertex, [3, 6, 9], axis=1)
    part.lux = np.zeros((len(vertex), 2), np.float32)
    part.tri = tris


def read_procedural(name):
    with tempfile.TemporaryDirectory(prefix='dust-map-') as tmp:
        dst = Path(tmp) / 'sources.bin'
        proc = subprocess.run([os.getenv('GODOT', 'godot'), '--headless', '--path', str(ROOT),
                               '--quit-after', '8', '--script', 'res://air/tools/level_extract.gd',
                               '--', name, str(dst)], capture_output=True, timeout=120)
        if proc.returncode or b'ERROR:' in proc.stderr or b'source triangles' not in proc.stdout:
            details = (proc.stderr + proc.stdout).decode(errors='replace')
            raise RuntimeError(f'Cannot extract {name}. Import the project in Godot first.\n{details}')
        raw = dst.read_bytes()
    stream = io.BytesIO(raw)

    def uint():
        return struct.unpack('<I', stream.read(4))[0]

    def unpack(cols, fmt='<f4'):
        data = zlib.decompress(stream.read(uint()))
        return np.frombuffer(data, fmt).reshape(-1, cols)

    static = json.loads(stream.read(uint()))
    info = procedural_data(name, static)
    parts = []
    while stream.tell() < len(raw):
        code = uint()
        xyz, normal, rgba, uv = unpack(3), unpack(3), unpack(4), unpack(2)
        tint = np.power(rgba[:, :3], 2.2)
        # Original procedural surfaces use clockwise front faces.
        tri = unpack(3, '<i4')[:, ::-1]
        if code == (1 if name == 'fort' else 13):
            level = np.max(np.abs(xyz[tri, 1]), axis=1) < 1e-5
            ids, local = np.unique(tri[level].ravel(), return_inverse=True)
            if len(ids):
                parts.append(Mesh('Ground', code, xyz[ids], normal[ids], tint[ids], uv[ids],
                                  np.zeros((len(ids), 2), np.float32), local.reshape(-1, 3)))
                tri = tri[~level]
        if len(tri):
            part = Mesh('Architecture', code, xyz, normal, tint, uv, None, tri)
            split_faces(part, info['extents'])
            parts.append(part)
    assert sum(group.label == 'Ground' for group in parts) == 1
    return info, parts, static['plaques']
