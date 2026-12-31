"""Export compressed one-shot resources. Requires ffmpeg with libmp3lame.
First run tools/sound_bank.gd to populate the provided temporary WAV folder.
Raw announcer takes live in the original project's foley/ directory.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import subprocess,sys
root=Path(__file__).resolve().parents[1]
src=Path(sys.argv[1])
dest=root/"assets"/"sfx"
dest.mkdir(exist_ok=True,parents=True)
files={f.stem:f for f in src.glob('*.wav')}
files.update({f.stem:f for f in (root.parent/'foley').glob('*.wav')})
assert "rifle" in files and "call_godlike" in files
def export(item):
    name,f=item
    subprocess.run(["ffmpeg","-nostdin","-hide_banner","-loglevel","error","-i",str(f),"-vn",
                    "-ac","1","-ar","44100","-codec:a","libmp3lame","-b:a","112k","-write_xing","0",
                    "-id3v2_version","0","-map_metadata","-1","-y",str(dest/(name+".mp3"))],check=True)
with ThreadPoolExecutor(max_workers=3) as pool:
    list(pool.map(export,files.items()))
classes=['''// Source WAVs and generation recipe: air/tools/cues.py
package dust {
    public final class Cues {''']
names=sorted(files)
for i,name in enumerate(names):
    classes.append('        [Embed(source="../../assets/sfx/%s.mp3")] private static const S%d:Class;'%(name,i))
classes.append("        public static const bank:Object={")
classes.append(",\n".join('            "%s":S%d'%(name,i) for i,name in enumerate(names)))
classes.extend(["        };","    }","}",""])
(root/'src/dust/Cues.as').write_text('\n'.join(classes),encoding="utf8")
print(len(files),"sounds embedded")
