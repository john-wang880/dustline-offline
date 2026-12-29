extends RefCounted

# Per-round state of the Archive16 weapons. One instance per item ID, so
# changing bags can neither refill the meter nor reset the ability timer.
const Kit=preload("res://loadouts.gd")
const Gold=preload("res://gold_set.gd")
var gold=Gold.new()
var saw=preload("res://saw_drive.gd").new()
const MOON=["A124","B037","C036","D018"]
const DEFLECT=["C025","C026","C028","C029"]
const MELEE=["bayonet","butt","fang","saber"]
const FOCUS=1.32
const ARMED="觉醒已装填   左键发射"
const CHARGE={"A097":20.,"A113":25.,"A118":10.,"A120":22.}
const HIT={"A097":.13,"A113":.08,"A120":.08,"A121":.34}
var last_contact={}
const FORMS={"C035":4,"A117":10,"A118":16,"B036":19,"A121":22,"C038":25}
var energy={}
var kills={}
var focus=0.
var dragon=0.
var dragon_wait=0.
var fast=0.
var fast_wait=0.
var rage=false
var ice=false
var joined=false
var awoken=false
var whirlwind=0.
var ward=0.
var riposte=false
var ash=0.
var shot_fx=""
var last_fx=-5.
var toast_at=-5.

func reset(g):
	gold.reset()
	saw.reset(g)
	for id in FORMS: g.arms.choose_form(id,id)
	g.arms.choose_form("A097","A097")
	energy.clear()
	last_contact.clear()
	kills.clear()
	dragon_wait=0.
	fast_wait=0.
	joined=false
	ice=false
	whirlwind=0.
	last_fx=-5.
	toast_at=-5.
	faction(g)

func faction(g):
	ash=0.
	dragon=0.
	fast=0.
	rage=false
	awoken=false
	shot_fx=""
	interrupt(g)
	shape(g,"A097")

func interrupt(g):
	saw.stop(g)
	ward=0.
	riposte=false
	if focus>=1.:
		focus=0.
		shape(g,"A117")
	focus=0.

func pieces(g):
	var n=0
	for id in [g.primary,g.sidearm,g.blade,g.payload]:
		if id in MOON: n+=1
	return n

func capacity(g,id):
	return Gold.capacity(g,id)

func level(id):
	return mini(kills.get(id,0),3)

func shape(g,id):
	if id=="A097":
		g.arms.choose_form(id,"H003" if awoken else id)
		return
	if id not in FORMS: return
	var rank=level(id)
	var code=FORMS[id]+rank-1 if rank else 0
	if id=="C035" and joined: code=(code+3) if rank else 1
	if id=="A117" and focus>=1.: code=(code+3) if rank else 2
	g.arms.choose_form(id,("H%03d"%code) if code>0 else id)

func ready(id):
	return energy.get(id,0.)>=1.

func magazine_free(id):
	return (id=="A113" and dragon>0.) or (id=="A121" and rage and ready(id)) or (id=="A097" and awoken)

func charge(g,id,gain):
	if (id=="A097" and awoken) or (id=="A113" and dragon>0.) or (id=="A118" and fast>0.): return
	var before=energy.get(id,0.)
	var value=minf(3. if id=="A121" else 1.,before+gain)
	energy[id]=roundf(value) if absf(value-roundf(value))<.00001 else value
	if floori(energy[id])>floori(before) and id==g.weapon_id():
		g.sfx.play("clink",.44,.07,1.43)
		if id in ["A113","A097","A120"]: g.tell(Kit.ENTRIES[id].ability+"已充满   按 F 释放",1.4)

func landed(g,id,_damage,head,dead,direct=true):
	# The last burn retains its owner's form credit but cannot charge
	# another burst or refresh the direct-hit timer.
	if direct:
		var contacted=last_contact.get(id,-10.)
		if id in CHARGE or id=="A121": last_contact[id]=g.clock
		if id in HIT and shot_fx=="" and contacted!=g.clock:
			charge(g,id,HIT[id])
	if not dead: return
	if id in FORMS:
		kills[id]=kills.get(id,0)+1
		if kills[id]<=3: shape(g,id)
	if id=="C035": whirlwind=minf(1.,whirlwind+.36)
	if id=="A078" and g.primary==id: g.mag[0]=mini(g.stock[0],g.mag[0]+5)
	if id=="A120" and head and g.primary==id: g.mag[0]=mini(g.stock[0],g.mag[0]+2)
	if id in MOON and pieces(g)>=3:
		ash=4.
		g.sfx.play("heal",.32,.07,1.32)

func tick(g,dt):
	saw.recover(g,dt)
	ward=g.after_tick(ward,dt)
	dragon=g.after_tick(dragon,dt)
	fast=g.after_tick(fast,dt)
	ash=g.after_tick(ash,dt)
	if g.player.infected or g.player.hero or g.player.respawn>0.: return
	# Charge only the carried weapon. The right-hand sprint recharges faster
	# for a brief window after a successful hit.
	var id=g.primary
	if id in CHARGE:
		var period=7. if id=="A118" and g.clock-last_contact.get(id,-10.)<=1.25 else CHARGE[id]
		charge(g,id,dt/period)
	dragon_wait=(1.-energy.get("A113",0.))*25.
	fast_wait=(1.-energy.get("A118",0.))*10.
	if g.blade=="C035":
		whirlwind=minf(1.,whirlwind+dt/24.)
		if whirlwind>1.-1.e-7: whirlwind=1.
	if g.primary=="A117" and g.weapon==0:
		var was=focus>=1.
		if g.zoom and g.ads>.73 and g.reload_time<=0. and g.shoot_time<=0.:
			focus=minf(1.,focus+dt/FOCUS)
		elif not g.zoom or g.reload_time>0.: focus=0.
		if was!=(focus>=1.):
			shape(g,"A117")
			if focus>=1.: g.sfx.play("clink",.36,.14,1.61)

