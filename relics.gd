extends RefCounted

# Surface palettes double as material IDs for the shared viewmodel shader.
const GOLD := 0xF4AE45
const BRASS := 0xA75820
const WHITE := 0xDCE9F4
const TITANIUM := 0x72879A
const LAVA := 0xFF5713
const FIRE := 0xFFBA27
const CYAN := 0x2BD7FF
const ICE := 0xB0F6FF
const PLASMA := 0xCB63FF
const BOLT := 0xFF2454
const RUBY := 0xF02318
const GLACIER := 0x159DEC
const NEBULA := 0x9C30E0
const SCARLET := 0xB51F18
const WINE := 0x540F20
const BLUE := 0x22479D
const INDIGO := 0x112547
const VIOLET := 0x501E86
const OBSIDIAN := 0x241935
const PINE := 0x073730
const GREEN := 0x008961
const MINT := 0x4AFFAF
const JADE := 0x0FF680
const ONYX := 0x141621
const DARK := 0x0B0D16
const GUN := 0x43475C
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO

# Temporary builder, discarded once all the geometry has been batched.
var m
var parts: Dictionary

func _init(mesh_builder, animated: Dictionary):
	m = mesh_builder
	parts = animated

func build(id: String, rig: Node3D) -> void:
	match id:
		"ember": _ember(rig)
		"frost": _frost(rig)
		"comet": _comet(rig)
		"jade": _jade(rig)
		"thunder": _thunder(rig)
		"axe": _axe(rig)
		"grenade": _grenade(rig)

# Six-sided tapered crystal in a local basis with irregular polished facets.
func _crystal(rgb: int, base: Vector3, point: Vector3, radius: float, facets: int=6) -> void:
	var axis := (point-base).normalized()
	var u := axis.cross(Y if absf(axis.y)<.85 else X).normalized()
	var v := axis.cross(u)
	var end := base.lerp(point,.56)
	for i in facets:
		var angle := TAU*i/facets
		var a := (cos(angle)*u+sin(angle)*v)*radius
		var b := (cos(angle+TAU/facets)*u+sin(angle+TAU/facets)*v)*radius
		var n := (a+b).normalized()
		m._quad(base+a*.48,base+b*.48,end+b,end+a,m._shade(rgb,(n-axis*.28).normalized()))
		m._tri(end+a,end+b,point,m._shade(rgb,(n+axis*.51).normalized()))

# Polished scales arranged as swept leaves. The fold is real geometry, so
# reflections move across each ridge during recoil and reload.
func _feather(rgb: int, trim: int, glow: int, side: float, z: float, y: float, x: float, length: float, lift: float, breadth: float) -> void:
	var root := Vector3(side*x,y,z)
	var high := root+Vector3(side*.055,breadth*.61,length*.27)
	var peak := root+Vector3(side*.099,lift*.86+breadth*.27,length*.78)
	var tip := root+Vector3(side*.191,lift,length)
	var low := root+Vector3(side*.094,lift*.37-breadth*.58,length*.56)
	var ridge := root+Vector3(side*.234,lift*.39,length*.45)
	var points := [root,high,peak,tip,low]
	for i in 5:
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i+1)%5]
		var n := (ridge-a).cross(b-a).normalized()
		if n.x*side<0:
			n = -n
		m._tri(a,b,ridge,m._shade(rgb,n))
		m._quad(a,b,b-X*.086*side,a-X*.086*side,m._shade(trim,(b-a).cross(X*side).normalized()))
	m._tube(trim,high,peak,.033,.021,7)
	m._tube(trim,peak,tip,.022,.005,7)
	m._tube(glow,root.lerp(ridge,.22),ridge,.025,.032,7)
	m._tube(glow,ridge,tip,.032,.003,7)

# The core sits on the exposed left side of the receiver. Both its rotating
# mounting and crystal are local to the bearing and animate as a single draw.
func _core(rig: Node3D, key: String, p: Vector3, size: float, trim: int, glow: int, jewel: int) -> void:
	m._tube(DARK,X*.1,-X*.03,.49,.465,16)
	m._tube(trim,-X*.023,-X*.107,.458,.404,16)
	m._tube(ONYX,-X*.108,-X*.137,.381,.37,20)
	m._tube(glow,-X*.14,-X*.144,.319,.316,16)
	m._tube(DARK,-X*.146,-X*.163,.264,.263,16)
	for i in 6:
		var radial := Y.rotated(X,TAU*i/6)
		var tangent := X.cross(radial)
		var a := radial*.421-X*.122
		var b := radial*.336-X*.179+tangent*.138
		m._tube(trim,a,b,.046,.022,6)
		if i%2==0:
			m._tube(glow,a-X*.05,a-X*.058,.025,.021,8)
	_crystal(jewel,-X*.131,-X*.439,.23)
	var core: MeshInstance3D = m._commit(rig)
	core.position = p
	core.scale = Vector3.ONE*size
	parts[key+"_core"] = core

