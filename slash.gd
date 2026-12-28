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

# Broken circular ink seal. An irregular rim keeps the small gold character
# readable against pale stone and moving sleeves without a rectangular plate.
const WASH := """
<path fill="#210808" d="M33 108Q70 30 151 35L135 31Q204 36 235 91L242 82L240 114L284 105L252 124L263 126L229 152L243 155Q217 199 165 209L178 197Q112 224 56 176L45 179L46 163L7 177L35 150L19 148L65 112L44 114Z"/>
<path fill="#bc140d" d="M57 121C54 69 125 7 206 60Q131 33 101 82L177 67L142 100L240 70L201 103L294 78L221 119L256 114L183 166L226 146Q198 210 113 202L130 196L79 185L86 169L19 198L60 158L7 166Z"/>
<path fill="#ff3611" d="M45 104Q80 38 148 43Q96 54 72 98L80 92L59 141L7 162L45 129L12 141ZM67 186L206 144L246 112L229 154L239 143Q214 196 139 208L160 193L140 199L179 173Z"/>
<path fill="#19080a" d="M48 125L75 102L70 82Q113 44 176 60L164 55Q207 61 218 88L202 85L245 74L226 93L270 88L221 120L231 117L201 161L208 164L154 190L88 168L74 175L80 160L24 173L49 150L32 151L61 133Z"/>
<path fill="#ffbd35" d="M54 91Q88 40 141 42Q93 47 54 91ZM166 197Q208 182 229 151Q217 183 166 197ZM33 163L122 123L81 146ZM193 112L292 81L242 101Z"/>
<path fill="#230909" d="M55 82Q89 31 163 27Q105 22 55 82ZM209 202L244 157L220 194ZM26 112L44 101L41 110ZM242 55L255 47L254 53L245 58ZM81 193L99 202L86 201Z"/>
"""
const DURATION := .76
static var _glyph: Texture2D
static var _dot: Texture2D
static var _ink: Texture2D
static var _halo: GradientTexture2D

static func _paint(width:int,height:int,body:String) -> ImageTexture:
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">'%[width,height,width,height]
	var image := Image.new()
	image.load_svg_from_string(svg+body+"</svg>",1.)
	image.fix_alpha_edges()
	image.shrink_x2()
	return ImageTexture.create_from_image(image)


# Bake on script load so the first kill doesn't stall a combat frame.
static func _static_init() -> void:
	var art := """
	<defs><linearGradient id="foil" x1="0" y1="0" x2=".18" y2="1" gradientUnits="objectBoundingBox">
	<stop offset="0" stop-color="#ffffff"/><stop offset=".36" stop-color="#fffce1"/>
	<stop offset=".78" stop-color="#ffcb4b"/><stop offset="1" stop-color="#ff5310"/></linearGradient></defs>
	"""
	var strokes := ""
	for path in STROKES:
		strokes+='<path d="'+path+'"/>'
	art+='<g fill="#920e09" transform="translate(3 5)" stroke="#920e09" stroke-width="10" stroke-linejoin="round">'+strokes+'</g>'
	art+='<g fill="#13070b" stroke="#13070b" stroke-width="9" stroke-linejoin="round">'+strokes+'</g>'
	art+='<g fill="url(#foil)" stroke="#ffb52f" stroke-width=".95">'+strokes+'</g>'+DRY
	_glyph=_paint(260,260,art)
	_dot=_paint(16,16,'<circle cx="8" cy="8" r="7.5" fill="white"/>')
	_ink=_paint(300,228,WASH)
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
	if t>=.36: return
	for i in 40+strength*7:
		var u:=fposmod(i*.61803399+.11,1.)
		var v:=fposmod(i*.41421356+.28+u*.19,1.)
		var side:=1. if i%2 else -1.
		var age:=t-.045*v-.014
		if age<0.: continue
		var life:=1.-smoothstep(.072+.105*u,.15+.15*u,age)
		if life<.005: continue
		var ink:=i%3==0
		var flight:=1.-exp(-age*(10. if ink else 15.))
		var ray:=Vector2(side*(.87+u*1.31),v*1.61-.84-side*.46)
		var pos:=ray*(31.+flight*(42.+u*49.))
		pos.y+=age*age*(171. if ink else 78.)
		# Confine even the heaviest splatter to the strip between sight and toast.
		life*=1.-smoothstep(80.,116.,absf(pos.y))
		if life<.005: continue
		var dir:=ray.normalized()
		if ink:
			var r:=(1.35+5.3*v*v)*(1.02-.55*age)
			var tint:=Color(.055,.012,.009,life) if i%4 else Color(.86,.035,.012,life)
			_sprite(hud,_dot,pos,Vector2.ONE*r*2.,life,tint)
			if i%5>1:
				var span:=dir.orthogonal()*r*.9
				var point:=pos-dir*r*(2.+2.7*u)
				hud.draw_primitive(PackedVector2Array([pos-span,point,pos+span]),PackedColorArray([tint]),PackedVector2Array())
				_sprite(hud,_dot,point-dir*2.4,Vector2.ONE*r*.57,life,tint)
		else:
			var span:=dir.orthogonal()*(1.54+2.3*v)
			var tail:=pos-dir*(3.+(14.+34.*u)*(1.-flight))
			var hot:=Color(1.,.93,.56,life) if i%4 else Color(1.,.43,.06,life)
			var cool:=Color(1.,.10,.015,life*.1)
			hud.draw_primitive(PackedVector2Array([pos-span,tail,pos+span]),PackedColorArray([hot,cool,hot]),PackedVector2Array())
			if i%5==1:
				_sprite(hud,_halo,pos,Vector2.ONE*(15.+u*18.),life*.85)


