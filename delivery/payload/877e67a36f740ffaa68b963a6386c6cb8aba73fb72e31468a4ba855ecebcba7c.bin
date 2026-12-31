## Collision proxy taken from the current GLB skeleton, including hit reactions.
## All positions are world coordinates. Capsule radii scale with shoulder span.
extends RefCounted

const Actor = preload("../archive_actor.gd")
const FLOOR := 0.0
const HALF_WIDTH := 5.60
const END_WALL := -4.2
const ENTRY := 21.8
const HEIGHT := 5.8
const OUTER := AABB(Vector3(-HALF_WIDTH,FLOOR,END_WALL),Vector3(HALF_WIDTH*2,HEIGHT,ENTRY-END_WALL))
const SPANS := [
    ["Head","Crown",0.133,1],
    ["Chest","UpperChest",0.222,0],
    ["Hips","Spine",0.175,3]
]
const LIMBS := [
    ["UpperArm","LowerArm",0.102,0],["LowerArm","Hand",0.091,0],
    ["Hand","Grip",0.081,0],["UpperLeg","LowerLeg",0.108,2],
    ["LowerLeg","Foot",0.089,2],["Foot","Toes",0.085,2]
]
# Include the thick shoulder pads and upper arm shells on the heavier rigs.
# Each row scales head, arms and shoulder radius respectively. They are
# display approximations specific to this bay, independent of shield rules.
const PADDING := {
    "V002":Vector3(1.12,1.42,1.72),
    "V003":Vector3(1.23,1.10,1.22),
    "V005":Vector3(1.03,1.33,1.63),
    "V007":Vector3(1.14,1.23,1.54),
    "V008":Vector3(1.10,1.32,1.41)
}
var body: Actor
var camera: Camera3D
var alive := true
var joints := {}
var spans: Array[Array] = []
var factors := PackedFloat32Array()
var parts := PackedInt32Array()
var starts := PackedVector3Array()
var ends := PackedVector3Array()
var rig: Skeleton3D
var scale := 1.0
var range_m := 0.0
var direction := "front"

func _init(avatar: Actor, sight: Camera3D) -> void:
    body = avatar
    camera = sight
    for row in SPANS:
        spans.append(row)
    for side in [".L",".R"]:
        for row in LIMBS:
            spans.append([row[0]+side,row[1]+side,row[2],row[3]])
    for side in [".L",".R"]:
        spans.append(["UpperChest","UpperArm"+side,0.105,0])
    for row in spans:
        factors.append(row[2])
        parts.append(row[3])
    starts.resize(spans.size())
    ends.resize(spans.size())

func _prepare() -> void:
    rig = body.skeleton
    joints.clear()
    for row in spans:
        for name in [row[0],row[1]]:
            joints[name] = rig.find_bone(name)
    var left := rig.get_bone_global_rest(joints["UpperArm.L"]).origin
    var right := rig.get_bone_global_rest(joints["UpperArm.R"]).origin
    scale = clampf(left.distance_to(right)/0.65,0.79,1.25)
    var padding: Vector3=PADDING.get(body.id,Vector3.ONE)
    for i in spans.size():
        var first: String=spans[i][0]
        var factor := 1.0
        if first=="Head":
            factor=padding.x
        elif first=="UpperChest":
            factor=padding.z
        elif first.begins_with("UpperArm") or first.begins_with("LowerArm"):
            factor=padding.y
        factors[i]=spans[i][2]*factor

func refresh() -> void:
    if not is_instance_valid(body.skeleton):
        alive = false
        return
    if not is_instance_valid(rig) or rig!=body.skeleton:
        _prepare()
    var points := {}
    var transform := rig.global_transform
    for name in joints:
        points[name] = transform*rig.get_bone_global_pose(joints[name]).origin
    for i in spans.size():
        starts[i] = points[spans[i][0]]
        ends[i] = points[spans[i][1]]
    var offset := camera.global_position-body.global_position
    offset.y = 0
    range_m = offset.length()
    var dot := body.global_basis.z.dot(offset.normalized())
    direction = "front" if dot>=0.54 else "back" if dot<=-0.54 else "side"

func center(part: int = 0) -> Vector3:
    var span: int = [1,0,6,2][part]
    return starts[span].lerp(ends[span],0.5)

func aim(x: float = 0.0, y: float = 0.0) -> Vector3:
    # Convert the numeric spread samples into angular displacements. Shot
    # recoil and movement are already in the inherited sample distribution.
    return (camera.global_basis*Vector3(x*0.00115,-y*0.00115,-1)).normalized()

func backstop(ray: Vector3) -> Vector3:
    # The camera lies inside the room, so trace back from outside the AABB.
    var origin := camera.global_position
    var hit: Variant = OUTER.intersects_ray(origin+ray*64,-ray)
    return origin+ray*30 if hit==null else hit

func trace(ray: Vector3, padding: float = 0.0) -> Dictionary:
    var origin := camera.global_position
    var part := -1
    var limit := 40.0
    if alive:
        for i in spans.size():
            var radius := factors[i]*scale+padding
            var pair := Geometry3D.get_closest_points_between_segments(origin,origin+ray*40,starts[i],ends[i])
            var d2 := pair[0].distance_squared_to(pair[1])
            if d2>radius*radius:
                continue
            var t := origin.distance_to(pair[0])-sqrt(maxf(0.0,radius*radius-d2))
            if t>=0.0 and t<limit:
                limit=t
                part=parts[i]
    var point := origin+ray*limit if part>=0 else backstop(ray)
    return {"part":part,"point":point,"depth":origin.distance_to(point)}

func gap(point: Vector3) -> float:
    if not alive:
        return INF
    var nearest := INF
    for i in spans.size():
        var q := Geometry3D.get_closest_point_to_segment(point,starts[i],ends[i])
        nearest = minf(nearest,q.distance_to(point)-factors[i]*scale)
    return maxf(0,nearest)