func _breech(rig: Node3D, key: String, trim: int, lacquer: int, glow: int) -> void:
	m._panel(ONYX,.786,[-2.55,-.74,-1.42,-.74,-1.467,-1.552,-1.766,-2.919,-2.913,-2.693,-2.63,-1.498],.062)
	m._panel(lacquer,.837,[-2.383,-.92,-1.537,-.92,-1.619,-1.66,-1.857,-2.741,-2.75,-2.574,-2.5,-1.634],.063)
	for i in 3:
		var z := -2.262+i*.224
		m._panel(DARK,.043,[z,-1.068,z+.122,-1.068,z-.188,-2.513,z-.286,-2.43],.012,-.422)
		m._panel(glow,.024,[z+.019,-1.08,z+.064,-1.08,z-.142,-1.996,z-.18,-1.996],0,-.451)
	m._panel(trim,.864,[-2.938,-2.559,-1.708,-2.777,-1.788,-2.918,-2.956,-2.768],.041)
	parts[key+"_mag"] = m._commit(rig)
	m._grip()
	parts[key+"_arm"] = m._commit(rig)

func _furniture(cold: bool) -> void:
	var trim := WHITE if cold else GOLD
	var shell := BLUE if cold else SCARLET
	var glow := CYAN if cold else LAVA
	m._panel(ONYX,.632,[-.135,-.536,.291,-2.315,1.187,-2.285,.743,-.384],.071)
	m._panel(shell,.675,[.004,-.739,.382,-2.127,1.026,-2.119,.614,-.656],.044)
	m._panel(ONYX,.705,[.197,-.823,.501,-1.993,.894,-1.986,.557,-.794],.022)
	for i in 4:
		m._slash(trim,-.357,-1.91+i*.21,.556-i*.061,.235,.072,.202)
	m._box(trim,0,-2.264,.718,.674,.174,1.022,.041)
	m._panel(DARK,.308,[-1.236,-.624,-.996,-1.236,.217,-1.236,.166,-1.117,-.912,-1.117,-1.079,-.643],.036)
	m._panel(trim,.148,[-.784,-.574,-.591,-.946,-.679,-1.021,-.492,-1.022,-.487,-.843,-.55,-.592],.029)
	var end := 4.137 if cold else 4.398
	var w := 1.32 if cold else 1.179
	m._box(ONYX,0,-.211,end,w,1.443,.292,.088)
	m._box(trim,0,-.218,end-.169,w+.019,1.403,.103,.035)
	m._panel(ONYX,w,[1.497,-.312,2.241,.298,end-.181,.239,end-.181,-.574,2.814,-.342],.033)
	m._panel(shell,w+.03,[1.701,-.298,2.273,.193,end-.264,.146,end-.264,-.381,3.548,-.348,2.742,-.149],.028)
	m._panel(trim,w+.067,[2.073,-.168,2.561,.087,3.627,.029,2.955,-.047,2.761,-.18],.025)
	for i in 3:
		m._slash(glow,-w*.5-.026,-.281,3.093+i*.215,.211,.083,.217)
	# Chamfered cheek rest and the luminous chain of directional inlays.
	m._box(ONYX,0,.536,2.601,.858,.154,1.732,.047)
	m._box(shell,0,.602,2.612,.742,.063,1.528,.028)
	for i in 5:
		m._extrude(trim if i%2==0 else glow,Y*.641+Z*(1.982+i*.272),X,Z,Y,.026,[-.255,.116,0,-.042,.255,.116,.255,.194,0,.043,-.255,.194],.006)
	for s:float in [-1,1]:
		m._tube(trim,Vector3(s*.47,.523,1.772),Vector3(s*.469,.438,3.83),.057,.042,8)

