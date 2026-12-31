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
    check(variants == (3,3,0,0,0)[kind],"Missing equipment variant")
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
        sockets = np.empty((count,28),'<f4')
        for j,pos in enumerate(frames):
            heights.append(struct.unpack("<f",stream.read(4))[0])
            packed = vector(stream,n*8,"u1").reshape(n,8)
            pos[:] = (packed[:,:3]+packed[:,4:7]/256.)*(8./255.)-4.
            if gunner:
                sockets[j] = vector(stream,28,"<f4")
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
        if gunner:
            hands = sockets[:,:24].reshape(-1,2,3,4)
            check(np.isfinite(sockets).all(),"Non-finite mount matrix")
            check(np.max(np.abs(np.linalg.det(hands[:,:,:,:3])-1))<.005,
                  "Carried weapon is mirrored or scaled")
            check(np.max(np.linalg.norm(np.diff(hands[:,:,:,3],axis=0),axis=2),initial=0.)<.75,
                  "Discontinuous wrist placement")
            if i==5:
                check(sockets[0,27]>.95 and sockets[-1,27]<.001,"Missing muzzle flash keys")
            else:
                check(not np.any(sockets[:,27]>.001),"Flash visible during idle or melee")
            if i==6:
                check(sockets[:,25].min()<-.195 and abs(sockets[-1,25])<.001,"Magazine never clears grip")
            elif np.abs(sockets[:,24:27]).max()>.001:
                raise ValueError("Magazine moved outside reload")
            if i in (9,10,11,12):
                frame = round({9:.608,10:.38,11:.49,12:.458}[i]*(count-1))
                point = {9:(-.32,.07,0.),10:(.54,0.,0.)}.get(i,(.67,.07,0.))
                contact = hands[:,0] @ np.r_[point,1.]
                tip = contact[frame]
                reach = {9:.77,10:1.,11:1.35,12:1.22}[i]
                check(abs(tip[0])<.16 and 1.14<tip[1]<1.56 and tip[2]<-reach,
                      f"{role}: mount {i} misses centre {tip}")
                if i in (9,11):
                    check(contact[:,2].max()-tip[2]>.54,"Insufficient load to contact travel")
                contacts.append(float(-tip[2]))
    required = {0,1,2,3,4,5,7,8}
    if infected or gunner:
        required.update((6,9))
    if gunner:
        required.update((10,11,12,13,14))
    check(found==required,f"{role}: unexpected clips {found}")
    print(f"{role}: {total} poses, {n} vertices, measured strides "
          f"{distances[0]:.3f}/{distances[1]:.3f} m, centre reach "
          + ("/".join(f"{z:.3f}" for z in contacts)+" m" if contacts else "sword"))
    return total


def rack(stream):
    check(stream.read(4)==b"RACK","Missing carried weapons")
    slots = number(stream)
    keys=set()
    lit=verts=near=far=0
    for _ in range(slots):
        code=stream.read(4).decode("ascii")
        side,n,nh,nl=[number(stream) for _ in range(4)]
        key=code,side
        check(key not in keys and side in (0,1) and code[0] in "ABCD",f"Invalid slot {key}")
        keys.add(key)
        check(0<n<65536 and 0<nl<=nh,f"{key}: counts {n} {nl} {nh}")
        tip,heel,edge=vector(stream,9,"<f4").reshape(3,3)
        data=vector(stream,n*24,"u1").reshape(n,24)
        xyz=data[:,:12].copy().view("<f4")
        check(np.isfinite(xyz).all() and np.abs(xyz).max()<4.,"Invalid weapon coordinates")
        normals=data[:,12:15]/127.5-1.
        check(np.abs(np.linalg.norm(normals,axis=1)-1.).max()<.025,f"Invalid surface normal {key}")
        flags=data[:,20:23]
        check(not np.any((flags!=0)&(flags!=255)) and np.max(flags.sum(axis=1))<=255,
              f"Contradictory part weights for {key}")
        flash=flags[:,2]>0
        shell=xyz[~flash]
        check(np.all(np.isfinite([tip,heel,edge])) and
              abs(shell[:,0].min()-heel[0])<.0161 and abs(shell[:,0].max()-edge[0])<.0161,
              f"Wrong contact socket for {key}")
        for pivot in (heel,edge):
            check(np.linalg.norm(shell-pivot,axis=1).min()<.22,f"Unattached strike point for {key}")
        if np.any(flash):
            lit+=1
            check(code[0] in "AB" and flash.sum()==84,"Flash on non-firearm")
            points=xyz[flash]-tip
            check(np.abs(points[:,1:].mean(axis=0)).max()<.015 and
                  points[:,0].max()>.18 and np.abs(points).max()<.33,f"Misplaced flash {key}")
        used=np.union1d(indices(stream,nh,n),indices(stream,nl,n))
        check(len(used)==n,f"Unreferenced vertices in {key}")
        verts+=n
        near+=nh
        far+=nl
    expected={(f"{prefix}{i:03}",0) for prefix,count in zip("ABCD",(142,39,40,19))
              for i in range(1,count+1)}
    check({k for k in keys if k[1]==0}==expected and slots==262,"Incomplete right or left hand library")
    check(155<lit<200 and far<near*.55,"Missing detail levels")
    print(f"Carried equipment {slots} surfaces, {verts} vertices, {near//3}/{far//3} triangles, {lit} muzzle sockets")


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
        check(stream.read(4)==b"ACTA" and number(stream)==5,"Unexpected actor file")
        samples = sum(model(stream,i) for i in range(5))
        rack(stream)
        claws(stream)
        check(not stream.read(1),"Trailing actor data")
    print(f"PASS: {samples} sampled poses, {file.stat().st_size} bytes")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("file",nargs="?",type=Path,default=DEFAULT)
    verify(cli.parse_args().file)
