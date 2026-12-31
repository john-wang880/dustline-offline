extends RefCounted

# A short recording of the actual soles. Trace data stays in memory for one
# jump only. The landing score is still determined by traversal, never here.
const UP=Vector3.UP
const FLAT=Vector3(1.,0.,1.)
const MAX_SAMPLES=96
var points=PackedVector3Array()
var launch=Vector3.ZERO
var goal=Vector3.ZERO
var half=Vector3.ZERO
var along=Vector3.FORWARD
var right=Vector3.RIGHT
var plane=Vector3.ZERO
var apex=Vector3.ZERO
var held=0.
var kind=""
var tip=""
var distance=0.
var has_launch=false
var stage=-1

func reset():
	kind=""
	points.clear()
	has_launch=false
	stage=-1
	tip=""
	distance=0.
	held=0.

func start(g,t,launched:bool):
	reset()
	var p=g.player
	var course=g.courses()[g.drill]
	stage=g.progress
	goal=t.target
	half=Vector3(t.zone.x,0.,t.zone.y)
	# The first three courses allow a forgiving longitudinal checkpoint.
	# For jump advice the face of the box is a better reference.
	if not "xs" in course: half.z=minf(half.z,1.42)
	launch=p.position-p.get_position_delta()
	if launched: launch.y=p.takeoff_y
	has_launch=launched
	apex=launch
	plane=launch
	points.append(launch)
	var prev=t.checkpoint(course,stage-1) if stage else course.start
	var delta=(goal-prev)*FLAT
	# Use the course direction, not the view or current velocity. A drift
	# to the side then has a consistent sign even after a mouse turn.
	along=Vector3.RIGHT*signf(delta.x) if absf(delta.x)>absf(delta.z) else Vector3.BACK*signf(delta.z)
	right=along.cross(UP)

func sample(p):
	if stage<0 or points.size()>=MAX_SAMPLES or not kind.is_empty(): return
	points.append(p.position)
	held=maxf(held,p.tuck_ratio)
	if p.position.y>apex.y: apex=p.position

# A sloping surface may arrest descent just before the target height.
# Extrapolate the last free-flight velocity over that small distance only.
# Never change the real actor or use the velocity after collision response.
func crossing_after_contact(gravity:float):
	if not has_launch or points.size()<4 or points[-1].y<=goal.y: return
	var a=points[-2]
	var dt=1./float(Engine.physics_ticks_per_second)
	var v=(a-points[-3])/dt-UP*(.5*gravity*dt)
	if v.y>=0. or a.y<goal.y: return
	var t=(v.y+sqrt(v.y*v.y+2.*gravity*(a.y-goal.y)))/gravity
	if t>0. and t<.19:
		var expected=a+v*t-UP*(.5*gravity*t*t)
		expected.y=goal.y
		points.append(expected)

func diagnose()->String:
	if not kind.is_empty(): return tip
	if not has_launch:
		kind="walk"
		tip="走出了边沿   离开平台前按空格"
		return tip
	# The position on the street is misleading. Inspect the descending
	# crossing of the intended height, even on a long drop or a late tuck.
	var best=0
	for i in range(1,points.size()):
		if points[i].y>points[best].y: best=i
	apex=points[best]
	plane=apex
	for i in range(best+1,points.size()):
		var a=points[i-1]
		var b=points[i]
		if a.y>=goal.y and b.y<=goal.y and a.y>b.y:
			plane=a.lerp(b,(a.y-goal.y)/(a.y-b.y))
			break
		if absf(b.y-goal.y)<absf(plane.y-goal.y): plane=b
	var missing=goal.y-apex.y
	var side=(plane-goal).dot(right)
	var travel=(plane-goal).dot(along)
	var lateral=absf(side)-half.dot(right.abs())
	var forward=absf(travel)-half.dot(along.abs())
	if missing>.014:
		kind="low"
		distance=missing
		if goal.y-launch.y>1.92: tip="起点太低   先站上上一层平台"
		elif held>.91: tip="还差 %.2f 米   再早一点收腿"%distance
		else: tip="还差 %.2f 米   跳起后按住 Ctrl"%distance
	elif lateral>.005 and lateral>forward:
		kind="right" if side>0. else "left"
		distance=lateral
		tip=("偏右 %.2f 米   向左修正" if side>0. else "偏左 %.2f 米   向右修正")%distance
	elif forward>.005 and travel>0.:
		kind="over"
		distance=forward
		tip="冲过落区 %.2f 米   提前松开方向键"%distance
	elif forward>.005:
		kind="short"
		distance=forward
		tip="距落区 %.2f 米   靠近边沿再起跳"%distance
	else:
		kind="lip"
		tip="没站稳   对准落区中心再跳"
	return tip