func _ember(rig: Node3D) -> void:
	# The leading fins open around a narrow heat jacket and guard post.
	m._barrel(DARK,-7.82,-5.27,.174)
	m._barrel(GOLD,-7.681,-6.672,.273)
	m._barrel(ONYX,-7.712,-6.846,.282)
	m._barrel(BRASS,-7.787,-7.613,.314)
	m._barrel(LAVA,-7.004,-6.834,.309)
	m._barrel(ONYX,-6.663,-6.006,.244)
	for i in 5:
		var radial := Y.rotated(Z,TAU*i/5)
		m._tube(GOLD,radial*.314-Z*7.78,radial*.293-Z*7.021,.017,.082,6)
		m._tube(LAVA,radial*.262-Z*7.451,radial*.269-Z*7.049,.05,.047,6)
	for i in 4:
		m._barrel(BRASS,-6.67+i*.171,-6.598+i*.171,.314-i*.014)
	m._panel(ONYX,.862,[-6.118,.366,-5.622,-.441,-4.86,-.536,-2.84,-.531,-2.082,-.792,-1.298,-.761,-.938,-.527,1.653,-.498,1.605,.433,-4.988,.481],.078)
	m._panel(SCARLET,.924,[-6.135,.171,-5.811,-.282,-5.123,-.472,-4.021,-.201,-3.014,.456,-4.827,.532,-5.762,.426],.045)
	m._panel(GOLD,.961,[-6.237,.362,-5.406,.219,-4.587,.332,-4.077,.552,-5.141,.523],.022)
	m._panel(WINE,.971,[-5.393,.168,-4.157,.226,-3.202,.487,-2.483,.228,-3.046,-.395,-4.032,-.462],.051)
	m._box(DARK,0,.513,-3.961,.437,.143,3.37,.031)
	for i in 11:
		m._box(GUN,0,.592,-5.512+i*.28,.516,.128,.17,.029)
	for s:float in [-1,1]:
		for i in 5:
			_feather(SCARLET,GOLD,LAVA,s,-5.677+i*.431,.063+i*.026,.461,1.054,.358+i*.017,.367)
		m._tube(BRASS,Vector3(s*.214,.489,-5.61),Vector3(s*.289,.996,-5.683),.119,.061,9)
		_crystal(RUBY,Vector3(s*.285,.93,-5.674),Vector3(s*.39,1.291,-5.85),.071)
	m._box(ONYX,0,.817,-5.631,.108,.433,.185)
	m._box(FIRE,0,1.006,-5.532,.07,.088,.016,.007)
	# Recessed gold spine flanked by red overlapping wings.
	m._panel(WINE,1.016,[-3.166,.033,-2.644,-.762,-1.549,-.932,-.368,-.564,.379,-.232,.288,.531,-2.334,.618],.071)
	m._panel(GOLD,1.09,[-3.229,.418,-2.619,-.612,-2.103,-.908,-1.104,-.754,-1.443,-.543,-2.236,-.401,-2.729,.37],.042)
	m._panel(SCARLET,1.122,[-2.81,.255,-2.522,-.341,-2.23,-.541,-1.493,-.526,-.721,-.118,-.028,.389,-1.26,.492],.059)
	m._panel(ONYX,1.051,[-1.511,-.375,-.762,-.679,.953,-.509,1.802,.309,1.171,.713,-.516,.543],.066)
	m._panel(BRASS,1.108,[.201,-.594,1.039,-.461,1.759,.312,2.744,.467,2.944,-.292,1.398,-.761],.046)
	m._panel(SCARLET,1.092,[1.042,-.498,1.642,.451,2.053,.561,4.396,.248,4.461,-.684],.08)
	_furniture(false)
	m._panel(ONYX,.997,[-5.271,-.116,-4.663,-.345,-3.251,-.306,-3.729,.009],.036)
	for i in 5:
		m._slash(LAVA,-.503,-.281,-4.631+i*.217,.171,.107,.143)
	m._box(DARK,0,.549,-.481,.782,.171,3.841,.047)
	m._box(BRASS,0,.671,-.537,.472,.103,3.51,.045)
	m._box(FIRE,0,.738,-.531,.115,.055,3.266,.014)
	for i in 8:
		var z := -2.243+i*.439
		m._box(ONYX,0,.759,z,.543,.064,.087,.021)
		m._box(GOLD,0,.798,z,.291,.037,.042,.009)
	for s:float in [-1,1]:
		for i in 5:
			_feather(SCARLET if i%2 else WINE,GOLD,FIRE,s,-1.912+i*.512,-.019+i*.035,.546,1.392,.476+i*.109,.634)
		for i in 3:
			_feather(SCARLET,GOLD,LAVA,s,-2.931+i*.261,-.279,.568,1.173,.732+i*.133,.423)
		m._tube(GOLD,Vector3(s*.318,.664,-.48),Vector3(s*.203,.996,-.323),.114,.057,8)
		m._tube(FIRE,Vector3(s*.212,.997,-.292),Vector3(s*.207,1.008,-.207),.039,.037,10)
		_crystal(RUBY,Vector3(s*.373,.595,-.389),Vector3(s*.662,1.398,.032),.139)
		_feather(SCARLET,GOLD,LAVA,s,-.672,.403,.373,.746,.973,.367)
	m._commit(rig)
	_core(rig,"ember",Vector3(-.657,-.087,-1.267),1.034,GOLD,FIRE,RUBY)
	_breech(rig,"ember",GOLD,SCARLET,LAVA)
	m._flash("ember",rig,-Z*7.83)

