"""Build one self-contained Windows x64 tree and verify local or GitHub ZIPs."""
import argparse
import hashlib
import json
import shutil
import struct
import zipfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
# Official Ruffle desktop Windows x64 v0.8.0 release. No installer needed.
RUFFLE = "7833834077b76700dd69e01c0dbd8e7fce735235da555a59f9e83f27793bcf82"
LEVELS = ("harbor", "pass", "quarry", "city", "depot", "fort")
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
    data = root/"data"
    for name in DATA:
        if name.endswith(".dat"):
            payload = zlib.decompress((data/name).read_bytes())
            require(len(payload)>8, name)
            if name[:-4] in LEVELS:
                require(payload[:4]==b"DLV1", name)
    book = json.loads((data/"kit.json").read_text(encoding="utf-8"))
    require(book["banks"] == [f"kit{i}.bin" for i in range(4)], "kit files")
    banks = [(data/n).read_bytes() for n in book["banks"]]
    def expand(where):
        i, start, length = where
        require(0<=i<len(banks) and start>=0 and start+length<=len(banks[i]), "bank bounds")
        return zlib.decompress(banks[i][start:start+length])
    for key, code in book["rigs"].items():
        require(len(expand(code))>8, key)
    for key, item in book["weapons"].items():
        n = item["frames"] * (8+12*(39+len(item["sections"]))) * 4
        require(item["rig"] in book["rigs"] and len(expand(item["block"])) > n, key)
    counts = [sum(k.startswith(letter) for k in book["weapons"]) for letter in "ABCDE"]
    require(counts == [142,39,40,19,8], str(counts))
    print("Verified 6 levels, weapon groups", counts, "and", len(book["rigs"]), "hand rigs")


def assemble(build, runtime, root):
    require(sha(runtime.read_bytes()) == RUFFLE, "unexpected Ruffle archive")
    root.mkdir(parents=True,exist_ok=True)
    for directory in ("data","runtime","licenses"):
        (root/directory).mkdir(exist_ok=True)
    for name in FILES[:3]:
        shutil.copyfile(build/name, root/name)
    for name in DATA:
        shutil.copyfile(build/"data"/name, root/"data"/name)
    with zipfile.ZipFile(runtime) as bundle:
        for name in RUNTIME:
            (root/"runtime"/name).write_bytes(bundle.read(name))
    guide = (ROOT/"PLAY.txt").read_text(encoding="utf-8")
    (root/"PLAY.txt").write_bytes(guide.replace("\n","\r\n").encode("utf-8-sig"))
    shutil.copyfile(ROOT.parent/"OFL.txt", root/"licenses/OFL.txt")
    agal = (ROOT/"src/com/adobe/utils/AGALMiniAssembler.as").read_text(encoding="utf-8")
    copyright_text = agal.split("/*",1)[1].split("*/",1)[0].strip()
    (root/"licenses/AGALMiniAssembler.txt").write_text(copyright_text+"\n", encoding="utf-8")
    validate(root)
    checks = [sha((root/file).read_bytes())+"  "+file for file in sorted(FILES)]
    (root/"SHA256SUMS.txt").write_text("\n".join(checks)+"\n", encoding="ascii")


def verify(root, archive):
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