func alert(g,msg):
	if g.clock-toast_at<.55: return
	g.tell(msg,1.03)
	toast_at=g.clock

func blocker(g,id):
	if g.aux.stab>0.: return "收招中"
	if g.reload_time>0.: return "换弹中"
	if id=="A120" and g.shoot_time>0.: return "收招中"
	return ""

func activate(g):
	if g.weapon!=0 or g.player.hero or g.player.infected: return false
	var id=g.primary
	if id not in ["A097","A113","A120"]: return false
	var wait=blocker(g,id)
	if wait!="":
		alert(g,wait+"   稍后再释放"+Kit.ENTRIES[id].ability)
		return true
	if id=="A113":
		if not ready(id) or dragon>0.:
			alert(g,"龙威生效中" if dragon>0. else "龙威充能   %d%%"%floori(100.*energy.get(id,0.)))
			return true
		dragon=8.
		g.hands.cue(id,"skill",g.clock,.55)
		energy[id]=0.
		dragon_wait=25.
		g.tell("龙威   8 秒内射击不消耗弹药")
		g.sfx.play("roar",.48,.03,1.32)
		return true
	if id=="A097" and awoken:
		alert(g,ARMED)
		return true
	if not ready(id):
		alert(g,"命中变异体充能   %d%%"%floori(100.*energy.get(id,0.)))
		return true
	energy[id]=0.
	g.hands.cue(id,"skill",g.clock,.54)
	if id=="A097":
		awoken=true
		shape(g,id)
		g.sfx.play("prime",.81,.11,.82)
		g.tell(ARMED)
	else: storm(g,false)
	return true

func right(g,mode):
	match mode:
		"rush":
			if fast>0. or not ready("A118"):
				alert(g,"狂热生效中" if fast>0. else "狂热充能   %d%%"%floori(100.*energy.get("A118",0.)))
				return
			g.hands.cue("A118","alt",g.clock,.39)
			fast=2.5
			energy["A118"]=0.
			fast_wait=10.
			g.sfx.play("dash",.77,.14,1.34)
			g.tell("狂热   移动速度提升 40%",1.4)
		"rage":
			if not rage and not ready("A121"):
				alert(g,"攻击充能   最多储存 3 发暴怒弹")
				return
			g.hands.cue("A121","alt",g.clock,.31)
			rage=not rage
			g.tell("暴怒弹   左键发射" if rage else "普通霰弹",.93)
			g.sfx.play("select",.6,.09,.73)
		"arrowhead":
			g.hands.cue(g.weapon_id(),"tip",g.clock,.56)
			ice=not ice
			g.tell("冰霜箭   减速" if ice else "锥头箭   穿透",.91)
			g.sfx.play("clink",.6,.09,1.18 if ice else .82)

func link(g):
	if g.weapon!=2 or g.blade!="C035" or g.player.hero: return false
	if g.melee>0. or g.windup>0.: return true
	joined=not joined
	shape(g,"C035")
	g.select_weapon(2,true)
	g.hands.cue("C035","link",g.clock,.34)
	g.tell("组合长镰   横扫" if joined else "拆分双镰   速击",.9)
	return true

func storm(g,reaper:bool,volley=null):
	g.player.concealed=false
	if volley==null: volley=g.Impact.Volley.new(g)
	var damage=(1320. if reaper else 1100.)*volley.power
	var id="C035" if reaper else "A120"
	var view=g.sight_pose()
	var from=view.origin
	var dir=-view.basis.z
	var end=from+dir*(15. if reaper else 38.)
	var wall=g.ray(from,end)
	if wall: end=wall.position
	var tone=Color("ff386c") if reaper else Color("ffe258")
	var length=from.distance_to(end)
	shot_fx="cyclone" if reaper else "storm"
	for f in g.fighters:
		if not f.infected or f.respawn>0. or f.protection>0.: continue
		var delta=f.upper(1.18)-from
		var depth=delta.dot(dir)
		if depth<0. or depth>length or delta.cross(dir).length()>(1.86 if reaper else 1.26): continue
		if not g.clear(from,from+delta): continue
		g.strike(g.player,f,damage,false,"cyclone" if reaper else id,Vector3.ZERO,id,volley)
		if not f.anchored:
			f.push+=dir*4.8
			if reaper: f.velocity.y=6.28
		g.sparks(f.upper(),tone)
	volley.display(g)
	for arm in 3:
		var start=from+view.basis*Vector3(.12,-.13,-.52)
		for step in 15:
			var u=(step+1.)/15.
			var phase=u*TAU*1.75+arm*TAU/3.
			var point=from+dir*length*u+view.basis*Vector3(cos(phase),sin(phase),0.)*(.12+.61*sin(PI*u))
			g.trail(start,point,tone,.053,.14+.09*u)
			start=point
	g.trail(from+dir*.58,end,Color("fffacc"),.087,.195)
	g.sfx.play("jump_arc",.85,.05,.76)
	g.blast_kick=.62
	if not reaper:
		g.recoil=1.
		g.shoot_time=.58
		g.ballistics.reserve_time[id]=g.shoot_time
		g.kickback.fire(g,id,1,1.76)
	shot_fx=""
	last_fx=g.clock
