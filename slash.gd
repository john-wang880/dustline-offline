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
	return Vector2(504.*t-255.,65.-159.*t+29.*sin(t*PI))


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


static func _fragments(hud,t:float,strength:int,fade:float) -> void:
	# A deterministic spread gives frame-rate independent flight without
	# consuming the match's RNG. Heavy drops fall, fine sparks catch the light.
	var flight:=1.-exp(-t*6.1)
	for i in 71+strength*10:
		var u:=fposmod(i*.61803399+.11,1.)
		var v:=fposmod(i*.41421356+.28+u*.19,1.)
		var s:=1. if i%2 else -1.
		var ray:=Vector2(s*(.75+u*1.3),v*1.65-.86-s*.49)
		var life:=fade*(1.-smoothstep(.25+.33*u,.62+.59*u,t))
		if life<.01: continue
		var pos:=ray*(15.+flight*(42.+u*56.))
		pos.y+=t*t*(62.+v*58.)
		if pos.y>72. and absf(pos.x)<75.: continue
		var dir:=ray.normalized()
		if i%3==0:
			var r:=(.86+3.5*v*v)*(1.1-.43*t)
			var ink:=Color(.065,.018,.014,life) if i%4 else Color(.86,.035,.012,life)
			_sprite(hud,_dot,pos,Vector2.ONE*r*2.,life,ink)
			if i%5>1:
				var side:=dir.orthogonal()*r*.9
				var point:=pos-dir*r*(2.+2.7*u)
				hud.draw_primitive(PackedVector2Array([pos-side,point,pos+side]),PackedColorArray([ink]),PackedVector2Array())
				_sprite(hud,_dot,point-dir*2.4,Vector2.ONE*r*.5,life,ink)
		else:
			var length:=(5.+17.*u*v)*(1.-smoothstep(.08,.67,t))+.61
			if i%4==1: dir=dir.rotated((t-.18)*s*4.*v)
			var side:=dir.orthogonal()*(.55+1.68*v)
			var shaft:=dir*length
			var tint:=Color(1.,.2,.033,life) if i%4==2 else Color(1.,.76+.23*u,.26+.46*u,life)
			hud.draw_primitive(PackedVector2Array([pos-side,pos-shaft,pos+side]),PackedColorArray([tint]),PackedVector2Array())
			if i%8==1:
				_sprite(hud,_halo,pos,Vector2.ONE*(11.+u*18.),life*.84)


static func draw(hud, center:Vector2, elapsed:float, combo:int) -> void:
	if elapsed<0. or elapsed>=1.25: return
	var t:=elapsed
	var level:=clampi(combo-1,0,3)
	var unit:=clampf(center.y/405.,.7,1.32)
	var fade:=1.-smoothstep(.87,1.25,t)
	var enter:=1.-exp(-t*24.)
	var exit:=smoothstep(.97,1.25,t)
	var flash:=exp(-t*7.)
	var p:=center+Vector2(-5.+exit*23.,-154.-t*6.-exit*13.)*unit
	var head:=minf(1.,.24+8.3*t)
	var ink_width:=(.45+.55*enter)*(1.+level*.033)
	var tint:=Color(1.,.95,.78)
	hud.draw_set_transform(p,0.,Vector2.ONE*unit)
	_sprite(hud,_halo,Vector2.ZERO,Vector2(424,227),fade*(.46+flash*.48))
	_sprite(hud,_ink,Vector2(0,1),Vector2(395*ink_width,147+flash*38.),fade*(1.-exit)*enter)
	_stroke(hud,head,.0,16.+flash*22.,1.,Color(.79,.02,.007,fade*(.84-.75*t)))
	_stroke(hud,head,.0,6.5+flash*12.,-1.,Color(1.,.36,.03,fade*(.88-.68*t)))
	_stroke(hud,head,.0,2.+flash*7.,-1.,Color(1.,.94,.62,fade*(.96-.73*t)))
	_stroke(hud,head,.18,1.+flash*5.,-11.,Color(1.,.67,.18,fade*(.74-.66*t)))
	_fragments(hud,t,level,fade)
	_glint(hud,_edge(head),29.+flash*28.,1.-smoothstep(.075,.24,t))
	# Ink slams in with a single short overshoot, then catches the light
	# before the final streak leaves the reticle area.
	var slam:=1.+.43*exp(-t*16.)*cos((t-.024)*34.)
	var size:=Vector2.ONE*154.*slam*(1.+level*.018-.033*t)
	var alpha:=fade*smoothstep(.002,.045,t)
	hud.draw_set_transform(p,flash*-.107+.031*exit,Vector2.ONE*unit)
	_sprite(hud,_glyph,Vector2(-14.,5.)*flash,size*1.1,alpha*flash*.73,Color("ff3612"))
	_sprite(hud,_glyph,Vector2.ZERO,size,alpha)
	_glint(hud,Vector2(39.,-51.),27.,alpha*(1.-smoothstep(.11,.43,t)))
	_glint(hud,Vector2(-36.,27.),21.,alpha*(1.-smoothstep(.0,.18,absf(t-.522))))
	if t>.94:
		_stroke(hud,1.,exit,5.5*exit,-3.,Color(tint,.82*fade))
	hud.draw_set_transform(Vector2.ZERO)
