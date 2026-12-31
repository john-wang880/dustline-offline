"""Bake Dustline's original Archive16 and creature rigs into Stage3D vertex clips.

Run from any directory. Requires Python 3.11+, numpy, zstandard,
meshoptimizer 0.2.30a0 and a Godot 4.7 command-line editor on PATH. Only
the asset builder needs these tools. The AVM2 player uploads packed samples
directly to baseline Stage3D without CPU skinning, an external engine, or
indirect shader addressing.
"""
from __future__ import annotations

import argparse
import io
import json
import os
from pathlib import Path
import struct
import subprocess
from tempfile import TemporaryDirectory

import meshoptimizer as mo
import numpy as np
import zstandard
from actors_claws import write_claws
from actors_outfits import flare, mutant_gear


ROOT = Path(__file__).resolve().parents[2]
EXPORT = ROOT / "air/assets/actors.bin"
BRIDGE = Path(__file__).with_name("actors_bake.gd")
ORDER = ("mutant", "alpha", "P001", "P002", "P039")
GUNS = {
    "P001": ("A003","A033","A004","A113","A043","A008","A016","A069"),
    "P002": ("A006","A053","A080","A009","A010","A117","A015","A120"),
}


def block(source, name):
    with (ROOT / "armory" / f"{source}.dlm").open("rb") as fd:
        assert fd.read(4) == b"DLM3"
        entries = json.loads(fd.read(struct.unpack("<I", fd.read(4))[0]))
        start, packed, length, info = entries[name]
        fd.seek(start, 1)
        raw = zstandard.ZstdDecompressor().decompress(fd.read(packed), length)
        assert len(raw) == length
        return info, raw


