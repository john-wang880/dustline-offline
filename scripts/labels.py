"""Optional regeneration of the compact OFL label font, using fontTools."""
from fontTools import subset
from fontTools.ttLib import TTFont
from pathlib import Path
import sys
root=Path(__file__).resolve().parents[1]
font=TTFont(sys.argv[1] if len(sys.argv)>1 else '/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc',fontNumber=2)
chars=(root/'catalog/armory.csv').read_text(encoding='utf-8-sig')
chars+='初代页游武器年表资料原创静态道具库特别展示组合形态拆分满蓄档案主副武器精选择装饰挂件备用随身手雷近战短刀辅助专属陈列柜陈列厅工作台分册册武器提取编号全部样本目录截止至附录其他未核实模式日期不确定年款式分区游戏枪械资料组编辑模型作品概览造型工坊独立部件收藏一二三四金属美术展示库房黎明展厅索引手册额外造型加强版年份待核档案室预览补充检索'
chars+=''.join(chr(n) for n in range(32,127))+'—·｜「」，。＋×'
opt=subset.Options()
opt.name_IDs=['*']
opt.layout_features=[]
sb=subset.Subsetter(options=opt)
sb.populate(text=chars)
sb.subset(font)
for n in font['name'].names:
    if n.nameID in (1,3,4,6,16,17):
        s={1:'Armory Labels',3:'ArmoryLabels2026',4:'Armory Labels Bold',6:'ArmoryLabels-Bold',16:'Armory Labels',17:'Bold'}[n.nameID]
        n.string=s.encode(n.getEncoding())
cff=font['CFF '].cff
cff.fontNames[0]='ArmoryLabels-Bold'
cff.topDictIndex[0].FamilyName='Armory Labels'
cff.topDictIndex[0].FullName='Armory Labels Bold'
font.save(root/'resources/Labels.otf')
