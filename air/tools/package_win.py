"""Build one self-contained Windows x64 tree and verify local or GitHub ZIPs."""
import argparse
import hashlib
import json
import tempfile
import struct
import zipfile
import zlib
from pathlib import Path
from pose_pages import restore, PALETTE, PAGE

ROOT = Path(__file__).resolve().parents[1]
# Official Ruffle desktop Windows x64 v0.8.0 release. No installer needed.
RUFFLE = "7833834077b76700dd69e01c0dbd8e7fce735235da555a59f9e83f27793bcf82"
LEVELS = ("harbor", "pass", "quarry", "city", "depot", "fort", "astrolabe", "aurora")
RUNTIME = ("LICENSE.md", "README.md", "ruffle.exe")
DATA = ("actors.dat", "common.dat", "finish.dat", "kit.json",
        *(f"kit{i}.bin" for i in range(4)), *(n+".dat" for n in LEVELS))
FILES = ("Dustline.exe", "Dustline-GL.exe", "Dustline.swf", "PLAY.txt",
         "licenses/OFL.txt", "licenses/AGALMiniAssembler.txt",
         *("data/"+n for n in DATA), *("runtime/"+n for n in RUNTIME))


def require(ok, why):
    if not ok:
        raise ValueError(why)


def sha(blob):
    return hashlib.sha256(blob).hexdigest()


def install(path, data):
    """Replace changed builds without mutating linked copies of a prior package."""
    require(not path.is_symlink(), str(path))
    if path.is_file() and path.stat().st_size == len(data) and path.read_bytes() == data:
        return
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as dest:
        tmp = Path(dest.name)
        dest.write(data)
    tmp.replace(path)


def validate(root):
    for file in FILES:
        p = root / file
        require(p.is_file() and not p.is_symlink() and p.stat().st_size > 0, file)
        if file.endswith(".exe"):
            b = p.read_bytes()
            header = struct.unpack_from("<I", b, 60)[0]
            require(b[:2] == b"MZ" and b[header:header+6] == b"PE\x00\x00\x64\x86", file)
    movie = (root/"Dustline.swf").read_bytes()
    require(movie[:3] in (b"CWS", b"FWS") and movie[3] >= 13, "Stage3D movie")
    payload = zlib.decompress(movie[8:]) if movie[:3] == b"CWS" else movie[8:]
    require(len(payload)+8 == int.from_bytes(movie[4:8], "little"), "truncated SWF")
    require(b"StageReplay" not in payload and b"MatchChecks" not in payload, "test movie")
    require(b"JumpGuide" in payload and all(n.encode("ascii") in payload for n in LEVELS),
            "client lacks training or arena references")
    require(b"ACTA" in payload and b"CarryRack" in payload and b"Spectator" in payload,
            "client lacks carried weapons or spectator support")
    data = root/"data"
    for name in DATA:
        if name.endswith(".dat"):
            payload = zlib.decompress((data/name).read_bytes())
            require(len(payload)>8, name)
            if name == "actors.dat":
                require(payload[:8] == struct.pack("<4sI", b"ACTA", 5) and
                        struct.pack("<4sI", b"RACK", 262) in payload and b"CLW9" in payload,
                        "missing body, held item or claw data")
                require(sha(payload) == sha((ROOT/"assets"/"actors.bin").read_bytes()),
                        "carried weapons do not match this build")
            if name[:-4] in LEVELS:
                tag, size = struct.unpack_from("<4sI", payload)
                require(tag==b"DLV1" and 0<size<len(payload)-8, name)
                meta = json.loads(payload[8:8+size])
                require(meta["id"]==name[:-4] and len(meta["drills"])==3 and len(meta["spawns"])>=16, name)
            if name[:-4] in LEVELS or name=="common.dat":
                require(payload==(ROOT/"assets"/"levels"/(name[:-4]+".bin")).read_bytes(),
                        "map archive out of date: "+name)
    book = json.loads((data/"kit.json").read_text(encoding="utf-8"))
    require(book["banks"] == [f"kit{i}.bin" for i in range(4)], "kit files")
    banks = [(data/n).read_bytes() for n in book["banks"]]
    def expand(where):
        i, start, length = where
        require(0<=i<len(banks) and start>=0 and start+length<=len(banks[i]), "bank bounds")
        return zlib.decompress(banks[i][start:start+length])
    pages = [expand(code) for code in book.get("poses", [])]
    for i, page in enumerate(pages):
        require(len(page) % PALETTE == 0 and 0 < len(page) <= PAGE*PALETTE, f"page {i}")
        require(i == len(pages)-1 or len(page) == PAGE*PALETTE, f"partial page {i}")
    for key, code in book["rigs"].items():
        require(len(expand(code))>8, key)
    for key, item in book["weapons"].items():
        n = item["frames"] * (8+12*(39+len(item["sections"]))) * 4
        require(item["rig"] in book["rigs"] and len(restore(item, expand(item["block"]), pages)) > n, key)
        if key.startswith("D"):
            pose = item["shell"]
            require(item["clips"]["throw"][0] < pose["at"] < item["clips"]["throw"][1], key)
            require(0.5 < pose["scale"] < 2.5 and len(pose["pivot"]) == 3, key)
            require(pose["parts"] and sorted(set(pose["parts"])) == pose["parts"] and
                    0 <= pose["parts"][0] <= pose["parts"][-1] < len(item["sections"]), key)
    appearances = book.get("forms", {})
    if appearances:
        require(set(appearances)=={f"H{i:03}" for i in range(1,28)}, "incomplete appearances")
    for key, shape in appearances.items():
        require(shape["base"] in book["weapons"], key)
        variant = {**book["weapons"][shape["base"]], **shape}
        buf = restore(variant, expand(shape["block"]), pages)
        at = variant["frames"] * (8+12*(39+len(variant["sections"]))) * 4
        for _ in shape["sections"]:
            nv, ni = struct.unpack_from("<II",buf,at)
            require(0<nv<65536 and ni>0 and ni%3==0, key)
            at += 8+32*nv+2*ni
        require(at==len(buf), key)
    counts = [sum(k.startswith(letter) for k in book["weapons"]) for letter in "ABCDE"]
    require(counts == [142,39,40,19,8], str(counts))
    print("Verified", len(LEVELS), "levels, weapon groups", counts, "and", len(book["rigs"]), "hand rigs,", len(appearances), "appearances")


