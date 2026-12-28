extends "res://tests/inventory.gd"
var view
var edit

func text(t):
	edit.text=t
	edit.text_changed.emit(t)

func inject(code,u=0,control=false):
	for press in [true,false]:
		var event=InputEventKey.new()
		event.pressed=press
		event.keycode=code
		event.physical_keycode=code
		event.ctrl_pressed=control
		event.unicode=u
		root.push_input(event,true)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.locker()
	view=g.hud.locker
	edit=view.index.field
	await process_frame
	expect(edit.visible and not edit.has_focus(),"new locker does not claim bag shortcuts")
	inject(KEY_SLASH,47)
	expect(edit.has_focus() and edit.text.is_empty(),"slash activates empty native field")
	for c in "m4a1":
		inject(c.to_upper().unicode_at(0),c.unicode_at(0))
	await process_frame
	expect(edit.text=="m4a1" and "A012" in view.ids and not "A002" in view.ids,"native model code entry / "+edit.text)
	expect(g.pending_bag==0 and view.page==0,"numbers and A do not switch bags or pages")
	text("aK-47")
	expect("A002" in view.ids and "A127" in view.ids,"case and punctuation")
	text("AK 黄金")
	expect("A127" in view.ids and not "A002" in view.ids,"terms and finish")
	text("双沙鹰")
	expect(g.locker_tab==1 and "B010" in view.ids,"search across slots")
	text("尼泊尔 鎏金")
	expect(g.locker_tab==2 and view.ids==["C003"],"base aliases also match packages")
	inject(KEY_ENTER)
	expect(g.draft[0][2]=="C003" and not edit.has_focus() and g.panel=="locker","Enter picks item without equipping bag")
	key(KEY_F)
	expect("C003" in view.index.favorites,"favorite selected")
	key(KEY_ESCAPE)
	expect(g.panel=="locker" and edit.text.is_empty(),"clear text on Esc")
	key(KEY_ESCAPE)
	expect(g.panel=="" and g.bags==Kit.BASES and not edit.visible,"discard bags")
	key(KEY_B)
	click("starred")
	expect(g.locker_tab==2 and view.ids==["C003"],"favorite survives bag cancellation")
	click("gear"+str(Kit.OPTIONS[2].find("C003")))
	click("star")
	expect(view.pages()==1 and view.page==0 and view.ids.is_empty(),"remove last favorite")
	click("clear_filters")
	expect(view.ids==Kit.OPTIONS[2],"empty result reset")
	click("special")
	expect(g.locker_tab==2 and "C035" in view.ids and not "C001" in view.ids,"melee skill filter")
	click("cat0")
	expect(g.locker_tab==0 and "A051" in view.ids and "A008" not in view.ids,"right click only")
	click("cat1")
	expect("B001" in view.ids,"handgun fire selector")
	click("clear_filters")
	inject(KEY_F,102,true)
	expect(edit.has_focus(),"Ctrl F focuses")
	text("zzzzzz")
	expect(view.ids.is_empty() and view.counts==[0,0,0,0],"no match keeps preview and original loadout")
	inject(KEY_ESCAPE)
	expect(g.panel=="locker" and edit.text.is_empty() and not edit.has_focus(),"Esc leaves search first")
	click("group0")
	for slot in 4:
		for id in Kit.OPTIONS[slot]:
			text(Kit.LABELS[id])
			expect(view.counts[slot]>0 and id in view.index.find_items(slot,0,false),"search its own label "+id)
	click("clear_filters")
	click("cat0")
	view.index.load_stars([null,13,"ak47","ak47","sideline"])
	expect(view.index.favorites==["A002"],"ignore duplicate and stale stars")
	g.close_locker(false)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
