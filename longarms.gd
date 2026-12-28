extends "res://workbench.gd"

# stock type, jacket, receiver front, handguard front, bore exit, mag location,
# magazine, shoulder length. All dimensions in viewmodel units.
const LAYOUTS={
	"ak":["classic","laminate",-3.16,-5.56,-8.13,-2.35,"arc",4.14],
	"type56":["classic","laminate",-3.16,-5.56,-8.34,-2.35,"arc",4.14],
	"ak12":["fold","rail",-3.16,-5.93,-8.12,-2.35,"arc",3.95],
	"an":["fold","vent",-3.13,-6.21,-8.35,-2.50,"slant",4.06],
	"m4":["telescopic","ribbed",-3.04,-5.61,-7.32,-2.19,"stanag",3.63],
	"m16":["fixed","taper",-3.05,-6.48,-8.32,-2.22,"stanag",4.13],
	"m4a4":["fixed","rail",-3.05,-6.11,-7.95,-2.22,"stanag",4.13],
	"hk":["telescopic","rail",-3.25,-6.38,-7.56,-2.32,"stanag",3.9],
	"scar":["boot","plate",-3.3,-6.15,-7.74,-2.28,"stanag",4.25],
	"sig":["triangle","vent",-3.2,-6.11,-7.3,-2.32,"slant",3.92],
	"ebr":["frame","rail",-3.05,-6.52,-9.07,-2.51,"square",4.05],
	"fal":["classic","taper",-3.43,-6.24,-9.25,-2.51,"square",4.15],
	"xm":["arc","arc",-3.01,-6.29,-7.06,-2.27,"stanag",3.74],
	"qbz":["bull","vent",-2.16,-5.64,-6.67,1.27,"slant",3.06],
	"aug":["bull","tube",-2.51,-4.19,-7.55,1.41,"slant",3.24],
	"famas":["bull","ribbed",-2.45,-5.62,-6.82,1.34,"square",3.04],
	"ots":["bull","laminate",-2.4,-5.06,-5.81,1.29,"arc",2.84],
	"f2k":["bull","arc",-2.61,-5.97,-6.62,1.26,"stanag",2.96],
	"g11":["bull","plate",-2.21,-6.42,-6.92,1.26,"top",3.32],
	"g11box":["bull","synth",-2.83,-7.01,-7.52,1.42,"reservoir",3.61],
	"mgl":["telescopic","tube",-3.91,-5.67,-6.32,-2.81,"wheel",3.41],
	"rush":["boot","synth",-3.07,-5.82,-6.63,-2.35,"slant",3.37],
	"watch":["bull","synth",-2.37,-6.89,-7.885,1.42,"power",3.61],
	"arc":["bull","synth",-2.52,-5.98,-6.91,1.26,"power",3.25],
	"mp5":["wire","taper",-2.87,-5.11,-5.95,-2.12,"stick",3.14],
	"p90":["bull","arc",-2.57,-4.97,-5.43,1.25,"top",2.04],
	"tommy":["classic","laminate",-3.33,-5.25,-7.07,-2.47,"drum",4.01],
	"bizon":["fold","tube",-3.11,-5.19,-6.35,-2.29,"helix",3.34],
	"ump":["triangle","rail",-3.01,-5.23,-5.89,-2.21,"stick",3.25],
	"rpk":["classic","laminate",-3.26,-5.98,-9.49,-2.49,"drum",4.24],
	"saw":["frame","vent",-3.73,-6.55,-8.45,-2.52,"belt",4.03],
	"mg3":["classic","holes",-3.48,-8.47,-9.57,-2.5,"belt",3.97],
	"kac":["wire","rail",-3.24,-6.17,-7.19,-2.37,"belt",2.82],
	"tower":["boot","synth",-3.6,-6.82,-8.76,-2.74,"power",4.02],
	"helix":["frame","synth",-3.28,-6.24,-7.93,-2.43,"belt",3.84],
	"pump":["classic","slide",-3.19,-5.93,-8.57,-2.12,"tube",3.99],
	"xmshot":["wire","slide",-3.35,-6.41,-8.34,-2.35,"tube",3.84],
	"jack":["bull","plate",-2.93,-6.16,-7.29,1.46,"drum",3.37],
	"breaker":["boot","rail",-3.55,-5.66,-7.17,-2.53,"drum",3.74],
	"lever":["classic","wood",-3.2,-5.81,-7.99,-2.23,"tube",3.85],
	"awm":["thumb","plate",-3.52,-6.29,-10.57,-2.59,"short",4.29],
	"awp":["thumb","taper",-3.19,-5.85,-9.56,-2.34,"short",4.11],
	"svd":["frame","laminate",-3.41,-6.01,-10.28,-2.54,"slant",4.29],
	"bar":["frame","holes",-3.83,-7.11,-11.66,-2.61,"square",4.61],
	"msr":["frame","rail",-3.43,-6.93,-10.82,-2.56,"short",4.25],
	"lr":["telescopic","vent",-3.35,-6.54,-9.7,-2.39,"square",4.03],
	"ten":["bull","rail",-3.67,-6.42,-10.44,1.56,"square",3.72],
	"dsr":["bull","holes",-3.34,-6.64,-9.87,1.39,"short",3.5],
	"scout":["thumb","taper",-3.06,-6.14,-9.15,-2.14,"short",4.01],
	"qbu":["bull","vent",-2.88,-5.72,-8.17,1.38,"short",3.12],
	"chey":["frame","tube",-3.51,-7.21,-11.63,-2.42,"square",4.58],
	"sun":["boot","synth",-3.53,-6.76,-10.46,-2.38,"power",4.5],
	"bow":["thumb","rail",-3.4,-6.59,-7.17,-2.5,"quiver",3.93],
	"gat":["wire","rotary",-3.6,-6.28,-8.42,-2.59,"belt",2.45]}

