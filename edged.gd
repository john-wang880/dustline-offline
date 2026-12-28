extends "res://workbench.gd"

# Bevel stations run along +Y. The two Z coordinates are the spine and
# edge. The fourth coordinate is thickness, so the edge narrows to a point.
const BLADES={
	"claymore":[[0.,-.588,.588,.221],[.563,-.854,.89,.219],[1.153,-.583,.632,.195],[1.672,-.692,.619,.187],[4.903,-.492,.576,.166],[6.022,-.446,.611,.152],[6.721,-.57,.617,.114],[7.86,-.074,.092,.04],[8.065,.001,.002,.012]],
	"bayonet":[[.11,-.292,.31,.091],[.476,-.292,.314,.088],[2.496,-.259,.299,.073],[3.231,-.216,.146,.046],[3.87,-.093,-.086,.003]],
	"kris":[[.12,-.381,.396,.076],[.497,-.282,.312,.09],[.849,-.19,.422,.083],[1.19,-.236,.293,.081],[1.57,-.364,.158,.078],[1.978,-.183,.298,.069],[2.37,-.109,.312,.061],[2.811,-.229,.177,.054],[3.172,-.267,.036,.046],[3.617,-.065,.135,.037],[4.041,.012,.015,.002]],
	"spike":[[.12,-.263,.294,.139],[.376,-.243,.268,.146],[3.146,-.137,.168,.084],[4.174,-.021,.022,.011],[4.432,0,.002,.002]],
	"fang":[[.093,-.273,.251,.099],[.485,-.382,.292,.097],[1.28,-.293,.357,.087],[2.173,-.094,.424,.056],[2.689,.157,.468,.038],[3.26,.493,.495,.004]],
	"kukri":[[.02,-.427,.357,.129],[.976,-.449,.279,.146],[2.373,-.419,.248,.151],[3.216,-.173,.541,.15],[4.269,.128,1.181,.147],[4.959,.492,1.476,.118],[5.575,1.068,1.567,.068],[5.988,1.498,1.504,.005]],
	"chopper":[[0,-.437,.267,.117],[1.06,-.394,.348,.121],[3.74,-.546,.467,.113],[4.948,-.668,.563,.114],[5.611,-.681,.263,.072],[6.05,-.559,-.472,.032]],
	"sabre":[[.004,-.359,.346,.104],[1.276,-.39,.312,.118],[2.673,-.556,.287,.119],[3.987,-.779,.144,.106],[5.064,-1.139,-.075,.099],[5.961,-1.599,-.632,.076],[6.653,-2.186,-1.422,.046],[7.215,-2.826,-2.819,.004]],
	"sword":[[.104,-.486,.482,.138],[.659,-.413,.427,.162],[3.976,-.333,.356,.127],[5.771,-.241,.291,.084],[6.425,-.153,.183,.053],[7.394,.009,.013,.004]],
	"sunblade":[[.077,-.656,.748,.203],[.836,-.772,.619,.22],[1.526,-.458,.52,.204],[5.476,-.384,.67,.153],[5.784,-.568,.636,.142],[6.637,-.434,.665,.121],[7.476,.384,.389,.004]],
	"punch":[[-.317,-.264,.244,.129],[.218,-.32,.322,.121],[.952,-.18,.21,.087],[1.829,0,.002,.004]]}
