extends RefCounted

# Original outlines in a 260-unit square. Each sweep has its own entry,
# pressure swell and broken dry-brush tail, independent of the HUD font.
const STROKES := [
	# 车 — cross-stroke, folded sweep, stem and rising sweep.
	"M19 72 Q46 72 97 51 L99 48 114 49 122 56 120 62 112 63 116 65 Q65 75 35 88 L28 84 23 78 28 80Z",
	"M77 15 Q91 16 102 29 L100 36 96 36 Q77 64 40 119 Q91 99 101 93 L112 96 116 104 109 108 114 108 Q61 119 34 139 L27 138 20 127 23 117 28 115 Q67 61 78 26 L75 19 80 22Z",
	"M69 87 L78 79 Q99 84 98 94 L93 101 Q85 152 75 192 L71 201 70 193 65 209 62 204 59 187 61 173 60 179 Q75 107 72 96Z",
	"M11 167 L21 168 Q72 150 124 123 L113 131 123 128 Q72 156 34 186 L28 191 Q15 187 11 167Z",
	# 斤 — a hooked top sweep, long falling stroke, crossbar and hanging stem.
	"M190 18 L197 13 Q217 17 225 31 L215 40 209 39 215 42 Q189 50 134 63 L136 58 124 59 Q178 35 191 23Z",
	"M129 54 Q147 55 157 67 L153 74 Q136 152 105 180 L113 167 Q97 192 74 203 L88 189 73 198 C109 163 118 118 130 70 L126 62Z",
	"M130 101 Q183 85 215 74 L220 70 236 70 248 79 247 84 242 84 245 87 Q200 87 146 113 L139 114 134 110Z",
	"M171 98 L180 90 Q201 92 205 105 L200 113 Q181 190 166 228 L166 218 160 239 159 229 154 249 151 235 150 213 Q162 190 176 112Z"
]
const DRY := """
<path fill="#250f09" d="M31 83L78 67 53 77ZM39 77L66 68 52 73ZM89 57L114 53 106 55Z
M46 107Q68 74 80 56L67 80ZM31 121L55 91 47 104ZM31 133L62 117 53 124ZM68 115L95 103 81 111Z
M78 95L77 118 75 127ZM86 113Q77 161 67 197L71 165ZM74 148L63 191 65 176ZM81 109L76 134 77 122Z
M23 179Q74 151 96 145L45 168ZM41 178L77 154 59 168ZM74 154L109 136 91 147Z
M143 55L197 34 182 43ZM174 49L209 32 196 41ZM180 36L191 27 185 35Z
M137 87Q119 149 99 171L117 140ZM142 92L148 72 141 86ZM109 163Q94 185 84 190L98 179Z
M149 102L211 81 184 93ZM171 92L188 89 159 97ZM209 82L237 79 223 83Z
M184 116Q174 166 159 202L171 158ZM163 186L154 228 155 208ZM194 114L179 176 185 143ZM161 232L172 190 164 211Z"/>
<path fill="none" stroke="#fff4c2" stroke-width="1.9" d="M22 68Q67 64 99 46 M74 35L50 80 M31 142L64 124 M34 190L84 158 M94 120L80 179 M140 52L182 29 M141 121Q124 168 114 172 M198 77L225 66 M200 127Q183 188 171 211 M148 243L148 219"/>
<path fill="#ffda74" d="M12 70L16 72 20 79 13 75ZM23 146L30 145 27 151ZM76 198L80 190 79 202ZM143 59L147 57 148 60 144 62ZM149 176L156 181 151 185ZM198 113L205 113 201 119ZM217 38L230 33 224 38Z"/>
"""

# The dry ink wash sits behind the more reflective cutting edge.
const WASH := """
<path fill="#870f0d" d="M18 189L126 134 88 143 190 102 133 101 228 78 207 64 329 78 409 39 389 56 552 6 481 41 509 37 386 90 461 75 371 112 414 115 312 138 353 155 220 149 114 189 136 168Z"/>
<path fill="#fa2c0e" d="M7 170L107 132 83 144 179 105 159 123 239 94 225 107 504 12 434 47 568 13 437 61 471 61 318 101 457 76 338 128 464 103 323 148 363 150 216 145 94 203 168 159 64 190 107 157Z"/>
<path fill="#220708" d="M67 157L198 95 153 105 208 70 201 57 225 64 197 45 254 64 269 42 336 72 408 58 395 67 503 31 468 54 533 39 399 97 429 98 348 131 366 142 319 145 311 170 242 153 142 188 161 166 45 191 99 163Z"/>
<path fill="#0f0809" d="M44 164L162 125 145 117 193 93 228 80 202 61 257 69 288 59 333 78 368 65 359 79 450 48 437 59 498 44 423 72 439 80 367 94 388 111 307 141 333 143 251 155 319 174 241 161 155 186 184 158 68 186 133 158Z"/>
<path fill="#ff3817" d="M22 190L138 150 117 161ZM50 168L119 149 103 159ZM380 76L567 16 514 36ZM78 191L190 163 113 179ZM339 142L491 91 432 115Z"/>
<path fill="none" stroke="#220708" stroke-width="2.8" d="M57 159L149 118M64 183L129 169M162 182L219 164M389 49L445 32M467 59L546 35M379 129L426 115"/>
<path fill="#ff7612" d="M60 175Q160 143 251 110L235 124ZM344 87L534 31 365 91Z"/>
<path fill="#ffe081" d="M83 168L227 121 202 132ZM354 86L473 50 406 73Z"/>
"""
static var _glyph: Texture2D
static var _dot: Texture2D
static var _ink: Texture2D
static var _halo: GradientTexture2D