var rear
var jacket
var front
var end
var bore
var seat
var magazine
var butt
var bull=false
var antique=false
var cannon=false
var shell=false

func build():
	var plan=LAYOUTS[form]
	rear=plan[0]
	jacket=plan[1]
	front=plan[2]
	end=plan[3]
	bore=plan[4]
	seat=plan[5]
	magazine=plan[6]
	butt=plan[7]
	bull=rear=="bull"
	antique=form in ["lever","pump","tommy"]
	cannon=form in ["bar","ten","chey","sun","gat","tower","helix"]
	shell=Kit.FAMILY[id]=="霰弹"
	_butt()
	part("butt")
	data.bull=bull
	if form=="mgl": _launcher()
	else:
		_receiver()
		_jacket()
		_barrel()
	_sight()
	_signature()
	_auxiliary()
	part("receiver")
	_feeder()
	_moving_parts()
	if not display:
		m._grip()
		part("forearm")
	fire_point()

func _launcher():
	# The uppermost chamber sits in line with the barrel. The cylinder
	# rotates under the sight bridge, independently of the rear gate.
	m._panel(body,.985,[.53,.33,.46,-.391,-.26,-.492,-.39,-.777,-1.47,-.703,-1.59,-.279,-1.67,.394],.057)
	grip(-.173,1.02)
	m._box(stock,0,.412,-2.09,.75,.179,5.033,.042)
	_rail(-3.941,-.108,.541,.696)
	m._barrel(MATTE,-1.59,-1.412,1.015,-.693)
	m._barrel(GUN,-1.439,-1.345,.777,-.693)
	m._barrel(body,-1.372,-1.208,.314,-.693)
	m._barrel(trim,-1.229,-1.18,.174,-.693)
	m._barrel(GUN,-3.893,-4.044,1.041,-.693)
	m._barrel(stock,-4.058,-4.134,.962,-.693)
	for s in [-1.,1.]:
		m._box(DARK,.491*s,.193,-.881,.113,.17,1.058,.028)
		m._box(trim,.559*s,.193,-.604,.068,.102,.446,.011)
		m._box(stock,.523*s,-.143,-.739,.081,.2,.54,.041)
		pins(-1.377,-.238,.521,2,1.313,.074)
		m._tube(GUN,X*.839*s+Vector3(0,-.818,-4.17),X*.389*s+Vector3(0,-.628,-4.53),.141)
	m._barrel(MATTE,-4.022,-6.344,.429)
	m._barrel(body,-4.08,-5.89,.511)
	for i in 8:
		var z=-4.259-i*.178
		m._barrel(stock,z,z-.101,.539)
		m._barrel(DARK,z-.108,z-.129,.542)
	m._barrel(GUN,-5.8,-6.285,.493)
	m._barrel(trim,-5.891,-5.94,.508)
	m._barrel(MATTE,-6.26,-6.453,.549)
	m._barrel(STEEL,-6.439,-6.464,.441)
	m._barrel(INK,-6.461,-6.477,.408)
	m._panel(DARK,.503,[-4.154,-.427,-4.498,-1.812,-4.897,-1.743,-4.784,-.698,-5.355,-.49],.045)
	for i in 6:
		m._tube(stock,Vector3(0,-.794-.158*i,-4.472-i*.041),Vector3(0,-.865-.158*i,-4.496-i*.041),.277)
	data.tip=Vector3(0,0,-6.518)

func _chambers():
	var pivot=Vector3(0,-.693,seat)
	data.axle=pivot
	m._tube(DARK,pivot-Z*1.033,pivot+Z*1.136,.579,-1,18)
	for i in 6:
		var axis=Y.rotated(Z,i*TAU/6.)
		var p=pivot+axis*.693
		m._tube(GUN,p-Z*.986,p+Z*1.127,.35,-1,14)
		m._tube(body,p-Z*.739,p+Z*.891,.37,-1,12)
		m._tube(stock,p-Z*.622,p+Z*.744,.374,-1,12)
		m._tube(MATTE,p+Z*1.124,p+Z*1.15,.354,-1,12)
		m._tube(0xad6538,p+Z*1.143,p+Z*1.179,.298,-1,14)
		m._tube(0xfad68b,p+Z*1.176,p+Z*1.183,.229,-1,12)
		m._tube(MATTE,p+Z*1.18,p+Z*1.191,.081)
		var a=pivot+axis*1.077
		m._tube(trim,a+Z*.862,a+Z*.357,.038)
		m._tube(DARK,a+Z*.201,a-Z*.628,.051)
	for z in [.93,-.835]:
		m._tube(DARK,pivot+Z*z,pivot+Z*(z+.133),1.078,-1,24)
		m._tube(trim,pivot+Z*(z+.057),pivot+Z*(z+.084),1.085,-1,24)