func _frost(rig: Node3D) -> void:
	# Six separate vented barrels spin together inside a silver cooling shroud.
	for i in 6:
		var n := X.rotated(Z,i*TAU/6)
		m._tube(GUN,n*.314-Z*8.008,n*.314-Z*5.361,.121,-1,12)
		m._tube(TITANIUM,n*.314-Z*8.035,n*.314-Z*7.72,.144,-1,12)
		m._tube(CYAN,n*.314-Z*7.633,n*.314-Z*7.553,.142,-1,12)
		m._tube(WHITE,n*.32-Z*7.197,n*.32-Z*6.276,.138,-1,8)
	for z:float in [-7.36,-6.67,-6.094]:
		m._barrel(INDIGO,z-.103,z+.121,.494)
		m._barrel(CYAN,z-.054,z+.049,.508)
	parts.frost_rotor = m._commit(rig)
	m._barrel(ONYX,-5.926,-4.862,.579)
	m._barrel(WHITE,-5.99,-5.687,.622)
	m._barrel(BLUE,-5.67,-5.281,.621)
	m._barrel(CYAN,-5.541,-5.409,.63)
	m._panel(INDIGO,1.011,[-5.444,.424,-5.183,-.501,-3.239,-.519,-2.471,-.882,-.883,-.854,-.711,-.577,1.692,-.471,1.592,.466,-3.191,.541],.078)
	m._panel(WHITE,1.091,[-5.194,.417,-5.067,-.424,-3.732,-.451,-3.193,.186,-3.039,.53],.065)
	for i in 4:
		m._slash(INDIGO,-.548,-.264,-4.986+i*.278,.572,.129,.212)
		m._slash(CYAN,-.558,-.19,-4.95+i*.278,.378,.041,.141)
	m._panel(TITANIUM,1.179,[-3.674,.447,-3.298,-.448,-2.991,-.328,-2.247,.411,-1.968,.684,-3.186,.628],.055)
	m._panel(BLUE,1.21,[-3.256,-.488,-2.947,-.723,-1.154,-.723,-.398,-.114,-.369,.541,-2.491,.519],.063)
	m._panel(WHITE,1.258,[-3.257,-.392,-2.927,-.722,-1.102,-.731,-.497,-.258,-.562,-.094,-1.188,-.382,-2.659,-.412,-3.107,-.246],.042)
	m._panel(ONYX,1.224,[-1.424,-.148,-.867,-.611,.854,-.62,1.463,.212,1.218,.669,-.671,.623],.083)
	m._panel(WHITE,1.232,[.748,-.541,1.64,-.75,4.153,-.959,4.168,.416,1.412,.576],.066)
	m._panel(INDIGO,1.286,[1.699,-.513,3.927,-.811,3.998,.316,2.137,.398],.054)
	_furniture(true)
	m._box(DARK,0,.598,-1.933,.779,.222,6.044,.064)
	m._box(CYAN,0,.717,-1.098,.478,.067,3.912,.031)
	for i in 10:
		var z := -4.711+i*.518
		m._box(INDIGO,0,.756,z,.696,.113,.214,.029)
		m._box(TITANIUM,0,.826,z,.578,.057,.157,.015)
	for s:float in [-1,1]:
		for i in 4:
			_crystal(GLACIER,Vector3(s*.41,.559,-5.37+i*.635),Vector3(s*(.633+i*.057),1.167+i*.067,-5.673+i*.555),.185)
			m._tube(WHITE,Vector3(s*.448,.397,-5.442+i*.621),Vector3(s*.507,.654,-5.363+i*.627),.172,.216,8)
		for i in 5:
			var z := -2.347+i*.672
			_feather(BLUE,WHITE,CYAN,s,z,-.227,.605,1.014,.832,.751)
			_crystal(GLACIER,Vector3(s*.616,.329,z+.413),Vector3(s*.783,.796+i*.101,z+.791),.208)
	# Hexagonal open collimator in a silver lattice.
	for i in 3:
		var off: float = [-.64,-.453,-.212][i]
		var w := .139 if i==1 else .103
		var col := WHITE if i==1 else INDIGO
		for j in 6:
			var a := X.rotated(Z,TAU*j/6)
			var b := X.rotated(Z,TAU*(j+1)/6)
			m._tube(col,Y*1.331+Z*off+a*.577,Y*1.331+Z*off+b*.577,w,-1,8)
		m._box(GUN,0,.84,off,.913,.192,.291,.039)
	for s:float in [-1,1]:
		m._tube(CYAN,Vector3(s*.526,1.32,-.197),Vector3(s*.526,1.32,-.109),.041,-1,8)
		m._tube(WHITE,Vector3(s*.583,.697,-.42),Vector3(s*.627,1.34,-.42),.113,.097,8)
		_crystal(GLACIER,Vector3(s*.496,.767,-.524),Vector3(s*.944,1.82,-.811),.116)
	m._box(CYAN,0,.918,-.025,.23,.038,.021,.006)
	m._box(ICE,0,1.331,-.398,.034,.034,.014,.006)
	m._commit(rig)
	m._box(CYAN,0,1.331,-.459,.93,.783,.003,0)
	m._commit(rig,.118)
	_core(rig,"frost",Vector3(-.741,.017,-.766),1.163,WHITE,CYAN,GLACIER)
	var c := Vector3(0,-1.349,-2.102)
	m._tube(INDIGO,c-X*.792,c+X*.713,1.039,1.023,24)
	m._tube(TITANIUM,c-X*.817,c-X*.783,.942,-1,20)
	m._tube(ONYX,c-X*.834,c-X*.803,.798,-1,20)
	m._tube(CYAN,c-X*.851,c-X*.839,.673,-1,18)
	m._tube(BLUE,c-X*.871,c-X*.849,.603,-1,16)
	m._tube(WHITE,c-X*.889,c-X*.864,.229,-1,12)
	for i in 6:
		var n := Y.rotated(X,i*TAU/6)
		var side := X.cross(n)
		m._tube(WHITE,c-X*.878+n*.187,c-X*.878+n*.568,.037,.013,6)
		m._tube(GUN,c-X*.881+n*.728,c-X*.897+n*.728,.049,.037,8)
		for s:float in [-1,1]:
			m._tube(CYAN,c-X*.881+n*.313,c-X*.881+n*.45+side*.127*s,.018,.011,6)
	_crystal(GLACIER,c-X*.873,c-X*1.031,.161)
	parts.frost_mag = m._commit(rig)
	m._grip()
	parts.frost_arm = m._commit(rig)
	m._flash("frost",rig,-Z*8.097)

