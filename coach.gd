extends RefCounted

# The instructor supplies movement inputs to the same 60 Hz controller as the
# player. No position writes, temporary platforms or altered jump impulses.
var running=false
var prior_weapon=2
var elapsed=0
var stage=0
var age=0
var rest=0
var forward=0.
var jump=false
var crouch=false
var turn=0
var tap=0
var leg=0
var section=-1

func begin(g,rehearsal:int=-1):
	running=true
	prior_weapon=g.weapon
	g.select_weapon(2)
	g.pitch=-.24 if g.drill>=3 else -.17
	stage=0
	age=0
	elapsed=0
	rest=0
	forward=0.
	jump=false
	crouch=false
	turn=0
	tap=0
	section=rehearsal
	leg=maxi(0,section)

func _advance():
	stage+=1
	age=0

func _takeoff():
	jump=true
	tap=9
	_advance()

func _turn(g,from:float,to:float,frames:int):
	g.yaw=lerpf(from,to,smoothstep(1.,frames,float(age)))
	if age<frames: turn=1 if to>from else -1

func drive(g):
	elapsed+=1
	age+=1
	tap=maxi(0,tap-1)
	turn=0
	jump=false
	crouch=false
	forward=0.
	if (section>=0 and g.progress>section) or g.progress==g.courses()[g.drill].heights.size() or g.trial.failed or elapsed>(1530 if g.circuit.active else 720):
		rest+=1
		return
	# Give the player a moment to read the takeoff lane before moving.
	if elapsed<43: return
	var n=elapsed-43
	if g.circuit.active: _circuit(g)
	elif g.frontier and g.drill>=3: _transfer(g,g.courses()[g.drill].moves)
	elif g.drill<3:
		forward=-1.
		# The standing restart on a crate has less runway than the street.
		var onset=10 if section>0 else 27
		jump=n>=onset
		crouch=g.drill==2 and n>=onset+6
	elif g.drill==3: _rooftops(g)
	elif g.drill==4: _diagonal(g,n)
	elif g.drill==5: _windcourt(g,n)
	elif g.drill==8: _sundial(g)
	else: _sky_ferry(g)

# The transfer courses use world coordinates for their takeoff cues.
# A change of heading has a separate run-in, stop and mouse turn. We
# supply only the keys and yaw. The same controller handles all momentum.
func _passed(pos:Vector3,angle:float,mark:float)->bool:
	if absf(angle)<.1: return pos.z<=mark
	return pos.x<=mark if angle>0 else pos.x>=mark

func _transfer(g,moves):
	if leg>=moves.size(): return
	var p=g.player
	var record=moves[leg]
	if stage==1:
		forward=-1.
		if age<=11 or not p.has_footing(): return
		if g.progress!=leg+1: return
		leg+=1
		if leg==moves.size(): return
		record=moves[leg]
		stage=2 if record.size()>2 else 0
		age=0
	if stage==2:
		if not _passed(p.position,moves[leg-1][0],record[2]):
			forward=-1.
			return
		_advance()
	if stage==3:
		forward=0.
		_turn(g,moves[leg-1][0],record[0],28)
		if age<32: return
		stage=0
		age=0
	forward=-1.
	if _passed(p.position,record[0],record[1]): _takeoff()

func _circuit(g):
	if leg==0:
		if stage<4:
			_sky_ferry(g)
			return
		leg=1
		stage=0
		age=1
	if leg==1:
		if stage<10:
			_rooftops(g)
			return
		leg=2
		stage=0
		age=1
	if stage>=g.circuit.BENDS.size(): return
	var p=g.player.position
	var dir=g.circuit.BENDS[stage]-Vector2(p.x,p.z)
	if dir.length()<=.273:
		_advance()
		return
	var angle=atan2(-dir.x,-dir.y)
	var difference=angle_difference(g.yaw,angle)
	g.yaw=rotate_toward(g.yaw,angle,.064)
	if absf(difference)>.085: turn=signf(difference)
	if absf(difference)<.16: forward=-1.