const CUFF=Vector3(.315,-1.586,.356)
const HEADS={
	"claymore":Vector3(0,6.35,.613),"warhammer":Vector3(0,4.691,1.387),
	"sunblade":Vector3(0,6.45,.446),"gloves":Vector3(0,-.563,-.748),
	"bayonet":Vector3(0,3.534,.01),"kris":Vector3(0,3.67,.081),"spike":Vector3(0,4.216,0.),
	"kukri":Vector3(0,5.122,1.463),"chopper":Vector3(0,5.007,.49),"sabre":Vector3(0,6.164,-.908),
	"sword":Vector3(0,6.76,.09),"beam":Vector3(0,6.538,.138),"scythe":Vector3(0,5.624,2.396),
	"shovel":Vector3(0,5.789,.67),"hatchet":Vector3(0,4.737,1.443),"bat":Vector3(0,5.91,.443),
	"pick":Vector3(0,4.128,1.938),"pry":Vector3(0,4.711,.739),"mace":Vector3(0,5.235,.735),
	"flail":Vector3(0,6.168,.66),"tonfa":Vector3(0,1.136,-3.496),"antler":Vector3(0,3.539,.376),
	"fang":Vector3(0,2.997,.46),"knuckle":Vector3(0,.106,-.621),"punch":Vector3(0,1.521,0.)}

func build():
	data.bevel=HEADS[form]
	if form in ["claymore","warhammer"]:
		_large()
	elif form in BLADES:
		_hilt()
		_steel()
	elif form=="beam": _beam()
	elif form in ["tonfa","knuckle","antler","gloves"]: _paired()
	else: _implement()
	if form!="gloves": m._fist(-.903,0)
	part("hand",true)
	if form=="flail":
		data.chain=[]
		for j in 7:
			hoop(STEEL,Y*(3.493+j*.341),Y*1.531,Z if j%2 else X,.168,.061)
			data.chain.append(part("link_"+str(j),true))
		_spiked_ball(Y*6.214)
		part("weight",true)
	if not display:
		m._sleeve(O,Y*3.6)
		part("arm")
	if spec.style=="pair":
		dual()
		if display:
			data.hand.position=Vector3(.467,.114,-.635)
			data.pair.hand.position=Vector3(-.42,-.543,1.016)
	else:
		if not display:
			if form in ["claymore","warhammer"]:
				m._fist(-.903,0)
				part("left")
				m._sleeve(O,Y*3.6)
				part("support")
			else:
				m._free_hand()
				part("left")

func _large():
	_wrap(-3.109,-.122,.284,DARK)
	for n in [-3.164,-1.623,-.212]:
		m._tube(body,n*Y,(n+.124)*Y,.343,.375,10)
		m._tube(trim,n*Y,(n+.031)*Y,.363,-1,10)
	m._tube(GUN,-3.12*Y,-3.56*Y,.306,.437,8)
	m._tube(trim,-3.49*Y,-3.69*Y,.474,.262,8)
	m._tube(body,-3.67*Y,-3.931*Y,.279,.031,8)
	if form=="claymore":
		_steel()
		m._panel(body,.571,[-1.769,.52,-1.599,.173,-.507,-.127,.0,-.439,.531,-.149,1.671,.192,1.822,.586,.382,.198,-.084,.945,-.419,.137],.07)
		for s in [-1.,1.]:
			var p=Z*s*1.698+Y*.36
			m._tube(R.GOLD,p-Z*s*.218,p+Z*s*.116,.144,.237,8)
			m._tube(trim,p+Z*s*.096,p+Z*s*.518+Y*.288,.25,.025,6)
			m._tube(R.BRASS,X*.218*s+Y*.159,X*.391*s+Y*.159,.343,.277,8)
			m._tube(DARK,X*.389*s+Y*.159,X*.412*s+Y*.159,.194,-1,8)
			m._tube(R.LAVA,X*.415*s+Y*.159,X*.437*s+Y*.159,.131,-1,8)
			m._tube(R.LAVA,Vector3(.233*s,.638,.002),Vector3(.16*s,5.96,.003),.042,.014,6)
			for j in 6:
				var a=Y*(1.183+j*.636)+X*s*(.222-j*.008)
				m._tube(R.GOLD,a+Z*.092,a+Z*.244+Y*.147,.031,.017,5)
	else:
		m._tube(stock,-Y*.092,Y*4.558,.281,.34,10)
		for n in range(9):
			var p=Y*(.13+.423*n)
			m._tube(body,p,p+Y*.256,.325,.343,8)
			m._tube(trim,p,p+Y*.043,.341,-1,8)
		m._box(body,0,4.677,0,1.336,1.517,1.589,.188)
		m._box(stock,0,4.677,.04,1.42,1.299,1.143,.124)
		for s in [-1.,1.]:
			var p=Y*4.676+Z*s*.689
			m._tube(MATTE,p,p+Z*s*.38,.727,.62,8)
			m._tube(STEEL,p+Z*s*.219,p+Z*s*.705,.692,.831,8)
			m._tube(trim,p+Z*s*.365,p+Z*s*.473,.817,-1,8)
			m._tube(GUN,p+Z*s*.674,p+Z*s*.844,.837,.752,8)
			var a=Y*4.676+X*s*.61
			m._tube(DARK,a,a+X*s*.163,.443,-1,8)
			m._tube(trim,a+X*s*.146,a+X*s*.184,.346,-1,8)
			m._tube(body,a+X*s*.181,a+X*s*.216,.237,-1,8)
			for j in 4:
				var bolt=a+Y.rotated(X,PI*.25+j*PI*.5)*.618
				m._tube(STEEL,bolt,bolt+X*s*.154,.073,-1,6)