# Top-down view for lateral mistakes. All other jumps use a side view
# aligned to the intended approach. Units on each axis are metres.
func _view(p:Vector3,overhead:bool):
	var d=p-launch
	return Vector2(d.dot(right),d.dot(along)) if overhead else Vector2(d.dot(along),d.y)

func _pixel(at:Vector2,scale:Vector2,origin:Vector2):
	return origin+at*scale

func draw(h,x:float,y:float):
	if kind.is_empty() or kind=="walk" or points.size()<2: return
	var overhead=kind=="left" or kind=="right"
	var ledge=_view(goal,overhead)
	var room=Vector2(half.dot(right.abs()),half.dot(along.abs())) if overhead else Vector2(half.dot(along.abs()),0.)
	var lower=(ledge-room).min(Vector2.ZERO)
	var upper=(ledge+room).max(Vector2.ZERO)
	var track=PackedVector2Array()
	var floor_y=minf(launch.y,goal.y)-.48
	for point in points:
		if point.y<floor_y: break
		var pt=_view(point,overhead)
		track.append(pt)
		lower=lower.min(pt)
		upper=upper.max(pt)
	if track.size()<2: return
	var span=(upper-lower).max(Vector2(.1,.1))
	var scale=Vector2(376.,-82.)/span
	var origin=Vector2(x-188.,y+126.)-lower*scale
	h.cut(x-226,y,452,160,Color("081a28f2"),10)
	h.rect(x-210,y,64,3,h.CYAN)
	h.txt("第 %d 跳   "%(stage+1)+("俯视" if overhead else "侧视"),x-202,y+20,16,h.WHITE)
	h.txt("最高  %.2f m"%(apex.y-launch.y),x+42,y+20,15,h.CYAN,1.)
	h.txt("目标  %+.2f m"%(goal.y-launch.y),x+201,y+20,15,h.GOLD,1.)
	var at=_pixel(ledge,scale,origin)
	var r=room*scale.abs()
	if overhead:
		var zone=Rect2(at-r,r*2.)
		h.draw_rect(zone,Color("f4b75536"))
		h.draw_rect(zone,h.GOLD,false,2.)
	else:
		h.rect(at.x-r.x,at.y,r.x*2.,y+134.-at.y,Color("f4b75528"))
		h.line(at.x-r.x,at.y,at.x+r.x,at.y,h.GOLD,2.6)
		h.draw_dashed_line(Vector2(x-191.,at.y),Vector2(at.x-r.x,at.y),Color("ffd38172"),1.,5.)
		h.line(origin.x-13.,origin.y,origin.x+8.,origin.y,h.WHITE,2.)
	var path=PackedVector2Array()
	for p in track: path.append(_pixel(p,scale,origin))
	h.draw_polyline(path,h.CYAN,2.8,true)
	h.draw_circle(path[0],3.7,h.WHITE,true,-1.,true)
	var marker=_pixel(_view(plane,overhead),scale,origin)
	h.draw_circle(marker,6.5,h.INK,true,-1.,true)
	h.draw_circle(marker,4.4,h.RED,true,-1.,true)
	h.txt("起跳",x-186,y+144,14,h.WHITE)
	h.txt("实际轨迹",x-84,y+144,14,h.CYAN)
	h.txt("落区",x+29,y+144,14,h.GOLD)
	h.txt("最高点" if kind=="low" else "经过落区高度",x+181,y+144,14,Color("ff957f"),1.)