func _sundial(g):
	var p=g.player
	match stage:
		0,2:
			forward=-1.
			if p.position.z<=(-9.586 if stage==0 else -13.688): _takeoff()
		1,3:
			forward=-1.
			crouch=stage==1 and age>=5
			if age>14 and p.has_footing(): _advance()
		4:
			if p.position.z> -20.43:
				forward=-1.
				return
			_advance()
		5:
			_turn(g,0.,PI*.5,26)
			if age>=31: forward=-1.
			if p.position.x<=4.345: _takeoff()
		6,8:
			forward=-1.
			if age>16 and p.has_footing(): _advance()
		7:
			forward=-1.
			if p.position.x<=-1.191: _takeoff()

func _sky_ferry(g):
	var p=g.player
	match stage:
		0,2:
			forward=-1.
			if p.position.x>=(-2.79 if stage==0 else 4.67): _takeoff()
		1,3,5:
			if age>15 and p.has_footing(): _advance()
			else: forward=-1.
		4:
			if age<=9 and p.position.x<10.34:
				forward=-1.
				return
			_turn(g,-PI*.5,-1.035,24)
			if age>=27: forward=-1.
			if age>=32: _takeoff()

func _windcourt(g,n):
	var p=g.player
	match stage:
		0:
			forward=-1.
			if n==10: _takeoff()
		1,3,7:
			if age>15 and p.has_footing(): _advance()
			else:
				forward=-1.
				crouch=stage==3 and age>=5
		2:
			_turn(g,0.,-.43,18)
			if age>=24: forward=-1.
			if age>=29: _takeoff()
		4:
			_turn(g,-.43,0.,18)
			if age>=24: forward=-1.
			if p.position.z<=-14.957: _takeoff()
		5:
			if p.has_footing() and p.position.z<=-19.975: _advance()
			else: forward=-1.
		6:
			_turn(g,0.,-PI*.5,31)
			if age>=36: forward=-1.
			if p.position.x>=-10.917: _takeoff()

func _rooftops(g):
	var p=g.player
	match stage:
		0:
			forward=-1.
			if p.position.x>=18.92: _takeoff()
		1,5,9:
			if age>15 and p.has_footing(): _advance()
			else: forward=-1.
		2:
			if age>=10:
				_advance()
				forward=-1.
		3:
			if p.position.x>=24.204: _advance()
			else: forward=-1.
		4:
			_turn(g,-PI/2,0.,25)
			if age>=29: forward=-1.
			if p.position.z<=-4.577: _takeoff()
		6:
			if age>=10:
				_advance()
				forward=1.
		7:
			if p.position.z>=-9.705: _advance()
			else: forward=1.
		8:
			_turn(g,0.,PI/2,27)
			if age>=31: forward=-1.
			if p.position.x<=19.241: _takeoff()

func _diagonal(g,n):
	var p=g.player
	match stage:
		0:
			forward=-1.
			if n==9: _takeoff()
		1,3,5:
			if age>15 and p.has_footing(): _advance()
			else: forward=-1.
		2:
			_turn(g,-1.,0.,23)
			if age>=27: forward=-1.
			if p.position.z<=-2.55: _takeoff()
		4:
			_turn(g,0.,-PI/2,28)
			if age>=33: forward=-1.
			if p.position.x>=-16.184: _takeoff()

func overlay(h):
	var x=h.center.x
	var y=h.height-125
	h.cut(x-226,y-23,452,46,h.PLATE,7)
	h.txt("单跳示范" if section>=0 else "路线示范",x-206,y,17,h.GOLD)
	var active=[forward<0.,forward>0.,jump or tap>0,crouch]
	for i in 4:
		var left=x-106+i*56
		h.rect(left,y-16,51,32,h.CYAN if active[i] else Color("22394a"))
		h.txt(["W","S","空格","Ctrl"][i],left+25,y-1,16,h.INK if active[i] else h.TEXT,.5)
	var hint="左转" if turn>0 else ("右转" if turn<0 else ("收腿" if crouch else ("起跳" if jump or tap>0 else "向前")))
	if elapsed<43: hint="准备"
	elif rest>0: hint="回起点"
	elif turn==0 and forward>=0.: hint="后退" if forward else "停步"
	h.txt(hint,x+170,y,17,h.WHITE,.5)