func _wrap(lo,hi,radius,color):
	m._tube(color,Y*lo,Y*hi,radius,radius*.979,12)
	var n=maxi(4,roundi((hi-lo)/.153))
	for i in n:
		var y=lerpf(lo,hi,(i+.471)/n)
		m._tube(RUBBER,Y*y,Y*(y+.051),radius+.016,-1,12)
	for p in [lo,hi]: m._tube(trim,Y*(p-.041),Y*(p+.044),radius+.041,-1,12)

func _hilt():
	var royal=form in ["sword","sabre","kris"]
	_wrap(-1.824,-.107,.264,stock)
	m._tube(body,-Y*1.79,-Y*2.022,.297,.342,10)
	m._tube(R.GOLD if royal else trim,-Y*2.036,-Y*2.179,.341,.123,10)
	var span=1.098 if royal else .682
	if form=="punch": span=.487
	m._panel(body,.459,[-span,-.19,-span,.128,-.51,.046,.311,.051,span,.169,span+.084,.031,.417,-.168,-.445,-.181],.036)
	m._tube(second,Y*(-.161),Y*.183,.338,.392,10)
	m._tube(trim,-X*.441,X*.441,.129,-1,8)
	m._tube(DARK,-X*.453,-X*.468,.081,-1,8)
	if form=="sabre":
		m._panel(R.GOLD,.12,[.726,.02,.927,-.076,1.156,-.599,1.023,-1.553,.189,-2.084,.125,-1.964,.924,-1.457,.994,-.628],.034)
	if form=="spike":
		m._tube(MATTE,-Y*1.954,-Y*2.311,.308,.169,8)
	if form=="chopper":
		hoop(GUN,Vector3(0,-1.942,.354),Y,Z,.152,.034)