class Reader:
    def __init__(self, data):
        self.raw = data
        self.offset = 0

    def values(self, rows, columns=1, kind="<f4"):
        a = np.frombuffer(self.raw, kind, rows * columns, self.offset)
        self.offset += a.nbytes
        return a.reshape(rows, columns) if columns != 1 else a

    def uint(self):
        return int(self.values(1, kind="<u4")[0])

    def indices(self, size):
        assert size % 3 == 0
        return self.values(size // 3, 3, "<u4")


def simplify(vertices, triangles, target):
    """Preserve the source attributes. Only the triangle list changes."""
    if len(triangles) <= target:
        return triangles
    src = np.ascontiguousarray(triangles, dtype="<u4").reshape(-1)
    output = np.empty_like(src)
    size = mo.simplify_sloppy(output, src, np.ascontiguousarray(vertices, dtype="<f4"),
                              target_index_count=target * 3, target_error=.12)
    if size < 12 or size > len(src) or size % 3:
        raise ValueError(f"Mesh reduction failed ({len(src)}→{size})")
    return output[:size].reshape(-1, 3)


def rigid_parts(positions, triangles, joints, targets):
    # Avoid welding adjacent body parts. A claw or tooth may be thinner than
    # a shoe lace and must remain rigidly bound to its respective finger/jaw.
    buckets = []
    ids = joints[triangles[:, 0]]
    assert np.all(joints[triangles] == ids[:, None])
    for joint in np.unique(ids):
        faces = triangles[ids == joint]
        ids_used, local = np.unique(faces.ravel(), return_inverse=True)
        reduced = simplify(positions[ids_used], local.reshape(-1, 3), targets[joint])
        buckets.append(ids_used[reduced])
    return np.vstack(buckets).astype("<u4")


def normalized(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1.e-7)


class Skin:
    def __init__(self):
        self.parts = []
        self.faces = {}
        self.sockets = []
        self.n = 0

    def add(self, xyz, normal, colour, material, bones, weights, faces, group=0):
        rows, indices = np.unique(faces.ravel(), return_inverse=True)
        self.parts.append([np.asarray(a)[rows] for a in (xyz, normal, colour, material, bones, weights)])
        self.faces.setdefault(group, []).append(indices.reshape(-1, 3) + self.n)
        self.n += len(rows)

    def finish(self):
        self.xyz, self.normal, self.colour, self.material, self.bones, self.weights = (
            np.vstack(parts) for parts in zip(*self.parts))
        self.xyz = np.column_stack((self.xyz, np.ones(self.n, np.float32)))
        self.faces = {k: np.vstack(v) for k, v in self.faces.items()}
        self.indices = self.faces[0]
        assert np.max(self.indices) < self.n < 65535
        assert np.max(np.abs(self.weights.sum(1)-1.)) < 1.e-4
        self.secondary = np.nonzero(self.weights[:, 1] > 1.e-6)[0]

    def sample(self, matrices):
        m = matrices[self.bones[:, 0]].copy()
        rows = self.secondary
        if len(rows):
            target = matrices[self.bones[rows, 1]]
            m[rows] += (target-m[rows])*self.weights[rows, 1, None, None]
        pos = np.einsum("nij,nj->ni", m, self.xyz)
        normals = np.einsum("nij,nj->ni", m[:, :, :3], self.normal)
        for rows, offset in self.sockets:
            pos[rows] += matrices[55,:3,:3] @ offset
        return pos, normalized(normals)


def smooth(x):
    u = np.clip(x, 0., 1.)
    return u*u*(3.-2.*u)


def creature(reader, mesh, alpha):
    n, ni = reader.uint(), reader.uint()
    pos, normal = reader.values(n, 3), reader.values(n, 3)
    rgba, uv2 = reader.values(n, 4).copy(), reader.values(n, 2)
    joints = reader.values(n, 4, "<u4")[:, 0]
    weights = np.zeros((n, 2), "<f4")
    weights[:, 0] = 1.
    faces = rigid_parts(pos, reader.indices(ni), joints, [
        320, 1620, 1030, 330, 295, 196, 330, 295, 196,
        415, 348, 612, 415, 348, 612, 265,
    ])
    # Bake mottling into the attached surface. Keep the emissive eyes and
    # breaks in the armour bright through both sunlight and shadow.
    x, y, z = pos.T
    mottling = np.sin(83*x+44*y+17*z) * np.sin(47*y-62*z)
    flesh = (uv2[:, 1] >= .5) & (uv2[:, 1] < 1.5)
    rgba[:, :3] *= (1.08 + .14*mottling + .083*flesh)[:, None]
    upper = ((joints == 1) | (joints == 2) | (joints >= 9)).astype(float)
    leg = ((joints >= 3) & (joints <= 8)).astype(float)
    material = np.column_stack((upper, leg, flesh, uv2[:, 1] > 2.5))
    # More weight in the shoulders and forearms, keeping palms and wrists
    # aligned to the original contact distances.
    pos = pos.copy()
    arm = (joints==9) | (joints==10) | (joints==12) | (joints==13)
    pos[arm,0] *= 1.11
    pos[arm,2] *= 1.13
    pos[joints == 1,0] *= 1.052
    if alpha:
        rgba[flesh,:3] *= np.array([.89,.81,.83])
    mesh.add(pos, normal, rgba, material, np.column_stack((joints, joints)), weights, faces)
    mutant_gear(mesh,alpha)


def person(key, mesh):
    info, raw = block("people", key)
    r = Reader(raw)
    n = info["n"]
    pos, normal = r.values(n, 3), r.values(n, 3)
    rgba, uv = r.values(n, 4).copy(), r.values(n, 2)
    r.indices(info["ix"])
    joints = r.values(n, 4, "<u4")
    weights = r.values(n, 4)
    assert np.max(weights[:, 2:]) == 0
    faces = r.indices(info["lod"][0])
    arms = (joints[:, 0] >= 7) & (joints[:, 0] < 47)
    low = joints[:, 0] >= 47
    legs = smooth((1.094-pos[:, 1])/.31) * (~arms)
    upper = np.where(arms, 1., smooth((pos[:, 1]-.86)/.29) * (~low))
    metal = rgba[:, 3].copy()
    if key == "P039":
        gold = np.array([1., .68, .218])
        mix = (metal*.51)[:, None]
        rgba[:, :3] += (gold-rgba[:, :3])*mix
    rgba[:, 3] = uv[:, 1]
    material = np.column_stack((upper, legs, smooth((uv[:, 0]-.45)/.3), metal))
    mesh.add(pos, normal, rgba, material, joints[:, :2], weights[:, :2], faces)
    # All variants use the wrist, not a second independently posed rig.
    # The holder can therefore change guns without another draw call.
    if key == "P039":
        equipment(mesh,"E007",0)
        return
    source = (ROOT/"armory/grips.gd").read_text(encoding="utf8")
    grips = json.loads(source.split("const PIECES=",1)[1].rstrip().rstrip("}").rstrip().rstrip(",")+"}")
    master = grips["A002" if key=="P001" else "A080"]["r"]
    for i, gun in enumerate((*GUNS[key],"C004")):
        placement = grips[gun]["r"]
        reference = np.asarray(master["frame"]).reshape(4,3)
        actual = np.asarray(placement["frame"]).reshape(4,3)
        delta = actual.copy()
        delta[3] -= reference[3]
        delta = delta @ np.linalg.inv(reference[:3])
        equipment(mesh,gun,i+1,delta)
        if gun == "C004":
            continue
        start = mesh.n
        flare(mesh,57 if key=="P001" else 58,i+1)
        offset = np.subtract(placement["tip"],master["tip"]) @ np.linalg.inv(reference[:3])
        mesh.sockets.append((slice(start,mesh.n),offset))


def equipment(mesh,weapon,group,frame=None):
    meta, raw = block({"A":"a","C":"bcd","E":"efh"}[weapon[0]],weapon)
    r = Reader(raw)
    for part, n, count in meta["parts"]:
        pos, normal = r.values(n, 3), r.values(n, 3)
        rgba, uv = r.values(n, 4).copy(), r.values(n, 2)
        limit = 1080 if part == "r_body" else (104 if part=="r_bolt" else 208)
        faces = simplify(pos, r.indices(count), limit)
        if frame is not None:
            pos = pos @ frame[:3]+frame[3]
            normal = normalized(normal @ frame[:3])
        material = np.zeros((n, 4))
        material[:, 0] = 1.
        material[:, 3] = rgba[:, 3]
        rgba[:, 3] = uv[:, 1]
        bone = {"r_body": 55, "r_mag": 56, "r_stock": 55, "r_bolt": 55}[part]
        weights = np.zeros((n, 2), "<f4")
        weights[:, 0] = 1.
        mesh.add(pos, normal, rgba, material, np.full_like(weights, bone, dtype="<u4"),
                 weights, faces, group)
    assert r.offset == len(raw)


def pack_sample(vertices, normal):
    # Two normalized byte4 attributes per sample. The first three components
    # encode hi/lo position bytes, the fourth pair encodes a unit vector in
    # spherical angles. Interpolate Cartesian normals only after decoding.
    if not np.all(np.isfinite(vertices)) or np.max(np.abs(vertices)) >= 4.:
        raise ValueError("Actor pose escaped the eight-metre baking volume")
    q = np.rint((vertices+4.)*(255.*256./8.)).astype("<u2")
    raw = np.empty((len(vertices), 8), np.uint8)
    raw[:, :3] = q >> 8
    raw[:, 4:7] = q & 255
    x, y, z = normal.T
    raw[:, 3] = np.rint((np.arctan2(x, z)/(2*np.pi)+.5)*255)
    raw[:, 7] = np.rint((np.arcsin(np.clip(y, -1., 1.))/np.pi+.5)*255)
    return raw.tobytes()


def write_mesh(file, base, key):
    stream = Reader((base / (key+".rig")).read_bytes())
    assert stream.raw[:4] == b"RIG9"
    stream.offset = 4
    mesh = Skin()
    infected = key in ORDER[:2]
    if infected:
        creature(stream, mesh,key=="alpha")
    else:
        person(key, mesh)
    mesh.finish()
    count, tracks = stream.uint(), stream.uint()
    clips = {}
    for _ in range(tracks):
        clip, frames = stream.uint(), stream.uint()
        clips[clip] = stream.values(frames, count*12).reshape(frames, count, 3, 4)
    assert stream.offset == len(stream.raw) and np.max(mesh.bones) < count
    idle = mesh.sample(clips[0][0])[0]
    mid = simplify(idle, mesh.indices, 4210)
    far = simplify(idle, mesh.indices, 1700)
    lods = (mesh.indices,mid,far)
    outfits = [mesh.faces[k] for k in sorted(mesh.faces) if k>0]
    file.write(struct.pack("<6I",mesh.n,*(a.size for a in lods),tracks,len(outfits)))
    for indices in lods:
        file.write(indices.astype("<u2").tobytes())
    for outfit in outfits:
        file.write(struct.pack("<I",outfit.size))
        file.write(outfit.astype("<u2").tobytes())
    static = np.column_stack((mesh.colour, mesh.material))
    file.write(np.rint(np.clip(static, 0., 1.)*255).astype(np.uint8).tobytes())
    print(key, "vertices", mesh.n, "triangles", len(mesh.indices), len(mid), len(far),
          "samples", sum(map(len, clips.values())))
    pelvis = mesh.bones[:,0] == (0 if infected else 1)
    assert np.any(pelvis)
    for index, keys in clips.items():
        file.write(struct.pack("<II", index, len(keys)))
        for matrix in keys:
            pos, normal = mesh.sample(matrix)
            if index == 7:
                # Death clips finish with weight on a shoulder, not a foot.
                pos[:, 1] -= np.min(pos[:, 1])
            elif infected and index != 3:
                # The visual rig has thicker soles than the old terrain IK.
                pos[:, 1] += .027 if key=="alpha" else .024
            file.write(struct.pack("<f",np.mean(pos[pelvis,1])))
            file.write(pack_sample(pos, normal))


def build(base, target, engine):
    if engine is not None:
        result = subprocess.run([engine, "--headless", "--path", str(ROOT),
                                 "--script", str(BRIDGE), "--", str(base.resolve())],
                                stderr=subprocess.STDOUT, stdout=subprocess.PIPE,
                                text=True, timeout=120)
        if result.returncode or "SCRIPT ERROR" in result.stdout or "ERROR:" in result.stdout:
            raise RuntimeError(result.stdout)
    target.parent.mkdir(parents=True, exist_ok=True)
    with io.BytesIO() as file:
        file.write(struct.pack("<4sI", b"ACT9", len(ORDER)))
        for name in ORDER:
            write_mesh(file, base, name)
        write_claws(file)
        target.write_bytes(file.getbuffer())
    print(target, target.stat().st_size, "bytes")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--out", type=Path, default=EXPORT)
    cli.add_argument("--rigs", type=Path, help="Read previously sampled .rig files instead of running Godot")
    cli.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    args = cli.parse_args()
    if args.rigs:
        build(args.rigs, args.out, None)
    else:
        with TemporaryDirectory(prefix="dust-actor-") as temp:
            build(Path(temp), args.out, args.godot)