func _butt():
	if bull:
		m._panel(stock,1.02,[-.77,-.05,.14,.362,butt-.15,.44,butt,.25,butt,-1.02,butt-.22,-1.07,1.43,-.69,.39,-.64,-.67,-.46],.106)
		m._panel(body,1.08,[.32,.29,butt-.32,.343,butt-.321,-.37,1.06,-.37,.56,-.25],.064)
		m._box(RUBBER,0,-.32,butt+.05,1.02,1.59,.19,.066)
		m._box(DARK,0,.364,butt-1.04,.91,.29,1.79,.086)
		for side in [-1.,1.]:
			m._box(DARK,side*.551,.02,1.07,.047,.27,.92,.027)
			m._box(FE,side*.583,.02,1.02,.04,.17,.74,.02)
		pins(butt-.797,-.22,.54,2,.327,.049)
		return
	var b=butt
	var drop=-1.78 if antique else -1.25
	match rear:
		"classic","fixed","thumb":
			m._panel(stock,.848,[.04,.235,.85,.24,1.19,.011 if antique else .27,b-.197,.02 if antique else .316,b,drop,2.84,drop+.384,1.25,-.625,.24,-.452],.096)
			m._panel(second,.866,[1.285,-.21 if antique else .11,b-.365,-.13 if antique else .107,b-.276,drop+.31,2.911,drop+.544,1.657,-.463],.036)
			if rear=="thumb":
				m._panel(DARK,.876,[.68,-.061,1.679,-.093,2.036,-.37,1.889,-.598,.988,-.694,.794,-.586],.037)
				m._box(body,0,.302,b-1.37,.937,.38,1.911,.093)
				m._tube(stock,Vector3(0,-1.66,.63),Vector3(0,-1.06,b-.1),.268,.321)
			if finish=="wood":
				for j in 3:
					for s in [-1.,1.]: m._slash(WOOD,.442*s,drop+.657+j*.135,b-.82,.029,.56,-.14)
		"telescopic","boot":
			m._barrel(MATTE,.09,b-.3,.328,.076)
			for i in 7: m._barrel(DARK,.204+.105*i,.244+.105*i,.35,.076)
			m._panel(stock,.823,[1.37,.124,1.684,.459,b-.123,.475,b,.264,b,drop,3.15,drop,2.96,-.762,1.76,-.29],.075)
			m._panel(body,.858,[1.685,.212,b-.24,.243,b-.219,-.77,3.36,-.75,3.05,-.337,2.25,-.152],.049)
			m._box(DARK,0,-.471,2.24,.57,.12,1.12)
			if rear=="boot":
				m._box(stock,0,.42,2.19,.961,.294,1.66,.092)
				m._tube(GUN,Y*.46+Z*.59,-Y*.49+Z*.59,.493)
				m._box(MATTE,0,-.689,2.347,.88,.201,1.476,.068)
		"arc":
			m._panel(stock,.949,[0,.34,1.21,.19,1.796,.39,b-.27,.38,b,-1.06,b-.11,-1.264,1.59,-.552,0,-.21],.104)
			m._panel(RUBBER,.967,[1.14,.06,1.47,.18,2.48,.112,b-.51,-.542,b-.604,-.68,2.23,-.304],.054)
		_:
			var w=.148 if rear=="wire" else .226
			for s in [-1.,1.]:
				m._tube(MATTE,Vector3(.203*s,.06,0),Vector3(.229*s,.174,b),w)
				m._tube(stock,Vector3(.18*s,-.311,.286),Vector3(.212*s,-1.081,b),w*.69,w*.937)
			m._box(body,0,.036,.55,.889,.71,.493,.085)
			m._box(GUN,0,-.491,b-.158,.618,1.45,.231,.056)
			if rear!="wire":
				m._box(stock,0,.264,b-1.199,.809,.429,1.899,.067)
				if rear=="frame":
					for j in 2: m._tube(FE,Z*(b-1.59+j*.83),Z*(b-1.59+j*.83)+Y*.548,.066)
					m._box(RUBBER,0,.522,b-1.151,.84,.193,1.496,.051)
	m._box(RUBBER,0,(drop+.293)*.5,b+.042,.916,.343-drop,.241,.068)
	for j in 5: m._box(MATTE,0,drop+.181+j*.242,b+.139,.824,.069,.085,.022)
	pins(b-.533,-.469,.429,1,0.,.079)

func _receiver():
	var hide=front
	var wide=.972 if cannon else .86
	var height=.411 if form not in ["bow","tommy"] else .306
	var last=.513
	var stamped=form in ["ak","ak12","type56","bizon","rpk","ots","svd"]
	if stamped:
		m._barrel(body,hide-.21,.21,.37,.153)
		m._barrel(MATTE,.055,.245,.391,.147)
		m._box(DARK,0,.305,.27,.492,.21,.196,.036)
		m._box(FE,0,.354,.336,.312,.108,.113)
		height=.163
	if form=="mp5":
		m._barrel(MATTE,hide,.462,.405,.125)
		height=.109
	m._panel(body,wide,[hide,.122,hide+.169,height,last-.209,height,last,height-.191,last,-.261,last-.379,-.483,-1.12,-.51,-1.56,-.433,hide+.152,-.499,hide,-.292],.077)
	var plate=stock if form in ["scar","ebr","f2k","p90","arc","tower","sun","svd","ten"] else MATTE
	m._panel(plate,wide+.037,[hide+.068,-.132,-.487,-.125,.266,-.242,.193,-.526,-1.264,-.646,hide+.207,-.609],.036)
	if not antique: grip(-.173,1.02)
	else:
		m._tube(stock,Vector3(0,-.25,-.301),Vector3(0,-1.546,.36),.445,.355)
		m._panel(MATTE,.232,[-1.529,-.286,-1.396,-.896,-1.138,-1.078,.101,-1.097,.012,-.928,-1.158,-.888,-1.403,-.29],.03)
		m._tube(DARK,Vector3(0,-.463,-.94),Vector3(0,-.794,-1.105),.068,.047)
	if form=="lever":
		hoop(FE,Vector3(0,-1.372,.414),Y,Z*1.69,.43,.072,14)
	if bull:
		m._tube(stock,Vector3(0,-.329,-2.413),Vector3(0,-2.01,-1.831),.219,.177)
		m._tube(stock,Vector3(0,-2.01,-1.831),Vector3(0,-2.054,.041),.173)
	if form in ["m4","m4a4","m16","hk","lr"]:
		m._barrel(body,-2.963,.176,.42,.066)
		m._barrel(GUN,-.116,.24,.463,.055)
		m._box(DARK,0,.452,.217,.91,.116,.182,.027)
		for s in [-1.,1.]:
			m._box(MATTE,.424*s,-.31,-1.392,.144,.414,.165,.036)
			m._box(DARK,.459*s,-.252,-.525,.123,.113,.332,.04)
	if magazine not in ["top","tube","helix","quiver"]:
		var w=1.36 if magazine in ["belt","drum"] else 1.16
		m._box(body,0,-.569,seat,.969,.494,w,.076)
		m._box(second,0,-.774,seat,1.,.116,w+.029,.034)
		pins(seat-.369,-.568,.485,2,.699,.049)
	for side in [-1.,1.]:
		m._box(DARK,side*(wide*.502),.043,-1.621,.068,.201,1.632,.016)
		m._box(FE,side*(wide*.522),.035,-1.665,.059,.116,1.389,.022)
		m._box(INK,side*(wide*.55),.048,-1.971,.015,.079,.667,.006)
		for j in 5: m._slash(second,side*(wide*.521),-.101,-.723+j*.125,.223,.054,-.061)
	pins(-.661,-.397,wide*.52,3,.33,.058)
	pins(hide+.28,-.179,wide*.512,1,0,.075)
	stamp(-2.616 if not bull else -1.956,-.407,wide*.528,.89)
	if spec.sight not in ["carry","hip"] and not stamped and not antique:
		_rail(front,.17,height+.029,.46)
	if form in ["mp5","tommy","ak","type56","svd","rpk","lever"]: return
	m._box(body,0,.097,.464,.696,.484,.197,.061)
	m._box(DARK,0,.018,.568,.509,.223,.045,.017)
	m._box(trim,0,.043,.597,.27,.043,.021,.003)

