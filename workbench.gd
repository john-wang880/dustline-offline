extends RefCounted

# Shared scale for the display case and the first-person rig. +Y is up, the
# bore points toward -Z. Keep each moving assembly in its own mesh.
const Kit=preload("res://loadouts.gd")
const R=preload("res://relics.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const DARK=0x121820
const INK=0x080d11
const RUBBER=0x192128
const GUN=0x353f4a
const MATTE=0x252a32
const FE=0x565752
const STEEL=0x9ea9ae
const BLADE=0x858c90
const EDGE=0xc4bca7
const WOOD=0x8c4322
const ROSE=0x6e3419
const PALETTES={
	"wood":[0x303234,WOOD,0xbc8f55,ROSE],
	"slate":[0x3a444e,MATTE,0x95a3b1,0x4f5a66],
	"olive":[0x384039,0x555e43,0xb1be87,0x333c31],
	"moss":[0x414b37,0x66705a,0xced69c,0x384333],
	"sand":[0x8d7558,0xb79567,0xe5d095,0x655540],
	"blue":[R.INDIGO,R.BLUE,R.CYAN,R.TITANIUM],
	"navy":[0x232e42,0x304665,0x77b4e9,0x647993],
	"ice":[R.TITANIUM,R.WHITE,R.ICE,R.GLACIER],
	"gold":[R.GOLD,R.BRASS,0xffecab,0xb47028],
	"red":[R.WINE,R.SCARLET,R.LAVA,R.RUBY],
	"rose":[0x792342,0xf487a5,0xffdf67,0xc74473],
	"violet":[R.OBSIDIAN,R.VIOLET,R.PLASMA,R.NEBULA],
	"cyan":[R.PINE,R.GREEN,R.MINT,R.JADE],
	"silver":[R.WHITE,R.TITANIUM,0xd2f0ff,0x677380]}
var m
var rig
var id:String
var meta:Dictionary
var spec:Dictionary
var form:String
var finish:String
var body:int
var stock:int
var trim:int
var second:int
var data:Dictionary
var display=false

func mount(builder,model,weapon:String,showcase:bool):
	m=builder
	rig=model
	id=weapon
	meta=Kit.META[id]
	form=meta.form
	finish=meta.finish
	var scheme=PALETTES[finish]
	body=scheme[0]
	stock=scheme[1]
	trim=scheme[2]
	second=scheme[3]
	spec=Kit.GUNS.get(id,Kit.EDGES.get(id,Kit.UTILITY.get(id,{})))
	data={}
	display=showcase
	build()
	return data

func build(): pass

func part(key:String,blade=false):
	var mesh=m._commit(rig)
	mesh.name=key
	if blade and not display: mesh.material_override=m._blade_finish
	data[key]=mesh
	return mesh

func hoop(color:int,center:Vector3,a:Vector3,b:Vector3,r:float,depth:float,segments=12):
	for i in segments:
		var t=i*TAU/segments
		var u=(i+1)*TAU/segments
		m._tube(color,center+(a*cos(t)+b*sin(t))*r,center+(a*cos(u)+b*sin(u))*r,depth,-1,6)

func pins(z:float,y:float,x:float,count:int,step:float,size=.042):
	for j in count:
		for s in [-1.,1.]:
			var p=Vector3(s*x,y,z+j*step)
			m._tube(DARK,p,p+s*X*.017,size,-1,8)
			m._tube(FE,p+s*X*.017,p+s*X*.025,size*.69,-1,6)

func grip(z:float,size:float=1.,is_long=true):
	var top=-.16 if is_long else -.21
	var drop=2.12*size
	var bias=.38*size
	var w=.82*size
	m._panel(DARK,.62,[z-w*.52,top,z-w*.5+bias,-drop+.14,z-w*.43+bias,-drop,z+w*.5+bias,-drop,z+w*.54,top],.077)
	m._panel(RUBBER if finish!="wood" else stock,.653,[z-w*.43,top-.31,z-w*.4+bias,-drop+.14,z+w*.33+bias,-drop+.14,z+w*.36,top-.31],.042)
	for i in 6:
		var ratio=(i+1)/7.
		for s in [-1.,1.]:
			m._slash(second if finish=="wood" else MATTE,.333*s,lerpf(-drop+.13,top-.42,ratio),z+.25-ratio*.31-.22,.047,.41,.034)
	m._box(DARK,0,-drop,z+bias,.65,.142,w*1.063,.042)
	pins(z+.19,top-.58,.326,1,0.,.069)
	# Curved trigger and open guard.
	m._panel(DARK,.207,[z-1.34,top,z-1.19,-.854,z-1.053,-.952,z-.225,-.952,z-.26,-.826,z-1.056,-.826,z-1.219,top],.018)
	m._panel(FE,.123,[z-.897,top-.08,z-.85,-.594,z-.962,-.738,z-.81,-.672,z-.741,-.572,z-.777,top-.08],.016)

func stamp(z:float,y:float,w:float,sc=1.):
	# Three chevrons and a small serial plate, mirrored on the right.
	for s in [-1.,1.]:
		for j in 3: m._slash(trim,s*w,y,z+j*.142*sc,.198*sc,.082*sc,-.112*sc)
		m._box(DARK,s*w,y+.091*sc,z+.78*sc,.017,.157*sc,.591*sc,.005)
		for i in 8:
			m._box(STEEL,(w+.014)*s,y+.091*sc,z+.537*sc+i*.063*sc,.013,.078*sc,.012*float(1+i%3)*sc,.002)

func muzzle(z:float,y:float,r:float,kind="brake"):
	var end=z
	if kind=="quiet":
		end=z-1.52
		m._barrel(MATTE,z,end,r*1.63,y)
		m._barrel(DARK,z-.06,z-.34,r*1.69,y)
		m._barrel(trim,z-.33,z-.38,r*1.66,y)
		for i in 5: m._barrel(DARK,end+.064+i*.129,end+.096+i*.129,r*1.68,y)
	elif kind=="heavy":
		end=z-.57
		m._panel(GUN,.74,[end,y-.264,end-.12,y+.264,z+.21,y+.27,z+.32,y-.256],.032)
		for s in [-1.,1.]:
			for i in 3: m._slash(INK,.375*s,y-.16,end+.073+i*.227,.32,.147,-.078)
	elif kind=="brake":
		end=z-.335
		m._barrel(GUN,z+.21,end,r*1.39,y)
		m._barrel(body,z+.16,z+.085,r*1.45,y)
		for s in [-1.,1.]:
			for i in 3: m._box(INK,r*1.345*s,y,z-.244+i*.125,.046,r*.904,.067,.011)
	m._barrel(MATTE,end+.03,end-.036,r*1.22,y)
	m._barrel(INK,end-.026,end-.048,r*.83,y)
	data.tip=Vector3(0,y,end-.06)

func dual():
	var pair={}
	for key in data.keys():
		if not data[key] is MeshInstance3D: continue
		var twin=data[key].duplicate()
		rig.add_child(twin)
		twin.name=key+"_L"
		pair[key]=twin
		if display:
			twin.position=Vector3(-.76,-.921,.85)
			twin.rotation.x=.10
			data[key].position=Vector3(.7,.54,-.456)
	data.pair=pair

func fire_point():
	m._flash(id,rig,data.tip)
	if display: return
	data.flash=m._flashes[id]
	if data.has("pair"):
		var left=data.flash.duplicate()
		rig.add_child(left)
		data.pair["flash"]=left
