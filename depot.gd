extends "res://fort.gd"

# The three practice starts are part of the live map. Targets are landing
# surfaces in order, in world space. A running jump can skip a low step.
const START = [
	Vector3(0,.04,22),Vector3(-5,0,17),Vector3(-17,0,15),Vector3(14,0,14),
	Vector3(15.4,0,-4),Vector3(-5,0,-17),Vector3(8,0,6),Vector3(-20,0,-17.5),
	Vector3(7,0,18),Vector3(18,0,-18),Vector3(1,0,-6),Vector3(-11,0,-5)]
const POSTS = [
	Vector3(0,0,22),Vector3(-6,3.65,10),Vector3(-10,3.65,11),Vector3(4,3.65,9),
	Vector3(18.76,4.85,5),Vector3(-2,5.1,-12),Vector3(8,3.65,11),Vector3(-18,0,-4),
	Vector3(5,0,14),Vector3(9,0,-18),Vector3(1,0,-6),Vector3(-12,0,1)]
const RESERVES = [
	Vector3(-26,0,-17),Vector3(25.65,0,-13.38),Vector3(-1,0,-18.5),Vector3(-8,0,23),
	Vector3(-4,0,4),Vector3(-12,0,-4),Vector3(24,0,22),Vector3(10,0,-5)]
const AMMO = [
	Vector3(-7,3.65,11.6),Vector3(8,3.65,8),Vector3(22,4.85,3),
	Vector3(-18,0,-2),Vector3(1,5.1,-11),Vector3(-1,0,-19),Vector3(6,0,.4)]
const DRILLS = [
	{"title":"货箱连跳","start":Vector3(0,.04,22),"heights":[1.22,2.44,3.65],"centers":[17.6,14.75,9.7],
	 "hint":"向前跑到箱前起跳，按住空格连跳上卸货台"},
	{"title":"贴墙踏板","start":Vector3(-28.17,.04,17.1),"heights":[1.2,2.4,3.6,4.8],"centers":[13.2,10.55,7.9,5.25],
	 "hint":"贴左墙连跳，松开方向键停在窄台上"},
	{"title":"高箱收腿","start":Vector3(21,.04,21.2),"heights":[1.72,3.44,4.85],"centers":[16.55,13.64,10.74],
	 "hint":"按住空格，起跳后按住 Ctrl 收腿越过高箱"}]
const RUST = 0x9E4930
const STRIPE = 0xE5AD53
const INK = 0x292D2B

# A flat-ground navigation mesh cannot express jumps. A pursuer approaching
# a stack from its low end can instead follow the same line as the player.
func jump_lane(p:Vector3,goal:Vector3) -> Vector3:
	if goal.y<1.1: return V
	for route in DRILLS:
		var lane:float=route.start.x
		if absf(p.x-lane)>1.48 or absf(goal.x-lane)>3.0: continue
		if p.z>route.start.z+1.8 or p.z<route.centers.back()+.4: continue
		if goal.z>route.centers.front()+1.15 or goal.z>p.z-.4: continue
		if goal.z<route.centers.back()-3.: continue
		if p.y>=goal.y-.24 and p.z<goal.z+2.7 and route!=DRILLS[1]: continue
		var dx=clampf(lane-p.x,-.92,.92)
		return Vector3(dx,0,-1.).normalized()
	return V

# Walk into takeoff range before trying to reach the first shelf. Starting
# behind the drill mark used to waste a jump against the face of the board.
func in_jump_range(p:Vector3):
	var west=DRILLS[1]
	return absf(p.x-west.start.x)>1.48 or p.y>.38 or p.z-west.centers[0]<=3.46

# A higher leap spends longer in the air. Set run-up speed at takeoff so
# each 1.54 m board is still under the feet on the descending arc.
func landing_pace(p:Vector3,rise:float,gravity:float) -> float:
	var route=DRILLS[1]
	if absf(p.x-route.start.x)>1.48: return 4.2
	for i in route.heights.size():
		var dy:float=route.heights[i]-p.y
		var run:float=p.z-route.centers[i]
		if dy<.2 or run<.25: continue
		var time=(rise+sqrt(maxf(0.,rise*rise-2.*gravity*dy)))/gravity
		return clampf(run/time,1.7,4.55)
	return 4.2