func _rail(za,zb,y,w):
	m._box(MATTE,0,y,(za+zb)*.5,w,.092,zb-za,.027)
	var ticks=maxi(2,int((zb-za)/.196))
	for i in ticks: m._box(GUN,0,y+.074,za+(zb-za)*(i+.5)/ticks,w+.108,.096,.127,.026)

func _jacket():
	var len=front-end
	var mid=(front+end)*.5
	var width=.901 if not cannon else 1.071
	match jacket:
		"laminate":
			m._panel(stock,.881,[end,-.041,end+.161,.058,front,.056,front,-.413,front-.268,-.552,end+.202,-.388],.085)
			m._barrel(GUN,front+.082,end-.31,.183,.254)
			m._panel(stock,.705,[end+.14,.081,end+.264,.495,front-.152,.475,front,.062],.093)
			for i in 3:
				for side in [-1.,1.]: m._box(ROSE if finish=="wood" else MATTE,.363*side,.105,end+.521+i*.48,.068,.114,.337,.032)
			for z in [end,front-.123]: m._box(MATTE,0,0,z,.908,.938,.174,.042)
			if form=="tommy":
				m._panel(WOOD,.678,[end+.04,-.139,end+.23,-1.549,end+.42,-1.86,end+.915,-1.827,end+.68,-.643,front,-.314],.084)
		"slide","wood":
			m._barrel(GUN,bore+.294,front+.12,.198,-.439)
			m._barrel(MATTE,bore+.336,bore+.603,.24,-.439)
			m._box(GUN,0,-.214,bore+.64,.286,.628,.144,.035)
			if form!="pump": _slide(mid,len)
		"tube":
			m._barrel(stock,end,front,.461)
			for i in 4: m._barrel(MATTE,end+.12+i*.227,end+.174+i*.227,.479)
			if form=="aug" and id=="aug":
				m._tube(stock,Vector3(0,-.17,-3.63),Vector3(0,-1.86,-4.),.302,.246,12)
				for i in 6: m._barrel(DARK,-4.67+i*.098,-4.61+i*.098,.241,.16)
			if form=="chey":
				m._tube(DARK,Vector3(0,-.31,-5.992),Vector3(0,-1.661,-5.992),.247,.197)
				m._box(stock,0,-1.561,-5.16,.438,.303,1.883,.098)
		"taper","ribbed":
			m._panel(stock,width,[end,-.193,end+.082,.269,front-.473,.441,front,.366,front,-.351,front-.402,-.488,end+.348,-.312],.071)
			var n=roundi(len*4.79)
			for i in n:
				var ratio=float(i+.511)/n
				if jacket=="ribbed":
					m._box(body,0,-.043,end+ratio*len,width+.049,.58+.302*ratio,.124,.048)
				else:
					for s in [-1.,1.]: m._box(DARK,width*.5*s,.164,end+ratio*len,.044,.122,.126,.028)
			m._box(MATTE,0,.012,end,.781,.681,.168,.049)
		"arc":
			m._panel(stock,1.06,[end,-.09,end+.199,.256,front-.192,.327,front+.641,.269,front+.969,-.384,front+.17,-.716,mid-.142,-.64,end+.204,-.392],.109)
			m._panel(body,1.082,[end+.227,-.116,end+.521,.158,front+.07,.158,front+.379,-.369,mid-.089,-.429],.039)
			for side in [-1.,1.]:
				for j in 5: m._slash(DARK,side*.548,-.241,end+.813+j*.321,.276,.164,-.097)
			if form=="p90":
				hoop(stock,Vector3(0,-.621,-3.258),Y,Z,1.007,.228,16)
		"rotary":
			m._barrel(GUN,front+.44,front-.722,.802)
			m._barrel(MATTE,front-.22,front-.43,.867)
			m._barrel(second,front+.34,front+.14,.849)
			return
		_:
			var bottom=-.515 if not cannon else -.612
			m._panel(stock,width,[end,-.28,end+.138,.394,front,.416,front,bottom,end+.17,bottom],.091)
			var rail=jacket in ["rail","synth","plate"]
			var n=maxi(3,roundi(len/.395))
			if rail:
				_rail(end+.064,front,.442,.399)
				m._box(MATTE,0,bottom,mid,.634,.098,len-.136)
			for s in [-1.,1.]:
				if jacket=="rail": m._box(body,(width*.5+.024)*s,-.019,mid,.144,.358,len-.097,.04)
				for i in n:
					var z=end+len*(i+.5)/n
					var x=s*width*.499
					if jacket=="holes":
						m._tube(DARK,Vector3(x,.03,z),Vector3(x+.021*s,.03,z),.154,.149,10)
						m._tube(INK,Vector3(x+.021*s,.03,z),Vector3(x+.029*s,.03,z),.123,.118,10)
					elif jacket=="synth":
						m._slash(second,x*1.019,-.33,z,.587,.211,-.188)
						m._slash(trim,x*1.033,-.223,z,.434,.079,-.136)
					elif jacket=="rail":
						m._box(GUN,x*1.175,-.023,z,.147,.456,.163,.042)
						m._box(MATTE,x*1.184,-.013,z,.15,.261,.122,.034)
					else:
						m._box(DARK,x,.061,z,.052,.129,.259,.047)
						m._box(body,x,-.183,z,.065,.068,.282,.022)
			m._box(MATTE,0,-.012,end,width,.914,.218,.068)
			if jacket=="synth": m._box(trim,0,.021,end-.093,width+.049,.836,.089,.032)
			pins(end+.33,-.254,width*.511,2,len-.746,.047)

