"""Non-destructive first-person version of an independent equipped scene.

The caller must first append a new local scene. Head and shoulder gear are
kept as hidden objects. The calibrated foreground cameras, unlike the live
map camera, can turn with the grip during a magazine change.
"""
import bpy, json
from pathlib import Path
from math import cos, sin, tan, radians
from mathutils import Vector

HERE = Path(__file__).resolve().parent
MAP = HERE / "framing.json"
if not MAP.is_file():
    MAP = HERE.parent / "dustline" / "framing.json"
ASPECT = 16 / 9
SLOTS = {"hip": "07 · 主观动作", "aim": "08 · 举枪瞄准"}


def read(uid):
    if not MAP.is_file():
        raise ValueError("缺少 framing.json，请重新安装完整的面板包")
    profile = json.loads(MAP.read_text(encoding="utf-8")).get(uid)
    if not profile or any(len(profile.get(k, [])) != 6 for k in ("hip", "aim", "load")):
        raise ValueError("没有该道具的主观镜头数据")
    return profile


def preset(profile, slot, span, frame):
    initial = profile[slot]
    if not span or frame < span[0] or frame > span[1]:
        return initial
    x = (frame-span[0])/max(1,span[1]-span[0])

    def smooth(t):
        t = max(0.,min(1.,t))
        return t*t*(3.-2.*t)

    k = smooth((x-.03)/.278)*smooth((.982-x)/.211)
    return [a+(b-a)*k for a,b in zip(initial,profile["load"])]


def position(view, values):
    x,y,z,pitch,yaw,fov = values
    # glTF (+Y up, +Z forward here) to Blender (+Z up, -Y forward).
    view.location = (x,-z,y)
    forward = Vector((sin(yaw)*cos(pitch),-cos(yaw)*cos(pitch),-sin(pitch)))
    rot = forward.to_track_quat('-Z','Y')
    if view.rotation_quaternion.dot(rot) < 0:
        rot.negate()
    view.rotation_quaternion = rot
    view.data.lens = view.data.sensor_width / (2.*ASPECT*tan(radians(.5*fov)))


def build_lens(group, uid, slot, profile, reload_range):
    label = SLOTS[slot]
    cam = bpy.data.cameras.new(label)
    ob = bpy.data.objects.new(label,cam)
    ob["archive16_slot"] = slot
    ob["模型编号"] = uid
    group.objects.link(ob)
    cam.sensor_fit = 'HORIZONTAL'
    cam.sensor_width = 36.
    cam.clip_start = .048
    cam.clip_end = 65.
    cam.display_size = .065
    cam.passepartout_alpha = 1.
    ob.rotation_mode = 'QUATERNION'
    position(ob,profile[slot])
    if reload_range and profile[slot] != profile['load']:
        a,b = reload_range
        for f in range(a,b+1):
            position(ob,preset(profile,slot,reload_range,f))
            ob.keyframe_insert(data_path="location",frame=f)
            ob.keyframe_insert(data_path="rotation_quaternion",frame=f)
            cam.keyframe_insert(data_path="lens",frame=f)
        for data in (ob,cam):
            act = data.animation_data.action
            act.name = uid+" · "+label+(" · 焦距" if data==cam else " · 机位")
            if hasattr(act,"fcurves"):
                for curve in act.fcurves:
                    for key in curve.keyframe_points:
                        key.interpolation = 'LINEAR'
    return ob


def configure(scene, uid, profile):
    if scene.get("archive16_fps") or scene.get("模型编号") != uid:
        raise ValueError("请选择一份尚未调整的原始持械场景")
    role = scene["角色编号"]
    spans = {d["key"]:(d["start"],d["end"]) for d in json.loads(scene["段落"])}
    covers = []
    arms = []
    for ob in scene.objects:
        if ob.type != 'MESH':
            continue
        if ob.name.startswith("Stage "):
            covers.append(ob)
        if ob.name.startswith(role+" "):
            if ob.name[5:7] in {"04","05"}:
                arms.append(ob)
            else:
                covers.append(ob)
    if len(arms)!=4 or len(covers)<14:
        raise ValueError("无法识别手套、袖片与摄影棚")
    group = bpy.data.collections.new("07 · 主观镜头")
    scene.collection.children.link(group)
    for obj in covers:
        obj.hide_render = True
        obj.hide_viewport = True
    cameras = {slot:build_lens(group,uid,slot,profile,spans.get("reload")) for slot in SLOTS}
    scene.camera = cameras["hip"]
    scene.name = uid+" · 主观动作"
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1080
    scene.render.resolution_percentage = 100
    scene["archive16_fps"] = True
    scene["主观说明"] = "第 07、08 号相机按手部动作取景。非手臂人物网格与摄影棚地面已隐藏。"
    scene["镜头"] = "07 主观动作  /  08 举枪瞄准"
    scene.frame_set(sum(spans['aim'])//2)
    return cameras


def switch(context, scene, slot, view=True):
    camera = next((o for o in scene.objects if o.type=='CAMERA' and o.get("archive16_slot")==slot),None)
    if not camera:
        raise ValueError("场景中缺少所选主观镜头")
    scene.camera = camera
    if view and context.area and context.area.type=='VIEW_3D' and context.screen:
        space = context.area.spaces.active
        if space.use_local_camera:
            space.camera = camera
        space.region_3d.view_perspective = 'CAMERA'
        space.region_3d.view_camera_zoom = 11.0
        space.region_3d.view_camera_offset = (0.,0.)
    return camera
