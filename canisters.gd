extends "res://workbench.gd"

# The released projectile uses the same shell scaled to world units.
func build():
	var base=Kit.PAINT[id]
	var top=.62
	match form:
		"tube":
			m._tube(body,-Y*.954,Y*.734,.458,-1,16)
			for j in 7:
				m._tube(DARK,Y*(-.927+.237*j),Y*(-.844+.237*j),.473,-1,16)
			m._tube(stock,Y*.243,Y*.657,.479,-1,16)
			m._tube(base,Y*.426,Y*.52,.486,-1,16)
			for k in 10:
				var normal=X.rotated(Y,TAU*k/10.)
				for j in 4:
					var pos=normal*.451-Y*(.047+j*.227)
					m._tube(INK,pos,pos+normal*.027,.073,.067,8)
			m._tube(GUN,-Y*.979,-Y*.843,.481,-1,16)
			top=.731
		"twin":
			for s in [-1.,1.]:
				var p=Z*s*.307
				m._tube(R.SCARLET,p-Y*.721,p+Y*.723,.328,-1,12)
				for y in [-.683,.541]: m._tube(R.GOLD,p+Y*y,p+Y*(y+.11),.335,-1,12)
				m._tube(MATTE,p-Y*.736,p-Y*.684,.31,-1,12)
				m._tube(R.GOLD,p+Y*.724,Y*.883,.063)
				m._slash(trim,-.33,.073,.307*s-.079,.273,.159,.068)
			m._box(DARK,0,-.179,0,.713,.138,1.106)
			top=.762
		"sweet":
			m._joint(stock,O,.617)
			for j in 11:
				var a=X.rotated(Z,TAU*j/11.)
				m._tube(R.WHITE if j%2==0 else second,a*.512-Z*.237,a.rotated(Z,.418)*.559+Z*.169,.085,.06,8)
			for side in [-1.,1.]:
				m._tube(stock,Z*side*.431,Z*side*1.028,.12,.298,6)
				m._tube(trim,Z*side*.594,Z*side*.726,.171,.221,8)
			top=.529
		"pumpkin":
			for i in 9:
				var axis=Z.rotated(Y,i*TAU/9)
				var orange=0xe16513 if i%2 else 0xd1570a
				m._tube(orange,axis*.124-Y*.627,axis*.419-Y*.081,.122,.292,10)
				m._tube(orange,axis*.419-Y*.081,axis*.228+Y*.443,.292,.197,10)
			m._tube(0x465329,Y*.212,Y*.707,.299,.127,10)
			for side in [-1.,1.]:
				m._panel(INK,.038,[side*.085,.088,side*.319,.16,side*.334,-.006,side*.189,-.067],.014,-.637)
			m._panel(DARK,.038,[-.414,-.14,-.078,-.269,-.039,-.22,.11,-.216,.126,-.269,.363,-.15,.197,-.362,-.216,-.339],.017,-.631)
			top=.576
		"disc":
			m._tube(0xba662b,-X*.335,X*.334,.786,-1,24)
			for j in 16:
				var a=Y.rotated(X,j*TAU/16)
				m._tube(0xc07831,a*.719-X*.318,a*.719+X*.319,.13,-1,8)
			for s in [-1.,1.]:
				hoop(0xf0a541,X*.34*s,Y,Z,.57,.043,20)
				hoop(0xe79936,X*.34*s,Y,Z,.45,.028,8)
				for j in 6: hoop(0xeaa039,X*.36*s+Y.rotated(X,j*TAU/6)*.23,Y,Z,.119,.038,8)
			top=.762
		"heart":
			m._panel(stock,.689,[-.66,.313,-.498,.579,-.229,.642,0,.481,.216,.642,.469,.579,.66,.328,.615,-.079,0,-.759,-.623,-.117],.176)
			for side in [-1.,1.]:
				m._box(R.WHITE,side*.354,.06,0,.066,.147,.635,.013)
				m._box(R.WHITE,side*.354,.06,0,.068,.571,.148,.019)
			top=.457
		"prism":
			m._tube(R.OBSIDIAN,-Y*.664,Y*.498,.503,.533,10)
			for k in 10:
				var axis=X.rotated(Y,TAU*k/10.)
				m._tube([R.LAVA,R.GOLD,R.MINT,R.CYAN,R.PLASMA][k%5],axis*.492-Y*.528,axis*.508+Y*.421,.127,.151,5)
			for y in [-.632,.338]:
				m._tube(stock,Y*y,Y*(y+.161),.608,-1,10)
			m._tube(trim,Y*.481,Y*.654,.512,.346,10)
		"crystal":
			m._tube(GUN,-Y*.646,Y*.634,.414,-1,8)
			for k in 8:
				var dir=X.rotated(Y,TAU*k/8)
				m._tube(R.GLACIER,dir*.327-Y*.586,dir*.455+Y*.165,.142,.217,6)
				m._tube(R.ICE,dir*.455+Y*.165,dir*.293+Y*.608,.213,.022,6)
			m._tube(R.WHITE,-Y*.698,-Y*.525,.411,.516,8)
		_:
			m._tube(MATTE,-Y*.681,Y*.412,.486,.582,12)
			for i in 10:
				var a=X.rotated(Y,TAU*i/10)
				for j in 4:
					var p=a*(.414+.023*j)+Y*(-.664+.257*j)
					m._tube(stock if j!=3 else body,p,p+Y*.193,.168+j*.009,-1,6)
			m._tube(body,Y*.339,Y*.679,.581,.293,12)
			m._tube(trim,Y*.422,Y*.506,.534,.48,12)
			m._tube(DARK,-Y*.761,-Y*.657,.421,.517,12)
			top=.646
	_cap(top)
	part("shell")
	if not display: R.new(m,data)._throw_hand(rig)

func _cap(h):
	var p=Y*h
	m._tube(GUN,p-Y*.094,p+Y*.157,.321,.224,12)
	m._box(MATTE,0,h+.193,0,.493,.221,.371,.047)
	m._panel(FE,.23,[-.157,h+.378,.358,h+.371,.784,h+.11,.837,h-.797,.742,h-.809,.636,h+.026,.297,h+.287,-.157,h+.283],.02,.091)
	m._tube(STEEL,p-X*.297+Y*.237,p+X*.313+Y*.237,.064)
	var c=p-X*.306+Y*.173-Z*.307
	hoop(EDGE,c,Y,Z,.284,.026,16)
	m._box(0xeb752b,-.203,h+.251,-.227,.132,.101,.226,.02)
