extends RefCounted
# A preview never invokes a combat action. The pose clock, its one-shot
# audio channel and the bag draft all stay separate from a paused match.
const View=preload("res://first_person.gd")
const Kit=preload("res://loadouts.gd")
const Paint=preload("res://front.gd")
const SLOW=[1.,.5,.25,1.5]
const EXHIBITS=["E002","E003","E004","E005","E007","E008","E009","E010"]
var view
var voice:AudioStreamPlayer
var ids=[]
var position=0
var exhibit=-1
var index=0
var aiming=false
var dragging=false
var rate=0
var sound=true
var loop=true
var rail=Rect2()
var _begin=1.
var _last=1.
var _cues=[]
var _background:Texture2D

func _prepare(g):
	if is_instance_valid(view): return
	view=View.new()
	view.name="FirstPersonPreview"
	g.hud.add_child(view)
	view.set_process(false)
	voice=AudioStreamPlayer.new()
	voice.name="PreviewFoley"
	voice.bus=g.sfx._main_bus
	g.hud.add_child(voice)

func open(g):
	if g.panel!="locker": return
	var id=g.draft[g.pending_bag][g.locker_tab]
	if not View.has(id): return
	var locker=g.hud.locker
	locker.index.blur()
	locker.index.field.visible=false
	locker.dragging=false
	ids=locker.ids.duplicate()
	if not id in ids: ids.push_front(id)
	position=ids.find(id)
	exhibit=-1
	_prepare(g)
	_background=load("res://arenas/"+g.arena+".jpg")
	if not _select(g,id): return
	g.hud.buttons.clear()
	g.panel="showroom"
	g.hud.queue_redraw()

func close(g,equip=false):
	if g.panel!="showroom": return
	if equip and exhibit==-1:
		var locker=g.hud.locker
		locker.choose(g,view.code)
		var n=locker.ids.find(view.code)
		if n>=0: locker.page=floori(float(n)/locker.PAGE)
	stop()
	g.hud.buttons.clear()
	g.panel="locker"
	g.hud.queue_redraw()

func stop():
	dragging=false
	if is_instance_valid(voice): voice.stop()
	if is_instance_valid(view):
		view.pause()
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _select(g,id:String):
	if view.show_asset(id)!=OK: return false
	aiming=false
	dragging=false
	view.set_sights(0.)
	play(g,0)
	return true

func browse(g,step:int):
	if exhibit>=0:
		exhibit=posmod(exhibit+step,EXHIBITS.size())
		_select(g,EXHIBITS[exhibit])
	else:
		position=posmod(position+step,ids.size())
		_select(g,ids[position])

func play(g,n:int):
	if n<0 or n>view.entry.clips.size(): return
	index=n
	var key=view.FULL if n==0 else view.entry.clips[n-1].key
	var span=view.pose.span(key)
	_begin=float(span[0])
	_last=float(span[1])
	view.speed=SLOW[rate]
	view.play_take(key,loop)
	dragging=false
	voice.stop()
	_cues.clear()
	for clip in view.entry.clips:
		var cue=""
		var phase=.0
		match clip.key:
			"draw": cue="unsheathe" if view.code[0]=="C" else "select"
			"slash": cue="flick"; phase=.21
			"power": cue="swing"; phase=.25
			"shoot": cue=g.ballistics.shot_sound(view.code,Kit.GUNS[view.code]) if view.code in Kit.GUNS else "cannon"; phase=.14
			"throw": cue="clink"; phase=.1
			"alt":
				var mode=Kit.ALT.get(view.code,"")
				cue="flick" if mode in g.skills.MELEE else "clink"
				phase=.25
			"skill": cue="prime"; phase=.1
			"reload": cue="reload" if clip.end-clip.start>16 else "action"
			"link","tip","zoom","spin","nock": cue="clink"
			"pull": cue="string"; phase=.74
		if cue!="":
			_cues.append([lerpf(clip.start,clip.end,phase),cue])
	_sound(g,_begin-1.,_begin)

func _sound(g,previous:float,now:float):
	if not sound or not view.playing: return
	for cue in _cues:
		var frame=cue[0]
		if frame<_begin or frame>_last: continue
		var crossed=(frame>previous and frame<=now) if previous<=now else (frame>previous or frame<=now)
		if not crossed or not cue[1] in g.sfx._bank: continue
		voice.stream=g.sfx._bank[cue[1]]
		voice.volume_db=-6.8
		voice.pitch_scale=clampf(sqrt(view.speed),.74,1.19)
		voice.play()

func tick(g,dt):
	var aim=move_toward(view.sight,1. if aiming else 0.,dt*5.)
	if aim!=view.sight: view.set_sights(aim)
	var before=view.frame
	view.advance(dt)
	_sound(g,before,view.frame)

