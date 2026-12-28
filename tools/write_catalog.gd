extends SceneTree

# Rebuild the Chinese reference from the same normalized profiles as the locker.
const Kit=preload("res://loadouts.gd")
const SECTIONS=["主武器","副武器","近战","投掷"]
const METRICS=[
	["单发伤害","射速 / 分","容量","换弹 / 秒"],
	["单发伤害","射速 / 分","容量","换弹 / 秒"],
	["轻击伤害","重击伤害","重击 / 米","前摇 / 秒"],
	["中心伤害","半径 / 米","引信 / 秒","携带"]]
const FILE="res://docs/equipment.md"

func metrics(id):
	if id in Kit.GUNS:
		var p=Kit.GUNS[id]
		var damage=str(roundi(p.damage))
		if p.pellets>1: damage+=" × "+str(p.pellets)
		return [damage,str(roundi(60./p.period)),str(p.stock),"整盘" if p.effect=="cell" else "%.2f"%p.reload]
	if id in Kit.EDGES:
		var p=Kit.EDGES[id]
		return [str(roundi(p.damage)),str(roundi(p.damage*2.05)),"%.2f"%p.reach,"%.3f"%p.wind]
	var p=Kit.UTILITY[id]
	return [str(int(p.damage)),"%.1f"%p.radius,"%.2f"%p.fuse,"1"]

func _initialize():
	var output=["# 赤砂防线装备手册",""]
	var base=0
	var variant=0
	var data=[]
	for slot in 4:
		data.append("## "+SECTIONS[slot]+"（%d）"%Kit.OPTIONS[slot].size())
		data.append("")
		data.append("| 名称 | 编号 | 类别 | 来源 | "+" | ".join(METRICS[slot])+" | 特点 |")
		data.append("|---|---|---|---|---:|---:|---:|---:|---|")
		for id in Kit.OPTIONS[slot]:
			var parent=Kit.META.get(id,{}).get("base","")
			if parent.is_empty(): base+=1
			else: variant+=1
			var name=Kit.LABELS[id]
			if id in Kit.HERO: name+=" ★"
			var row=[name,"`"+id+"`",Kit.FAMILY[id],"基础" if parent.is_empty() else Kit.LABELS[parent]]
			row.append_array(metrics(id))
			row.append(Kit.PERKS.get(id,""))
			data.append("| "+" | ".join(row)+" |")
		data.append("")
	output.append("共 %d 件装备，其中 %d 件为基础款，%d 件由基础款改装。★ 表示游戏内的英雄级装备，共 %d 件。改装款的来源列标出基础款。"%[base+variant,base,variant,Kit.HERO.size()])
	output.append("")
	output.append("在背包按 `/` 搜索中文名、编号或特性。自定义近战声音时，按编号给文件夹命名，例如 `Custom/audio/knife/`。")
	output.append("")
	output.append("下表给出背包中的基础数值。霰弹按每颗伤害乘弹丸数显示。实际伤害还会受命中部位、射程、攻击力、盾和英雄状态影响。重击距离按视点至目标上身计算。")
	output.append("")
	output.append_array(data)
	var content="\n".join(output)
	if "check" in OS.get_cmdline_user_args():
		if not FileAccess.file_exists(FILE) or FileAccess.get_file_as_string(FILE)!=content:
			printerr("Catalog needs regeneration")
			quit(1)
			return
	else:
		var f=FileAccess.open(FILE,FileAccess.WRITE)
		if not f:
			printerr("Cannot open catalog")
			quit(1)
			return
		f.store_string(content)
		f.close()
	print(output[2])
	quit()
