extends RefCounted

# The northern return route. Ordinary humans can cross it in either
# direction. Coming up from the arcade requires a midair tuck on jump 1.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SHADE=Vector3(5.167,5.332,-13.08)
const DIAL=Vector3(4.717,6.521,-20.418)
const LEDGE=Vector3(-.593,5.975,-20.71)
const HALL=Vector3(5.173,3.65,-7.127)
const PALACE=Vector3(-6.174,5.5,-20.71)
const POST=Vector3(3.752,6.521,-18.368)
const COURSE={
	"title":"日晷回廊","start":HALL+Y*.04,"yaw":0.,"heights":[SHADE.y,DIAL.y,LEDGE.y,PALACE.y],
	"xs":[SHADE.x,DIAL.x,LEDGE.x,PALACE.x],"centers":[SHADE.z,-18.607,LEDGE.z,PALACE.z],
	"bounds":[Vector2(1.8,1.53),Vector2(1.96,2.84),Vector2(1.64,1.86),Vector2(2.25,2.38)],
	"directions":["从星廊北沿起跳，空中按住 Ctrl 上红棚","沿红毯向前跳，登上日晷台","跑到圆盘再左转，跳向镶金的月台","踩着月台上的铜边再跳，落在观星台"]}
const STATION=["日晷台",POST,"红棚",HALL,"月台",PALACE]
const PATHS=[
	[Vector3(5.167,3.65,-9.31),Vector3(5.167,5.332,-12.48)],
	[Vector3(5.167,5.332,-13.713),Vector3(5.167,6.521,-16.732)],
	[Vector3(3.637,6.521,-20.71),Vector3(.153,5.975,-20.71)],
	[Vector3(-1.341,5.975,-20.71),Vector3(-4.81,5.5,-20.71)]]

static func location(p:Vector3)->String:
	if absf(p.x-SHADE.x)<1.92 and absf(p.z-SHADE.z)<1.57 and p.y>4.95: return "日晷红棚"
	if absf(p.x-LEDGE.x)<1.74 and absf(p.z-LEDGE.z)<1.93 and p.y>5.65: return "鎏金月台"
	if absf(p.x-DIAL.x)<2.04 and p.z< -15.76 and p.y>6.17: return "日晷台"
	return ""

static func build(m):
	m._tile(DIAL.x,DIAL.z,3.589,8.801,DIAL.y,m.PLASTER)
	m.bridge(LEDGE-X*1.46,LEDGE+X*1.46,3.34)
	m.bridge(SHADE-Z*1.315,SHADE+Z*1.315,3.32)
	m.ladder(6.596,-19.28,DIAL.y,PI*.5)
	_detail(m)

const GARNET=0x79293A
const SCARLET=0xC44130
const STRAW=0xFFE09B
const GOLD=0xF6AE45
const NIGHT=0x182942
const PEACOCK=0x27657C
const JADE=0x57C1BB
const BRONZE=0x934B2D

# Stay below the running surface. The two brackets reach the adjacent
# wall and leave the full-width approach to the doorway clear.
static func _brackets(m,p:Vector3,half_width:float,half_depth:float,back:float):
	var size=Vector3(half_width*2.,.183,.146)
	for k in [-.83,.81]:
		m.box(p-Y*.29+Z*half_depth*k,size,m.WOOD)
	for sign_x in [-1.,1.]:
		var base=p+X*(half_width-.179)*sign_x-Z*back
		var beam=p+X*(half_width-.179)*sign_x+Z*half_depth*.88
		m.box(base-Y*.952,Vector3(.287,1.91,.193),m.DARK)
		m.bar(base-Y*.34,beam-Y*.34,.173,m.DARK,.217)
		m.bar(base-Y*1.742,beam-Y*.416,.14,m.WOOD)
		m.bar(base-Y*.449,beam.lerp(base,.509)-Y*1.091,.099,m.DARK)
		m.bar(base-Y*1.681,base-Y*1.245,.29,BRONZE,.218)
		m.box(beam-Y*.361,Vector3(.223,.261,.18),BRONZE)
		for length in [.72,1.49]:
			var tile=base-Y*length+Z*.13
			m.box(tile,Vector3(.165,.165,.079),GOLD,Basis(Z,PI*.25))
			m.box(tile+Z*.044,Vector3(.085,.085,.02),NIGHT,Basis(Z,PI*.25))

