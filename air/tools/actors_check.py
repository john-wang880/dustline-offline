"""Check the actual AVM2 actor pack with Python and NumPy alone.

Validates index and clip layout, floor contacts, cadence, strike reach,
carried weapon seats, muzzle flashes, the machete and claw shape keys.
Run after actors.py or directly against the shipped actors.bin.
"""
from __future__ import annotations

import argparse
from pathlib import Path
import struct

import numpy as np


DEFAULT = Path(__file__).resolve().parents[1]/"assets/actors.bin"


def check(condition, message):
    if not condition:
        raise ValueError(message)


def number(stream):
    return struct.unpack("<I",stream.read(4))[0]


def vector(stream,count,kind):
    size = np.dtype(kind).itemsize
    raw = stream.read(size*count)
    check(len(raw)==size*count,"Truncated vertex or index data")
    return np.frombuffer(raw,kind)


def indices(stream,count,vertices):
    check(0 < count < 3*65535 and count%3==0,"Invalid index count")
    faces = vector(stream,count,"<u2").reshape(-1,3)
    check(faces.max()<vertices,"Index outside vertex buffer")
    check(np.all(np.diff(np.sort(faces,axis=1),axis=1)>0),"Repeated triangle index")
    return np.unique(faces)


def foot_travel(frames,foot):
    sole = frames[:,foot]
    near = np.min(sole[:,:,1],axis=1)<.018
    supported = near & np.roll(near,-1)
    z = np.mean(sole[:,:,2],axis=1)
    step = (np.roll(z,-1)-z)*len(frames)
    check(np.sum(supported)>=3,"Insufficient supported frames")
    return float(np.median(step[supported]))


def model(stream,kind):
    n,near,medium,far,clips,variants = [number(stream) for _ in range(6)]
    check(0<n<65536 and near>medium>far,"Invalid actor LODs")
    check(variants == (3,3,9,9,0)[kind],"Missing equipment variant")
    body = indices(stream,near,n)
    indices(stream,medium,n)
    indices(stream,far,n)
    gear = [indices(stream,number(stream),n) for _ in range(variants)]
    used = np.concatenate([body,*gear])
    check(len(used)==n and len(np.unique(used))==n,"Equipment streams overlap or leave gaps")
    material = vector(stream,n*8,"u1").reshape(n,8)
    check(np.any(material[:,4]==255) and np.any(material[:,5]==255),"Missing body masks")
    for attachment in gear:
        check(np.all(material[attachment,4]==255),"Loose equipment attachment")
    role = ("mutant","alpha","P001","P002","P039")[kind]
    infected = kind<2
    gunner = kind in (2,3)
    found = set()
    total = 0
    distances = []
    contacts = []
    feet = []
    for _ in range(clips):
        i,count = number(stream),number(stream)
        check(i not in found and 0<count<=64,"Duplicate or invalid clip")
        found.add(i)
        total += count
        frames = np.empty((count,n,3),np.float32)
        heights = []
        for pos in frames:
            heights.append(struct.unpack("<f",stream.read(4))[0])
            packed = vector(stream,n*8,"u1").reshape(n,8)
            pos[:] = (packed[:,:3]+packed[:,4:7]/256.)*(8./255.)-4.
        check(np.all(np.isfinite(heights)),"Invalid root marker")
        check(np.abs(frames).max()<3.8,"Escaped actor-space volume")
        floor = np.min(frames[:,body,1],axis=1)
        check(np.min(floor)>-.004,f"{role}: sole penetrates ground in track {i}")
        if i==0:
            feet = [np.flatnonzero((frames[0,:,1]<.13)&(frames[0,:,0]*s>.05))
                    for s in (-1,1)]
            check(np.max(np.abs(floor))<.007,"Idle actor floats")
        if i in (1,2):
            check(len(feet)==2,"Missing neutral sole markers")
            stride = [foot_travel(frames,foot) for foot in feet]
            expected = ((1.143,3.36) if infected else (1.055,1.94))[i-1]
            if kind==1:
                expected *= 1.19
            check(all(abs(s-expected)<.085*expected for s in stride),
                  f"{role}: planted stride {stride} disagrees with cadence {expected}")
            distances.append(float(np.mean(stride)))
        if i==3:
            check(np.max(floor)>.075,"No toe clearance in flight")
        if i==4:
            check(np.ptp(heights)>.061,"Missing landing compression")
        if i==7:
            check(np.max(frames[-1,:,1])<.80,"Down pose failed to settle")
        if infected and i in (5,6,9):
            contact = frames[round(.36*(count-1))]
            tip = contact[contact[:,2].argmin()]
            check(abs(tip[0])<.19 and 1.1<tip[1]<1.72 and tip[2]<-1.15,
                  f"{role}: claw failed to cross centre at contact {tip}")
            contacts.append(float(-tip[2]))
        if gunner and i==10:
            contact = frames[round(.38*(count-1)),gear[8]]
            tip = contact[contact[:,2].argmin()]
            check(abs(tip[0])<.2 and 1.15<tip[1]<1.66 and tip[2]<-1.,
                  f"{role}: machete misses centre {tip}")
            contacts.append(float(-tip[2]))
        if gunner and i in (0,5,6,9,10):
            for gun in gear[:8]:
                # Two cones plus the five small rays are the final 84
                # vertices of each real weapon, attached to its muzzle.
                light = frames[:,gun[-84:]]
                extent = np.ptp(light,axis=1)
                if i==5:
                    check(np.min(extent[0])>.13 and np.max(extent[-1])<.001,
                          "Missing or stuck muzzle flash")
                    delta = light[0].mean(0)-frames[0,gun[:-84]].mean(0)
                    check(delta[2]<-.25,"Flash is behind the receiver")
                else:
                    check(np.max(extent)<.001,"Flash visible during idle or melee")
    required = {0,1,2,3,4,5,7,8}
    if infected or gunner:
        required.add(6)
    if infected or kind==3:
        required.add(9)
    if gunner:
        required.add(10)
    check(found==required,f"{role}: unexpected clips {found}")
    print(f"{role}: {total} poses, {n} vertices, measured strides "
          f"{distances[0]:.3f}/{distances[1]:.3f} m, centre reach "
          + ("/".join(f"{z:.3f}" for z in contacts)+" m" if contacts else "sword"))
    return total