func _locate(at:float):
	voice.stop()
	view.pause()
	view.seek_frame(clampf(at,_begin,_last))

func command(g,key:String):
	match key:
		"return": close(g)
		"accept": close(g,true)
		"prior": browse(g,-1)
		"more": browse(g,1)
		"extras":
			exhibit=0 if exhibit<0 else -1
			_select(g,EXHIBITS[0] if exhibit==0 else ids[position])
		"toggle":
			if view.playing:
				voice.stop()
				view.pause()
			else: view.resume()
		"back": _locate(ceili(view.frame-.00001)-1)
		"forward": _locate(floori(view.frame+.00001)+1)
		"speed":
			rate=(rate+1)%SLOW.size()
			view.speed=SLOW[rate]
		"aim":
			if view.entry.ads: aiming=not aiming
		"loop":
			loop=not loop
			view.loop=loop
		"sound":
			sound=not sound
			if not sound: voice.stop()
		_:
			if key.begins_with("take_"): play(g,int(key.substr(5)))

func keypress(g,event):
	var key=event.physical_keycode if event.physical_keycode else event.keycode
	if event.echo and key not in [KEY_LEFT,KEY_RIGHT]: return
	if key>=KEY_0 and key<=KEY_7:
		play(g,key-KEY_0)
		return
	match key:
		KEY_ESCAPE,KEY_I: close(g)
		KEY_B,KEY_ENTER,KEY_KP_ENTER: close(g,exhibit<0)
		KEY_SPACE: command(g,"toggle")
		KEY_LEFT: command(g,"back")
		KEY_RIGHT: command(g,"forward")
		KEY_UP: play(g,posmod(index-1,view.entry.clips.size()+1))
		KEY_DOWN: play(g,posmod(index+1,view.entry.clips.size()+1))
		KEY_A,KEY_PAGEUP: browse(g,-1)
		KEY_D,KEY_PAGEDOWN: browse(g,1)
		KEY_V: command(g,"aim")
		KEY_L: command(g,"loop")
		KEY_S: command(g,"speed")
		KEY_M: command(g,"sound")
		KEY_TAB: command(g,"extras")
		KEY_HOME: _locate(_begin)
		KEY_END: _locate(_last)

func handle(g,event):
	if event is InputEventKey:
		if event.pressed: keypress(g,event)
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging=rail.has_point(event.position)
				if not dragging:
					for key in g.hud.buttons:
						if g.hud.buttons[key].has_point(event.position):
							command(g,key)
							return
			else: dragging=false
		elif event.pressed:
			if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: browse(g,1)
			elif event.button_index==MOUSE_BUTTON_WHEEL_UP: browse(g,-1)
			elif event.button_index==MOUSE_BUTTON_RIGHT: command(g,"aim")
	if dragging and (event is InputEventMouseButton or event is InputEventMouseMotion):
		_locate(lerpf(_begin,_last,clampf((event.position.x-rail.position.x)/rail.size.x,0.,1.)))

func _chip(h,key,label,x,y,w,live=false,enabled=true):
	var hot=h.button(key,x,y,w,43.) if enabled else false
	var fg=Paint.FROST if live else Paint.LITE if enabled else Color("698292")
	Paint.panel(h,x,y,w,43.,Paint.HOT if hot else Paint.PANEL,Paint.DIM,Paint.FROST if hot else Paint.EDGE,6.)
	h.txt(label,x+w*.5,y+21,16,fg,.5)

func _playlist(h,g,x,y,tint):
	var clips=view.entry.clips
	var entries=EXHIBITS.size() if exhibit>=0 else ids.size()
	var at=exhibit if exhibit>=0 else position
	h.txt("陈列装备" if exhibit>=0 else "背包预览",x+1,y+16,20,Paint.LITE)
	h.txt("%d / %d"%[at+1,entries],x+281,y+16,16,Paint.COOL,1.)
	_chip(h,"prior","A    上一件",x,y+45,135.)
	_chip(h,"more","下一件    D",x+145,y+45,135.)
	for j in clips.size()+1:
		var yy=y+108.+j*48.
		var active=index==j
		var over=h.button("take_"+str(j),x,yy,280.,42.)
		var name="完整演示" if j==0 else clips[j-1].title
		var length=int(view.entry.frames) if j==0 else int(clips[j-1].end-clips[j-1].start)+1
		var live=j>0 and index==0 and view.frame>=clips[j-1].start and view.frame<clips[j-1].end+1.
		if active or over or live:
			h.rect(x,yy,280.,42.,Paint.HOT if over else Color(tint,.142 if active else .068))
			h.rect(x,yy,3.,42.,tint)
		h.txt(j,x+22,yy+20,16,tint if active or live else Paint.COOL,.5)
		h.txt(name,x+51,yy+20,17,Paint.LITE if active or live else Paint.COOL)
		h.txt("%.2f 秒"%(maxi(1,length-1)/24.),x+264,yy+20,15,Paint.COOL,1.)
	h.line(x,y+502,x+280,y+502,Paint.EDGE)
	h.txt("陈列装备仅供观看" if exhibit>=0 else "预览不消耗弹药",x+2,y+527,15,Paint.COOL)