func _steel():
	var rows=BLADES[form]
	var bright=finish=="gold"
	var face=R.GOLD if bright else (R.TITANIUM if finish=="silver" else BLADE)
	var edge=R.WHITE if bright or finish=="silver" else EDGE
	for side in [-1.,1.]:
		var last=[]
		for k in rows.size():
			var r=rows[k]
			var w=r[2]-r[1]
			var line=[]
			for f in [[.0,.147],[.16,.934],[.423,1.13],[.676,.816],[.881,.474],[1.,0.]]:
				line.append(Vector3(side*r[3]*f[1],r[0],r[1]+f[0]*w))
			if k>0:
				for j in 5:
					var n=(line[j]-last[j]).cross(last[j+1]-last[j]).normalized()*side
					var c=[face,body if form not in ["sword","sabre","kris"] else face,face,STEEL if not bright else trim,edge][j]
					m._quad(last[j],line[j],line[j+1],last[j+1],m._shade(c,n))
				m._quad(last[0],line[0],Vector3(0,r[0],r[1]),Vector3(0,rows[k-1][0],rows[k-1][1]),m._shade(GUN,-Z))
			if k>0 and k<rows.size()-1 and form not in ["punch","fang"]:
				var a=last[1].lerp(last[2],.614)+X*side*.004
				var b=line[1].lerp(line[2],.614)+X*side*.004
				m._tube(trim if form in ["kris","spike"] or finish in ["violet","gold"] else GUN,a,b,.019,.016,6)
			last=line
	if form=="bayonet":
		for j in 7:
			var at=Vector3(0,.51+j*.181,-.251)
			m._tube(BLADE,at,at+Vector3(0,.148,-.151),.119,.004,4)
	if form=="chopper":
		for j in 3: hoop(GUN,Vector3(-.124,4.431+j*.347,-.292),Y,Z,.074,.016)
	if form=="sunblade":
		m._panel(R.BRASS,.296,[.13,.41,.84,.389,1.426,.806,1.046,.132,.111,-.128],.055)
		m._panel(R.GOLD,.248,[-.07,.065,-.988,.123,-1.447,.973,-.719,.416,-.077,.42],.038)
		for side in [-1.,1.]:
			hoop(R.GOLD,X*side*.246+Y*.824,Y,Z,.456,.081,12)
			m._joint(R.LAVA,Vector3(.288*side,.811,0),.23)
			m._panel(R.OBSIDIAN,.068,[-.246,1.547,-.089,5.716,.324,6.556,.176,2.268,.01,1.557],.014,.194*side)
			for i in 4:
				m._tube(R.LAVA,Vector3(.234*side,1.774+i*.418,.022),Vector3(.232*side,1.996+i*.418,.048),.047,.037,6)
	if form=="sword":
		for side in [-1.,1.]:
			m._panel(R.GOLD,.079,[-.314,.144,-.097,1.396,.034,1.653,.202,.557,.126,.183],.019,.152*side)
			m._tube(0x35557e,Vector3(.181*side,.671,0),Vector3(.242*side,.671,0),.129,.107,6)

func _beam():
	_wrap(-1.893,-.142,.296,MATTE)
	for j in 4:
		m._tube(body,Y*(-.258+j*.212),Y*(-.13+j*.212),.365,.343,12)
		m._tube(trim,Y*(-.127+j*.212),Y*(-.068+j*.212),.332,-1,12)
	m._tube(GUN,Y*.481,Y*.842,.338,.463,10)
	m._tube(second,Y*.746,Y*.889,.493,.481,10)
	m._tube(trim,Y*.796,Y*.878,.503,.487,10)
	m._tube(trim,Y*.87,Y*6.989,.218,.146,12)
	m._tube(trim,Y*6.985,Y*7.134,.146,.011,12)
	for i in 5:
		var p=X.rotated(Y,i*TAU/5.)
		m._tube([R.ICE,R.PLASMA,R.MINT,R.BOLT,R.FIRE][i] if finish=="violet" else R.ICE,p*.223+Y*.91,p*.149+Y*6.97,.042,.022,6)
		m._tube(body,p*.389+Y*.735,p*.289+Y*1.426,.116,.023,5)

