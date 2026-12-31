extends RefCounted

# An original split-wing insignia. All the metalwork is baked at load time.
# The centre can take either a live count or the player's own blade artwork.
const Slash=preload("res://slash.gd")
const TITLES=["DOUBLE KILL","TRIPLE KILL","MULTI KILL","RAMPAGE","UNSTOPPABLE","SEVEN KILLS","EIGHT KILLS","NINE KILLS","GODLIKE"]
const METALS=[
	["faffff","9df7ff","34bde8","2062af","102c54"],
	["ffffdc","ffe493","ffb525","db6513","632403"],
	["fff8dc","ffc484","ff562a","c62017","610e23"],
	["fff7ff","ffc0fe","dc58ff","7925c8","310950"],
	["eeffff","9bffdf","24efb9","0788a1","14385b"],
	["fffaff","bddefe","719afb","6430dc","2e125d"],
	["fff4e6","ffb6cf","ff345d","ba1558","620e38"],
	["ffffff","fff1b2","ffd12d","eb3020","690831"]]
const SPAN=2.32
const WING="""
<path stroke="#100f19" stroke-width="4" fill="#D" d="M38 4L61-36L92-41L139-73L128-39L116-34L123-33L107-6L91-1L99 1L81 20L56 27L38 19Z"/>
<path fill="url(#foil)" d="M42-1L63-34L93-39L136-68L125-40L76-15L65 7Z"/>
<path fill="#A" d="M53-15L63-34L93-39L136-68L97-35L67-29Z"/>
<path fill="#E" d="M66-22L100-36L132-60L115-38L78-20L60 0Z"/>
<path fill="#B" d="M100-36L132-60L116-42L70-20Z"/>
<path fill="url(#foil)" d="M56 5L80-12L119-32L105-8L72 7L60 19Z"/>
<path fill="#A" d="M68 0L80-12L119-32L104-19Z"/>
<path fill="#D" d="M73 3L111-23L100-12Z"/>
<path fill="url(#foil)" d="M58 21L74 9L96 1L80 18L56 25Z"/>
<path fill="#A" d="M56 20L72 8L96 1L74 13Z"/>
<path fill="#B" d="M105-46L143-78L136-76L110-54ZM96 13L113-3L103 2Z"/>
"""
const CORE="""
<path fill="url(#foil)" stroke="#0d0c19" stroke-width="3" d="M-71-29L0-65L71-29L62 20L0 78L-62 20Z"/>
<path fill="#E" d="M-66-28L0-57L66-28L48 24L0 69L-48 24Z"/>
<path fill="url(#foil)" d="M-58-25L0-54L58-25L49 11L0 63L-49 11Z"/>
<path fill="#0c1426" d="M-53-23L0-48L53-23L43 11L0 53L-43 11Z"/>
<path fill="#A" d="M-68-28L0-64L68-28L0-56Z"/>
<path fill="#C" d="M-60-22L-50 4L-57 1ZM60-22L50 4L57 1Z"/>
<path fill="#E" d="M-47-21L0-44L47-21L37 11L0 43L-37 11Z"/>
<path fill="#070c1b" d="M-43-6L0-14L43-6L37 11L0 43L-37 11Z"/>
<path fill="#B" d="M-31 43L0 74L31 43L0 66Z"/>
<path fill="url(#foil)" stroke="#120d1c" stroke-width="2" d="M-31-52L-37-74L-14-64L0-85L14-64L37-74L31-52L0-43Z"/>
<path fill="#A" d="M0-81L4-68L16-65L5-61L0-49L-5-61L-16-65L-4-68Z"/>
<path fill="#D" d="M-29-66L-14-57L-25-55ZM29-66L14-57L25-55Z"/>
"""
const PLATE="""
<path fill="#0e0d17" stroke="#100c16" stroke-width="3" d="M-105-11L-70-9L0-15L70-9L105-11L90 0L96 14L56 10L0 21L-56 10L-96 14L-90 0Z"/>
<path fill="url(#foil)" d="M-104-10L-69-6L-53 10L-94 12L-86 0ZM104-10L69-6L53 10L94 12L86 0Z"/>
<path fill="#E" d="M-93-4L-68-2L-58 8L-86 8L-81 2ZM93-4L68-2L58 8L86 8L81 2Z"/>
<path fill="url(#foil)" stroke="#090a11" stroke-width="2" d="M-90-16L0-19L90-16L77 17L0 23L-77 17Z"/>
<path fill="#070f1e" d="M-84-13L0-16L84-13L74 13L0 18L-74 13Z"/>
<path fill="#263349" d="M-82-12L0-15L82-12L79-5L-79 1Z"/>
<path fill="#B" d="M-78 15L0 22L78 15L0 18Z"/>
"""
static var wings=[]
static var crests=[]
static var labels=[]

