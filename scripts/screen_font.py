"""Build an OFL-labelled screen font from Noto Sans CJK SC Regular."""
from fontTools import subset
from fontTools.ttLib import TTFont
from pathlib import Path
from ledger import ROOT,table
import sys,shutil,unicodedata
trial='--trial' in sys.argv
dust='--dust' in sys.argv
first='--first' in sys.argv
args=[s for s in sys.argv[1:] if s not in ('--trial','--dust','--first')]
src=Path(args[0] if args else '/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc')
folder=ROOT/'integration/godot'
font=TTFont(src,fontNumber=2)
sample='' if first else '\n'.join((folder/file).read_text() for file in ('studio.gd','archive_actor.gd','armory.json','project.godot'))
if trial:
    for section in ['trial','logic','range']:
        for source in sorted((folder/section).glob('*.gd')):
            sample+='\n'+source.read_text()
    sample+='\n'+(folder/'logic/parameters.json').read_text()
if dust:
    for source in sorted((ROOT/'integration/dustline').glob('*.gd')):
        sample+='\n'+source.read_text()
    for name in ('wardrobe','labels'):
        sample+='\n'+(ROOT/f'integration/dustline/{name}.json').read_text()
if first:
    # The distribution manifest is built at release time, outside this directory.
    labels=table('equipped.csv')
    ids={row['道具编号'] for row in labels}
    sample=''.join(row['名称']+row['类别'] for row in labels)
    sample+=''.join(row['动作名称'] for row in table('segments.csv') if row['编号'] in ids)
    for source in sorted((ROOT/'integration/firstperson').rglob('*.gd')):
        sample+='\n'+source.read_text()
chars=set(''.join(chr(n) for n in range(32,127))+'…—–°×·。、，。％　｜'+sample)
chars.discard('\ufeff')
chars={ch for ch in chars if unicodedata.category(ch)[0]!='C'}
cmap=font.getBestCmap()
missing=[ch for ch in chars if ord(ch) not in cmap]
assert not missing,missing
opt=subset.Options()
opt.name_IDs=['*']
opt.layout_features=[]
sb=subset.Subsetter(options=opt);sb.populate(text=''.join(sorted(chars)));sb.subset(font)
for n in font['name'].names:
    data={1:'Archive Studio',3:'ArchiveStudio16',4:'Archive Studio Regular',
          6:'ArchiveStudio-Regular',16:'Archive Studio',17:'Regular'}
    if n.nameID in data:n.string=data[n.nameID].encode(n.getEncoding())
cff=font['CFF '].cff
cff.fontNames[0]='ArchiveStudio-Regular'
cff.topDictIndex[0].FamilyName='Archive Studio'
cff.topDictIndex[0].FullName='Archive Studio Regular'
target=folder/('trial/Trial.otf' if trial else 'Studio.otf')
if dust:target=ROOT/'integration/dustline/Layer.otf'
if first:target=ROOT/'integration/firstperson/Studio.otf'
font.save(target)
license=(ROOT/'resources/OFL.txt').read_text().split('\n',1)[1]
(target.parent/'OFL.txt').write_text('Archive Studio is a renamed display subset of Noto Sans CJK SC Regular.\n'+license)
print('SCREEN_FONT',len(chars),target.stat().st_size)