func _slide(mid,len):
	m._barrel(stock,mid-len*.5,mid+len*.5,.367,-.347)
	for j in 10:
		m._barrel(second,mid-len*.47+j*.093*len,mid-len*.47+j*.093*len+.088,.398,-.347)

func _barrel():
	if form in ["bow","gat"]: return
	var radius=.263 if shell else (.207 if cannon else .139)
	m._barrel(MATTE,bore,front+.18,radius)
	m._barrel(GUN,end-.31,end+.161,radius*1.43)
	if form in ["ak","type56","svd","rpk","ots"]:
		m._barrel(GUN,end-.617,end+.143,.139,.28)
		m._tube(GUN,Z*(end-.546)+Y*.286,Z*(end-.882),.145)
		m._barrel(MATTE,end-.801,end-.587,.199)
	if form in ["tommy","bar","chey","mg3","ten"]:
		for i in 8:
			var z=end-.374-i*.118
			m._barrel(GUN,z,z-.042,radius*1.248)
	if form=="helix":
		for side in [-1.,1.]:
			m._tube(GUN,X*.345*side+Z*end,X*.345*side+Z*bore,.214)
			m._tube(R.GOLD,X*.345*side+Z*(bore+.421),X*.345*side+Z*(bore+.156),.273)
			m._tube(INK,X*.345*side+Z*(bore+.111),X*.345*side+Z*(bore-.211),.267)
	var device="brake"
	if shell: device="port"
	if spec.effect=="heavy" or form=="sun": device="heavy"
	if spec.tune=="quiet" or spec.effect=="quiet": device="quiet"
	muzzle(bore,0,radius,device)
	if form=="type56": m._tube(GUN,Z*(-7.66)-Y*.228,Z*(-5.76)-Y*.424,.098,.044)
	if form in ["mg3","rpk","kac","saw","qbu","svd","msr","bar","awm","chey","sun","ten","dsr"] and id!="saw_field":
		var z=end-.241
		m._box(DARK,0,-.224,z,.686,.367,.323,.036)
		for s in [-1.,1.]:
			var a=Vector3(.311*s,-.284,z)
			var b=Vector3(.516*s,-.643,z-1.896)
			m._tube(FE,a,b,.081,.064)
			m._tube(RUBBER,b,b-Z*.21,.127,.112)
			m._tube(MATTE,a-X*.07,a+X*.07,.173,-1,8)

func _auxiliary():
	var kind=Kit.ALT.get(id,"")
	if kind=="bayonet":
		m._box(MATTE,0,-.259,bore+.713,.262,.439,.358,.062)
		m._tube(body,Vector3(0,-.429,bore+1.786),Vector3(0,-.429,bore+.162),.144,-1,10)
		m._box(GUN,0,-.418,bore+.17,.243,.769,.094,.026)
		m._panel(STEEL,.129,[bore+.138,-.297,bore-1.569,-.314,bore-2.557,-.436,bore-1.946,-.604,bore+.138,-.594],.022)
		m._panel(EDGE,.139,[bore-2.54,-.434,bore-1.657,-.518,bore+.08,-.505,bore+.119,-.599,bore-1.773,-.604],.013)
		for side in [-1.,1.]:
			m._box(GUN,.073*side,-.417,bore-.704,.023,.04,1.33,.006)
	elif kind in ["launcher","scatter"]:
		var z=bore+.588
		var y=-.743
		var r=.329 if kind=="launcher" else .241
		m._box(stock,0,-.396,(front+z)*.5,.698,.367,front-z-.134,.074)
		m._barrel(MATTE,z,front+.311,r,y)
		m._barrel(GUN,z-.229,z+.193,r*1.083,y)
		m._barrel(INK,z-.25,z-.207,r*.812,y)
		for j in 7:
			var a=z+.641+j*.177
			m._barrel(body if j%3 else DARK,a,a+.107,r*1.194,y)
		m._barrel(trim,z+.277,z+.374,r*1.054,y)
		m._box(DARK,0,y-.044,front+.077,.736,.591,.747,.084)
		if kind=="scatter":
			m._barrel(GUN,z+.145,front,.14,y-.375)
			m._barrel(trim,z+.142,z+.302,.175,y-.375)
		data.secondary_tip=Vector3(0,y,z-.248)
	if form=="watch":
		# A continuous bottom-feed flywheel braced by a pair of cooling vanes.
		m._tube(DARK,Vector3(-.68,-.453,.833),Vector3(.68,-.453,.833),.754,-1,16)
		for side in [-1.,1.]:
			var p=Vector3(.681*side,-.453,.833)
			m._tube(stock,p,p+X*side*.131,.667,.583,16)
			hoop(trim,p+X*.144*side,Y,Z,.49,.031,12)
			m._tube(body,p+X*side*.143,p+X*.176*side,.288,-1,8)
			for i in 8:
				m._slash(trim,side*.632,-.116,end+.228+i*.431,.184,.239,.177)
		m._barrel(GUN,bore+.321,end+.224,.227)
	elif form=="rush":
		for i in 5:
			var p=Vector3(-.515,.455,-.624-i*.287)
			m._tube(body,p-X*.107,p+X*1.139,.119,.105,8)
			m._tube(trim,p-X*.135,p-X*.102,.094,-1,8)
		m._panel(stock,.479,[-4.,-.361,-4.329,-1.474,-4.778,-1.316,-4.581,-.284],.047)

