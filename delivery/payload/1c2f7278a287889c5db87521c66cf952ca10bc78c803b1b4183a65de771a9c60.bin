## Procedural background, thumbnail scatter plot or larger unarmoured target.
extends Control

var kind := "plate"
var tint := Color("4a7a91")
var impacts: Array = []
var zone := 16
var target_hp := 1.0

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
