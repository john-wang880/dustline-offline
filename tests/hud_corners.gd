extends "res://tests/astral.gd"

const Kit=preload("res://loadouts.gd")
const Equipment=preload("res://equipment_hud.gd")
const Cells=preload("res://locker_assets/index.gd")

# Record the actual draw calls without depending on a graphics backend.
class RecordingPanel:
	const FONT=preload("res://display.ttf")
	const PLATE=Color.BLACK
	const Medal=preload("res://streak_medal.gd")
	var center=Vector2(720,405)
	var width=1440.
	var locker
	var words=[]
	var pics=[]

	func clear():
		words.clear()
		pics.clear()
	func txt(value,_x,_y,_size,_ink,_anchor=0.,_shadow=false): words.append(str(value))
	func _pic(_h,id,_x,_y,_w,_mod=Color.WHITE): pics.append(id)
	func draw_set_transform_matrix(_m): pass
	func draw_set_transform(_p,_a=0.,_s=Vector2.ONE): pass
	func draw_polygon(_p,_c): pass
	func draw_colored_polygon(_p,_c): pass
	func draw_polyline(_p,_c,_w,_aa): pass
	func rect(_x,_y,_w,_d,_c): pass
	func cut(_x,_y,_w,_d,_c,_skew=10.): pass
	func line(_x,_y,_u,_v,_ink,_w=1.): pass

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.start()
	var panel=RecordingPanel.new()
	panel.locker=panel
	var count=0
	g.belt_active=false
	for slot in 4:
		for id in Kit.OPTIONS[slot]:
			g.bags[0][slot]=id
			g.equip(0)
			g.weapon=[0,1,2,4][slot]
			g.mag=g.stock.duplicate()
			panel.clear()
			Equipment.draw(panel,g,776)
			check(Cells.CELLS.has(id) and panel.pics[0]==id and Kit.LABELS[id] in panel.words,"equipped image and label "+id)
			count+=1
	check(count==240,"complete weapon roster")
	g.weapon=0
	g.feed=[{"id":"D003","action":"爆破","at":g.clock-.4,"infected":false,"combo":1}]
	panel.clear()
	Equipment.streak(panel,g)
	check("连杀" not in panel.words and "爆破" in panel.words and "击杀" not in panel.words,"single event has no duplicate caption")
	g.feed[0].combo=3
	g.combo=3
	panel.clear()
	Equipment.streak(panel,g)
	check("3" in panel.words and "连杀" in panel.words and panel.pics==["D003","D003"],"delayed blast keeps its own image after switching")
	g.clock+=4.3
	panel.clear()
	Equipment.streak(panel,g)
	check("3 连杀" in panel.words and panel.pics.is_empty(),"expired weapon card leaves a compact total")
	panel.clear()
	g.duel=true
	g.feed[0].at=g.clock
	Equipment.streak(panel,g)
	check(panel.words.is_empty() and panel.pics.is_empty(),"no streak in duel")
	panel.locker=null
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