func _sight():
	var rail=.553
	var z=-1.64
	var dot=spec.sight
	data.height=1.12
	if dot=="hip": return
	if dot=="scope":
		var h=1.284 if cannon else 1.173
		var r=.413 if cannon else .355
		var back=.829 if not bull else .247
		var mouth=back-4.07
		data.height=h
		for a in [back-1.364,back-2.673]:
			m._box(MATTE,0,.704,a,.544,.467,.323,.054)
			m._barrel(GUN,a-.143,a+.143,.334,h)
			m._box(DARK,0,.605,a,.782,.178,.515,.023)
			pins(a,.596,.398,1,0,.059)
		m._barrel(DARK,back,mouth,.246,h)
		m._tube(body,Vector3(0,h,mouth+.991),Vector3(0,h,mouth+.409),.24,r*1.268,16)
		m._barrel(GUN,mouth+.483,mouth+.054,r*1.282,h)
		m._barrel(DARK,mouth+.103,mouth-.097,r*1.309,h)
		m._barrel(0x126573,mouth-.105,mouth-.122,r*1.089,h)
		m._barrel(trim,mouth+.214,mouth+.248,r*1.305,h)
		m._barrel(body,back-.941,back-.096,r,h)
		m._barrel(RUBBER,back-.337,back+.064,r*1.072,h)
		m._barrel(DARK,back+.037,back+.114,r*.956,h)
		m._barrel(0x163943,back+.095,back+.117,r*.794,h)
		m._barrel(0x216374,back+.117,back+.118,r*.655,h)
		m._tube(0x9ecbc8,Vector3(-.115,h+.114,back+.117),Vector3(-.115,h+.114,back+.12),.056)
		for n in 6: m._barrel(MATTE,back-.65+n*.059,back-.625+n*.059,r*1.065,h)
		for axis in [Y,X,-X]:
			var p=Vector3(0,h,back-2.01)
			m._tube(GUN,p,p+axis*.48,.214)
			m._tube(DARK,p+axis*.318,p+axis*.513,.254)
			m._tube(body,p+axis*.513,p+axis*.543,.211)
			m._tube(trim,p+axis*.371,p+axis*.393,.26)
		return
	if dot=="optic":
		var center=Vector3(0,1.154,z)
		var integrated=form in ["aug","p90","f2k","g11","g11box","xm"]
		if integrated:
			var start=front-.659
			var stop=.243
			m._panel(stock,.646,[start-.609,.233,start+.282,1.238,stop-.126,1.238,stop+.19,.39,stop-.58,.32,stop-.659,.873,start+.394,.873,start+.067,.299],.072)
			m._box(body,0,.91,z,.722,.217,2.39,.043)
			center.y=1.333
		else:
			m._box(MATTE,0,.704,z,.669,.348,1.173,.056)
		for j in 2:
			var p=center+Z*(.727-j*1.413)
			hoop(DARK,p,X,Y,.295,.061,16)
			hoop(body,p+Z*.038,X,Y,.34,.059,16)
		for j in 16:
			var along=Vector3(cos(j*TAU/16),sin(j*TAU/16),0)
			m._tube(MATTE,center+along*.327-Z*.674,center+along*.327+Z*.718,.071,-1,6)
		m._tube(GUN,center+Y*.269,center+Y*.501,.174)
		m._tube(trim,center+Y*.436,center+Y*.46,.179)
		m._tube(MATTE,center-X*.289,center-X*.514,.16)
		data.height=center.y
		return
	if dot=="dot":
		m._box(MATTE,0,rail+.103,z,.837,.212,1.511,.052)
		m._box(body,0,.806,z+.257,.723,.246,.855,.067)
		m._box(DARK,0,.807,z+.697,.568,.154,.052,.02)
		for s in [-1.,1.]:
			var foot=Vector3(.397*s,.717,z-.382)
			m._box(DARK,foot.x,1.031,foot.z,.105,.618,.34,.026)
			m._tube(GUN,foot+Y*.587,foot+Y*.703-X*.127*s,.072,-1,8)
			m._box(trim,s*.203,.844,z+.735,.078,.042,.023,.004)
		m._box(GUN,0,1.419,z-.382,.566,.112,.32,.024)
		m._tube(GUN,Vector3(-.376,.723,z),Vector3(-.574,.723,z),.147)
		m._box(FE,0,.986,z+.212,.307,.065,.363,.021)
		data.height=1.175
		return
	var rise=.951 if form!="tommy" else .872
	var distal=bore+.545
	var near=-.296
	if dot=="carry":
		near=-.739
		var far=front-.837 if form!="famas" else -4.74
		m._panel(body,.456,[far-.397,.327,far+.049,1.016,near+.109,1.016,near+.238,.327,near-.105,.327,near-.246,.79,far+.232,.79,far+.097,.327],.055)
		m._box(MATTE,0,1.064,(near+far)*.5,.527,.099,near-far+.169,.024)
		rise=1.347
	else:
		m._box(DARK,0,.579,near,.533,.156,.64,.032)
	var round_post=form in ["mp5","rpk","ak","ak12","type56","sig","ump","an","bizon"]
	if form=="mp5" or form=="sig":
		hoop(MATTE,Vector3(0,rise-.032,distal),X,Y,.253,.044)
	m._panel(MATTE,.267,[distal-.118,.033,distal-.045,rise-.117,distal+.089,rise-.142,distal+.399,.166,distal+.323,.117,distal+.111,rise-.384,distal+.071,.054],.021)
	m._box(DARK,0,rise-.133,distal,.071,.291,.115,.016)
	m._box(0xfffa3a,0,rise-.069,distal+.061,.052,.068,.028,.002)
	for side in [-1.,1.]:
		m._box(MATTE,.19*side,rise-.224,near,.165,.317,.376,.026)
		m._box(trim,.176*side,rise-.134,near+.203,.058,.058,.031,.006)
		if round_post:
			m._tube(DARK,Vector3(.119*side,rise-.263,distal),Vector3(.243*side,rise+.039,distal),.045)
		elif not shell:
			m._box(GUN,side*.18,rise-.142,distal,.061,.297,.217,.021)
	if dot=="carry": hoop(MATTE,Vector3(0,rise,near),X,Y,.189,.04)
	data.height=rise