static func bake(body:String,colors:Array,w:int,h:int):
	var markup='<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="%d %d %d %d">'%[w,h,-w*.5,-h*.5,w,h]
	markup+='<defs><linearGradient id="foil" x1="18%" y1="0%" x2="42%" y2="100%"><stop offset="0%" stop-color="#A"/><stop offset="31%" stop-color="#B"/><stop offset="50%" stop-color="#C"/><stop offset="54%" stop-color="#D"/><stop offset="82%" stop-color="#C"/><stop offset="100%" stop-color="#B"/></linearGradient></defs>'
	markup+=body+"</svg>"
	for i in 5: markup=markup.replace("#"+String.chr(65+i),"#"+colors[i])
	var raster=Image.new()
	var err=raster.load_svg_from_string(markup,2.)
	assert(err==OK)
	raster.fix_alpha_edges()
	return ImageTexture.create_from_image(raster)

static func _static_init():
	for colors in METALS:
		wings.append(bake(WING,colors,292,164))
		crests.append(bake(CORE,colors,152,180))
		labels.append(bake(PLATE,colors,220,52))

static func tier(count:int):
	return clampi(count-2,0,3) if count<7 else mini(count-3,7)

static func accent(count:int):
	return Color(METALS[tier(count)][2])

static func lifetime(count:int):
	return 3.05 if count>=10 else SPAN

# A pair of faceted spurs for each rank above six. They fan out in sequence
# behind the existing crest and leave the aiming point clear.
static func _spurs(h,num,elapsed,alpha,k):
	var rank=mini(num-6,4)
	for i in rank:
		var open=smoothstep(.025*i,.18+.025*i,elapsed)
		if open<=.001: continue
		var light=Color(Color(METALS[k][0]),alpha*open)
		var shade=Color(Color(METALS[k][3]),alpha*open)
		var edge=Color(Color(METALS[k][1]),alpha*open)
		for s in [-1,1]:
			var base=Vector2(49*s,-26)
			var tip=base+Vector2((124-29*i)*s,-35-14*i)*open
			var a=base+Vector2(6*s,-19)*open
			var b=base+Vector2(26*s,4)*open
			h.draw_colored_polygon(PackedVector2Array([a,tip,base]),edge)
			h.draw_colored_polygon(PackedVector2Array([base,tip,b]),shade)
			h.draw_line(a,tip,light,1.7,true)
			if rank==4:
				var flash=sin(PI*clampf((elapsed-.12-.066*i)/.42,0.,1.))
				Slash._glint(h,tip,22.,flash*alpha)

static func title(count:int):
	return TITLES[clampi(count-2,0,TITLES.size()-1)]

static func active(g):
	return not g.duel and not g.practice and not g.feed.is_empty() and g.feed[0].combo>=2

static func age(g):
	var row=g.feed[0]
	if row.action=="斩杀": return g.stamp_age()
	return g.clock-row.at+(maxf(0.,g.t-g.end_at) if g.state=="end" else 0.)