static func _paint(width:int,height:int,body:String) -> ImageTexture:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'%[width,height,width,height]
	var image := Image.new()
	image.load_svg_from_string(svg+body+"</svg>",1.5)
	image.fix_alpha_edges()
	image.shrink_x2()
	return ImageTexture.create_from_image(image)


# Bake on script load so the first kill doesn't stall a combat frame.
static func _static_init() -> void:
	var art := """
	<defs><linearGradient id="foil" x1="0" y1="0" x2=".18" y2="1" gradientUnits="objectBoundingBox">
	<stop offset="0" stop-color="#ffffff"/><stop offset=".36" stop-color="#fffce1"/>
	<stop offset=".78" stop-color="#ffda76"/><stop offset="1" stop-color="#ff8222"/></linearGradient></defs>
	"""
	var strokes := ""
	for path in STROKES:
		strokes+='<path d="'+path+'"/>'
	art+='<g fill="#920e09" transform="translate(3 5)" stroke="#920e09" stroke-width="10" stroke-linejoin="round">'+strokes+'</g>'
	art+='<g fill="#13070b" stroke="#13070b" stroke-width="9" stroke-linejoin="round">'+strokes+'</g>'
	art+='<g fill="url(#foil)" stroke="#ffb52f" stroke-width=".95">'+strokes+'</g>'+DRY
	_glyph=_paint(260,260,art)
	_dot=_paint(16,16,'<circle cx="8" cy="8" r="7.5" fill="white"/>')
	_ink=_paint(580,212,WASH)
	_halo=GradientTexture2D.new()
	_halo.fill=GradientTexture2D.FILL_RADIAL
	_halo.fill_from=Vector2(.5,.5)
	_halo.fill_to=Vector2(1.,.5)
	_halo.width=96
	_halo.height=96
	_halo.gradient=Gradient.new()
	_halo.gradient.offsets=PackedFloat32Array([0.,.11,.26,.53,1.])
	_halo.gradient.colors=PackedColorArray([Color("ffffff"),Color("ffdd9ec0"),Color("ff882365"),Color("f6271433"),Color("f1201400")])


static func _sprite(hud, texture:Texture2D, pos:Vector2, size:Vector2, alpha:float, tint:=Color.WHITE) -> void:
	if alpha>.001:
		hud.draw_texture_rect(texture,Rect2(pos-size*.5,size),false,Color(tint,alpha))


static func _glint(hud,p:Vector2,r:float,alpha:float) -> void:
	if alpha<.01: return
	_sprite(hud,_halo,p,Vector2(3.8,3.8)*r,alpha)
	for j in 2:
		var axis:=Vector2.from_angle(-.305+j*PI*.5)
		var point:=axis*r*(1.27 if j==0 else .58)
		var side:=axis.orthogonal()*r*.047
		hud.draw_colored_polygon(PackedVector2Array([p-point,p-side,p+point,p+side]),Color(1.,.976,.811,alpha))


static func _edge(t:float) -> Vector2:
	return Vector2(506.*t-253.,67.-146.*t+12.*sin(t*PI))


static func _stroke(hud,head:float,tail:float,wide:float,offset:float,color:Color) -> void:
	if head-tail<.02 or color.a<.004 or wide<.1: return
	var points:=PackedVector2Array()
	points.resize(32)
	for i in 17:
		var p:=i/16.
		var pos:=_edge(lerpf(tail,head,p))+Vector2(0,offset)
		var radius:=sin(p*PI)*wide
		points[i]=pos-Vector2(0,radius)
		if i>0 and i<16:
			points[32-i]=pos+Vector2(0,radius*.63)
	hud.draw_colored_polygon(points,color)
	points.append(points[0])
	hud.draw_polyline(points, Color(color,color.a*.58),.75,true)


