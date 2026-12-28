## Camera and part visibility for the first-person view. Independent of the game
## scene and its physics. Use only on a dedicated foreground instance.
extends RefCounted

const REFERENCE := 16.0 / 9.0
const CLIP_NEAR := 0.048
const CLIP_FAR := 65.0
var hip := PackedFloat32Array()
var aim := PackedFloat32Array()
var loading := PackedFloat32Array()
var parts: Array[MeshInstance3D] = []
var sleeves := 0
var hidden := 0
var released := false
var has_throw := false

func attach(model: Node, profile: Dictionary) -> bool:
    if profile.get("hip",[]).size()!=6 or profile.get("aim",[]).size()!=6:
        return false
    hip = PackedFloat32Array(profile.hip)
    aim = PackedFloat32Array(profile.aim)
    loading = PackedFloat32Array(profile.get("load",hip))
    has_throw = profile.get("kind","")=="throw"
    parts.clear()
    sleeves = 0
    hidden = 0
    released = false
    # The model's skeleton, hands and animated attachments remain intact.
    # A separate world instance can still show the complete character.
    for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var tag := String(node.name)
        if tag.begins_with("P"):
            if tag.substr(5,2) in ["04","05"]:
                sleeves+=1
            else:
                node.visible = false
                hidden+=1
        else:
            parts.append(node)
    return sleeves==4 and hidden>=12 and not parts.is_empty()

func release_throw(value: bool) -> void:
    if not has_throw or value==released:
        return
    released = value
    # The projectile is now owned and drawn by the host.
    for piece in parts:
        piece.visible = not released

func project(camera: Camera3D, aspect: float, zoom: float, sway: Vector3, turn: Vector3, recoil: float, reload_phase: float = 0.0) -> void:
    var t := clampf(zoom,0.0,1.0)
    var x := lerpf(hip[0],aim[0],t)
    var y := lerpf(hip[1],aim[1],t)
    var z := lerpf(hip[2],aim[2],t)
    var pitch := lerpf(hip[3],aim[3],t)
    var yaw := lerpf(hip[4],aim[4],t)
    var angle := lerpf(hip[5],aim[5],t)
    if reload_phase>0 and reload_phase<1:
        var k := smoothstep(0.03,0.308,reload_phase)*(1.0-smoothstep(0.771,0.982,reload_phase))
        x = lerpf(x,loading[0],k)
        y = lerpf(y,loading[1],k)
        z = lerpf(z,loading[2],k)
        pitch = lerpf(pitch,loading[3],k)
        yaw = lerpf(yaw,loading[4],k)
        angle = lerpf(angle,loading[5],k)
    var axes := Basis.from_euler(Vector3(-pitch,PI+yaw,0.0))
    axes *= Basis.from_euler(-turn-Vector3(recoil*0.022,0.0,0.0))
    camera.transform = Transform3D(axes,Vector3(x,y,z)-axes*sway)
    # Keep the complete 16:9 horizontal framing on narrower displays.
    var half := tan(deg_to_rad(angle)*0.5)*maxf(1.0,REFERENCE/maxf(0.1,aspect))
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.set_perspective(clampf(rad_to_deg(2.0*atan(half)),30,145),CLIP_NEAR,CLIP_FAR)
