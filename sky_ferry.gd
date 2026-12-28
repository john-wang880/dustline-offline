extends RefCounted

# The twin haul ropes complete a clockwise escape loop. Only the load bed
# can be stood on. Leave the entire 2.72 m lane clear at either take-off.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BED=Vector3(2.8,4.24,7.414)
const HALF=2.36
const DEPTH=1.36
const ROPE=0x493633
const GILT=0xf3bd64
const RIM=0x733f29
const OCHRE=0xc46c29

static func build(m):
	var west=BED-X*HALF
	var east=BED+X*HALF
	m.bridge(west,east,DEPTH*2.)
	for s in [-1.,1.]:
		var long_edge=BED+Z*(DEPTH-.036)*s
		m.box(long_edge-Y*.238,Vector3(HALF*2.,.42,.099),m.TEAL)
		m.box(long_edge-Y*.09,Vector3(HALF*2.+.04,.10,.13),m.BRASS)
		m.box(long_edge-Y*.397,Vector3(HALF*2.+.04,.095,.13),RIM)
		for i in range(-6,7):
			var at=long_edge+X*(i*.325)-Y*.241+Z*.052*s
			m.box(at,Vector3(.138,.138,.018),GILT,Basis(Z,PI*.25))
			m.box(at+Z*.018*s,Vector3(.071,.071,.025),m.INDIGO,Basis(Z,PI*.25))
		# Bolt heads and a pair of chevrons on the lip. No raised trip edges.
		var lip=BED+X*(HALF-.081)*s
		m.box(lip,Vector3(.152,.03,DEPTH*2.),m.BRASS)
		m.box(lip-X*s*.142,Vector3(.1,.02,DEPTH*2.),RIM)
		for j in range(-3,4):
			m.box(lip+Y*.021+Z*(j*.37),Vector3(.049,.017,.052),m.OBSIDIAN)
		for j in 2:
			var tip=lip+Y*.022-X*s*(.319+.304*j)
			for d in [-1.,1.]:
				m.bar(tip,tip-X*s*.244+Z*d*.394,.105,m.TEAL if j else m.INDIGO,.014)
		_rig(m,s)
	m._compass(BED+Y*.021)
	for x in [-1.88,-.56,.56,1.88]:
		m.box(BED+X*x-Y*.233,Vector3(.172,.184,DEPTH*2.-.017),m.DARK)

static func _rig(m,side):
	var z=BED.z+side*(DEPTH+.027)
	var left=Vector3(-2.73,9.33,6.469 if side<0. else z)
	var right=Vector3(11.518,9.33,z)
	for end in [left,right]:
		var dx=-1. if end==left else 1.
		var base=Vector3(end.x,3.65 if dx<0 else 4.85,end.z)
		m.bar(base,end+Y*.225,.188,m.DARK)
		m.box(base+Y*.246,Vector3(.29,.492,.29),m.COPPER)
		m.bar(end-Y*1.37,end+X*1.13*dx-Y*.08,.138,m.WOOD)
		m.bar(end-X*.38*dx,end+X*1.26*dx,.229,m.WOOD)
		for dy in [-1.396,-1.238,-.254,.193]:
			m.box(end+Y*dy,Vector3(.227,.084,.225),GILT)
		m.box(end+Y*.311,Vector3(.209,.217,.209),m.TEAL,Basis(Y,PI*.25))
	for i in 24:
		m.bar(_point(left,right,i/24.),_point(left,right,(i+1)/24.),.051,ROPE)
	for sign_x in [-1.,1.]:
		var end=BED+X*(1.89*sign_x)+side*Z*(DEPTH+.039)
		var hub=_point(left,right,(end.x-left.x)/(right.x-left.x))+Y*.151
		_wheel(m,hub,side)
		for strand in [-1.,1.]:
			var upper=hub+X*.131*strand
			var lower=end-Y*.189+X*.057*strand
			m.bar(upper,lower,.036,RIM if strand<0. else ROPE)
			m.bar(upper,upper-Y*.42,.052,OCHRE)
		m.box(end-Y*.217,Vector3(.235,.474,.121),m.OBSIDIAN)
		m.box(end-Y*.219+Z*side*.063,Vector3(.141,.152,.044),GILT)
		for k in 5:
			m.box(end+Y*(.179+k*.046),Vector3(.175,.024,.089),OCHRE)
		m.bar(hub-Y*.19,hub-Y*.476,.112,m.INDIGO)
		m.bar(hub-Y*.414,hub-Y*.539,.087,GILT)

static func _point(a:Vector3,b:Vector3,t:float):
	return a.lerp(b,t)-Y*(1.36*t*(1.-t))

static func _wheel(m,hub:Vector3,side):
	var last=hub+X*.237
	for k in range(1,17):
		var dir=X.rotated(Z,TAU*k/16.)
		var next=hub+dir*.237
		m.bar(last,next,.069,m.COPPER)
		m.bar(last+Z*side*.044,next+Z*side*.044,.029,GILT)
		if k%2==0: m.bar(hub,next,.041,RIM)
		last=next
	m.box(hub,Vector3(.142,.146,.222),m.OBSIDIAN)
	m.box(hub+Z*side*.121,Vector3(.092,.091,.044),GILT,Basis(Z,PI*.25))
