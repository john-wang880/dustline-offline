"""Test-only metadata from the uncompressed DLV1 level set."""
import json
from pathlib import Path
import struct
import sys

base = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(base / "tools"))
from fixtures import LEVELS, write

levels = base / "assets" / "levels"
output = Path(sys.argv[1])
output.mkdir(parents=True, exist_ok=True)
names = sys.argv[2:]
if names and names[-1].endswith(".json"):
    kit = json.loads(Path(names.pop()).read_text(encoding="utf-8"))
    write(output, "MotionKit", "items", "Object", kit["weapons"])
maps = []
for name in names or LEVELS:
    with (levels / (name + ".bin")).open("rb") as stream:
        magic, size = struct.unpack("<4sI", stream.read(8))
        if magic != b"DLV1":
            raise ValueError(name)
        maps.append(json.loads(stream.read(size)))
write(output, "MotionMaps", "all", "Array", maps)
