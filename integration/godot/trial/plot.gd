## Procedural background, thumbnail scatter plot or larger unarmoured target.
extends Control

var kind := "plate"
var tint := Color("4a7a91")
var impacts: Array = []
var zone := 16
var target_hp := 1.0
var skill := ""
var fraction := 0.0

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    if kind == "plate":
        var mat := ShaderMaterial.new()
        mat.shader = Shader.new()
        mat.shader.code = """
shader_type canvas_item;
uniform vec3 glow : source_color;
void fragment(){
    vec2 d = (UV-vec2(0.46,0.43))*vec2(1.03,1.07);
    float falloff = clamp(1.0 - dot(d,d)*2.1, 0.0, 1.0);
    COLOR = vec4(mix(vec3(.044,.078,.125),glow,0.39*falloff*falloff),1.0);
}"""
        mat.set_shader_parameter("glow",tint)
        material = mat

func update_dots(dots: Array, radius: int, hp: float) -> void:
    impacts = dots
    zone = radius
    target_hp = hp
    queue_redraw()

# A timed symbol on the target, independent of the shot markers.
func show_skill(key: String, amount: float) -> void:
    var ratio := snappedf(clampf(amount,0.0,1.0),0.005)
    if key==skill and ratio==fraction:
        return
    skill = key
    fraction = ratio
    queue_redraw()

func _draw_skill(center: Vector2, radius: float) -> void:
    if skill.is_empty() or fraction<=0.0:
        return
    var tint := Color("83ebd5") if skill=="aid" else Color("9aceff") if skill=="jump" else Color("ffbc7a")
    var pos := Vector2(39,89)
    draw_circle(pos,21,Color("102431"),true,-1.0,true)
    draw_arc(pos,21,0,TAU,64,Color("455663"),2.0,true)
    draw_arc(pos,21,-PI*0.5,-PI*0.5+TAU*fraction,64,tint,2.0,true)
    match skill:
        "aid":
            for axis: Vector2 in [Vector2.UP, Vector2.RIGHT]:
                draw_line(pos-axis*10,pos+axis*10,tint,6.0,true)
        "jump":
            for y in [-2,6]:
                var mid := pos + Vector2(0,y-5)
                draw_line(mid+Vector2(-8,6),mid,tint,3.0,true)
                draw_line(mid+Vector2(8,6),mid,tint,3.0,true)
        "roar":
            for i in 3:
                draw_arc(pos-Vector2(9,0),5.0+i*6,-0.67,0.67,24,tint,3.0,true)
        "quake":
            for i in 2:
                draw_circle(pos,4+i*6,tint,false,2.0,true)
                var ring := radius*(1.0-fraction-i*0.17)
                if ring>0:
                    draw_arc(center,ring,0,TAU,80,Color(tint,fraction),3.0,true)

func _draw() -> void:
    if kind == "plate":
        draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)
        return
    var small := kind=="small"
    var center := size*0.5
    var radius := minf(center.x,center.y)*(0.9 if small else 0.68)
    var step := radius/48.0
    draw_circle(center,radius,Color(0.021,0.053,0.087,0.8),true,-1.0,true)
    for k in 24:
        var angle := TAU*k/24.0
        var unit := Vector2(cos(angle),sin(angle))
        var length := 0.92 if k%3==0 else 0.962
        draw_line(center+unit*(radius*length),center+unit*radius,Color("63819a"),1.0,true)
    for rung in 3:
        draw_arc(center,radius*(rung+1)/3.0,0,TAU,96,Color("34485e"),1.0,true)
    for axis: Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
        draw_line(center-axis*radius,center+axis*radius,Color("34485e"),1.0,true)
    draw_arc(center,step*zone,0,TAU,64,Color("8f6646"),1.5,true)
    var begin := maxi(0,impacts.size()-(18 if small else 56))
    for k in range(begin,impacts.size()):
        var point: Dictionary = impacts[k]
        var marker := Vector2(point.x,point.y).limit_length(47.2)*step+center
        var hue := Color("78ead4") if point.hit else Color("fc9974")
        hue.a = maxf(0.24,1.0-(impacts.size()-1-k)*0.054)
        draw_circle(marker,2.3 if small else 3.7,hue,true,-1.0,true)
    if not small:
        draw_arc(center,radius+10,-PI*0.5,-PI*0.5+TAU*target_hp,106,Color("f4ac77"),3.0,true)
        _draw_skill(center,radius)
