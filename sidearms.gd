extends "res://workbench.gd"

# Barrel length, slide height, slide width, forward taper, grip and grooves.
const SLIDES={
	"usp":[3.16,.637,.73,.23,1.087,6],
	"glock":[2.735,.59,.703,.077,1.09,5],
	"eagle":[4.061,.816,.864,.46,1.18,5],
	"beretta":[3.381,.628,.693,.244,1.08,8],
	"qsz":[2.974,.611,.71,.29,1.087,7],
	"cz":[3.209,.589,.691,.23,1.12,6],
	"colt":[3.483,.591,.716,.148,1.04,8],
	"px":[2.818,.666,.742,.391,1.019,6],
	"match":[3.65,.719,.796,.291,1.17,5]}
const PDW={"uzi":[-3.373,.893],"mac":[-2.715,.79],"fmg":[-3.783,.849],"maul":[-4.26,.869]}

func build():
	data.height=.928
	if form in SLIDES: _auto(SLIDES[form])
	elif form in PDW: _compact(PDW[form])
	elif form in ["m500","python"]: _revolver()
	elif form in ["sawn","flint","broom"]: _vintage()
	else: _launcher()
	if spec.sight=="dual": dual()
	fire_point()

func _sights(front:float,y:float,rear=.152):
	for s in [-1.,1.]:
		m._box(DARK,.196*s,y+.094,rear,.179,.215,.295,.022)
		m._box(trim,.172*s,y+.116,rear+.155,.061,.058,.021,.011)
	m._box(MATTE,0,y+.074,front,.088,.19,.187,.019)
	m._box(0xfffa3a,0,y+.128,front+.098,.044,.054,.019,.003)
	data.height=y+.213

func _box_mag(z:float,length:float,w:float):
	m._panel(GUN,.548,[z-.341,-.741,z-.056,-length,z+w,-length,z+w-.272,-.731],.041)
	m._box(MATTE,0,-length,z+w*.492,.784,.211,w+.385,.05)
	m._box(trim,0,-length+.073,z+w*.486,.796,.054,w+.371,.014)
	part("mag")

func _auto(shape):
	var tip=-shape[0]
	var y=shape[1]
	var w=shape[2]
	var xf=shape[3]
	var is_open=form=="beretta"
	var b=0.683
	grip(-.236,shape[4],false)
	m._panel(stock if form not in ["colt","beretta"] else body,.689,[tip+.151,-.01,tip+.353,-.339,-1.695,-.528,-1.461,-.337,.464,-.352,.621,-.117,.496,.134,-1.27,.106,-1.625,-.014],.05)
	m._box(MATTE,0,-.069,-1.193,.756,.132,2.622,.03)
	pins(-1.279,-.196,.352,2,.55,.055)
	m._box(DARK,-.363,-.167,-.634,.092,.147,.549,.032)
	m._box(FE,-.421,-.147,-.626,.047,.112,.363,.027)
	if form in ["eagle","usp","qsz","match","glock"]:
		m._box(MATTE,0,-.326,(tip-1.067)*.5,.622,.257,-tip-1.821,.04)
		for i in 5: m._box(body,0,-.465,tip+.584+i*.142,.644,.126,.096,.017)
	if form not in ["glock","usp"]:
		m._panel(MATTE,.194,[.242,-.098,.419,.334,.73,.482,.774,.365,.519,.198,.593,.018],.024)
	var bx=tip-.126
	m._barrel(GUN,bx,-1.031,.225,y*.492)
	muzzle(bx,y*.492,.203,"quiet" if "quiet" in [spec.tune,spec.effect] else "port")
	if form=="eagle":
		m._panel(body,w,[tip,.013,tip+.217,y-.078,-1.768,y,-1.621,.081],.063)
		m._box(MATTE,0,y,tip+.826,w*.53,.103,1.634,.027)
		for i in 6: m._box(GUN,0,y+.048,tip+.269+i*.187,w*.597,.115,.13,.029)
		for side in [-1.,1.]:
			for i in 3: m._slash(DARK,w*.511*side,.227,tip+.567+i*.162,.347,.093,-.118)
		tip=-1.88
		m._box(trim,0,y+.151,bx+.42,.089,.17,.174,.013)
	m._fist(-1.27,-.098)
	part("receiver")
	_box_mag(-.325,shape[4]*2.122+.113,.639)
	var front=tip+.192
	var slope=xf if not is_open else .45
	m._panel(body,w,[tip,.029,tip,y*.602,tip+slope,y,b-.37,y,b-.175,y-.183,b-.168,.027],.057)
	m._box(MATTE,0,.021,(tip+.434)*.5,w+.017,.07,-tip+.434,.016)
	if is_open:
		m._barrel(GUN,-1.205,tip+.115,.248,.456)
		m._box(body,0,.416,tip+.145,w+.042,.493,.317,.067)
	else:
		m._box(MATTE,0,y,-.867,.478,.088,.833,.017)
		m._box(STEEL,0,y+.039,-.865,.321,.052,.71,.022)
	m._box(DARK,0,y*.449,.488,w*.756,y*.609,.121,.056)
	m._box(GUN,0,y*.435,.558,w*.545,y*.381,.052,.025)
	for side in [-1.,1.]:
		for i in shape[5]:
			m._slash(MATTE,side*w*.508,y*.187,.179-i*.098,y*.607,.048,.108 if form!="glock" else 0.)
		if form in ["cz","px","qsz","usp","match"]:
			for i in 4: m._slash(second,w*.512*side,.144,tip+.24+i*.155,.293,.074,.136)
	if not is_open and form!="eagle": stamp(-1.744,.186,w*.512,.749)
	if form=="match":
		m._box(DARK,0,y*.419,tip+.206,w+.039,y,.784,.066)
		for j in 3: m._box(trim,0,y*.532,tip-.051+j*.175,w+.069,y*.941,.066,.019)
	_sights(front,y)
	if spec.sight=="dot":
		m._box(DARK,0,y+.221,-.771,.637,.238,.992,.041)
		hoop(GUN,Vector3(0,y+.577,-.648),X,Y,.301,.073)
		data.height=y+.577
	part("slide")