func draw(h,g):
	var x=roundf(h.center.x-654.)
	var y=roundf(h.center.y-369.)
	var tint=Paint.GOLD if Kit.is_gold(view.code) or view.code in Kit.HERO else Paint.FROST
	Paint.panel(h,x,y,1308.,738.,Color("122330fd"),Color("07101aff"),Paint.EDGE,15.)
	h.rect(x+26,y,127,4,tint)
	h.txt("第一人称动作",x+26,y+43,29,Paint.LITE)
	h.line(x+251,y+25,x+251,y+61,Paint.EDGE)
	h.txt(view.code,x+275,y+43,18,tint)
	Paint.fit(h,view.entry.title,x+357,y+43,25,467.,Paint.LITE)
	_chip(h,"extras","Tab    返回武器" if exhibit>=0 else "Tab    陈列装备",x+898,y+22,204.,exhibit>=0)
	_chip(h,"return","Esc    返回",x+1114,y+22,168.)
	var screen=Rect2(x+26,y+86,960,540)
	if _background:
		h.draw_texture_rect(_background,screen,false,Color(.64,.73,.8))
	else: h.draw_rect(screen,Paint.DIM)
	h.draw_texture_rect(h.shade,screen,false,Color("030e20c7"))
	h.draw_texture_rect(view.get_texture(),screen,false)
	h.draw_rect(screen,Paint.EDGE,false,1.)
	h.corner(screen.position.x,screen.position.y,1,1,tint)
	h.corner(screen.end.x,screen.end.y,-1,-1,tint)
	var name="持握"
	for clip in view.entry.clips:
		if view.frame>=clip.start: name=clip.title
	var w=111.+h.FONT.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	h.cut(x+44,y+104,w,37,Color("06101ae2"),6)
	h.txt(name,x+58,y+122,17,tint)
	h.txt("×%s"%str(view.speed),x+26+w,y+122,15,Paint.LITE,1.)
	if aiming and view.code not in Kit.EDGES:
		h.draw_circle(Vector2(x+506,y+356),1.65,tint,true,-1.,true)
	_playlist(h,g,x+1003,y+86,tint)
	rail=Rect2(x+26,y+631,776.,34.)
	h.button("rail",rail.position.x,rail.position.y,rail.size.x,rail.size.y)
	var fill=clampf((view.frame-_begin)/maxf(1.,_last-_begin),0.,1.)*rail.size.x
	h.rect(x+26,y+646,rail.size.x,4,Color("3c5164"))
	h.rect(x+26,y+646,fill,4,tint)
	if index==0:
		for clip in view.entry.clips:
			var pos=(clip.start-1.)/(_last-1.)*rail.size.x
			h.line(x+26+pos,y+642,x+26+pos,y+654,Color("d4e2ea99"))
	h.draw_circle(Vector2(x+26+fill,y+648),7. if rail.has_point(h.pointer) or dragging else 5.,tint,true,-1.,true)
	h.txt("%03d / %03d 帧"%[roundi(view.frame),int(view.entry.frames)],x+985,y+646,17,Paint.LITE,1.)
	var left=x+26
	for op in [["toggle","空格   暂停" if view.playing else "空格   播放",150.],["back","上一帧",99.],["forward","下一帧",99.],["speed","S  ×%s"%str(view.speed),127.],["aim",("V  近景" if view.code in Kit.EDGES else "V  瞄准") if view.entry.ads else "固定镜头",143.],["loop","L  循环",131.],["sound","M  音效",139.]]:
		var key=op[0]
		var live=(key=="aim" and aiming) or (key=="loop" and loop) or (key=="sound" and sound)
		_chip(h,key,op[1],left,y+673,op[2],live,key!="aim" or view.entry.ads)
		left+=op[2]+12.
	if exhibit<0: Paint.primary(h,"accept","选入背包",x+1003,y+650,280.,65.)
	else:
		h.txt("仅供观看，不影响对局",x+1143,y+677,17,tint,.5)
		h.txt("Tab   返回武器",x+1143,y+706,15,Paint.COOL,.5)
