extends RefCounted

# Original procedural one-shots, no sampled weapon audio. Keep action noises
# independent of the muzzle transient so an interrupted pump does not play.
static func render(m):
	# Muzzle crack length, pressure decay, pitch, metal pitch and mix weight.
	for x in [
		["service",.033,.169,184.,931.,.81],
		["smg",.024,.113,269.,1513.,.72],
		["sidearm",.027,.146,247.,1188.,.78],
		["cylinder",.044,.191,169.,776.,.84],
		["buck",.058,.224,133.,493.,.89],
		["sniper",.068,.287,118.,528.,.915],
		["belt",.026,.169,157.,758.,.77],
		["rotary",.019,.093,145.,357.,.735],
		["cannon",.067,.366,102.,391.,.92]]:
		var label=x[0]
		var pop=x[1]
		var boom=x[2]
		var pitch=x[3]
		m._noise(0.,pop*.69,3.36,1430,9720,.0008,.463)
		m._noise(.002,pop*1.339,3.73,438,5080,.001,.263)
		m._noise(.004,boom,4.08,pitch*.53,1430,.003,.319)
		m._ring(.001,boom*.8,1.482,pitch*1.56,pitch*.417,.001)
		m._ring(.003,pop*1.72,.62,pitch*3.41,pitch*1.247)
		if label in ["cannon","sniper","buck","cylinder"]:
			m._noise(.021,boom*1.382,3.28,72,810,.009,.285)
			m._noise(.036,boom*.953,1.93,573,4746,.011,.36)
			m._ring(.013,boom*.844,1.02,106.,52.,.009)
			m._reflections()
		match label:
			"buck":
				for i in 6: m._noise(.0008+i*.00193,.025,1.31,580+i*318,8770,.001,.329)
			"sniper":
				m._noise(.112,.511,2.1,98,1472,.019,.461)
				m._noise(.231,.42,1.082,219,2378,.026,.325)
				m._ring(.042,.197,.312,2283,2214)
			"cannon":
				m._air(.013,.332,.372,287.,49.,2.73)
				m._noise(.067,.421,2.93,105,976,.066,.271)
			"belt","rotary":
				m._clack(.024,.799,x[4])
				m._clack(.046,.546,x[4]*1.49)
				m._ring(.003,.08,.459,pitch*4.,pitch*3.81)
			"cylinder":
				m._clack(.066,.741,607.)
				m._ring(.045,.157,.213,2094.,2014.)
			_:
				m._clack(pop+.012,.624,x[4])
				m._clack(pop+.046,.491,x[4]*.54)
				m._noise(.037,.237,1.051,191,1861,.009,.367)
		m._save(label,x[5])

	m._ring(0.,.111,1.44,639.,95.,.001)
	m._noise(0.,.067,2.37,213,1808,.001,.23)
	m._noise(0.,.022,.87,1404,6213)
	m._clack(.026,.74,1207)
	m._clack(.057,.43,632)
	m._air(.012,.115,.461,664.,182.,.616)
	m._save("suppressed",.62)

	for c in [["action",1.],["pump",.671]]:
		m._clack(0.,1.04,821.*c[1])
		m._noise(.01,.114,.93,697.,4590.,.026,.435)
		m._ring(.019,.086,.273,2172.*c[1],923.*c[1])
		m._clack(.091,.937,436.*c[1])
		m._noise(.097,.083,.978,313,4176,.018,1.333)
		m._clack(.156,1.173,721.*c[1])
		m._ring(.163,.071,.51,318,118)
		m._ring(.168,.113,.123,1930.*c[1],1876.*c[1])
		m._save(c[0],.665)
	# Bowstring flex, elastic snap and the compressor valve.
	m._clack(0.,.934,513)
	m._air(.004,.173,.269,1023.,293.,1.711)
	for j in range(1,5): m._ring(.004,.379/j,.533/j,427*j,186*j)
	m._noise(.064,.181,.68,713,4196,.013,.194)
	m._save("string",.74)
	m._ring(0.,.184,.98,852,109)
	m._ring(.006,.089,.441,1217,307)
	m._noise(0.,.061,1.39,754,6337,.004,.29)
	m._air(.008,.164,.37,741.,114.,.977)
	m._save("elastic",.726)
	m._noise(0.,.146,1.28,1607,9212,.006,.396)
	m._ring(.003,.159,1.262,422,67)
	m._air(.011,.245,.329,967.,98.,1.991)
	m._save("snowball",.777)
	m._noise(.0,.182,3.54,149,2361,.003,.266)
	m._noise(.003,.247,2.33,53,692,.011,.383)
	m._ring(.002,.182,1.461,174,53)
	m._save("impact_pop",.841)
	m._noise(.0,.193,1.981,1504,9884,.009,.471)
	for j in 9:
		var f=m._rng.randf_range(1578.,6892.)
		m._ring(j*.013,.179,.246,f,f*.891)
	m._save("shatter",.711)
	for j in 7:
		var at=.014*j
		m._noise(at,.018,2.1,179,8837)
		m._ring(at,.038,.47,3119.-j*219,526.)
	m._noise(.002,.168,.975,915,4239,.018,.19)
	m._save("jump_arc",.703)

	# Heads made of wood and knurled steel have lower resonances than blades.
	for lethal in [false,true]:
		m._noise(0.,.036,2.773,258,3604,.001,.229)
		m._noise(.003,.126,3.267,128,1151,.004,.122)
		m._ring(.003,.092,1.77,206,53,.002)
		m._ring(.009,.084,.821,367,172)
		m._clack(.0,.688,483)
		m._air(.014,.077,.389,248.,97.,1.713)
		if lethal: m._stamp()
		m._save("bash_finish" if lethal else "bash",.834)
	m._ring(.003,.21,.691,293.,981.,.033)
	m._noise(.003,.128,.91,712,4627,.014,.293)
	m._clack(.073,.679,1274)
	m._save("ignite",.53)
	m._noise(.003,.138,.812,795,6772,.034,.51)
	m._ring(.0,.262,.417,150.,87.,.017)
	m._ring(.007,.246,.347,761.,123.,.019)
	m._air(.111,.144,.695,657.,137.,2.943)
	m._noise(.153,.098,1.362,1486.,7587.,.067,.43)
	m._save("hum",.61)
	m._clack(0.,1.14,692)
	m._noise(.021,1.527,.879,984,7635,.114,.446)
	m._noise(.016,.227,1.61,419,3654,.016,.559)
	m._save("smoke",.633)
	m._noise(.0,.182,2.4,821,7038,.002,.21)
	m._ring(.021,.389,.174,3201.,3033.,.004)
	m._save("flash",.677)