func location(p:Vector3):
	if p.x < -25: return "西墙踏板"
	if p.z < -14: return "北站台"
	if p.z < -9: return "过街廊桥" if p.y>4 else "桥下通道"
	if p.x < -8 and p.z < 4: return "一号仓库"
	if p.x > 15: return "水泵房" if p.z<12 else "高箱区"
	if p.z < 6: return "转运广场"
	if p.z < 13: return "卸货台" if p.y>3 else "装卸通道"
	return "南货场"

func _light():
	var e=super._light()
	sun.light_color=Color("fff7e9")
	sun.light_energy=1.04
	e.sky.sky_material.sky_top_color=Color("1e5380")
	e.sky.sky_material.sky_horizon_color=Color("b4ccde")
	e.sky.sky_material.sky_curve=.63
	e.ambient_light_color=Color("d2e4ff")
	e.fog_density=.0047
	sun.position=Vector3(30,48,21)
	sun.look_at(V,Y)
	sun.directional_shadow_max_distance=63
	sun.shadow_bias=.105

func _ground():
	collider(Vector3(0,-.2,0),Vector3(62,.4,56))
	# Recessed access lids and patches of coarse sand sit flush with the paving.
	for p in [Vector3(-5,.004,16),Vector3(-1,.004,2),Vector3(13,.004,-5),Vector3(-10,.004,-18)]:
		ring(p,.63,.63,.012,IRON,24)
		ring(p+Y*.012,.54,.54,.008,0x4B4641,24)
		for i in 9:
			box(p+X*(i-4)*.101+Y*.024,Vector3(.045,.008,.87-.023*(i-4)**2),IRON)
	for i in 100:
		var pt=Vector3(rng.randf_range(-28,28),.001,rng.randf_range(-25,25))
		var r=rng.randf_range(.012,.067)
		ring(pt,r,r*.7,r*.47,0x907D6B,5)

func _load(x:float,z:float,w:float,d:float,rise:float,count:int=1,style:int=0,base:float=0.):
	for i in count:
		Cargo.build(self,x,z,w,d,rise,base+rise*i,(style+i*2)%3)

func _masonry(x:float,z:float,w:float,d:float,h:float,color:int=PALE,base:float=0.):
	slab(x,z,w,d,h,color,base)
	box(Vector3(x,base+h-.105,z),Vector3(w+.064,.21,d+.064),0xE3D9C9)
	box(Vector3(x,base+h-.256,z),Vector3(w+.028,.09,d+.028),0x989797)
	if h>=2.8:
		box(Vector3(x,base+.375,z),Vector3(w+.038,.75,d+.038),LIME)

func _edge(a:Vector3,along:Vector3,count:int):
	var b=Basis.looking_at(Y.cross(along),Y)
	for i in count:
		box(a+along*(i*.48),Vector3(.205,.26,.025),0xB98440,b*Basis(Z,-.41))

func _courtyard():
	_dock()
	_gallery()
	_pump()
	_viaduct()
	# Broken stacks give the lower courtyard both short cover and escape hops.
	_load(-9,18,2,1.9,1.34,2)
	_load(-6.95,18.24,2,1.42,1.18)
	_load(-9.22,16.05,1.56,1.9,1.34,1,1)
	_load(10.7,19,2,2,1.32,1,1)
	_load(12.76,19,2,2,1.32,2)
	_load(5.7,-3.9,2.12,2,1.28,2)
	_load(5.7,-1.84,2,2,1.28)
	_load(7.78,-3.9,1.94,2,1.18,1,2)
	_load(-4.7,.2,2.4,2.34,1.3,1,2)
	_load(-4.7,-2.19,2.4,2.34,1.3,2,1)
	_load(-19,-21,2.2,2.1,1.31,2,2)
	_load(-16.8,-21,2,2,1.27)
	_load(9,-21.5,2.4,2.32,1.34,2)
	_load(11.4,-21.5,2.3,2.32,1.34,1,1)
	_load(23,-5,2.1,2,1.24,2)
	_load(23,-7.06,2.1,2,1.24)
	_masonry(-14.8,-16.6,7.7,1.22,1.18,LIME)
	_masonry(15,17.4,1,4.4,1.22,LIME)
	_masonry(-21.6,12,1.4,6,1.15,LIME)