def claws(stream):
    check(stream.read(4)==b"CLW9","Missing hand mesh")
    n,count = number(stream),number(stream)
    check(len(indices(stream,count,n))==n,"Unused hand vertices")
    data = vector(stream,n*56,"u1").reshape(n,56)
    shape = data[:,:48].copy().view("<f4")
    check(np.all(np.isfinite(shape)),"Non-finite hand data")
    for flex in (0.,1.):
        normals = shape[:,3:6]+flex*shape[:,9:12]
        check(np.max(np.abs(np.linalg.norm(normals,axis=1)-1.))<.001,"Bad hand normal")
    check(stream.read(4)==b"SFC9","Missing hand finish")
    grain = vector(stream,128*128*4,"u1")
    check(np.ptp(grain)>128,"Flat hand finish")
    tips = vector(stream,24,"<f4").reshape(4,6)
    for f in (0.,1.):
        posed = shape[:,:3]+shape[:,6:9]*f
        ends = tips[:,:3]+tips[:,3:]*f
        residual = np.linalg.norm(ends[:,None,:]-posed,axis=2).min(axis=1)
        check(residual.max()<.0006,"Trail marker detached from claw")
    check(np.linalg.norm(tips[:,3:],axis=1).min()>.04,"No finger flexion")
    print(f"Claws: {n} vertices, {count//3} triangles per hand, 4 tracked tips")


def verify(file):
    with file.open("rb") as stream:
        check(stream.read(4)==b"ACT9" and number(stream)==5,"Unexpected actor file")
        samples = sum(model(stream,i) for i in range(5))
        claws(stream)
        check(not stream.read(1),"Trailing actor data")
    print(f"PASS: {samples} sampled poses, {file.stat().st_size} bytes")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("file",nargs="?",type=Path,default=DEFAULT)
    verify(cli.parse_args().file)
