## Brief non-interactive labels. HUD controls stay on the host canvas.
extends CanvasLayer

var line := Label.new()
var hold := 0.0
var panel := PanelContainer.new()

func _ready() -> void:
    layer = 8
    add_child(panel)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.visible = false
    var colors := StyleBoxFlat.new()
    colors.bg_color = Color(0.027,0.064,0.101,0.93)
    colors.border_color = Color("73e2cf")
    colors.border_width_left = 3
    colors.content_margin_left = 16
    colors.content_margin_right = 16
    colors.content_margin_top = 9
    colors.content_margin_bottom = 9
    colors.set_corner_radius_all(4)
    panel.add_theme_stylebox_override("panel",colors)
    panel.add_child(line)
    line.mouse_filter = Control.MOUSE_FILTER_IGNORE
    line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    var path := "res://archive16/Layer.otf"
    if FileAccess.file_exists(path):
        var f := FontFile.new()
        f.data = FileAccess.get_file_as_bytes(path)
        line.add_theme_font_override("font",f)
    line.add_theme_font_size_override("font_size",16)
    line.add_theme_color_override("font_color",Color("aff1e2"))

func indicate(text: String,seconds: float = 1.65) -> void:
    line.text = text
    panel.reset_size()
    panel.visible = true
    panel.modulate.a = 1.0
    hold = seconds

func _process(delta: float) -> void:
    if not panel.visible:
        return
    hold -= delta
    if hold<=0:
        panel.visible=false
        return
    var bounds := get_viewport().get_visible_rect()
    panel.position = Vector2((bounds.size.x-panel.size.x)*0.5,bounds.size.y-panel.size.y-106).round()
    panel.modulate.a = minf(1.0,hold*4.5)