func _signature():
	if not meta.base.is_empty():
		for s in [-1.,1.]:
			for j in 4: m._slash(trim,.493*s,-.69,seat-.386+j*.127,.177,.046,.127)
	if form=="dsr":
		m._panel(MATTE,.843,[-2.15,-.355,-2.282,-2.03,-3.313,-2.04,-3.31,-.43],.043)
		m._box(body,0,-1.944,-2.78,.891,.174,1.209,.052)
	if form in ["saw","mg3","kac","tower","gat"]:
		var z=front-.964
		var h=1.899 if form=="kac" else 1.276
		m._panel(MATTE,.289,[z-.384,.24,z-.563,h,z+.946,h,z+1.061,.236,z+.814,.236,z+.757,h-.212,z-.272,h-.212,z-.133,.249],.044)
		m._box(RUBBER,0,h-.049,z+.203,.461,.326,1.437,.097)
		for i in 6: m._box(stock,0,h-.049,z-.264+i*.174,.484,.368,.086,.036)
	if form in ["tower","arc","sun","helix"]:
		for s in [-1.,1.]:
			var ctr=Vector3(.568*s,.035,-1.367)
			m._tube(DARK,ctr-X*s*.164,ctr+X*s*.16,.558,.432,8)
			m._tube(second,ctr+X*s*.145,ctr+X*s*.198,.412,.399,10)
			m._tube(trim,ctr+X*s*.2,ctr+X*s*.229,.316,.286,12)
			m._tube(body,ctr+X*s*.214,ctr+X*s*.266,.252,.196,8)
			for j in 3:
				var z=front-.316-j*.817
				m._panel(body,.116,[z,.331,z-.358,.647,z+.317,.614,z+.729,.264,z+.316,-.166],.039,s*.552)
				m._slash(trim,s*.618,.193,z+.21,.265,.115,-.157)
	if form=="bow":
		for s in [-1.,1.]:
			for y in [-.103,.109]:
				var root=Z*(-6.29)+Y*y
				var step=Vector3(1.594*s,y,-6.835)
				var tip=Vector3(3.977*s,y,-5.85)
				m._tube(stock,root,step,.238,.143,8)
				m._tube(body,step,tip,.174,.093,8)
				m._tube(trim,step+Y*.115,tip+Y*.102,.039,.019)
			var p=Vector3(3.977*s,0,-5.845)
			m._tube(DARK,p-Y*.193,p+Y*.193,.381,.381,16)
			m._tube(body,p+Y*.197,p+Y*.224,.315,.313,16)
			m._tube(trim,p+Y*.229,p+Y*.241,.153)
			m._tube(MATTE,p-Y*.258,p+Y*.289,.061)
			m._tube(GUN,p-Z*.353,Vector3(.573*s,.082,-6.173),.019)
			m._tube(DARK,Vector3(.383*s,.29,-6.526),Vector3(.186*s,.459,-2.037),.061)
		m._tube(GUN,Vector3(0,-.146,-6.377),Vector3(0,-.333,-7.136),.091)
		hoop(MATTE,Vector3(0,-.247,-7.42),X,Z,.469,.079)
		data.tip=Vector3(0,.418,-7.607)

