"""Generate test-only AS3 metadata from the shipped DLV1 maps without embedding art."""
import json
from pathlib import Path
import struct
import sys

levels = Path(__file__).resolve().parents[1] / "assets" / "levels"
output = Path(sys.argv[1])
output.mkdir(parents=True, exist_ok=True)
names = sys.argv[2:]
if names and names[-1].endswith(".json"):
    kit = json.loads(Path(names.pop()).read_text(encoding="utf-8"))["weapons"]
    text = json.dumps(kit, ensure_ascii=False, separators=(",", ":"))
    chunks = [json.dumps(text[i:i+16000], ensure_ascii=False) for i in range(0,len(text),16000)]
    (output / "MotionKit.as").write_text(
        "package { public final class MotionKit {\n"
        "    public static function items():Object { return JSON.parse(["
        + ",\n".join(chunks) + '].join("")); }\n'
        "} }\n",
        encoding="utf-8",
    )
maps = []
for name in names or ("harbor", "pass", "quarry", "city", "fort", "depot"):
    with (levels / (name + ".bin")).open("rb") as stream:
        magic, size = struct.unpack("<4sI", stream.read(8))
        if magic != b"DLV1":
            raise ValueError(name)
        maps.append(json.loads(stream.read(size)))
source = json.dumps(maps, ensure_ascii=False, separators=(",", ":"))
(output / "MotionMaps.as").write_text(
    "package { public final class MotionMaps {\n"
    "    public static function all():Array { return JSON.parse("
    + json.dumps(source, ensure_ascii=False) + ") as Array; }\n"
    "} }\n",
    encoding="utf-8",
)