func _dock():
	# Crates lead straight up to the overlook. Below it two open dispatch
	# lanes let late arrivals break sight lines and get to the ladders.
	_load(0,17.6,2.34,2.3,1.22)
	_load(.24,14.75,2.36,2.32,1.22,2)
	_load(2.63,14.75,2.34,2.32,1.22,1,2)
	_masonry(-2,9.7,1.6,5.4,3.14,LIME)
	_masonry(6.2,9.7,2.4,5.4,3.14,LIME)
	_masonry(10.4,9.7,1.2,5.4,3.14,LIME)
	slab(4.1,9.7,13.8,5.4,.51,PAVING,3.14)
	for z in [7.,12.4]:
		box(Vector3(4.1,3.38,z),Vector3(13.84,.34,.08),IRON)
		for i in 2: _edge(Vector3(-2.54+i*8.2,3.38,z+(.06 if z>10 else -.06)),X,11)
	for x in [-1.1,4.9,7.5,9.7]:
		for z in [7.3,12.1]:
			box(Vector3(x,1.55,z),Vector3(.2,3.14,.27),IRON)
			for i in 3: box(Vector3(x,.48+i*.4,z),Vector3(.212,.17,.28),STRIPE)
	ramp(13.5,10,3.7,5,3.65,PI*.5)
	ladder(6.25,6.83,3.65,PI)
	_load(5.9,11.15,1.95,1.96,1.28,1,1,3.65)
	_masonry(1,7.39,4.1,.78,.91,LIME,3.65)
	# Leave 2.2 m of open sky between the two sides of the loading bay.
	_masonry(-9,10.2,8,4.4,3.65,LIME)
	ramp(-16.6,10.2,3.6,7.2,3.65,-PI*.5)
	ladder(-10.9,12.58,3.65,0)
	_load(-11.7,9.4,2,2,1.28,1,2,3.65)
	bridge(Vector3(-8.45,3.65,8),Vector3(-8.45,4.8,3),1.92)

func _gallery():
	# Levels along the west boundary end in a continuous upper fire escape.
	for i in 3:
		var z=13.2-i*2.65
		var h=1.2*(i+1)
		slab(-28.24,z,1.52,1.54,.15,IRON,h-.15)
		box(Vector3(-27.47,h-.086,z),Vector3(.03,.106,1.54),STRIPE)
		for j in [-.53,.53]:
			bar(Vector3(-28.97,h-.98,z+j),Vector3(-27.65,h-.2,z+j),.082,IRON)
	slab(-28,-3.2,2,18.2,.22,IRON,4.58)
	for i in 9:
		var z=5.45-i*2.1
		bar(Vector3(-28.98,3.5,z),Vector3(-27.23,4.56,z),.14,IRON)
	_masonry(-28,-7,2,1.58,4.58,LIME)
	ladder(-26.84,-7,4.8,PI*.5)
	bridge(Vector3(-27,4.8,.8),Vector3(-20,4.8,.8),1.8)
	# Warehouse with a through corridor, shaded cross exit and walkable cornice.
	for x in [-18.7,-9.3]:
		_masonry(x,-6.7,2.6,4.6,4.48,LIME)
		_masonry(x,1.65,2.6,2.7,4.48,LIME)
	_masonry(-14,-3,12,12,.32,PALE,4.48)
	for z in [-8.,2.52]:
		box(Vector3(-14,4.3,z),Vector3(11.94,.34,.2),IRON)
		for x in [-17.3,-10.7]:
			box(Vector3(x,2.24,z),Vector3(.27,4.48,.26),IRON)
			bar(Vector3(x,3.12,z),Vector3(x+signf(-14-x)*1.2,4.27,z),.19,IRON)
	_masonry(-14,-4.12,7.5,9.4,4.58,PALE,4.8)
	for i in 3:
		_vent(Vector3(-16.5+i*2.5,7.62,.59),0)
		_vent(Vector3(-10.24,7.62,-7+i*2.87),PI*.5)
	_roof(Vector3(-14,9.38,-4.12),8.1,10.1)
	ladder(-7.82,1.42,4.8,PI*.5)
	_load(-15.14,-4.32,2.1,2.2,1.29,2)
	_load(-15.14,-2.07,2.1,2.18,1.29)
	_load(-22.54,-5,2.02,2,1.2,1,1)

