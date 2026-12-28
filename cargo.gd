extends RefCounted

# World-space grain on the fort batches runs horizontally on weathered boards
# and vertically on packing planks. Use the matching cut for each member.
const Y := Vector3.UP
const Z := Vector3.BACK
const X := Vector3.RIGHT
const WARM_BOARD := 0xFFDEAC
const FADED_BOARD := 0x98A9AD
const DARK_PLANK := 0xCEAA86
const IRON_EDGE := 0x46423A
const NAIL := 0x342D25

# A single collider defines the entire jump target, including when stacked.
# The fittings and boards stay inside that envelope.
static func build(fort, x:float, z:float, w:float, d:float, h:float, y:float, style:int):
	var base := Vector3(x,y,z)
	var rim := clampf(minf(w,d)*.084,.095,.158)
	var rail := minf(rim,h*.131)
	var timber:int = FADED_BOARD if style == 1 else WARM_BOARD
	var plank:int = fort.SEA if style == 1 else (DARK_PLANK if style == 2 else fort.CRATE)
	var variant := posmod(roundi(x*9.0 + z*23.0 + y*7.0),5)
	var inset := .063
	var mid := base+Y*h*.5
	fort.box(mid,Vector3(w-2*inset,h-.064,d-2*inset),plank)
	# Long edge boards lap over the upright ends. The exposed ends of the
	# uprights are visible below the lid on the shorter faces.
	for side:float in [-1.0,1.0]:
		for end:float in [-1.0,1.0]:
			var post := mid+Vector3((w-rim)*.5*side,0,(d-rim)*.5*end)
			fort.box(post,Vector3(rim-.028,h-.028,rim-.028),plank)
	for i in 4:
		var frame := Basis(Y,PI*i*.5)
		var span := w if i%2 == 0 else d
		var depth := d if i%2 == 0 else w
		var face := mid+frame.z*(depth*.5)
		var visible_span := span-(.032 if i%2 == 0 else .157)
		for k:float in [-1.0,1.0]:
			var center := face+Y*((h-rail)*.5*k)-Y*.001
			fort.box(center-frame.z*.042,Vector3(visible_span,rail-.002,.069),timber,frame)
		var opening := Vector2(span-2*rim,h-2*rail)
		if style == 2:
			_band(fort,face,frame,span,h,rim,rail)
		else:
			# Alternate single braces and upright battens to break repetition.
			if (i%2 == 1 and variant%3 == 1) or (style == 1 and i%2 == 0):
				for s:float in [-1.0,1.0]:
					fort.box(face+frame.x*(opening.x*.235*s)-frame.z*.045,Vector3(rim*.78,opening.y,.053),plank,frame)
			else:
				var flip := -1.0 if (i+variant)%2 else 1.0
				_brace(fort,face,frame,opening,rim,flip,timber)
		for k:float in [-1.0,1.0]:
			if style != 0:
				# Bent metal protects the lid corners. Each face meets the
				# adjacent face at a common outer edge.
				var top := face+Y*(h*.5-.004)+frame.x*((span*.5-rim*.5)*k)
				fort.box(top-Y*(rail*.51)-frame.z*.006,Vector3(rim,rail*1.02,.01),fort.IRON,frame)
				_pin(fort,top-Y*(rail*.5),frame,.016)
			var px := face+frame.x*((span*.5-rim*.77)*k)
			for sign_y:float in [-1.0,1.0]:
				if sign_y < 0 or style == 0:
					_pin(fort,px+Y*((h-rail)*.5*sign_y)-frame.z*.005,frame,.015)
	_lid(fort,base+Y*h,w,d,rim,timber,plank,style)
	fort.collider(mid,Vector3(w,h,d),Basis.IDENTITY,"plank")

