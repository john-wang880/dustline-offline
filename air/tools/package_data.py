"""Make per-level local archives for the native desktop projector."""
import sys,zlib
from pathlib import Path
dest=Path(sys.argv[1])
dest.mkdir(parents=True,exist_ok=True)
base=Path(__file__).resolve().parents[1]/'assets'
for item in sorted((base/'levels').glob('*.bin'))+[base/'actors.bin']:
    target=dest/(item.stem+'.dat')
    block=zlib.compress(item.read_bytes(),6)
    target.write_bytes(block)
    print(item.stem,len(block))