def assemble(build, runtime, root):
    require(sha(runtime.read_bytes()) == RUFFLE, "unexpected Ruffle archive")
    root.mkdir(parents=True,exist_ok=True)
    for directory in ("data","runtime","licenses"):
        (root/directory).mkdir(exist_ok=True)
    for name in FILES[:3]:
        install(root/name, (build/name).read_bytes())
    for name in DATA:
        install(root/"data"/name, (build/"data"/name).read_bytes())
    with zipfile.ZipFile(runtime) as bundle:
        for name in RUNTIME:
            install(root/"runtime"/name, bundle.read(name))
    guide = (ROOT/"PLAY.txt").read_text(encoding="utf-8")
    install(root/"PLAY.txt", guide.replace("\n","\r\n").encode("utf-8-sig"))
    install(root/"licenses/OFL.txt", (ROOT.parent/"OFL.txt").read_bytes())
    agal = (ROOT/"src/com/adobe/utils/AGALMiniAssembler.as").read_text(encoding="utf-8")
    copyright_text = agal.split("/*",1)[1].split("*/",1)[0].strip()
    install(root/"licenses/AGALMiniAssembler.txt", (copyright_text+"\n").encode("utf-8"))
    validate(root)
    checks = [sha((root/file).read_bytes())+"  "+file for file in sorted(FILES)]
    install(root/"SHA256SUMS.txt", ("\n".join(checks)+"\n").encode("ascii"))


def verify(root, archive):
    manifest = (root/"SHA256SUMS.txt").read_text(encoding="ascii").splitlines()
    expected = [sha((root/file).read_bytes())+"  "+file for file in sorted(FILES)]
    require(manifest == expected, "stale checksums")
    with zipfile.ZipFile(archive) as bundle:
        names = [s for s in bundle.namelist() if not s.endswith("/")]
        require(len(set(n.partition("/")[0] for n in names))==1,"single top-level folder")
        entries = {n.partition("/")[2]:n for n in names}
        require(len(names)==len(entries) and set(entries)==set(FILES)|{"SHA256SUMS.txt"}, "file list")
        for file, name in entries.items():
            require(sha((root/file).read_bytes())==sha(bundle.read(name)),file)
    print("Verified",len(entries),"files",archive.name,archive.stat().st_size,sha(archive.read_bytes()))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("folder", type=Path)
    p.add_argument("--build", type=Path)
    p.add_argument("--runtime", type=Path)
    p.add_argument("--zip", type=Path)
    p.add_argument("--check", type=Path)
    args=p.parse_args()
    if args.build:
        if not args.runtime:
            p.error("--build requires --runtime")
        assemble(args.build,args.runtime,args.folder)
    else:
        validate(args.folder)
    if args.zip:
        with zipfile.ZipFile(args.zip,"x",compression=zipfile.ZIP_DEFLATED,compresslevel=6) as dest:
            for file in sorted((*FILES, "SHA256SUMS.txt")):
                dest.write(args.folder/file,"Dustline-Stage3D/"+file)
        verify(args.folder,args.zip)
    if args.check:
        verify(args.folder,args.check)


if __name__=="__main__":
    main()