func _paired():
	if form=="gloves":
		var red=0xba251e
		var seam=0x781516
		var stitch=0xf4d693
		var pad=0xe33e28
		var at=Vector3(.039,-.663,-.124)
		var dir=(CUFF-at).normalized()
		m._tube(seam,at+dir*.392,CUFF,.518,.569,18)
		for span in [[.0,.213,red,.545],[.166,.215,stitch,.551],[.221,.312,INK,.566],[.319,.451,red,.57],[.437,.466,stitch,.571]]:
			m._tube(span[2],CUFF-dir*span[0],CUFF-dir*span[1],span[3],-1,16)
		m._tube(red,at-Y*.509,at+Y*.333,.544,.641,18)
		m._joint(red,at-Y*.345-Z*.103,.559)
		m._joint(pad,at+Y*.342-Z*.072,.642)
		m._joint(red,at-X*.321+Y*.336+Z*.273,.394)
		m._tube(seam,at+Z*.446-Y*.274,at+Z*.413+Y*.196,.181,.116)
		for j in 4:
			m._tube(stitch,at+Vector3(.149,j*.132-.291,.51),at+Vector3(-.123,j*.132-.209,.486),.026,-1,7)
		# Side seams follow the leather roll, ending in a reinforced patch.
		for side in [-1.,1.]:
			var u=Vector3(side*.442,0,.37)
			for j in 11:
				var a=-.57+j*.103
				var b=a+.09
				m._tube(seam,at+u+Y*a+X*side*(a+.434)*.064,at+u+Y*b+X*side*(b+.434)*.064,.022,-1,7)
		var medallion=at+X*.634+Y*.295
		m._tube(seam,medallion-X*.062,medallion+X*.049,.283,.214,12)
		hoop(stitch,medallion+X*.047,Y,Z,.189,.031,8)
		m._tube(0xebbc67,medallion+X*.048,medallion+X*.069,.141,-1,4)
	elif form=="knuckle":
		m._tube(R.BRASS,-Y*1.611,-Y*.082,.145)
		m._panel(R.GOLD,.176,[-.033,-.063,-.624,-.035,-.691,-.207,-.526,-.413,-.517,-1.477,-.056,-1.823,.043,-1.681,-.447,-1.409,-.447,-.203,.044,-.252],.026)
		for i in 4:
			var p=Vector3(0,-.42-i*.327,-.539)
			hoop(R.GOLD,p,Y,Z,.183,.068,12)
			m._tube(body,p-Z*.16,p-Z*.308,.112,.054,6)
	elif form=="tonfa":
		_wrap(-1.796,-.016,.223,MATTE)
		var hub=Y*.071
		var axis=Vector3(0,.291,-.957).normalized()
		m._tube(DARK,-Y*.48,hub,.175)
		m._tube(MATTE,hub-axis*1.525,hub+axis*4.105,.205,.239,12)
		m._tube(stock,hub+axis*.341,hub+axis*4.031,.237,.256,12)
		for h in [-1.521,-.413,-.299,.383,3.651,3.866,4.022]:
			m._tube(trim,hub+axis*(h-.044),hub+axis*(h+.043),.269,-1,12)
	else:
		_wrap(-1.847,-.091,.231,stock)
		m._tube(R.BRASS,-Y*.271,Y*.237,.312,.383,10)
		var start=Y*.119
		for k in 4:
			var end=Vector3(-.21*sin(2.71*k),k*.958+1.162,.31*cos(2.4*k))
			m._tube(EDGE,start,end,.268-.049*k,.238-k*.064,8)
			m._tube(EDGE,start.lerp(end,.427),end+Vector3(.239,.633,(1.-k%2*2)*.789),.186-.018*k,.012,8)
			m._tube(trim,start,start.lerp(end,.094),.286-.046*k,.279-.041*k,10)
			start=end

