extends RefCounted

# Foley is generated from short filtered transients. Start the swing on the
# input tick, scale only the wind, and keep all strike confirmations at 1x.
const Kit=preload("res://loadouts.gd")
const SWING={
	"gloves":"boxing","knuckle":"boxing","flail":"chain","tonfa":"baton",
	"bat":"baton","beam":"hum","fang":"cross","antler":"cross","punch":"cross",
	"sunblade":"sail","sabre":"sail","scythe":"sail","shovel":"sail",
	"sword":"sail","kukri":"hew","chopper":"hew","claymore":"sail","warhammer":"baton"}
const LENGTH={"boxing":.17,"chain":.36,"baton":.24,"hum":.267,"cross":.2,"sail":.33,"hew":.28}
const EQUIP={"gloves":"strap","knuckle":"strap","flail":"links","tonfa":"stick","bat":"stick","beam":"ignite","antler":"twin","fang":"twin","punch":"twin"}
const CONTACT={
	"gloves":"punch","knuckle":"punch","bat":"bash","pry":"bash","mace":"bash",
	"tonfa":"bash","flail":"bash","shovel":"bash","beam":"ion","warhammer":"bash","claymore":"hew_bite",
	"fang":"twin_bite","antler":"twin_bite","punch":"twin_bite",
	"sunblade":"hew_bite","sabre":"hew_bite","scythe":"hew_bite","chopper":"hew_bite","kukri":"hew_bite","sword":"hew_bite"}

static func action(kind:String,id:String,strong:bool)->Array:
	if not id in Kit.META or not id in Kit.EDGES: return []
	var form=Kit.META[id].form
	if kind=="draw" and form in EQUIP:
		return [EQUIP[form],.82,.23,1.]
	if kind=="swing" and form in SWING:
		var key=SWING[form]
		return [key,.93,-.14,LENGTH[key]/Kit.EDGES[id].wind]
	if kind=="flick" and form in ["gloves","knuckle"]:
		return ["jab",.76,.13,1.]
	if kind in ["finish","bite"] and form in CONTACT:
		return [CONTACT[form]+("_finish" if kind=="finish" else ""),.98 if strong else .81,0.,1.]
	return []

static func loose_sounds()->Array:
	return EQUIP.values()+SWING.values()+["jab","draw","swing","axewind","flick","unsheathe","lunge"]