func _compact(shape):
	var z=shape[0]
	var w=shape[1]
	var shot=form=="maul"
	var folded=form=="fmg"
	var long=form=="uzi"
	grip(-.516,1.19,false)
	m._panel(stock,w,[z,.462,z+.332,.661,.592,.656,.751,.399,.687,-.314,-.102,-.586,-1.113,-.679,-1.421,-.381,z+.424,-.347,z,-.16],.084)
	m._box(body,0,.286,(z+.632)*.5,w+.076,.644,.627-z,.067)
	m._box(MATTE,0,.013,z+.926,w+.132,.709,1.504,.066)
	for i in 6: m._box(GUN,0,0,z+.371+i*.196,w+.157,.752,.127,.036)
	if long or folded:
		hoop(MATTE,Vector3(0,.894,z+.307),X,Y,.229,.033)
		m._box(GUN,0,.723,-1.13,.376,.165,2.836,.025)
		m._panel(MATTE,.286,[.311,-.247,1.291,-.182,1.332,.096,.724,.136,.728,.276,1.524,.256,1.509,-.393,.307,-.464],.026)
	if folded:
		m._panel(body,.41,[z+.231,.403,z+.641,1.131,.262,1.131,.588,.446,.397,.419,.11,.961,z+.799,.952,z+.464,.405],.036)
		stamp(-1.473,-.222,.46,.822)
	if shot:
		m._barrel(DARK,z-.211,-.951,.447,.271)
		for i in 7: m._barrel(second,z+i*.25,z+i*.25+.076,.473,.271)
		m._barrel(MATTE,z+.238,-.539,.302,-.436)
	muzzle(z,.212,.319 if shot else .194,"port" if shot else "brake")
	pins(-1.226,-.241,w*.53,4,.466,.063)
	_sights(z+.211,.649 if not folded else 1.107)
	m._fist(-1.37,-.33)
	part("receiver")
	m._tube(DARK,Vector3(0,.619,-1.831),Vector3(0,.857,-1.831),.122)
	m._box(MATTE,0,.849,-1.831,.378,.135,.309,.046)
	m._box(DARK,-w*.563,.293,-.466,.041,.22,1.336,.024)
	m._box(FE,-w*.601,.31,-.44,.024,.101,1.209,.021)
	part("slide")
	if shot:
		m._barrel(0xc7a06a,z+.124,-.912,.23,-.412)
		part("mag")
	else: _box_mag(-.575,2.774 if folded else 3.321,.743)

