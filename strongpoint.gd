extends RefCounted

# Anchor the approach on an existing walkable roof. All measurements below
# are metres, with local +Z pointing across the narrow bridge to the deck.
# No geometry extends down to the street, including the steel braces.
const UP=Vector3.UP
const ROUTES={
	"pass":["关栈箭楼","西南木箱上关栈，沿金线过桥",Vector3(-14.68,3.65,12.90),Vector3.BACK,5.75,1.76,1.72,5.04,4.48,0.,0xe6aa43],
	"quarry":["矿井吊台","上锯木厂东侧栈道，沿黄线向南",Vector3(11.74,4.11,12.93),Vector3.BACK,6.95,1.48,1.86,5.7,4.92,.66,0xf3be43],
	"city":["星轨露台","从织坊屋顶的西角向南",Vector3(-9.18,3.65,13.37),Vector3.BACK,6.24,1.72,1.64,4.88,4.42,.22,0xe4b269],
	"depot":["北仓吊桥","登上北仓长廊，从东端向北",Vector3(14.22,5.10,-13.78),Vector3.FORWARD,6.94,1.05,1.92,5.16,4.56,-.69,0xf1b351],
	"fort":["南墙哨所","爬上南墙长梯，沿栈道向东",Vector3(.47,3.10,21.85),Vector3.RIGHT,5.85,1.74,1.77,4.80,4.36,1.46,0xf1b351],
	"harbor":["船坞信号台","从西侧码头屋顶沿金线向海",Vector3(-18.75,3.65,21.18),Vector3.BACK,5.98,1.36,1.96,5.84,4.48,-.46,0xf6b94f]
}
# The second and third posts have one doorway. A waist-high firing
# slit lets defenders see the street, but no character capsule can enter it.
const KEEP={
	"pass":["石桥北楼","石桥中段的矮墙西侧，朝北上坡",Vector3(-1.76,4.92,-12.08),Vector3.FORWARD,5.90,1.36,1.78,5.15,4.04,-.5,0x54c7c4],
	"quarry":["西井机房","排水房南檐，沿青线向南",Vector3(-11.8,3.56,-13.82),Vector3.BACK,6.78,2.05,1.78,4.84,4.20,.0,0x54dcd6],
	"city":["东门箭阁","从东门矮台向北上桥",Vector3(22.8,4.45,-11.34),Vector3.FORWARD,6.18,1.45,1.77,4.98,4.66,.40,0x54c7c4],
	"depot":["西仓机房","一号仓库西北角，朝北",Vector3(-18.77,4.80,-8.98),Vector3.FORWARD,7.30,1.29,1.61,4.86,4.48,-.25,0x50e2d9],
	"fort":["拱门暗堡","沿拱顶西段向北上桥",Vector3(-5.58,4.65,-4.98),Vector3.FORWARD,5.32,1.10,1.71,4.94,4.41,.22,0x4ac1c7],
	"harbor":["缆绳机房","信号桥西端向北走",Vector3(-20.18,4.92,-6.60),Vector3.FORWARD,7.18,1.52,1.84,5.86,5.10,.0,0x45dad6]
}
const BOX={
	"pass":["盐仓南阁","从盐仓南沿上红桥",Vector3(13.36,4.85,12.01),Vector3.BACK,6.22,1.31,1.63,4.73,4.06,-.42,0xf07b54],
	"quarry":["东矿哨室","五号厂房北侧，沿红线上桥",Vector3(22.41,4.85,-9.46),Vector3.FORWARD,7.31,1.65,1.69,5.07,4.66,.18,0xff7847],
	"city":["染坊哨楼","从青毯架南沿上红桥",Vector3(-17.06,4.02,.51),Vector3.BACK,5.96,1.72,1.62,4.62,3.94,-.1,0xf47747],
	"depot":["南站信号室","从南侧卸货台向南上红桥",Vector3(8.82,3.65,12.38),Vector3.BACK,7.01,1.93,1.82,5.47,4.98,-.56,0xff7645],
	"fort":["集市东楼","石拱东侧高台，沿红线向北",Vector3(5.41,4.65,-4.98),Vector3.FORWARD,5.83,1.53,1.66,4.71,4.38,-.35,0xed7852],
	"harbor":["东岸瞭望室","从转运台西北角朝北上桥",Vector3(28.71,4.92,-5.63),Vector3.FORWARD,8.15,1.73,1.80,5.62,4.80,-.38,0xff7045]
}
const POSTS=[ROUTES,KEEP,BOX]
var index:int
var id:String
var title:String
var hint:String
var start:Vector3
var forward:Vector3
var side:Vector3
var span:float
var rise:float
var lane:float
var width:float
var depth:float
var offset:float
var trim:int
var center:Vector3
var basis:Basis
var facing:float
var industrial:bool