func _comet(rig: Node3D) -> void:
	m._panel(ONYX,.694,[-3.443,-.012,-3.257,-.414,-2.849,-.676,-1.784,-.674,-1.382,-.339,.477,-.316,.649,.021],.054)
	m._panel(OBSIDIAN,.615,[-.811,-.215,-.259,-2.34,.703,-2.34,.199,-.267],.065)
	m._panel(GOLD,.715,[-3.31,-.241,-2.983,-.61,-1.839,-.61,-1.451,-.271,-2.068,-.403,-2.952,-.371],.024)
	m._panel(BRASS,.271,[-1.665,-.296,-1.404,-1.24,-.291,-1.24,-.253,-1.112,-1.317,-1.032,-1.561,-.356],.021)
	m._panel(GOLD,.14,[-1.293,-.266,-1.144,-.654,-1.16,-.862,-.987,-.724,-1.023,-.298],.024)
	m._panel(VIOLET,.651,[-.631,-.491,-.223,-2.112,.532,-2.145,.081,-.474],.042)
	m._panel(ONYX,.681,[-.488,-.612,-.135,-2.029,.394,-2.032,.028,-.676],.027)
	m._panel(GOLD,.695,[-.363,-.971,-.093,-1.944,.209,-1.594,.067,-1.673,.016,-.859,-.198,-1.331],.008)
	m._bolt(-.339,-.654,-.314,.088)
	m._barrel(ONYX,-3.998,-1.413,.309,.301)
	m._barrel(GOLD,-3.77,-3.507,.398,.301)
	m._barrel(PLASMA,-3.616,-3.529,.407,.301)
	for i in 4:
		var axis := X.rotated(Z,TAU*i/4)
		m._tube(WHITE,Y*.301+axis*.307-Z*4.163,Y*.301+axis*.307-Z*3.74,.044,.119,8)
	m._fist(-1.272,-.02)
	m._commit(rig)
	m._panel(VIOLET,.907,[-3.514,.031,-3.318,.792,-2.44,.903,-1.334,.833,.413,.739,.638,.491,.617,.018],.076)
	m._panel(OBSIDIAN,.947,[-3.318,.524,-2.349,.237,-.896,.121,.171,.521,.439,.738,-1.698,.794],.054)
	m._panel(GOLD,.964,[-3.548,.219,-3.356,.556,-2.738,.798,-1.987,.81,-2.697,.664,-3.019,.388,-2.583,.265,-1.944,.338,-2.234,.141,-3.232,.076],.027)
	m._box(ONYX,0,.82,-1.471,.557,.192,3.361,.044)
	m._box(PLASMA,0,.918,-1.618,.107,.046,2.884,.017)
	for s:float in [-1,1]:
		for i in 3:
			_feather(VIOLET,GOLD,PLASMA,s,-2.408+i*.627,.13,.441,1.353,.581,.498)
		_crystal(NEBULA,Vector3(s*.285,.64,-.49),Vector3(s*.548,1.221,.501),.158)
		m._box(GOLD,s*.227,.965,.12,.172,.225,.338,.039)
		m._box(PLASMA,s*.219,1.028,.307,.084,.081,.034,.009)
	m._box(ONYX,0,.978,-2.982,.101,.194,.224)
	m._box(FIRE,0,1.032,-2.851,.042,.064,.024,.006)
	m._box(GOLD,0,.381,.633,.611,.409,.127,.047)
	m._box(OBSIDIAN,0,.377,.692,.489,.314,.09,.039)
	for i in 3:
		m._slash(GOLD,-.485,.167,-.384+i*.163,.226,.061,.142)
	_crystal(NEBULA,Vector3(0,.391,.713),Vector3(0,.391,.911),.153)
	parts.comet_slide = m._commit(rig)
	_core(rig,"comet",Vector3(-.529,.387,-1.653),.766,GOLD,PLASMA,NEBULA)
	m._box(ONYX,0,-2.342,.147,.762,.278,1.049,.053)
	m._box(GOLD,0,-2.441,.147,.768,.092,1.052,.023)
	m._box(PLASMA,0,-2.512,.147,.679,.066,.916,.019)
	parts.comet_mag = m._commit(rig)
	m._flash("comet",rig,Vector3(0,.307,-4.142))