static func render(m):
	# Leather crease and the heel of a glove seating on the wrist.
	m._noise(.001,.043,.98,516,4763,.02,.4)
	m._air(.004,.069,.32,532.,146.,1.935)
	m._noise(.057,.059,1.54,252,1954,.004,.33)
	m._ring(.065,.073,.748,242.,97.)
	m._save("strap",.59)
	m._noise(.002,.049,.754,155.,1598.,.012,.39)
	m._air(.045,.119,.798,534.,102.,2.132)
	m._noise(.087,.075,1.745,371,1791,.04,.47)
	m._save("boxing",.717)
	m._air(.0,.078,.64,614.,162.,2.387)
	m._noise(.004,.069,.763,448,2763,.035,.465)
	m._save("jab",.66)
	# Both hands pass on opposite sides of the sight about 20 ms apart.
	for t in [.0,.027]:
		m._noise(t,.037,.991,675,5644,.014,.71)
		m._ring(t+.009,.064,.269,1503.,2915.,.007)
		m._clack(t+.054,.628,783. if t==0. else 1138.)
	m._save("twin",.604)
	m._noise(.0,.063,.753,301,2281,.024,.45)
	for t in [.055,.082]:
		m._air(t,.11,.667,862.,106.,2.062)
		m._noise(t+.032,.071,1.104,701,6213,.041,.209)
	m._save("cross",.736)
	# A hollow handle passing the fingers.
	for t in [.003,.072]:
		m._clack(t,.947,413.)
		m._ring(t+.002,.071,.624,661.,397.)
		m._noise(t+.003,.059,.998,133,1531,.006,.268)
	m._save("stick",.591)
	m._air(.0,.073,.3,338.,134.,.918)
	m._noise(.031,.063,.442,227,3149,.025,.49)
	m._air(.084,.135,.668,492.,71.,3.471)
	m._air(.119,.119,.62,335.,94.,2.783)
	m._noise(.108,.121,.722,302,2259,.061,.188)
	m._save("baton",.727)
	# A ripple of unequal small metal impacts as the chain runs taut.
	for equip in [true,false]:
		for j in 6:
			var t=[.0,.013,.027,.044,.047,.081][j]*(1. if equip else 2.14)
			var f=[1406.,2038.,3044.,3411.,2464.,2795.][j]
			m._clack(t,.424,f*.537)
			m._ring(t,.053,.259,f,f*.972)
			m._ring(t,.083,.206,f*1.69,f*1.63)
			m._noise(t,.023,.364,1692.,7910.,.001,.39)
		if equip:
			m._noise(.054,.083,1.13,318,1351,.027,.47)
			m._save("links",.614)
		else:
			m._air(.108,.225,.738,434.,51.,3.224)
			m._noise(.174,.158,.764,179,2634,.084,.201)
			m._air(.204,.132,.719,281.,74.,2.63)
			m._clack(.265,.308,933.)
			m._save("chain",.717)
	# A long sweep has a slow pressure front. A short, curved edge snaps.
	m._air(.0,.139,.352,453.,87.,.905)
	m._noise(.014,.084,.407,481,2848,.029,.137)
	m._air(.122,.194,.67,553.,78.,3.439)
	m._air(.181,.132,.644,426.,91.,3.733)
	m._noise(.154,.156,1.13,367,2837,.105,.235)
	m._noise(.228,.072,.639,1171,6451,.051,.292)
	m._save("sail",.692)
	m._noise(.0,.081,.456,346,2875,.028,.314)
	m._air(.014,.088,.278,361.,143.,.881)
	m._air(.104,.173,.745,673.,92.,3.881)
	m._air(.176,.087,.721,441.,63.,3.277)
	m._noise(.158,.108,1.223,571,5338,.066,.153)
	m._save("hew",.719)
	for lethal in [false,true]:
		var suffix="_finish" if lethal else ""
		m._noise(0.,.019,2.31,891,3651,.001,.19)
		m._noise(.002,.068,3.116,119,978,.004,.388)
		m._ring(0.,.088,2.41,219.,56.,.002)
		m._ring(.005,.048,1.176,369.,137.,.005)
		m._noise(.011,.06,1.127,376.,2148.,.009,.387)
		if lethal: m._stamp()
		m._save("punch"+suffix,.81)
		for t in [.0,.023]:
			var strength=1.16 if t==0. else .57
			m._noise(t,.018,2.863*strength,1478,8923,.001,.413)
			m._noise(t+.001,.038,2.037*strength,316,2536,.003,.157)
			m._ring(t+.002,.055,1.506*strength,309.,87.)
			m._noise(t+.008,.047,1.387*strength,454,5571,.01,.212)
		if lethal: m._stamp()
		m._save("twin_bite"+suffix,.752)
		m._noise(0.,.014,2.283,803,8546,0.,.149)
		m._noise(.001,.052,2.953,457,3792,.001,.11)
		m._ring(.002,.081,2.011,216.,57.,.003)
		m._ring(.004,.062,1.016,425.,119.,.002)
		m._noise(.006,.068,1.881,119,954,.008,.219)
		m._noise(.016,.055,1.391,1212,6374,.009,.236)
		m._clack(.022,.574,286.)
		if lethal: m._stamp()
		m._save("hew_bite"+suffix,.781)
		m._ring(.0,.067,1.119,1941.,517.)
		m._ring(.004,.083,1.623,417.,61.,.001)
		m._noise(.0,.083,2.639,787,8110,.0005,.095)
		for t in [.0,.004,.016,.029,.047]:
			m._noise(t,.005,1.968,1057.,9090.)
		if lethal: m._stamp()
		m._save("ion"+suffix,.737)