func _init(key:String,number:int=0):
	index=number
	var spec=POSTS[index][key]
	id=key
	title=spec[0]
	hint=spec[1]
	start=spec[2]
	forward=spec[3]
	span=spec[4]
	rise=spec[5]
	lane=spec[6]
	width=spec[7]
	depth=spec[8]
	offset=spec[9]
	trim=spec[10]
	side=UP.cross(forward)
	basis=Basis(side,UP,forward)
	facing=atan2(forward.x,forward.z)
	center=start+forward*(span+depth*.5)+side*offset+UP*rise
	industrial=key in ["depot","harbor","quarry"]

func deck_contains(v:Vector3,slack:float=0.)->bool:
	var d=v-center
	return d.y>-.25 and absf(d.dot(side))<=width*.5+slack and absf(d.dot(forward))<=depth*.5+slack

func lane_contains(v:Vector3,slack:float=0.)->bool:
	var delta=v-start
	var t=delta.dot(forward)
	return t>=-slack and t<=span+slack and absf(delta.dot(side))<=lane*.5+slack and delta.y>=t*rise/span-.31

func contains(v:Vector3,slack:float=0.)->bool:
	return deck_contains(v,slack) or lane_contains(v,slack)

func guard(index:int=0)->Vector3:
	return center+side*clampf(-offset+(index-1)*1.07,-width*.5+.72,width*.5-.72)+forward*.48

func entry()->Vector3:
	return start-forward*.64

func _solid(m,p:Vector3,size:Vector3,tint:int,frame:Basis,ground=false):
	m.box(p,size,tint,frame)
	m.collider(p,size,frame,"metal" if industrial else "plank")
	if ground: m.body.get_child(-1).set_meta("strongpoint",true)