func _thunder(rig: Node3D) -> void:
	# An asymmetrical flared saber, layered edge and double lightning fuller.
	m._panel(ONYX,.208,[-.457,.074,-.591,3.782,-.381,5.096,.419,6.812,.518,4.217,.462,.108],.061)
	m._panel(WHITE,.217,[-.626,.074,-.776,3.78,-.568,5.141,.419,6.812,-.313,4.917,-.416,3.721,-.378,.072],.022)
	m._panel(BOLT,.224,[-.627,.096,-.794,3.785,-.579,5.159,.419,6.812,-.454,5.031,-.64,3.764,-.517,.133],.009)
	m._panel(SCARLET,.243,[-.401,.243,-.477,3.726,-.302,4.943,.419,6.812,.252,4.409,.376,.644,.203,.216],.047)
	m._panel(WINE,.253,[-.302,.684,-.183,2.826,-.421,2.63,-.239,4.532,.384,6.484,.016,4.126,.261,4.275,.104,2.033,.296,1.264],.02)
	m._panel(FIRE,.276,[-.183,.873,-.046,2.612,-.361,2.829,-.184,4.077,.339,6.268,-.069,3.825,.087,3.953,-.167,2.929,.103,2.679],.011)
	m._panel(GOLD,.283,[.014,.489,.253,1.645,.238,3.288,.426,4.871,.559,3.771,.432,1.056],.021)
	for s:float in [-1,1]:
		for i in 4:
			m._panel(BRASS,.038,[.213,.586+i*.402,.341,1.062+i*.402,.577,1.393+i*.399,.392,.481+i*.402],.015,s*.158)
		m._panel(GOLD,.085,[-.825,.247,-.311,.007,.312,.213,.589,.988,.389,.756,.291,.391,-.419,.488],.025,s*.156)
		m._panel(SCARLET,.087,[-.423,.32,-.207,.576,-.152,1.439,.117,.863,.423,.342],.024,s*.195)
	m._panel(BRASS,.49,[-1.06,.584,-.593,.022,-.092,-.177,.736,.067,1.291,.776,.601,.44,-.523,.387],.048)
	m._panel(ONYX,.511,[-.982,.534,-.422,.089,.425,.07,1.014,.557,.441,.349,-.601,.381],.022)
	for s:float in [-1,1]:
		m._tube(GOLD,Vector3(.164*s,.115,.753),Vector3(.172*s,.751,1.272),.066,.037,8)
	m._tube(WINE,Vector3(0,.121,.818),Vector3(0,.722,1.268),.109,.137,8)
	m._tube(FIRE,Vector3(0,.08,.873),Vector3(0,.687,1.372),.021,.031,8)
	_crystal(RUBY,Vector3(0,.692,1.258),Vector3(0,1.083,1.407),.153)
	m._tube(GOLD,Vector3(-.233,.394,0),Vector3(-.283,.394,0),.296,.27,8)
	m._tube(GOLD,-Y*.036,-Y*2.323,.277,.308,14)
	for i in 9:
		m._tube(ONYX,-Y*(.186+i*.216),-Y*(.36+i*.216),.342,.287,12)
	m._tube(SCARLET,-Y*1.859,-Y*2.282,.363,.291,14)
	_crystal(RUBY,-Y*2.135,-Y*2.867,.261)
	_crystal(RUBY,Vector3(-.241,.398,0),Vector3(-.542,.399,0),.217)
	m._fist(-.903,0)
	parts.thunder_hand = m._commit(rig)
	m._sleeve(O,Y*3.6)
	parts.thunder_arm = m._commit(rig)
	m._free_hand()
	parts.thunder_left = m._commit(rig)

func _grenade(rig: Node3D) -> void:
	# Ribbed field canister. Split the glove, wrist, and shell so the hand
	# continues its follow-through after the projectile has left the view.
	m._tube(0x424637,-Y*.646,Y*.404,.511,.556,16)
	m._tube(0x545642,Y*.399,Y*.686,.556,.349,16)
	m._tube(ONYX,-Y*.656,-Y*.742,.512,.388,16)
	m._tube(0x344034,Y*.24,Y*.406,.562,.577,16)
	m._tube(0xDDB85B,Y*.252,Y*.373,.572,.578,16)
	for i in 11:
		var axis := X.rotated(Y,TAU*i/11)
		m._tube(0x373B2F,axis*.501-Y*.59,axis*.54+Y*.152,.048,.042,8)
	for i in 3:
		m._tube(0x292B24,Y*(-.561+i*.224),Y*(-.515+i*.224),.548+i*.014,-1,16)
	m._tube(GUN,Y*.676,Y*.773,.329,.312,14)
	m._tube(BLACK_METAL,Y*.754,Y*.838,.275,.216,12)
	m._box(IRON,0,.896,.053,.397,.21,.404,.035)
	m._panel(0x838575,.216,[-.181,1.023,.417,1.023,.697,.791,.82,-.18,.706,-.214,.584,.733,.352,.902,-.182,.903],.024,.116)
	m._tube(GUN,Vector3(-.287,.933,-.051),Vector3(.282,.933,-.051),.078,-1,12)
	var center := Vector3(-.314,.861,-.307)
	for i in 16:
		m._tube(STEEL,center+Y.rotated(X,i*TAU/16)*.262,center+Y.rotated(X,(i+1)*TAU/16)*.262,.025,-1,6)
	m._box(0xB03922,-.194,.909,-.233,.106,.119,.152,.021)
	parts.shell = m._commit(rig)
	_throw_hand(rig)

