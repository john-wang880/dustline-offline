"""Build AS3 test fixtures from the same banks used by the desktop game."""
import argparse
import json
from pathlib import Path
import struct
import zlib

LEVELS = ("harbor", "pass", "quarry", "city", "fort", "depot", "astrolabe", "aurora")


def level(source: Path, name: str):
    raw = zlib.decompress((source / (name + ".dat")).read_bytes())
    magic, length = struct.unpack_from("<4sI", raw)
    if magic != b"DLV1" or not 0 < length <= len(raw) - 8:
        raise ValueError(f"Unexpected level header in {name}")
    meta = json.loads(raw[8:8 + length])
    if meta["id"] != name:
        raise ValueError(f"Unexpected level ID in {name}")
    return meta


def write(dest: Path, name: str, method: str, result: str, value):
    # Keep string literals safely below the AVM constant pool limit.
    text = json.dumps(value, ensure_ascii=False, separators=(",", ":"))
    parts = [text[i:i+12000] for i in range(0, len(text), 12000)]
    data = ",\n".join(json.dumps(p, ensure_ascii=False) for p in parts)
    src = (f"package {{ public final class {name} {{\n"
           f"    public static function {method}():{result} {{\n"
           f'        return JSON.parse([{data}].join("")) as {result};\n'
           "    }\n} }\n")
    (dest / (name + ".as")).write_text(src, encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("dest", type=Path)
    args = parser.parse_args()
    kit = json.loads((args.data / "kit.json").read_text(encoding="utf-8"))
    weapons = kit["weapons"]
    arenas = [level(args.data, name) for name in LEVELS]
    args.dest.mkdir(parents=True, exist_ok=True)
    write(args.dest, "MotionMaps", "all", "Array", arenas)
    write(args.dest, "MotionKit", "items", "Object", weapons)
    write(args.dest, "MotionLooks", "forms", "Object", kit.get("forms", {}))
    print(len(arenas), "arenas and", len(weapons), "equipment records")


if __name__ == "__main__":
    main()