# A short, tapered wake follows each spark. Ink is heavier and arcs down.
# Use a fixed spread so repeated HUD draws never advance the game's RNG.
static func _fragments(hud,t:float,strength:int) -> void:
	if t>=.42: return
	for i in 53+strength*9:
		var u:=fposmod(i*.61803399+.11,1.)
		var v:=fposmod(i*.41421356+.28+u*.19,1.)
		var side:=1. if i%2 else -1.
		var age:=t+.012-.035*v
		if age<0.: continue
		var life:=1.-smoothstep(.072+.105*u,.19+.19*u,age)
		if life<.005: continue
		var ink:=i%3==0
		var flight:=1.-exp(-age*(10. if ink else 15.))
		var ray:=Vector2(side*(.87+u*1.31),v*1.61-.84-side*.46)
		var pos:=ray*(31.+flight*(42.+u*49.))
		pos.y+=age*age*(171. if ink else 78.)
		# Keep the head, hit marker and mode banner clear even at high combos.
		life*=1.-smoothstep(61.,83.,absf(pos.y))*(1.-smoothstep(90.,156.,absf(pos.x)))
		if life<.005: continue
		var dir:=ray.normalized()
		if ink:
			var r:=(.85+3.6*v*v)*(1.02-.55*age)
			var tint:=Color(.055,.012,.009,life) if i%4 else Color(.86,.035,.012,life)
			_sprite(hud,_dot,pos,Vector2.ONE*r*2.,life,tint)
			if i%5>1:
				var span:=dir.orthogonal()*r*.9
				var point:=pos-dir*r*(2.+2.7*u)
				hud.draw_primitive(PackedVector2Array([pos-span,point,pos+span]),PackedColorArray([tint]),PackedVector2Array())
				_sprite(hud,_dot,point-dir*2.4,Vector2.ONE*r*.57,life,tint)
		else:
			var span:=dir.orthogonal()*(.64+1.32*v)
			var tail:=pos-dir*(3.+(14.+34.*u)*(1.-flight))
			var hot:=Color(1.,.93,.56,life) if i%4 else Color(1.,.43,.06,life)
			var cool:=Color(1.,.10,.015,life*.1)
			hud.draw_primitive(PackedVector2Array([pos-span,tail,pos+span]),PackedColorArray([hot,cool,hot]),PackedVector2Array())
			if i%5==1:
				_sprite(hud,_halo,pos,Vector2.ONE*(15.+u*18.),life*.85)


# A red split and a thin, bright bevel run up the same curved blade path.
# They stay behind the opaque letter so the first frame already reads clearly.
static func _cut(hud,t:float,level:int) -> void:
	if t>=.24: return
	var head:=lerpf(.37,1.,1.-pow(1.-minf(t/.09,1.),1.43))
	var tail:=.083*(1.-smoothstep(.0,.055,t))+.5*smoothstep(.105,.24,t)
	var shine:=1.-smoothstep(.065,.24,t)
	var split:=smoothstep(.0,.061,t)*(1.-smoothstep(.061,.21,t))
	var flare:=1.+level*.055
	_stroke(hud,head,tail,23.*flare,3.+split*5.,Color(.135,.018,.023,.96*shine))
	_stroke(hud,head,tail,16.*flare,4.+split*5.,Color(.93,.038,.01,shine))
	_stroke(hud,head,tail,7.*flare,0.,Color(1.,.49,.035,shine))
	_stroke(hud,head,tail,2.65*flare,-1.,Color(1.,.99,.85,shine))
	_stroke(hud,head-.025,tail+.08,1.6,-7.-split*9.,Color(1.,.71,.31,shine))
	_glint(hud,_edge(head),(27.+17.*smoothstep(.0,.05,t))*flare,shine)


static func draw(hud,center:Vector2,elapsed:float,combo:int) -> void:
	if elapsed<0. or elapsed>=1.10: return
	var t:=elapsed
	var level:=clampi(combo-1,0,3)
	var unit:=clampf(center.y/405.,.7,1.32)
	# One compression, then a single recovery. Everything is anchored at
	# rest from 420 to 920 ms, including the brush, glints and last spark.
	var strike:=1.-smoothstep(0.,.05,t)
	var press:=(1.-strike)*(1.-smoothstep(.05,.125,t))
	var leave:=smoothstep(.92,1.10,t)
	var fade:=1.-leave
	var p:=center+Vector2(-5.+36.*leave,-196.-12.*strike+3.*press-11.*leave)*unit
	var bloom:=1.-smoothstep(.04,.21,t)
	var open:=smoothstep(0.,.09,t)
	hud.draw_set_transform(p,0.,Vector2.ONE*unit)
	_sprite(hud,_halo,Vector2.ZERO,Vector2(394,162),fade*(.29+.50*bloom))
	var width:=(356.+open*52.)*(1.+level*.031)*(1.-leave*.28)
	_sprite(hud,_ink,Vector2.ZERO,Vector2(width,146.+press*21.),fade)
	_cut(hud,t,level)
	_fragments(hud,t,level)
	var size:=Vector2(1.+.20*strike-.028*press,1.+.20*strike-.07*press)
	size*=154.*(1.+level*.018)*(1.-leave*.10)
	hud.draw_set_transform(p,-.043*strike,Vector2.ONE*unit)
	_sprite(hud,_glyph,Vector2.ZERO,size,fade)
	_glint(hud,Vector2(37.,-51.),23.,smoothstep(.018,.06,t)*(1.-smoothstep(.074,.17,t)))
	hud.draw_set_transform(Vector2.ZERO)