func _throw_hand(rig:Node3D):
	m._fist(-.236,0)
	parts.fist = m._commit(rig)
	m._tube(0x212120,Vector3(.381,-.689,.712),Vector3(.071,-.251,-.236),.395,.494,12)
	for i in 4:
		var a := Vector3(-.27+i*.194,-.079,-.213)
		var b := a+Vector3(-.151+i*.094,.393,-.588+absf(i-1.5)*.13)
		m._tube(0x403B32,a,b,.148,.117,10)
		m._tube(0x192128,b,b+Vector3(-.083+i*.061,.078,-.493),.118,.086,10)
	m._tube(0x403B32,Vector3(-.204,-.163,.013),Vector3(-.727,.292,-.211),.192,.142,10)
	parts.palm = m._commit(rig)
	m._sleeve(O,Y*3.6)
	parts.throw_arm = m._commit(rig)

const BLACK_METAL := 0x17171A
const STEEL := 0x9EA9AE
const IRON := 0x454546

func _jade(rig: Node3D) -> void:
	# Twin gold struts frame a floating upper slide. Rows of emerald
	# louvers are staggered on the flank and across the back of the gun.
	m._panel(PINE,.751,[-3.287,.026,-3.188,-.436,-1.731,-.435,-1.376,-.293,.496,-.304,.742,.171],.061)
	m._panel(ONYX,.654,[-.865,-.233,-.692,-.736,-.327,-2.281,.729,-2.324,.361,-.447,.474,-.136],.078)
	m._panel(GOLD,.762,[-1.76,-.391,-1.47,-1.063,-.379,-1.083,-.397,-.982,-1.339,-.94,-1.613,-.311],.029)
	m._panel(TITANIUM,.182,[-1.239,-.26,-1.137,-.51,-.989,-.683,-1.068,-.812,-.921,-.733,-.983,-.477,-1.053,-.251],.035)
	m._panel(GREEN,.681,[-.673,-.462,-.508,-1.011,-.225,-2.127,.574,-2.116,.263,-.647,.064,-.391],.048)
	m._panel(PINE,.711,[-.478,-.548,-.132,-1.928,.461,-2.028,.178,-.745],.041)
	for i in 5:
		m._slash(GOLD,-.363,-1.945+i*.193,.007-i*.048,.368,.053,.32)
	m._panel(GOLD,.803,[-3.389,-.108,-3.178,-.422,-2.711,-.477,-2.129,-.148,-2.585,-.247],.031)
	for i in 4:
		m._box(ONYX,0,-.428,-2.687+i*.238,.629,.174,.134,.026)
	m._fist(-1.269,-.015)
	m._commit(rig)
	m._barrel(DARK,-3.831,-2.51,.279,.346)
	m._barrel(GOLD,-3.787,-3.432,.332,.346)
	m._barrel(MINT,-3.56,-3.41,.338,.346)
	m._panel(GREEN,.877,[-3.494,.083,-3.439,.513,-2.972,.892,.218,.921,.631,.527,.736,.055],.093)
	m._panel(PINE,.961,[-3.21,.124,-3.003,.721,-2.48,.892,-1.198,.796,-.86,.368,.389,.653,.6,.483,.693,.112],.059)
	m._panel(GOLD,.987,[-3.661,.045,-3.428,.637,-3.05,.822,-3.191,.49,-3.052,.236,-2.526,.046,-1.677,.003,-1.258,.122,-1.554,-.091,-2.802,-.12],.041)
	m._panel(ONYX,1.008,[-2.149,.289,-1.74,.741,-.792,.726,-1.119,.29],.032)
	for i in 4:
		m._slash(MINT,-.512,.327,-2.071+i*.221,.337,.106,.236)
		m._slash(GOLD,-.518,.303,-2.163+i*.221,.423,.052,.303)
	m._panel(GOLD,1.034,[-2.692,.683,-2.389,.941,-.277,.947,.225,.813,-1.631,.746,-2.222,.578],.033)
	m._panel(GOLD,1.012,[-1.402,.039,-.73,.62,-.219,.683,-.571,.481,.187,.492,-.113,.313,.533,.372,.432,.137],.028)
	m._panel(GREEN,1.028,[-1.118,.101,-.723,.438,-.334,.518,-.518,.319,-.129,.292,-.227,.173],.017)
	for i in 3:
		m._box(PINE,0,.913,-2.879+i*.368,.623,.115,.306,.033)
		m._box(MINT,0,.97,-2.881+i*.368,.317,.028,.083,.008)
	m._box(PINE,0,.914,-.593,.677,.116,1.683,.032)
	for s:float in [-1,1]:
		m._tube(GOLD,Vector3(s*.419,.907,-2.57),Vector3(s*.418,.929,-.226),.047,.038,8)
		m._tube(MINT,Vector3(s*.254,.944,-1.589),Vector3(s*.249,.947,-.11),.028,-1,8)
		m._box(PINE,s*.241,1.011,.151,.211,.329,.38,.041)
		m._box(GOLD,s*.246,1.113,.277,.215,.138,.25,.029)
		m._box(MINT,s*.202,1.127,.411,.093,.07,.033,.009)
	m._box(ONYX,0,1.012,-2.953,.141,.262,.239,.017)
	m._box(ICE,0,1.126,-2.825,.056,.061,.031,.009)
	m._box(GOLD,0,.424,.661,.794,.671,.212,.082)
	m._box(PINE,0,.423,.778,.676,.551,.133,.065)
	for i in 3:
		for s:float in [-1,1]:
			m._tube(MINT if i==1 else GOLD,Vector3(0,.337+i*.128,.851),Vector3(s*.233,.233+i*.128,.852),.022,-1,6)
	parts.jade_slide = m._commit(rig)
	_core(rig,"jade",Vector3(-.492,.407,-2.613),.93,GOLD,MINT,JADE)
	m._box(PINE,0,-2.338,.188,.764,.271,1.155,.052)
	m._box(GOLD,0,-2.44,.189,.791,.131,1.179,.031)
	m._box(MINT,0,-2.524,.192,.721,.054,.884,.021)
	parts.jade_mag = m._commit(rig)
	m._flash("jade",rig,Vector3(0,.332,-3.859))