func build(m):
	var walk=rise*UP+span*forward
	var incline=basis*Basis(Vector3.RIGHT,-atan2(rise,span))
	var length=walk.length()
	var foot=start-forward*.045
	var slab=Vector3(lane,.21,length+.15)
	var midpoint=start+walk*.5
	var metal=m.IRON if industrial else m.WOOD
	var under=m.BLUE if industrial else m.DARK
	var wall=m.PALE if id=="city" else m.TRIM
	# Extend the toe into the existing roof but terminate the *collision*
	# at the exact crest. Going even two centimetres above the flat deck
	# leaves an invisible wall on the way back down.
	_solid(m,midpoint-incline.y*.105-incline.z*.039,slab-Vector3.BACK*.078,metal,incline,true)
	# Keep the vertical lip of the flat slab just behind the crest of
	# the incline. Putting it in front catches the toe of a flat cylinder.
	_solid(m,center+forward*.04-UP*.147,Vector3(width,.294,depth-.08),metal if industrial else m.FIELD,basis,true)
	# The walking surface is one continuous plane. Texture seams and safety
	# markings have no extra colliders that could catch a moving capsule.
	var strips=ceili(length/.68) if industrial else ceili(length/.39)
	for k in range(1,strips):
		m.box(start+walk*(float(k)/strips)+incline.y*.006,Vector3(lane-.08,.009,.022),under,incline)
	for edge in [-1.,1.]:
		var lip=side*edge*(lane*.5-.062)
		m.box(midpoint+lip+incline.y*.012,Vector3(.098,.021,length),trim,incline)
		m.box(midpoint+lip-incline.y*.235,Vector3(.145,.15,length),under,incline)
		m.box(center+side*(width*.5-.045)*edge-UP*.16,Vector3(.13,.40,depth+.10),under,basis)
		m.box(center+side*(width*.5-.14)*edge+UP*.004,Vector3(.08,.014,depth-.35),trim,basis)
		# A pair of high tension trusses tie the projecting floor into
		# the roof edge. Leave the original floor and headroom beneath.
		var a=foot+lip-UP*.26
		var b=start+walk+lip-UP*.26
		m.bar(a,b-UP*.52,.108,under)
		m.bar(b-UP*.53,b,.14,under)
		m.bar(b-UP*.51,center+side*edge*(width*.5-.19)-UP*.18,.14,under)
		m.bar(b-UP*.50,center+side*edge*(width*.5-.19)+forward*(depth*.5-.16)-UP*.18,.14,under)
		if industrial:
			for k in 5:
				var t=.13+.17*k
				m.bar(a.lerp(b,t),a.lerp(b-UP*.52,t+.08),.057,under)
		if index>0: continue
		var flank=center+side*(width*.5-.10)*edge
		if industrial:
			for j in 3:
				var anchor=flank+forward*(depth*.5-.22)*(j-1)
				_solid(m,anchor+UP*.4,Vector3(.10,.8,.10),under,basis)
			for level in [.41,.82]:
				_solid(m,flank+UP*level,Vector3(.095,.074,depth-.28),trim if level>.8 else under,basis)
		else:
			_solid(m,flank+UP*.285,Vector3(.24,.57,depth),wall,basis)
			m.box(flank+UP*.585,Vector3(.29,.056,depth+.02),m.CLAY,basis)
			for j in [-1,1]:
				var post=flank+forward*(depth*.5-.23)*j
				_solid(m,post+UP*.77,Vector3(.36,.4,.4),wall,basis)
				m.box(post+UP*.98,Vector3(.41,.07,.45),trim,basis)
	# The backstop lets a firing line retreat without sliding off the edge.
	if index>0:
		_nest(m,wall,under)
	var rear=center+forward*(depth*.5-.12)
	_solid(m,rear+UP*.42,Vector3(width-.2,.84,.20),under if industrial else wall,basis)
	m.box(rear+UP*.85,Vector3(width-.12,.076,.23),trim,basis)
	var half=width*.5-.19
	for side_sign in [-1.,1.]:
		var space=half+side_sign*offset-lane*.5-.17
		if space<.26: continue
		var front=center+side*side_sign*(half-space*.5)-forward*(depth*.5-.12)
		_solid(m,front+UP*.32,Vector3(space,.64,.22),under if industrial else wall,basis)
		m.box(front+UP*.65,Vector3(space+.03,.044,.25),trim,basis)
	# Architectural identifier readable from the lane. Only the rear rail
	# carries a tall accent. No posts across the defender's line of sight.
	var corner=rear+side*(1 if offset>=0 else -1)*(width*.5-.32)
	if index==0:
		if industrial: _mast(m,corner,under)
		else: _beacon(m,corner,wall)
	# Two chevrons give the same direction cue on the roof and on the map.
	for n in 2:
		var point=start+walk*(.13+n*.087)+incline.y*.031
		for j in [-1.,1.]:
			m.bar(point,point+side*j*.30-incline.z*.20,.051,trim)