func _revolver():
	var large=form=="m500"
	var z=-4.85 if large else -4.09
	var n=5 if large else 6
	var gauge=.274 if large else .198
	m._panel(body,.821,[-2.35,.096,-2.233,.733,.18,.789,.457,.488,.363,-.53,-.133,-.876,-.506,-.68,-1.115,-.547,-2.201,-.452],.06)
	m._panel(stock,.762,[-.951,-.241,-.27,-.189,.611,-1.416,.788,-2.076,.336,-2.356,-.427,-2.314,-.681,-1.017,-1.157,-.632],.081)
	m._panel(DARK,.28,[-1.74,-.31,-1.715,-.816,-1.446,-1.103,-.739,-1.089,-.389,-.586,-.529,-.389,-.819,-.939,-1.326,-.942,-1.584,-.751,-1.638,-.309],.025)
	m._tube(FE,Vector3(0,-.32,-1.091),Vector3(0,-.897,-1.226),.074,.046)
	m._panel(MATTE,.346,[-.416,.518,.02,.511,.617,1.072,.724,.993,.52,.648,.283,.016,-.195,.127],.033)
	pins(-.395,.166,.42,2,.433,.081)
	pins(-.23,-1.823,.385,1,0.,.112)
	m._barrel(body,z,-1.688,gauge+.071,.397)
	m._panel(body,.515,[z+.034,.34,z+.064,.727,-1.993,.779,-1.886,-.336,z+.293,-.193],.069)
	m._barrel(MATTE,z+.206,-1.909,.201,.012)
	for side in [-1.,1.]:
		for j in 5:
			m._slash(DARK,.272*side,.58,z+.221+j*.267,.127,.154,.037)
	m._box(GUN,0,.743,(z-2.024)*.5,.396,.092,-z-1.865,.018)
	muzzle(z,.397,gauge,"brake" if large else "port")
	_sights(z+.269,.778,-.239)
	m._fist(-1.31,-.126)
	part("receiver")
	# Cylinder local origin coincides with the spindle, including its flutes.
	m._barrel(MATTE,-.64,.57,.59)
	m._barrel(body,-.592,.416,.623)
	for i in n:
		var at=Y.rotated(Z,TAU*i/n)
		var between=Y.rotated(Z,TAU*(i+.5)/n)
		m._tube(GUN,between*.601-Z*.441,between*.601+Z*.242,.079)
		m._tube(0xbd9557,at*.394+Z*.52,at*.394+Z*.61,.141)
		m._tube(FE,at*.394+Z*.597,at*.394+Z*.62,.066)
		m._tube(INK,at*.394-Z*.634,at*.394-Z*.655,.143)
	m._barrel(STEEL,.561,.651,.13)
	var cylinder=part("wheel")
	data.hub=Vector3(0,.099,-1.438)
	data.n=n
	cylinder.position=data.hub

func _vintage():
	var z=-4.42 if form!="sawn" else -4.09
	if form=="broom":
		m._box(body,0,.081,-1.106,.716,.691,3.109,.057)
		m._box(MATTE,0,.469,-1.191,.558,.18,3.155,.045)
		m._box(MATTE,0,-.322,-2.081,.628,.793,.923,.049)
		m._tube(stock,Vector3(0,-.141,-.373),Vector3(0,-2.056,.164),.329,.462,12)
		for j in 8:
			var p=Vector3(0,-.579-j*.166,-.237+j*.048)
			m._tube(ROSE,p,p-Y*.065,.386+.011*j)
		hoop(DARK,Vector3(0,-.575,-1.096),Y,Z,.476,.059,16)
		m._tube(GUN,Vector3(0,-1.984,.151),Vector3(0,-2.33,.201),.108,.083)
		hoop(MATTE,Vector3(0,-2.43,.209),Y,Z,.139,.04)
		hoop(GUN,Vector3(0,.385,.554),Y,Z,.213,.071)
		m._barrel(GUN,-2.415,z,.162,.238)
		m._barrel(body,z+.413,z+.152,.198,.238)
		muzzle(z,.238,.141,"port")
		m._box(GUN,0,.427,z+.197,.121,.237,.264,.023)
		_sights(z+.172,.537)
		m._fist(-1.17,-.147)
		part("receiver")
		m._box(MATTE,0,-1.214,-2.062,.669,1.591,.831,.063)
		m._box(GUN,0,-1.991,-2.062,.718,.157,.964,.037)
		part("mag")
		m._box(FE,0,.258,.408,.579,.326,.334,.057)
		part("slide")
		return
	m._panel(ROSE,.727,[-2.36,-.118,-.115,.133,.497,-.178,1.075,-1.605,.527,-1.93,-.112,-1.881,-.477,-1.038,-.879,-.647,-2.11,-.579],.119)
	m._panel(WOOD,.773,[-1.351,-.152,-.189,-.064,.347,-.342,.776,-1.536,.158,-1.677,-.326,-.892,-.731,-.549],.081)
	hoop(FE,Vector3(0,-.699,-1.19),Y,Z*1.326,.415,.061)
	m._tube(GUN,Vector3(0,-.323,-1.129),Vector3(0,-.902,-1.268),.071,.049)
	m._box(body,0,-.095,-1.466,.843,.493,1.281,.091)
	var hammer=Vector3(-.269,.231,-.649)
	m._tube(MATTE,hammer,hammer+Vector3(-.065,.474,.313),.123,.092,8)
	m._tube(STEEL,hammer+Vector3(-.065,.474,.313),hammer+Vector3(-.081,.622,.179),.09,.073,8)
	pins(-1.67,-.195,.477,3,.595,.053)
	m._fist(-1.127,.117)
	part("receiver")
	if form=="sawn":
		for s in [-1.,1.]:
			m._tube(GUN,X*.336*s+Z*z+Y*.19,X*.336*s-Z*.713+Y*.19,.337,-1,16)
			m._tube(INK,X*.336*s+Z*z+Y*.19,X*.336*s+Z*(z-.044)+Y*.19,.268,-1,16)
		m._box(WOOD,0,-.229,-2.884,1.051,.379,1.552,.125)
		m._box(DARK,0,.482,-2.345,.178,.121,3.345,.019)
	else:
		m._tube(R.BRASS,Y*.177-Z*.684,Y*.216+Z*z,.27,.431,12)
		m._barrel(R.GOLD,z+.253,z,.477,.213)
		m._barrel(DARK,z,z-.024,.379,.213)
		for j in 4: m._barrel(R.GOLD,-1.161-j*.238,-1.241-j*.238,.348,.189)
		m._tube(0x533523,Vector3(0,-.322,-1.341),Vector3(0,-.354,z+.195),.072)
		m._tube(R.GOLD,Vector3(-.359,.071,-.94),Vector3(-.359,.461,-1.147),.059)
	data.tip=Vector3(0,.195,z-.049)
	m._box(GUN,0,.458,-.929,.338,.256,.433,.046)
	m._box(GUN,0,.526,z+.146,.221,.175,.271,.029)
	_sights(z+.15,.573,-.966)
	part("hinge")