static func _shade(m):
	_brackets(m,SHADE,1.66,1.315,2.92)
	m._rug(SHADE,2.992,2.59,GARNET,SCARLET)
	for side in [-1.,1.]:
		var lip=SHADE+Z*side*1.316
		m.box(lip-Y*.13,Vector3(3.326,.238,.047),GARNET)
		m.box(lip-Y*.046+Z*side*.025,Vector3(3.33,.056,.019),GOLD)
		for i in range(-4,5):
			var p=lip+X*(i*.362)+Z*side*.056
			var hang=.172 if i%2 else .248
			var band=SCARLET if i%2 else GARNET
			m.box(p-Y*.249,Vector3(.355,.327,.03),band)
			m.box(p-Y*.143+Z*side*.019,Vector3(.333,.022,.012),STRAW)
			m.box(p-Y*.318+Z*side*.018,Vector3(.148,.148,.019),GOLD,Basis(Z,PI*.25))
			m.box(p-Y*.318+Z*side*.034,Vector3(.084,.084,.013),band,Basis(Z,PI*.25))
			var down=p-Y*(.4+hang)
			for n in [-1.,1.]:
				m.bar(p-Y*.39+X*.163*n,down,.034,GOLD)
			m.box(down-Y*.064,Vector3(.042,.154,.042),STRAW)
		var end=SHADE+X*1.631*side
		m.box(end-Y*.143,Vector3(.1,.277,2.638),GARNET)
		for j in [-1.,1.]:
			m.box(end+Z*1.064*j-Y*.148,Vector3(.118,.312,.127),GOLD)
	# A matching pair of bands marks where the high, forward tuck begins.
	for k in range(-2,3):
		var at=Vector3(SHADE.x+k*.415,3.681,-9.831)
		m.box(at,Vector3(.36,.014,.158),GOLD)
		m.box(at-Z*.014+Y*.012,Vector3(.214,.009,.106),GARNET)
	m._lantern(SHADE-Y*.336,.569,true)

static func _ledge(m):
	_brackets(m,LEDGE,1.46,1.67,2.72)
	m.box(LEDGE+Y*.01,Vector3(2.79,.014,3.21),NIGHT)
	for side in [-1.,1.]:
		var p=LEDGE+Z*1.641*side
		m.box(p-Y*.161,Vector3(2.923,.341,.126),PEACOCK)
		for offset in [.044,.312]:
			m.box(p-Y*offset+Z*.071*side,Vector3(2.92,.05,.024),GOLD)
		for k in range(-5,6):
			var tile=p+X*k*.243-Y*.178+Z*.067*side
			m.box(tile,Vector3(.165,.165,.025),JADE if k%2 else STRAW,Basis(Z,PI*.25))
			m.box(tile+Z*.016*side,Vector3(.093,.093,.025),m.LANTERN if k%2 else NIGHT,Basis(Z,PI*.25))
		var lip=LEDGE+X*side*1.414
		m.box(lip-Y*.137,Vector3(.086,.305,3.316),BRONZE)
		m.box(lip,Vector3(.112,.044,3.308),GOLD)
		for j in [-1.,1.]:
			m.box(lip+Z*j*1.438-Y*.154,Vector3(.124,.358,.198),GOLD)
			m.box(lip-X*side*.16+Z*j*1.364+Y*.024,Vector3(.18,.019,.18),JADE,Basis(Y,PI*.25))
	# Crescent inlaid in the bed. Shift the second disk off centre to
	# remove a blue lune and keep the marker visible from either approach.
	var center=LEDGE+Y*.02
	m.ring(center,1.183,1.171,.008,GOLD,32)
	m.ring(center+Y*.009,1.135,1.128,.005,PEACOCK,32)
	m.ring(center+Y*.016,.858,.855,.004,NIGHT,32)
	m.ring(center-X*.128+Y*.021,.615,.612,.004,STRAW,36)
	m.ring(center+X*.092-Z*.141+Y*.026,.576,.571,.004,NIGHT,36)
	for i in 16:
		var b=Basis(Y,TAU*i/16.)
		m.box(center+b.z*1.004+Y*.018,Vector3(.084,.012,.125),GOLD if i%2 else STRAW,b*Basis(Y,PI*.25))
	for angle in [0.,PI*.25]:
		m.box(center+X*.254-Z*.169+Y*.036,Vector3(.21,.012,.21),GOLD,Basis(Y,angle))
	m._lantern(LEDGE-Y*.372,.686,true)

static func _detail(m):
	_ledge(m)
	_shade(m)
	_mosaic(m)
	_dial(m)

static func _band(m,base:Vector3,lo:float,hi:float,tint:int,n:int=60):
	for i in n:
		var a=Y.rotated(Z,-TAU*i/n)
		var b=Y.rotated(Z,-TAU*(i+1)/n)
		m.quad(base+a*lo,base+a*hi,base+b*hi,base+b*lo,tint)

