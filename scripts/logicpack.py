"""Rebuild the standalone Godot 4 rule tables and small self-test bundle."""
from pathlib import Path
import argparse, json, csv, zipfile, tempfile, os, hashlib
from ledger import ROOT,table
from distribute import digest,check_zip
BASE=ROOT/'integration/godot/logic'
SOURCE=BASE/'parameters.json'
SCRIPTS=['gold_set.gd','archive_rules.gd','weapon_state.gd','mutation_state.gd','example.gd']
def parameters():
    data=json.loads((ROOT/'catalog/simulation.json').read_text())
    data['gold']=json.loads((ROOT/'catalog/gold.json').read_text())
    data['mutation']=json.loads((ROOT/'catalog/mutation.json').read_text())
    full=json.loads((BASE.parent/'armory.json').read_text())
    for field in ['mutation','weapons','modes','gold']:
        assert full[field]==data[field],field
    assert len(data['weapons'])==240 and len(data['mutation']['strains'])==8
    return json.dumps(data,ensure_ascii=False,indent=1)+'\n'
def write_zip(target):
    samples=table('godot_logic.csv')
    assert len(samples)>=3360 and not sum(int(r['差异项']) for r in samples)
    target.parent.mkdir(parents=True,exist_ok=True)
    prefix='Archive16-Logic/'
    files=[BASE/f for f in SCRIPTS+['parameters.json','README.md']]
    docs=[ROOT/f for f in ['catalog/godot_logic.csv','catalog/gameplay.csv','catalog/functions.csv',
        'catalog/measurements.tsv','catalog/studies.csv','catalog/ammunition.csv','catalog/accuracy.csv',
        'catalog/spread.csv','catalog/cadence.csv','catalog/coverage.csv',
        'catalog/mode_flags.csv','catalog/ability_sources.csv','catalog/weapon_later.csv',
        'catalog/rewards.csv','catalog/potential.csv','catalog/caveats.csv','catalog/conditional_hits.csv','catalog/handling.csv',
        'catalog/conditions.csv','catalog/mechanical_sources.csv','catalog/readings_added.csv',
        'catalog/panel.csv','catalog/panel_forms.csv','catalog/damage.csv','catalog/gold_sources.csv','catalog/gold_later.csv','catalog/mutation_evidence.csv','docs/gold.md','catalog/mutants.csv','docs/controls.md','docs/mutation.md']]
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        out=Path(tmp)/target.name
        with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=7) as z:
            z.writestr(prefix+'project.godot', 'config_version=5\n\n[application]\nconfig/name="Archive 16 · 参数与规则"\n')
            z.writestr(prefix+'打开方法.txt',('规则脚本可直接复制到 Godot 4.7.2 项目中。见 logic/README.md。\n'
                '在本目录运行以下命令即可验证本地安装，无需 GLB。\n'
                'godot --headless --path . --script res://logic/example.gd\n'
                '这个小包只提供数值、逻辑与自检示例。要看人物和武器动作请使用模型包。\n').encode('utf-8-sig'))
            for p in files:z.write(p,prefix+'logic/'+p.name)
            for p in docs:z.write(p,prefix+str(p.relative_to(ROOT)))
        check_zip(out)
        with zipfile.ZipFile(out) as z:
            for p in files:assert hashlib.sha256(z.read(prefix+'logic/'+p.name)).hexdigest()==digest(p)
        os.replace(out,target)
    print('RULES_PACKAGE',len(samples),target.stat().st_size,digest(target))
if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--zip',type=Path)
    parser.add_argument('--check',action='store_true')
    a=parser.parse_args()
    raw=parameters()
    if a.check or a.zip:assert SOURCE.read_text()==raw
    else:SOURCE.write_text(raw)
    print('LOGIC_PARAMS',digest(SOURCE))
    if a.zip:write_zip(a.zip)
