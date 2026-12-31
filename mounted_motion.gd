extends RefCounted

# One clock for the animated hands and the classic rig. At u=.5 the
# damage has landed. A miss has no pause and carries a little farther.
static func raised(id)->bool:
	return id in ["A064","A113"]

# Fraction of pre-contact time used for acceleration, then the easing
# on the return. All profiles keep the exact hit and ready markers.
const STROKES={
	"A003":Vector2(.26,.18), "A004":Vector2(.27,.17),
	"A033":Vector2(.21,.21), "A035":Vector2(.25,.19),
	"A038":Vector2(.26,.18), "A050":Vector2(.24,.20),
	"A060":Vector2(.34,.12), "A064":Vector2(.39,.27),
	"A077":Vector2(.52,.07), "A080":Vector2(.46,.20),
	"A096":Vector2(.28,.17), "A097":Vector2(.41,.10),
	"A100":Vector2(.37,.25), "A102":Vector2(.20,.21),
	"A108":Vector2(.43,.22), "A113":Vector2(.54,.24),
	"A116":Vector2(.28,.22), "A120":Vector2(.45,.26),
	"A127":Vector2(.20,.24), "A128":Vector2(.49,.19),
	"B006":Vector2(.13,.29), "B036":Vector2(.32,.13)
}

static func travel(id:String,t:float,returning:bool,slow:bool)->float:
	var curve=STROKES.get(id,Vector2(.46 if slow else .23,0.))
	if returning: return t+curve.y*t*t*(1.-t)
	return lerpf(t,t*t*t,curve.x)

static func take(pose,id,stock:bool,u:float,landed:bool):
	var gather=smoothstep(0.,.23,u)*(1.-smoothstep(.27,.465,u))
	var drive=smoothstep(.28,.50,u)*(1.-smoothstep(.50,.84,u))
	var recover=sin(PI*smoothstep(.50,.87,u))
	var follow=0. if landed else sin(PI*smoothstep(.50,.72,u))
	var shift:Vector3
	var turn:Vector3
	if stock:
		# Cock the muzzle up to the right, roll the grip across, then
		# lift clear to the left. A077 only has its neutral grip take
		# and A108 supplies an axial thrust without a stock rotation.
		turn=Vector3(.47,-.29,.29)*gather+Vector3(.28,.04,-.21)*recover
		shift=Vector3(.007,.009,-.008)*gather+Vector3(-.005,.003,-.010)*drive
		if id in ["A077","A108"]:
			turn+=Vector3(-.21,1.21,-.46)*drive
			shift+=Vector3(-.004,0.,-.024)*drive
		turn+=Vector3(-.061,.089,-.12)*follow
	elif id=="B036":
		# The off-hand knife crosses below the pistol. Leave a lane for
		# the returning hand without a second forward jab of the barrel.
		turn=Vector3(.03,.049,.12)*gather+Vector3(-.04,-.03,-.04)*drive
		shift=Vector3(.003,.002,.001)*gather+Vector3(.004,-.001,-.008)*drive
		shift.x-=.004*follow
	elif raised(id):
		# Chop down from above the shoulder rather than winding up at
		# hip level like a short straight thrust.
		turn=Vector3(.61,-.10,.47)*gather+Vector3(.053,.055,-.15)*drive
		turn.x-=.17*follow
		shift=Vector3(.004,.023,-.008)*gather+Vector3(-.011,.008,-.014)*drive
	else:
		turn=Vector3(-.068,-.061,-.16)*gather+Vector3(.061,.076,.063)*drive
		shift=Vector3(.003,.001,.001)*gather+Vector3(-.012,.006,-.015)*drive
		shift.z-=.006*follow
	# Rotate around the sampled grip. The muzzle, hands and all animated
	# attachments share this transform, including alternate finishes.
	var pivot=pose.transform*pose._world[49].origin
	var rotation=Basis.from_euler(turn)
	pose.transform=Transform3D(rotation,pivot-rotation*pivot+shift)*pose.transform

static func camera(g,u:float):
	# Axial movement and roll only. Keep the centre ray fixed during
	# the strike and leave the contact pulse to the normal hit code.
	var stock=g.Kit.ALT[g.aux.last_id]=="butt"
	var gather=smoothstep(0.,.215,u)*(1.-smoothstep(.26,.45,u))
	var push=smoothstep(.303,.5,u)*(1.-smoothstep(.50,.765,u))
	var roll=(.012*gather-.016*push) if stock else (.009*gather-.006*push)
	g.cam.position+=g.cam.basis.z*(.021*gather-.048*push)
	g.cam.basis*=Basis(Vector3.BACK,roll)