static func _dial(m):
	# A recessed sixty-mark face above the landing. Replacing the last
	# palace window keeps its sill out of the player's view at this height.
	var p=Vector3(5.032,8.86,-23.078)
	m.box(p-Z*.174,Vector3(3.54,4.328,.248),m.CLAY)
	m.collider(Vector3(5.032,8.774,-23.24),Vector3(3.54,4.61,.25))
	m.box(p-Z*.051,Vector3(3.312,3.382,.036),PEACOCK)
	for x in [-1.,1.]:
		m.box(p+X*x*1.682,Vector3(.139,3.71,.141),BRONZE)
		m.box(p+X*x*1.681+Z*.074,Vector3(.029,3.703,.021),GOLD)
		for y in [-1.,1.]:
			var corner=p+X*1.409*x+Y*1.397*y
			m.box(corner,Vector3(.286,.286,.05),GOLD,Basis(Z,PI*.25))
			m.box(corner+Z*.045,Vector3(.17,.17,.041),m.LANTERN,Basis(Z,PI*.25))
	_band(m,p,.001,1.584,NIGHT)
	_band(m,p+Z*.01,1.435,1.609,BRONZE)
	_band(m,p+Z*.016,1.518,1.573,GOLD)
	_band(m,p+Z*.025,1.36,1.406,STRAW)
	_band(m,p+Z*.032,.704,.754,PEACOCK)
	_band(m,p+Z*.038,.631,.674,GOLD)
	for i in 60:
		var b=Basis(Z,-TAU*i/60.)
		if i%5:
			m.box(p+b.y*1.255+Z*.056,Vector3(.024,.135,.026),m.CERAMIC,b)
			continue
		m.box(p+b.y*1.183+Z*.061,Vector3(.101,.291,.035),GOLD,b)
		m.box(p+b.y*1.276+Z*.093,Vector3(.121,.121,.057),m.LANTERN if i%15 else STRAW,b*Basis(Z,PI*.25))
		m.box(p+b.y*1.45+Z*.043,Vector3(.082,.075,.046),GOLD,b)
		var middle=p+Z*.047
		m.quad(middle+b.y*.182,middle+b.y*.418-b.x*.151,middle+b.y*(.981 if i%10==0 else .812),middle+b.y*.418+b.x*.151,JADE if i%10==0 else PEACOCK)
	m.hand.position=p+Z*.126
	m.add_child(m.hand)
	_band(m,p+Z*.179,.001,.184,BRONZE,24)
	_band(m,p+Z*.187,.001,.147,GOLD,24)
	_band(m,p+Z*.193,.001,.104,m.LANTERN,24)
	m._lamp(p+Z*1.04-Y*.3,Color("ffd090"),4.52,.992)

static func _mosaic(m):
	# Flat rings indicate both free lips and the direction of the wall
	# dial. Keep the eastern ladder mouth clear and visible from below.
	var at=Vector3(DIAL.x,DIAL.y,-20.641)
	var base=at+Y*.011
	m.box(base+Z*.982,Vector3(3.443,.014,7.109),m.LIME)
	for side in [-1.,1.]:
		var border=base+X*side*1.604+Z*.943
		m.box(border+Y*.011,Vector3(.186,.016,7.109),NIGHT)
		m.box(border-X*side*.131+Y*.012,Vector3(.042,.016,7.109),GOLD)
		for i in 14:
			var tile=border+Y*.023+Z*(i-6.5)*.503
			m.box(tile,Vector3(.112,.009,.112),JADE if i%2 else STRAW,Basis(Y,PI*.25))
		var end=base+Y*.017+Z*4.42
		m.box(end,Vector3(3.421,.018,.149),NIGHT)
		m.box(end-Z*.119,Vector3(3.421,.018,.043),GOLD)
	for i in range(-2,3):
		var side=base+Y*.018-X*1.61+Z*.257*i
		m.box(side,Vector3(.187,.033,.17),GOLD if i%2==0 else BRONZE)
		var ladder=base+Y*.019+X*1.603+Z*(1.355+i*.206)
		m.box(ladder,Vector3(.189,.028,.108),m.TURQUOISE)
	m.ring(base+Y*.011,1.392,1.389,.006,NIGHT,48)
	m.ring(base+Y*.018,1.265,1.259,.006,GOLD,48)
	m.ring(base+Y*.025,1.181,1.179,.006,PEACOCK,48)
	for i in 24:
		var b=Basis(Y,TAU*i/24.)
		m.box(base+b.z*1.325+Y*.023,Vector3(.065,.009,.067),JADE if i%3 else STRAW,b*Basis(Y,PI*.25))
		var p=base+Y*.035
		m.quad(p+b.z*.3,p+b.z*.638+b.x*.118,p+b.z*(.91 if i%2 else 1.127),p+b.z*.64-b.x*.119,STRAW if i%2 else GOLD)
	m.ring(base+Y*.039,.565,.564,.006,BRONZE,24)
	m.ring(base+Y*.046,.493,.488,.006,GOLD,24)
	m.ring(base+Y*.053,.351,.347,.006,STRAW,24)
	for j in 4:
		m.box(base+Y*.027+Z*(2.19+j*.535),Vector3(.322,.013,.322),PEACOCK,Basis(Y,PI*.25))
		m.box(base+Y*.036+Z*(2.19+j*.535),Vector3(.177,.009,.177),GOLD,Basis(Y,PI*.25))