func _launcher():
	if form=="snow":
		grip(-.198)
		m._barrel(R.BLUE,-.27,-3.423,.63,.192)
		m._barrel(R.WHITE,-.824,-2.527,.674,.192)
		for j in 4: m._barrel(R.CYAN,-.853-j*.383,-.96-j*.383,.699,.192)
		m._tube(R.GLACIER,Vector3(0,.192,-2.714),Vector3(0,.192,-3.621),.628,.859,16)
		m._barrel(R.WHITE,-3.67,-3.51,.891,.192)
		m._barrel(DARK,-3.69,-3.66,.784,.192)
		m._barrel(R.WHITE,-.411,.019,.549,.192)
		m._barrel(R.CYAN,.04,.122,.409,.192)
		m._fist(-1.253,-.043)
		data.height=1.293
		data.tip=Vector3(0,.192,-3.71)
		part("receiver")
		m._tube(R.TITANIUM,Vector3(0,-.36,-2.24),Vector3(0,-1.841,-2.24),.497,.557,14)
		for j in 3: m._tube(R.WHITE,Vector3(0,-.629-j*.415,-2.24),Vector3(0,-.889-j*.415,-2.24),.579,.574,14)
		part("mag")
	else:
		m._tube(stock,-Y*1.928,Y*.061,.326,.239,12)
		for i in 7: m._tube(RUBBER,-Y*(i*.217+.19),-Y*(i*.217+.376),.341,.339,12)
		m._tube(trim,-Y*1.861,-Y*2.061,.366,.341)
		for s in [-1.,1.]:
			var arm=Vector3(s*.949,.847,-.241)
			m._tube(body,-Y*.148,arm,.261,.157,12)
			m._tube(stock,arm,arm+Vector3(0,.811,-.29),.154,.129,12)
			m._tube(trim,arm+Y*.59-Z*.217,arm+Y*.744-Z*.262,.193)
		m._fist(-.947,.035)
		data.height=1.259
		data.tip=Vector3(0,1.523,-.516)
		part("receiver")
		for s in [-1.,1.]:
			m._tube(0xd6aa6a,Vector3(s*.949,1.541,0),Vector3(s*.17,1.313,1.985),.058,.045)
		m._tube(DARK,Vector3(-.289,1.318,1.937),Vector3(.289,1.318,1.937),.213,.197)
		m._tube(trim,Vector3(0,1.332,1.888),Vector3(0,1.332,1.692),.194,.159)
		var bands=part("rubber")
		bands.position.z=-.504
