"""Subset the project's OFL-licensed Noto Sans SC variable TTF for AVM2."""
from pathlib import Path
import sys,json
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
root=Path(__file__).resolve().parents[1]
texts=''.join(f.read_text(encoding='utf-8') for f in (root/'src').rglob('*.as') if 'com/adobe' not in str(f))
texts+=''.join(f.read_text(encoding='utf-8') for f in [root.parent/'armory/tables.gd',root/'tools/levels.py'])
texts+=''.join(chr(c) for c in range(32,127))+'·×▲◇◆▼◀▶→▸⋆★☆／：|＋—－«»…！％–‹›【】'
font=TTFont(sys.argv[1])
sub=subset.Subsetter()
sub.populate(text=texts)
sub.subset(font)
instantiateVariableFont(font,{'wght':790},inplace=True)
font.save(root/'assets/dust.ttf')
print('glyphs',len(font.getBestCmap()))