func _pump():
	_load(21,16.55,2.27,2.24,1.72,1,1)
	_load(21,13.64,2.36,2.36,1.72,2,1)
	_masonry(20,6,6,11.8,4.85,PALE)
	ladder(23.17,6.85,4.85,PI*.5)
	ramp(19.66,-4.1,3.85,8.4,4.85,PI)
	_masonry(17.37,5.35,.74,5.2,.92,LIME,4.85)
	_tank(Vector3(20.93,4.85,7.5),1.44,2.85)
	_load(13,3.5,2.1,2,1.28,2)
	_load(13,5.55,2.1,2,1.28)
	for z in [3.4,5.4,7.4,9.4]: _vent(Vector3(16.99,3.35,z),-PI*.5)

func _viaduct():
	# Two separate arched lanes beneath the upper crossfire position.
	_masonry(-4.5,-11.65,5,4.3,5.1,LIME)
	_masonry(5,-11.65,2,4.3,5.1,LIME)
	_masonry(14,-11.65,4,4.3,5.1,LIME)
	for x in [1.,9.]: _vault(x,-11.65)
	for x in [-4.5,5.,14.]:
		_masonry(x,-9.84,2.6,.68,.88,PALE,5.1)
	ramp(-11.4,-11.65,3.6,8.8,5.1,-PI*.5)
	ramp(20.4,-11.65,3.6,8.8,5.1,PI*.5)
	ladder(-6.35,-9.32,5.1,0)
	ladder(14.22,-13.98,5.1,PI)
	_load(7.32,-12.76,1.9,1.9,1.27,1,2,5.1)
	bridge(Vector3(-2.9,5.1,-13.8),Vector3(-2.9,2.43,-21),2.4)
	_masonry(-3,-23.5,10,5,2.43,PALE)
	ramp(-10.4,-23.4,3.4,4.8,2.43,-PI*.5)
	ramp(4.4,-23.4,3.4,4.8,2.43,PI*.5)
	_load(-6,-22.9,2.25,2.25,1.26,1,0,2.43)

func _vault(x:float,z:float):
	var center=Vector3(x,2.42,z)
	for i in 20:
		var a=Vector3(-cos(PI*i/20.),sin(PI*i/20.)*.64,0.)
		var b=Vector3(-cos(PI*(i+1)/20.),sin(PI*(i+1)/20.)*.64,0.)
		var u=center+3*a
		var v=center+3*b
		var p=(u+v)*.5
		collider(Vector3(p.x,(5.1+p.y)*.5,p.z),Vector3(v.x-u.x,5.1-p.y,4.3))
		quad(u-Z*2.15,u+Z*2.15,v+Z*2.15,v-Z*2.15,PALE)
		for s in [1.,-1.]:
			var k=Z*2.15*s
			quad(u+k,v+k,Vector3(v.x,5.1,z)+k,Vector3(u.x,5.1,z)+k,LIME)
			k+=Z*.054*s
			quad(u+k,v+k,v+k+b*.45,u+k+a*.45,TRIM if i%2 else PALE)
	box(Vector3(x,5.04,z),Vector3(6,.12,4.31),PALE)
	for s in [-1,1]:
		box(center+X*s*3.19-Y*1.21,Vector3(.42,2.42,4.41),TRIM)
		box(center+X*s*3.19,Vector3(.51,.17,4.54),0xE3D9C9)

func _vent(p:Vector3,yaw:float):
	var b=Basis(Y,yaw)
	box(p,Vector3(1.65,1.84,.21),0x989797,b)
	box(p+b.z*.11,Vector3(1.47,1.66,.1),INK,b)
	for i in 9:
		box(p+b.z*.2+Y*(i-4)*.17,Vector3(1.39,.074,.16),IRON,b*Basis(X,.29))
	box(p-Y*.94,Vector3(1.81,.13,.58),0xE3D9C9,b)