# One front opening. Side and rear wall slits are too short to fit a
# crouched fighter. A solid roof prevents drops from taller neighbouring roofs.
func _nest(m,stone:int,iron:int):
	var base=iron if industrial else stone
	var roof=2.82 if index==1 else 3.26
	var edge=width*.5
	var end=depth*.5
	var door=lane+.30
	var retro=UP*(roof+.10)
	_solid(m,center+retro,Vector3(width+.30,.20,depth+.28),iron if index==1 else base,basis)
	for signum in [-1.,1.]:
		var foot=center+side*signum*(edge-.085)
		# Side embrasures are decorative narrow windows. They never lead
		# to a second path into the room, even with a crouched high jump.
		_solid(m,foot+UP*.54,Vector3(.17,1.08,depth),base,basis)
		_solid(m,foot+UP*((1.85+roof)*.5),Vector3(.17,roof-1.85,depth),base,basis)
		for k in [-1,0,1]:
			var beam=foot+forward*k*(end-.17)
			_solid(m,beam+UP*1.465,Vector3(.20,.77,.27),iron,basis)
		m.box(foot+UP*1.07,Vector3(.24,.08,depth+.05),trim,basis)
		m.box(foot+UP*(roof+.05),Vector3(.34,.058,depth+.32),trim,basis)
		var jamb=(lane*.5+.10)*signum
		var front=center+side*(jamb-offset)-forward*(end-.08)
		_solid(m,front+UP*roof*.5,Vector3(.135,roof,.19),base,basis)
		m.box(front-forward*.101+UP*roof*.53,Vector3(.077,roof*.84,.03),trim,basis)
		var outer=signum*(edge-.11)
		var pane=absf(outer-jamb+offset)
		var facing_edge=center+side*((outer+jamb-offset)*.5)-forward*(end-.10)
		_solid(m,facing_edge+UP*.405,Vector3(pane,.81,.17),base,basis)
		_solid(m,facing_edge+UP*((roof+1.73)*.5),Vector3(pane,roof-1.73,.17),base,basis)
		m.box(facing_edge+UP*.81,Vector3(pane,.079,.26),trim,basis)
	var lintel=center-forward*(end-.10)-side*offset
	_solid(m,lintel+UP*((roof+2.38)*.5),Vector3(door,roof-2.38,.17),base,basis)
	m.box(lintel+UP*2.4,Vector3(door,.075,.27),trim,basis)
	if index==1:
		_solid(m,center+forward*(end-.095)+UP*roof*.5,Vector3(width,roof,.19),base,basis)
		for k in [-1.,1.]:
			m.box(center+forward*(end-.21)+UP*1.52+side*k*(edge-.42),Vector3(.13,2.29,.11),iron,basis)
	else:
		var back=center+forward*(end-.10)
		_solid(m,back+UP*.565,Vector3(width,1.13,.2),base,basis)
		_solid(m,back+UP*((1.91+roof)*.5),Vector3(width,roof-1.91,.20),base,basis)
		for k in [-1,0,1]:
			_solid(m,back+side*k*(edge-.20)+UP*1.52,Vector3(.21,.78,.2),iron,basis)
		m.box(back+UP*1.13,Vector3(width,.078,.29),trim,basis)
	# Slender trim around the identifier, mounted flush over the doorway.
	for n in index+1:
		m.box(lintel+UP*(2.54 if index==1 else 2.76)+side*(n-index*.5)*.32-forward*.13,Vector3(.16,.20,.06),trim,basis)

func _mast(m,corner:Vector3,tint:int):
	_solid(m,corner+UP*1.59,Vector3(.15,3.18,.15),tint,basis)
	m.box(corner+UP*2.92,Vector3(.84,.10,.14),trim,basis)
	for s in [-1.,1.]:
		m.bar(corner+UP*2.42,corner+UP*2.88+side*s*.39,.068,tint)
	m.box(corner+UP*3.27,Vector3(.32,.24,.32),trim,basis)
	m.box(corner+UP*3.41,Vector3(.38,.052,.38),tint,basis)
	if id=="harbor":
		for i in 3:
			var p=corner+UP*(2.53-.39*i)
			m.box(p-forward*.13,Vector3(.54,.33,.05),[0xff642e,0xeff7f2,0x318bae][i],basis)
	elif id=="quarry":
		for i in 4: m.box(corner+UP*(.92+.39*i),Vector3(.18,.165,.18),trim,basis)
	else:
		m.box(corner+UP*1.98,Vector3(.48,.84,.20),m.SEA,basis)
		m.box(corner+UP*1.98-forward*.107,Vector3(.095,.69,.017),trim,basis)

func _beacon(m,corner:Vector3,tint:int):
	_solid(m,corner+UP*1.17,Vector3(.36,2.34,.36),tint,basis)
	m.box(corner+UP*2.33,Vector3(.54,.11,.54),m.CLAY,basis)
	var top=corner+UP*2.76
	if id=="city":
		for i in 16:
			var a=TAU*i/16.
			var b=TAU*(i+1)/16.
			m.bar(top+(.44*side*cos(a)+.44*UP*sin(a)),top+(.44*side*cos(b)+.44*UP*sin(b)),.065,trim)
		m.bar(top-.52*side,top+.52*side,.044,trim)
		m.bar(top-.56*UP,top+.56*UP,.044,trim)
	else:
		m.box(top-UP*.09,Vector3(.34,.55,.34),trim,basis)
		m.box(top+UP*.21,Vector3(.52,.08,.52),m.DARK,basis)
		if id=="pass":
			for i in 4: m.box(top+UP*(.3+.075*i),Vector3(.6-i*.14,.08,.6-i*.14),m.BLUE,basis)
		else:
			m.box(top+UP*.4,Vector3(.13,.35,.13),trim,basis)