func _axe(rig: Node3D) -> void:
	# Twin crescent blades share one socket, with a bright polished cutting
	# bevel, smaller counter-bevel and a recessed blue ice channel.
	m._tube(INDIGO,-Y*2.483,Y*4.467,.269,.225,14)
	m._tube(TITANIUM,-Y*2.622,-Y*2.214,.362,.314,12)
	m._tube(CYAN,-Y*2.451,-Y*2.353,.369,-1,12)
	for i in 12:
		m._tube(ONYX,Y*(-2.198+i*.224),Y*(-2.012+i*.224),.296,.322,14)
	for i in 3:
		m._tube(WHITE,Y*(.524+i*.708),Y*(.814+i*.708),.34,.275,10)
		m._tube(CYAN,Y*(.812+i*.708),Y*(.908+i*.708),.288,.254,10)
		m._tube(BLUE,Y*(.913+i*.708),Y*(1.237+i*.708),.276,.332,10)
	m._tube(TITANIUM,Y*2.587,Y*3.904,.426,.317,10)
	m._tube(INDIGO,Y*4.39,Y*4.94,.433,.401,10)
	m._tube(WHITE,Y*4.966,Y*5.117,.429,.335,10)
	_crystal(GLACIER,Y*5.014,Y*5.749,.319)
	for s:float in [-1,1]:
		m._panel(WHITE,.216,[.04,3.367,.773*s,3.114,1.224*s,2.784,1.561*s,2.102,1.927*s,2.723,2.119*s,3.618,2.058*s,4.518,1.892*s,5.128,1.625*s,5.659,1.324*s,5.139,.705*s,4.72,.04,4.609],.038)
		m._panel(CYAN,.228,[1.601*s,2.328,1.86*s,2.813,2.029*s,3.681,1.981*s,4.437,1.85*s,5.039,1.612*s,5.522,1.719*s,4.786,1.799*s,4.028,1.732*s,3.289],.007)
		m._panel(INDIGO,.315,[.083*s,3.449,.776*s,3.264,1.278*s,2.931,1.607*s,2.456,1.854*s,3.254,1.938*s,3.834,1.836*s,4.468,1.606*s,5.348,1.302*s,4.941,.706*s,4.596,.083*s,4.509],.053)
		m._panel(BLUE,.343,[.242*s,3.734,1.021*s,3.236,1.557*s,2.873,1.695*s,3.491,1.659*s,4.427,1.538*s,4.94,1.18*s,4.626,.241*s,4.179],.032)
		m._panel(ICE,.352,[.624*s,3.794,1.113*s,3.407,1.412*s,3.253,1.039*s,3.772,1.385*s,3.629,.978*s,4.011,1.564*s,4.594,.661*s,4.029],.014)
		m._panel(TITANIUM,.424,[.165*s,3.312,.406*s,3.198,1.202*s,3.803,.663*s,4.484,.182*s,4.739,.658*s,3.792],.029)
		m._panel(INDIGO,.471,[.014,3.329,.617*s,3.47,1.035*s,3.847,.451*s,4.367,.013,4.461],.056)
		for i in 3:
			var y := 3.428+i*.39
			m._tube(WHITE,Vector3(.199*s,y,.061),Vector3(.426*s,y+.156,.398),.045,.022,8)
	m._tube(TITANIUM,Vector3(.28,3.87,0),Vector3(-.291,3.87,0),.724,.647,8)
	m._tube(INDIGO,Vector3(-.285,3.87,0),Vector3(-.326,3.87,0),.519,.493,8)
	m._tube(CYAN,Vector3(-.317,3.87,0),Vector3(-.353,3.87,0),.404,.393,8)
	_crystal(GLACIER,Vector3(-.321,3.87,0),Vector3(-.874,3.87,0),.337,8)
	m._fist(-.903,0)
	parts.axe_hand = m._commit(rig)
	m._sleeve(O,Y*3.6)
	parts.axe_arm = m._commit(rig)
	m._free_hand()
	parts.axe_left = m._commit(rig)