# The hot edge has a short white core, a longer red wake and one spark at
# the tip. Its light peaks when it comes out from behind the character.
static func _cut(hud,t:float,level:int) -> void:
	if t>=.225: return
	var head:=lerpf(.36,1.,smoothstep(0.,.087,t))
	var tail:=.087*(1.-smoothstep(0.,.063,t))+.74*smoothstep(.091,.225,t)
	var shine:=(.66+.34*smoothstep(.0,.069,t))*(1.-smoothstep(.08,.225,t))
	var split:=smoothstep(.0,.067,t)*(1.-smoothstep(.077,.207,t))
	var flare:=1.+level*.067
	_stroke(hud,head,tail,33.*flare,8.*split,Color(.11,.016,.021,shine))
	_stroke(hud,head,tail,26.*flare,11.*split,Color(1.,.043,.007,shine))
	_stroke(hud,head,tail,13.*flare,0.,Color(1.,.55,.03,shine))
	_stroke(hud,head,tail,6.*flare,-3.,Color(1.,.99,.88,shine))
	_stroke(hud,head-.04,tail+.045,3.,-10.-split*17.,Color(1.,.80,.36,shine))
	_glint(hud,_edge(head),(27.+25.*split)*flare,shine)


static func draw(hud,center:Vector2,elapsed:float,combo:int,custom:Texture2D=null) -> void:
	if elapsed<0. or elapsed>=DURATION: return
	var t:=elapsed
	var level:=clampi(combo-1,0,3)
	var unit:=clampf(center.y/405.,.7,1.32)
	# Stamp once below the crosshair, then let the ink dry completely still.
	var wind:=1.-smoothstep(0.,.058,t)
	var stamp:=smoothstep(.0,.062,t)*(1.-smoothstep(.062,.126,t))
	var press:=smoothstep(.061,.12,t)*(1.-smoothstep(.12,.18,t))
	var heat:=smoothstep(0.,.072,t)*(1.-smoothstep(.072,.185,t))
	var leave:=smoothstep(.57,DURATION,t)
	var fade:=1.-leave
	var p:=center+Vector2(-2.-7.*wind+11.*leave,170.+4.*wind+3.*press+6.*leave)*unit
	hud.draw_set_transform(p,0.,Vector2.ONE*unit)
	_sprite(hud,_halo,Vector2.ZERO,Vector2(198,110),fade*(.24+.71*heat))
	var scale:=(1.-.18*wind+.095*stamp-.065*press)*(1.+.016*level)*(1.-.18*leave)
	if not custom: _sprite(hud,_ink,Vector2(2.,-1.),Vector2(164,119)*scale,fade)
	hud.draw_set_transform(p,0.,Vector2.ONE*unit*.445)
	_cut(hud,t,level)
	_fragments(hud,t,level)
	hud.draw_set_transform(p,-.096*wind,Vector2.ONE*unit)
	if custom:
		var size=custom.get_size()
		size*=minf(186./size.x,124./size.y)
		_sprite(hud,custom,Vector2.ZERO,size*scale,fade)
	else: _sprite(hud,_glyph,Vector2.ZERO,Vector2.ONE*92.*scale,fade)
	_glint(hud,Vector2(23.,-29.)*scale,17.,heat)
	if combo>=2:
		# The count belongs only to blade finishes. Leave the upper sight
		# and the lower ability strip clear at every supported resolution.
		var origin:=p+Vector2(74.-13.*press,23.)*unit
		hud.draw_set_transform(origin,-.11,Vector2.ONE*unit*(1.+.16*stamp))
		var w:=61. if combo<10 else 76.
		hud.cut(-14,-14,w,30,Color(.09,.025,.019,.93*fade),9)
		hud.cut(-15,13,w-2,3,Color(1.,.235,.04,fade),3)
		hud.txt("×%d"%combo,-3,0,23,Color(1.,.86,.42,fade))
	hud.draw_set_transform(Vector2.ZERO)