static func stamp(h,g,centre,stamp_age,custom):
	if not active(g):
		Slash.draw(h,centre,stamp_age,g.blade_streak,custom)
		return
	var row=g.feed[0]
	var blade=row.action=="斩杀"
	var elapsed=age(g)
	var duration=Slash.DURATION if blade else lifetime(row.combo)
	if elapsed<0. or elapsed>=duration: return
	var num=row.combo
	var k=tier(num)
	var metal=Color(METALS[k][1])
	var unit=clampf(centre.y/405.,.7,1.32)
	var p=centre+Vector2.DOWN*(153. if blade else 167.)*unit
	var open=smoothstep(0.,.145,elapsed)
	var flick=1.-smoothstep(.03,.32,elapsed)
	var press=sin(PI*smoothstep(.024,.21,elapsed))
	var leave=smoothstep(duration-.35,duration,elapsed)
	var alpha=1.-leave
	var size=unit*(1.21-.21*open-.062*press-.15*leave)
	var spread=lerpf(.52,1.,open)+.035*press+.045*min(k,4)
	h.draw_set_transform(p,0.,Vector2.ONE*size)
	Slash._sprite(h,Slash._halo,Vector2.ZERO,Vector2(413,210),(.27+.71*flick)*alpha,metal)
	if num>=7: _spurs(h,num,elapsed,alpha,k)
	for i in [-1,1]:
		var lean=(1.-open)*.42
		var pos=p+Vector2(i*(12 if blade else 0),0)*size
		h.draw_set_transform(pos,lean*i,Vector2(size*i*spread,size))
		Slash._sprite(h,wings[k],Vector2.ZERO,Vector2(292,164),alpha)
	h.draw_set_transform(p,0.,Vector2.ONE*size)
	if not blade:
		Slash._sprite(h,crests[k],Vector2.ZERO,Vector2(152,180),alpha)
		var font_size=72 if num<10 else 51 if num<100 else 38
		h.draw_set_transform_matrix(Transform2D(Vector2.RIGHT*size,Vector2(-.165,1.)*size,p))
		for offset in [6,3,0]:
			var shade=["fffdf2",METALS[k][2],"040a19"][int(offset/3)]
			h.txt(num,0,-8+offset,font_size,Color(Color(shade),alpha),.5)
	else:
		# Keep the full blade seal, including custom frames, inside the
		# wings. Its count is now part of the common ribbon below.
		Slash.draw(h,centre,stamp_age,1,custom)
	var y=76. if blade else 43.
	var bar=p+Vector2.DOWN*y*unit
	var bar_size=unit*(1.+.086*flick-.11*leave)
	h.draw_set_transform(bar,0.,Vector2.ONE*bar_size)
	Slash._sprite(h,labels[k],Vector2.ZERO,Vector2(220,52),alpha)
	var text=title(num)
	if blade: text="×%d  "%num+text
	var n=clampi(floori(151.*18./maxf(1.,h.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)),13,20)
	h.draw_set_transform_matrix(Transform2D(Vector2.RIGHT*bar_size,Vector2(-.165,1.)*bar_size,bar))
	h.txt(text,0,2,n,Color(.027,.042,.09,alpha),.5)
	h.txt(text,0,0,n,Color(metal,alpha),.5)
	h.draw_set_transform(p,0.,Vector2.ONE*unit)
	var sweep=smoothstep(1.19,1.70,elapsed) if num>=10 and elapsed>1. else smoothstep(.12,.54,elapsed)
	Slash._glint(h,Vector2(lerpf(-76.,76.,sweep),y-14.),15.,sin(sweep*PI)*alpha)
	for side in [-1,1]:
		Slash._glint(h,Vector2(side*(126.+k*4.),-55.),25.,flick*alpha)
		if elapsed>=.47: continue
		for i in 6+k:
			var t=clampf(elapsed/(.28+.034*(i%6)),0.,1.)
			var dir=Vector2(side,-.66+.155*i)
			var tip=dir*(62.+(74.+i*6.)*(1.-(1.-t)*(1.-t)))
			h.draw_line(tip-dir*18.*(1.-t),tip,Color(metal,(1.-t)*alpha),2.,true)
	h.draw_set_transform(Vector2.ZERO)
