"""Source register for the separately numbered 2016 annex."""
from pathlib import Path
import csv
import hashlib

ROOT = Path(__file__).resolve().parent
SITE = 'https://news.4399.com/gonglue/ssjj/'
META = {
    'F020': ('雪人背包', '随身道具', '背部挂件', '雪地邮袋', '六角飞雪', (.43, -1, .21),
             'B028 与 C026 是其他栏位的物品。此处单列背部挂件。'),
    'F021': ('猴年背包', '随身道具', '背部挂件', '灵桃锦囊', '玉璧流萤', (.38, -1, .22),
             '2016 年活动公告确认背包名称。猴形吉祥物另有报道，配色、绳结和光效为本版自拟。'),
    'E049': ('惊雷 · 能量防护罩', '模式附加物', '机甲范围效果', '穹顶投影', '脉冲扫掠', (.62, -1, .48),
             'E009 是固定武器。范围防护与 E018 铁甲体正面盾、E020 病毒补给、E027 能量外壳分列。'),
    'E050': ('烈焰 · 能量炮弹', '模式附加物', '机甲投射效果', '熔光流星', '螺旋焰尾', (.34, -1, .30),
             'E010 是固定武器。此处只表现独立投射物，另有 E041 为不同场景的音爆弹。'),
    'E051': ('地下墓穴 · 蜘蛛卵', '模式附加物', '场内任务目标', '萤石丝茧', '茧光浮尘', (.43, -1, .31),
             'E048 为首领的蛛网陷阱。此处单列关卡中的目标物，仅展示一枚。'),
}
SOURCES = [
    ('F020', '2015-12-22', '雪人背包', SITE+'bbzq/585291.html', '圣诞活动背部挂件，结算经验增加 10%。'),
    ('F020', '2015-12-23', '雪人背包', 'https://m.juxia.com/news/2015-12-23/167194.html', '更新报道亦提到结算经验增加 10%。'),
    ('F020', '2016-12-27', '雪人背包', SITE+'huodong/713506.html', '次年礼包内有 3 天版本。'),
    ('F021', '2016-02-29', '猴年背包', SITE+'gonggao/606948.html', '更新公告中的猴年背包。'),
    ('F021', '2016-03-01', '猴年背包', 'https://news.7k7k.com/content/20160301/777576.html', '同批更新报道，不重复计件。'),
    ('F021', '2016-03-10', '猴年吉祥物', 'https://news.7k7k.com/content/20160310/780473.html', '仅作主题旁证。未见可确认的外形和加成。'),
    ('E049', '2016-07-27', '能量防护罩', SITE+'yxgl/wf/656535.html', '攻略描述惊雷周围半径 10 米的防护效果。模型为展示比例。'),
    ('E050', '2016-09-23', '能量炮弹', SITE+'xinwen/678250.html', '烈焰的特殊投射效果，文中描述追踪、伤害与击退。'),
    ('E051', '2016-12-28', '蜘蛛卵', SITE+'yxgl/dt/713925_2.html', '攻略写 40 个，未注明难度。'),
    ('E051', '2016-12-29', '蜘蛛卵', SITE+'yxgl/wf/714626.html', '攻略写普通难度第 7 关 20 个。两份资料各自保留。'),
]

def sheet(path, columns, rows):
    with path.open('w', encoding='utf-8-sig', newline='') as stream:
        out = csv.writer(stream, lineterminator='\n')
        out.writerow(columns)
        out.writerows(rows)

def filenames(uid):
    return (f'studio/{uid}.blend', f'glb/{uid}.glb', f'action/{uid} FX.blend',
            f'playback/{uid}.glb', f'renders/{uid}.png', f'effects/{uid}.png')

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
