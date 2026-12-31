extends RefCounted

# Online, short-horizon lateral velocity predictor. Only six coefficients and
# observation counts are saved. No position history survives a match.
const DEFAULT=Vector3(.78,.07,.08)
const FLAT=Vector3(1,0,1)
var enabled=true
var weights=[DEFAULT,DEFAULT]
var counts=[0,0]
var dirty=false

func read(cfg):
	enabled=cfg.get_value("game","local_learning",true)==true
	for i in 2:
		var w=cfg.get_value("pursuit","velocity%d"%i,DEFAULT)
		var n=cfg.get_value("pursuit","samples%d"%i,0)
		if w is Vector3 and w.is_finite() and n is int:
			weights[i]=w.clamp(Vector3(.12,-.4,-.45),Vector3(1.1,.4,.45))
			counts[i]=clampi(n,0,9999999)

func write(cfg):
	cfg.set_value("game","local_learning",enabled)
	for i in 2:
		cfg.set_value("pursuit","velocity%d"%i,weights[i])
		cfg.set_value("pursuit","samples%d"%i,counts[i])

func update(slot:int,x:Vector3,observed:float):
	if not enabled or not is_finite(observed) or not x.is_finite() or x.length_squared()<.016: return
	# Normalized least mean squares, with bounded error on abrupt turns.
	var w:Vector3=weights[slot]
	var err=clampf(observed-w.dot(x),-.75,.75)
	w+=x*(.055*err/(.16+x.length_squared()))
	weights[slot]=w.clamp(Vector3(.12,-.4,-.45),Vector3(1.1,.4,.45))
	counts[slot]=mini(9999999,counts[slot]+1)
	dirty=true

func lead(actor,axis:Vector3,history:Dictionary,now:float)->Vector3:
	var v:Vector3=actor.velocity*FLAT
	var slot=0 if actor.id==0 else 1
	var lateral=v.dot(axis)/7.
	var accel=0.
	if not history.is_empty() and history.id==actor.id and history.form==actor._form:
		var elapsed=now-history.t
		var step=actor.position-history.pos
		if elapsed>=.09 and elapsed<=.32 and step.length()<elapsed*12.:
			update(slot,history.x,step.dot(history.axis)/(7.*elapsed))
			accel=clampf((v-history.v).dot(axis)/7.,-1.,1.)
	var x=Vector3(lateral,accel,0. if actor.has_footing() else lateral)
	history.merge({"id":actor.id,"form":actor._form,"pos":actor.position,"v":v,"axis":axis,"x":x,"t":now},true)
	return axis*clampf(weights[slot].dot(x)*7.,-7.5,7.5)