func _feeder():
	var z=seat
	match magazine:
		"wheel": _chambers()
		"reservoir":
			for s in [-1.,1.]:
				var x=.502*s
				m._box(body,x,.356,-1.643,.398,.475,6.081,.041)
				m._box(stock,x,.408,-1.661,.404,.226,5.604,.027)
				for i in 14:
					m._box(trim,x*1.417,.363,-3.981+i*.336,.034,.111,.158,.012)
				m._box(MATTE,x,.432,1.348,.449,.667,.204,.062)
				m._box(trim,x,.405,1.461,.21,.188,.021,.023)
		"tube":
			m._barrel(0xad7432,end+.284,front+.294,.157,-.438)
			m._barrel(0xc4a673,front+.201,front+.357,.172,-.438)
		"top":
			var y=.495
			m._box(body,0,y,-1.461,.773,.243,5.416,.074)
			for i in 17:
				var a=Vector3(-.411,y,-3.806+i*.265)
				m._tube(0xbb8f43,a,a+X*.781,.096,-1,8)
			m._box(stock,0,y+.104,-1.579,.831,.097,5.467,.052)
			m._box(MATTE,0,y,-4.303,.88,.41,.476,.072)
		"quiver":
			for i in 3:
				var a=Vector3(.619,.007-i*.184,-6.427)
				m._tube(DARK,a,a+Z*3.369,.043)
				m._tube(trim,a+Z*2.758,a+Z*3.158,.082)
				m._tube(STEEL,a-Z*.342,a,.009,.089,5)
		"helix":
			m._barrel(MATTE,bore+.779,z+.35,.392,-.601)
			for i in 15:
				var a=bore+.897+i*.21
				m._barrel(body,a,a+.068,.413,-.601)
			m._barrel(trim,z-.209,z-.143,.42,-.601)
		"drum":
			var p=Vector3(0,-1.428,z)
			m._tube(MATTE,p-Z*.514,p+Z*.487,1.011,-1,20)
			for s in [-1.,1.]:
				m._tube(stock,p+Z*.466*s,p+Z*.583*s,1.057,1.016,18)
				m._tube(body,p+Z*.586*s,p+Z*.613*s,.852,.826,18)
				m._tube(GUN,p+Z*.614*s,p+Z*.662*s,.279)
				m._tube(trim,p+Z*.668*s,p+Z*.689*s,.119)
			for j in 18:
				var at=p+X.rotated(Z,j*TAU/18.)*.994
				m._tube(body,at-Z*.444,at+Z*.457,.045)
		"belt","power":
			var x=-.552 if magazine=="belt" else 0.
			m._box(MATTE,x,-1.549,z,1.528,1.875,1.615,.117)
			m._box(stock,x,-1.526,z,1.586,1.489,1.656,.086)
			m._box(DARK,x,-.805,z,1.674,.239,1.781,.056)
			m._box(body,x,-2.394,z,1.606,.248,1.721,.032)
			for j in 4:
				m._box(second,x,-1.551,z-.518+j*.341,1.61,1.191,.139,.046)
				m._box(trim if magazine=="power" else MATTE,x-.811,-1.534,z-.536+j*.34,.019,.877,.057)
			if magazine=="belt":
				for i in 8:
					var t=i*.22
					var at=Vector3(-.489-.772*sin(t),-.701+.985*cos(t),z)
					m._tube(0xb99654,at-Z*.299,at+Z*.393,.093,-1,8)
					m._tube(0xd18236,at-Z*.32,at-Z*.636,.075,.019,8)
					m._tube(GUN,at-Z*.071,at+Z*.052,.109)
		_:
			var bend={"arc":-.97,"slant":-.434,"stanag":-.226,"stick":.145}.get(magazine,0.)
			if form=="mp5": bend=-.46
			var deep={"short":1.81,"square":2.352,"stick":3.08}.get(magazine,2.733)
			var off=.312 if magazine=="stick" else .524
			var n=5 if absf(bend)>.14 else 2
			var outline=[]
			for s in [-1,1]:
				for i in n+1:
					var t=float(i if s==-1 else n-i)/n
					outline.append(z+s*off+bend*t*t)
					outline.append(-.556-(deep-.556)*t+bend*.27*t*s)
			m._panel(MATTE,.75,outline,.066)
			for side in [-1.,1.]:
				for j in 3:
					for i in n:
						var t=.132+.772*i/n
						var u=.132+.772*(i+1)/n
						var p=Vector3(.377*side,-.556-(deep-.556)*t,z+(j-1)*off*.51+bend*t*t)
						var q=Vector3(.377*side,-.556-(deep-.556)*u,z+(j-1)*off*.51+bend*u*u)
						m._tube(body,p,q,.053,-1,6)
			m._panel(second,.793,[outline[n*2]-.045,outline[n*2+1]+.088,outline[n*2+2]+.045,outline[n*2+3]+.088,outline[n*2+2]+.045,outline[n*2+3]-.079,outline[n*2]-.045,outline[n*2+1]-.079],.027)
			if id in Kit.HERO: m._box(trim,0,-1.16,z+bend*.107,.814,.102,off*1.963,.021)
	part("mag")
	data.feed=magazine

func _moving_parts():
	if form=="mgl": return
	if form=="gat":
		m._barrel(MATTE,-3.661,bore,.201)
		for i in 6:
			var off=X.rotated(Z,i*TAU/6.)*.497
			m._tube(GUN,off+Z*(-3.853),off+Z*bore,.173)
			m._tube(DARK,off+Z*(bore+.941),off+Z*(bore-.119),.193)
			m._tube(INK,off+Z*(bore-.14),off+Z*(bore-.15),.118)
		for z in [-4.49,-5.073,-6.73,-7.952]:
			m._barrel(body,z,z-.24,.773)
			m._barrel(DARK,z-.066,z-.159,.821)
			m._barrel(trim,z-.138,z-.167,.825)
		part("rotor")
		data.tip=Z*(bore-.19)
	if form=="pump":
		_slide((front+end)*.5,front-end)
		part("pump")
	if form=="bow":
		for s in [-1.,1.]:
			m._tube(RUBBER,Vector3(3.96*s,.196,-5.788),Vector3(0,.448,-2.103),.033)
		part("string")
		var a=Vector3(0,.483,-7.221)
		m._tube(STEEL,a,a+Z*5.176,.04)
		m._tube(BLADE,a,a-Z*.545,.142,.004,4)
		m._tube(trim,a+.21*Z,a+.328*Z,.074)
		m._panel(trim,.062,[-2.71,.482,-2.503,.666,-2.067,.692,-2.186,.482],.011)
		part("arrow")
	else:
		m._box(FE,.496,.077,-1.426,.079,.152,1.42,.025)
		m._tube(MATTE,Vector3(-.386,.117,-1.166),Vector3(-.996,.136,-1.166),.081)
		m._box(GUN,-.948,.129,-1.174,.166,.137,.307,.033)
		if spec.sight=="scope":
			m._tube(FE,Vector3(.396,.112,-.765),Vector3(.908,-.219,-.416),.081)
			m._tube(DARK,Vector3(.904,-.196,-.413),Vector3(1.164,-.356,-.377),.17,.199)
		part("bolt")