func _implement():
	var lengths={"hatchet":4.83,"bat":5.58,"scythe":6.63,"shovel":4.306,"pick":4.511,"pry":4.639,"flail":3.391,"mace":4.916}
	var h=lengths[form]
	var color=WOOD if form in ["hatchet","shovel","bat"] else stock
	var r=.176 if form=="pry" else .218
	m._tube(color,-Y*2.134,Y*h,r*1.193,r,12)
	_wrap(-1.863,-.081,r+.043,DARK)
	m._tube(body,-Y*1.979,-Y*2.204,r*1.159,r*1.442,12)
	if form!="bat":
		for y in [h-.844,h-.713,h-.159]:
			m._tube(GUN,Y*y,Y*(y+.099),r+.056,-1,12)
	match form:
		"hatchet":
			m._panel(body,.468,[-.751,4.862,-.737,4.273,-.27,4.228,.337,4.234,1.407,3.816,1.476,5.237,.327,4.918],.095)
			m._panel(BLADE,.302,[.608,4.263,1.453,3.781,1.606,4.704,1.447,5.243,.508,4.976],.071)
			m._panel(EDGE,.101,[1.346,3.822,1.584,3.697,1.82,4.548,1.63,5.32,1.284,5.227,1.463,4.624],.043)
			pins(-.18,4.555,.235,2,.35,.082)
		"shovel":
			m._tube(MATTE,Y*3.757,Y*4.477,.299,.346,8)
			m._panel(stock,.21,[-.938,4.256,.938,4.256,1.037,4.73,.924,5.888,0,6.663,-.924,5.888,-1.037,4.73],.061)
			m._panel(body,.142,[-.799,4.364,.799,4.364,.792,5.715,0,6.341,-.792,5.715],.041,-.083)
			for side in [-1.,1.]:
				m._tube(EDGE,Y*6.691,Vector3(0,5.872,.931*side),.063,.079)
				m._tube(MATTE,Vector3(0,4.176,side*.957),Vector3(0,4.36,side*.751),.091,.066)
			m._tube(MATTE,Y*4.427,Y*5.793,.333,.074,10)
		"bat":
			m._tube(body,Y*.041,Y*4.421,.269,.471,16)
			m._tube(body,Y*4.419,Y*6.331,.471,.481,16)
			m._tube(body,Y*6.33,Y*6.523,.481,.293,16)
			for y in [4.174,4.349,5.831,6.18]:
				m._tube(trim,Y*y,Y*(y+.107),.493,.491,16)
			for s in [-1.,1.]: m._slash(R.WHITE,s*.474,4.741,-.121,.732,.147,.089)
		"pick":
			m._tube(GUN,Y*4.077,Y*4.578,.357,.311,10)
			m._panel(BLADE,.242,[-1.077,4.594,-.831,4.217,.469,4.207,1.504,4.016,2.307,3.618,1.701,4.342,.392,4.597],.049)
			m._panel(EDGE,.114,[1.098,4.036,2.381,3.58,1.739,4.187],.043)
			for j in 6:
				var p=Vector3(0,4.283-j*.054,.553+j*.139)
				m._tube(GUN,p,p-Y*.258+Z*.03,.091,.005,4)
			pins(-.238,4.329,.136,2,.427,.071)
		"scythe":
			m._panel(body,.388,[-.715,6.262,-.817,6.758,.21,7.049,1.236,6.776,2.605,6.133,3.571,5.221,4.042,4.086,2.487,5.423,1.214,5.994],.056)
			m._panel(EDGE,.149,[-.055,6.031,1.315,5.829,2.463,5.312,4.091,4.031,3.549,5.034,2.618,5.739,1.374,6.244],.031)
			m._panel(second,.407,[-.369,6.479,.27,6.963,1.071,6.773,2.91,5.842,1.107,6.349],.037)
			m._tube(trim,-X*.287+Y*6.512,X*.287+Y*6.512,.212,-1,8)
		"pry":
			var p=Y*h
			for point in [Vector3(0,4.997,.213),Vector3(0,5.136,.542),Vector3(0,4.914,.913),Vector3(0,4.4,1.159)]:
				m._tube(stock,p,point,.194,.191,8)
				m._joint(body,p,.199)
				p=point
			m._tube(STEEL,p,p-Y*.399+Z*.161,.197,.091,6)
			m._tube(BLADE,-Y*2.031,-Y*2.71-Z*.315,.241,.087,6)
		"mace": _spiked_ball(Y*5.111)

func _spiked_ball(center:Vector3):
	m._joint(body,center,.743)
	for j in 3:
		for k in 7:
			var normal=Vector3(cos((k+.42*j)*TAU/7),.779*(j-1),sin((k+.42*j)*TAU/7)).normalized()
			m._tube(GUN,center+normal*.562,center+normal*.775,.159,.137,7)
			m._tube(EDGE,center+normal*.737,center+normal*1.064,.137,.006,6)
	m._tube(trim,center+Y*.577,center+Y*.782,.302,.132,8)