func _roof(p:Vector3,w:float,d:float):
	for sign_x in [-1.,1.]:
		var beam=p+X*sign_x*w*.25+Y*w*.089
		box(beam,Vector3(w*.536,.15,d),ROOF,Basis(Z,-sign_x*.34))
		for side in [-1.,1.]:
			var q=p+Z*side*d*.5
			bar(q+Y*w*.178,q+X*sign_x*w*.5,.18,IRON)
	bar(p+Y*w*.178-Z*d*.5,p+Y*w*.178+Z*d*.5,.19,RUST)

func _tank(p:Vector3,r:float,h:float,solid:bool=true):
	ring(p,r,r,h,ROOF,24)
	for a in [.03,.13,.69,.88,.975]: ring(p+Y*h*a,r+.04,r+.04,.095,IRON,24)
	ring(p+Y*h*.71,r+.01,r+.01,h*.165,RUST,24)
	ring(p+Y*h,r+.06,r*.39,.29,IRON,24)
	ring(p+Y*(h+.29),r*.28,r*.28,.24,IRON,20)
	if solid:
		var shape=CollisionShape3D.new()
		shape.shape=CylinderShape3D.new()
		shape.shape.height=h+.25
		shape.shape.radius=r+.04
		shape.position=p+Y*(h+.25)*.5
		body.add_child(shape)

func _gate(p:Vector3,dir:float):
	var b=Basis(Y,dir)
	box(p+Y*2.22,Vector3(5.68,4.44,.17),IRON,b)
	for i in [-1.,1.]:
		var q=p+b.x*i*1.365+b.z*.1
		box(q+Y*2.15,Vector3(2.69,4.3,.08),ROOF,b)
		for k in [.21,2.41,4.1]: box(q+Y*k+b.z*.07,Vector3(2.64,.12,.11),IRON,b)
		bar(q+b.z*.08+b.x*1.26*i+Y*.21,q+b.z*.08-b.x*1.26*i+Y*2.41,.15,IRON)
	box(p+Y*4.52+b.z*.2,Vector3(6.24,.19,.84),IRON,b)

func _outskirts():
	# Continuous outer wall. The abrupt skyline beyond it has no collision.
	for i in 4:
		var b=Basis(Y,PI*i/2.)
		var half=26. if i%2==0 else 29.
		var length=58. if i%2==0 else 52.
		var p=-b.z*half
		var mid=p-b.z
		var s=(b*Vector3(length+2,0,2)).abs()
		_masonry(mid.x,mid.z,s.x,s.z,9.6,LIME if i%2 else WALL)
		for j in range(-2,3):
			var q=p+b.x*(j*10.6)
			if i!=1 or j< -1:
				if (i+j)%3==0: _gate(q,i*PI*.5)
				else:
					for k in [-2.3,2.3]: _vent(q+b.x*k+Y*6.56,i*PI*.5)
				for f in [-4.9,4.9]:
					box(q+b.x*f+Y*4.79,Vector3(.46,9.58,.33),PALE,b)
			if (i+j)%3==1:
				var u=q-b.z*4.7
				box(u+Y*6.1,Vector3(9,12.2,7.1),0xE3D9C9)
				_roof(u+Y*12.2,9.6,7.7)
	for i in 30:
		var pivot=X.rotated(Y,i*TAU/30.)*rng.randf_range(59,83)
		var high=rng.randf_range(14,31)
		var r=rng.randf_range(11,20)
		var cuts=[]
		for j in 14:
			var n=X.rotated(Y,TAU*j/14)
			var edge=n*r*rng.randf_range(.74,1.2)
			var ch=high*rng.randf_range(.91,1.07)
			cuts.append([pivot+n*r*1.45,pivot+edge+Y*ch*.64,pivot+edge*.79+Y*ch,pivot+edge*.66+Y*(ch+.44)])
		for j in 14:
			for k in 3:
				quad(cuts[j][k],cuts[j-1][k],cuts[j-1][k+1],cuts[j][k+1],ROCK)