# Miter the ends of the diagonal to the inside corners of the frame. A plain
# tilted box would stick through the rails on a low, wide jump crate.
static func _brace(fort,p:Vector3,b:Basis,size:Vector2,rim:float,flip:float,col:int):
	var across := b.x*flip
	var u := across*(size.x*.5)
	var v := Y*(size.y*.5)
	var cut := minf(rim*.89*size.length(),size.x*size.y*.32)
	var end_x := across*(cut/size.y)
	var end_y := Y*(cut/size.x)
	var outer := p-b.z*.017
	var path := [-u-v,-u-v+end_y,u+v-end_x,u+v,u+v-end_y,-u-v+end_x]
	if flip < 0:
		path.reverse()
	# Lay the weathered timber grain along this one diagonal board. Other
	# members use the fort's usual axis-aligned UV projection.
	var axis := (u+v).normalized()
	var width_axis := axis.cross(b.z)
	var geometry:SurfaceTool = fort.batches[fort.MATERIALS[col]]
	var tint := Color.hex((col << 8) | 255)
	var row := posmod(roundi(p.x*7+p.z*13+p.y*11),10)+1
	geometry.set_normal(b.z)
	for index in [0,1,2,2,3,0,0,3,4,4,5,0]:
		var local:Vector3 = path[index]
		var vertex := outer+local
		var dirt := clampf(vertex.y*.22+.73,.73,1.0)
		geometry.set_color(Color(tint.r*dirt,tint.g*dirt,tint.b*dirt))
		geometry.set_uv(Vector2(axis.dot(vertex)*.38,row*.077+width_axis.dot(local)*.21))
		geometry.add_vertex(vertex)
	for i in 6:
		var s:Vector3 = outer+path[i]
		var t:Vector3 = outer+path[(i+1)%6]
		fort.quad(t,s,s-b.z*.048,t-b.z*.048,fort.DARK)
	for k:float in [-1.0,1.0]:
		_pin(fort,outer+(u+v)*(.84*k)+b.z*.002,b,.013)

static func _pin(fort,p:Vector3,b:Basis,r:float):
	fort.quad(p-b.x*r,p+Y*r,p+b.x*r,p-Y*r,NAIL)

static func _band(fort,p:Vector3,b:Basis,span:float,h:float,rim:float,rail:float):
	for s:float in [-1.0,1.0]:
		var q := p+b.x*((span*.5-rim*1.68)*s)
		# A timber batten supports each band, with a narrow dark lip and
		# galvanized face. The offsets match the straps crossing the lid.
		fort.box(q-b.z*.038,Vector3(rim*.84,h-rail*2,.059),fort.WOOD,b)
		fort.quad(q-b.x*.04+Y*h*.5-b.z*.004,q+b.x*.04+Y*h*.5-b.z*.004,
			q+b.x*.04-Y*h*.5-b.z*.004,q-b.x*.04-Y*h*.5-b.z*.004,IRON_EDGE)
		fort.quad(q-b.x*.032+Y*h*.5-b.z*.002,q+b.x*.032+Y*h*.5-b.z*.002,
			q+b.x*.032-Y*h*.5-b.z*.002,q-b.x*.032-Y*h*.5-b.z*.002,fort.IRON)
		var buckle := q+Y*h*.218
		fort.box(buckle-b.z*.005,Vector3(.102,.096,.008),fort.METAL,b)
		_pin(fort,buckle,b,.011)

static func _lid(fort,p:Vector3,w:float,d:float,rim:float,timber:int,plank:int,style:int):
	# Inset lid planks, a raised perimeter, countersunk fixings and flush
	# upper rails mark exactly where a player can land.
	for s:float in [-1.0,1.0]:
		var edge := p+Z*((d-rim)*.5*s)
		fort.box(edge-Y*.022,Vector3(w-.023,.038,rim-.012),timber)
		fort.box(p+X*((w-rim)*.5*s)-Y*.022,Vector3(rim-.012,.038,d-rim*2),plank)
		for k:float in [-1.0,1.0]:
			var q := edge+X*((w-rim)*.5*k)
			if style != 0:
				fort.box(q-Y*.003,Vector3(rim,.004,rim),fort.IRON)
			fort.quad(q-X*.017,q-Z*.017,q+X*.017,q+Z*.017,NAIL)
	if style == 2:
		for axis:Vector3 in [X,Z]:
			var span := w if axis == X else d
			var length := d if axis == X else w
			var along := Y.cross(axis)
			for s:float in [-1.0,1.0]:
				var line := p-Y*(.001 if axis == Z else 0.)+axis*((span*.5-rim*1.68)*s)
				fort.box(line-Y*.019,Vector3(.092,.035,length-.016) if axis == X else Vector3(length-.016,.035,.092),IRON_EDGE)
				fort.bar(line-along*(length*.5-.003)-Y*.003,line+along*(length*.5-.003)-Y*.003,.075,fort.IRON,.006)
	else:
		for s:float in [-1.0,1.0]:
			var batten := p+Z*(d*.187*s)
			fort.box(batten-Y*.021,Vector3(w-2*rim,.038,rim*.86),timber)
			for k:float in [-1.0,1.0]:
				var q := batten+X*((w*.5-rim*1.58)*k)
				fort.quad(q-X*.014,q-Z*.014,q+X*.014,q+Z*.014,NAIL)