# Tint the paving along the foot of every obstacle. The paving grid has
# no physics seams. All collision and the navigation bake use one slab.
func _pave():
	const HALF_X=120
	const HALF_Z=108
	const STRIDE=241
	var shade=PackedFloat32Array()
	shade.resize(STRIDE*(HALF_Z*2+1))
	shade.fill(1.)
	for area:Rect2 in footprints:
		var pad=area.grow(.91)
		for j in range(maxi(-HALF_Z,floori(pad.position.y*4)),mini(HALF_Z,ceili(pad.end.y*4))+1):
			for i in range(maxi(-HALF_X,floori(pad.position.x*4)),mini(HALF_X,ceili(pad.end.x*4))+1):
				var dx=maxf(0.,absf(i*.25-area.get_center().x)-area.size.x*.5)
				var dz=maxf(0.,absf(j*.25-area.get_center().y)-area.size.y*.5)
				var power=clampf(1.-sqrt(dx*dx+dz*dz)*1.18,0.,1.)
				var idx=(j+HALF_Z)*STRIDE+i+HALF_X
				shade[idx]=minf(shade[idx],1.-.43*power*power)
	var kind=MATERIALS[FIELD]
	var st:SurfaceTool=batches[kind]
	used[kind]=true
	st.set_normal(Y)
	var tint=_color(FIELD)
	for j in range(-HALF_Z,HALF_Z+1):
		for i in range(-HALF_X,HALF_X+1):
			var idx=(j+HALF_Z)*STRIDE+i+HALF_X
			var factor=shade[idx]*(.964+.036*sin(i*.059)*cos(j*.148))
			st.set_color(Color(tint.r*factor,tint.g*factor,tint.b*factor))
			st.set_uv(Vector2(i,j)*.25*UV_SCALE[kind])
			st.add_vertex(Vector3(i*.25,0,j*.25))
			if j==HALF_Z or i==HALF_X: continue
			for k in [0,1,STRIDE+1,STRIDE+1,STRIDE,0]: st.add_index(idx+k)

func _paint(p:Vector3,yaw:float,number:String):
	var b=Basis(Y,yaw)
	box(p,Vector3(3.23,2.36,.045),0x45555A,b)
	for i in [-1.,1.]:
		box(p+Y*i*1.055+b.z*.03,Vector3(3.,.025,.015),0xF0D9B3,b)
	var label=Label3D.new()
	label.font=preload("res://display.ttf")
	label.text=number
	label.font_size=120
	label.outline_size=0
	label.pixel_size=.018
	label.modulate=Color("dfd4b4")
	label.shaded=true
	label.position=p+b.z*.061
	label.rotation.y=yaw
	add_child(label)

func _decor():
	_pave()
	_paint(Vector3(-17.78,6.99,-4.12),-PI*.5,"01")
	_paint(Vector3(20,2.88,11.93),0,"02")
	_paint(Vector3(-10.6,5.04,25.96),PI,"03")
	for j in [-1.,1.]:
		var q=Vector3(-14+j*3.62,4.8,.78)
		bar(q,q+Y*4.6,.155,IRON)
		for i in [1.13,3.29]:
			box(q+Y*i,Vector3(.235,.131,.21),0x989797)
	for i in [3.03,3.41]:
		var q=Vector3(23.19,i,.26)
		bar(q,q+Z*10.97,.213,IRON)
		for j in range(0,11,2): box(q+Z*j,Vector3(.44,.27,.095),0x989797)

	var p=Vector3(8,0,-30.7)
	for i in 4:
		var b=Basis(Y,PI*.5*i)
		var q=p+b.x*2.15+b.z*2.15
		bar(q,q+Y*13,.32,IRON)
		for j in [1,5,9]:
			bar(q+Y*j,q-b.x*4.3+Y*(j+4),.13,IRON)
			bar(q+Y*(j+4),q-b.x*4.3+Y*j,.13,IRON)
			bar(q+Y*(j+4),q-b.x*4.3+Y*(j+4),.18,IRON)
	_tank(p+Y*13,3.35,5.5,false)
	for x in [-13,17]:
		for z in [26,-26]:
			var q=Vector3(x,9.6,z)
			bar(q,q+Y*4.6,.18,DARK)
			bar(q-X+Y*4,q+X+Y*4,.13,IRON)
		cables(Vector3(x,13.6,26),Vector3(x,13.6,-26),2.7)
	cables(Vector3(-13,13.6,-26),Vector3(17,13.6,-26),1.96)
	cables(Vector3(-13,13.6,26),Vector3(17,13.6,26),1.7)
