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
# Approximate radii in mm, measured against front, side and rear renders of
# these rigs. Exclude loose cloaks, hair tips and FX. Entries are head,
# chest, abdomen, upper arm, forearm, palm, thigh, shin, foot, shoulder,
# neck and lower trunk. These visual fits are separate from damage rules.
const RADII := {
    "V001":[110,142,117,67,65,66,85,75,78,106,85,105],
    "V002":[155,244,193,99,111,85,120,112,91,196,90,145],
    "V003":[185,204,152,88,91,85,111,98,85,170,88,128],
    "V004":[99,135,112,54,57,57,78,62,68,96,67,95],
    "V005":[137,227,151,153,152,92,131,119,93,205,91,159],
    "V006":[120,143,145,57,62,61,79,67,70,111,72,110],
    "V007":[151,225,171,111,112,82,111,104,95,195,94,135],
    "V008":[181,284,206,162,132,112,159,143,123,222,115,174]
}
const PART_INDEX := [0,1,2,3,4,5,6,7,8,3,4,5,6,7,8,9,9,10,11]
const HEAD_OFFSET := [0.024,0.034,0.029,0.0,0.079,0.012,0.072,0.082]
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
var face_offset := 0.0
var range_m := 0.0
var ground:=Vector3.ZERO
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
    spans.append(["UpperChest","Neck",0.09,0])
    spans.append(["Chest","Spine",0.12,3])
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
    var radii:Array=RADII.get(body.id,[])
    face_offset=0.0
    if radii:
        scale=rig.global_basis.x.length()
        face_offset=HEAD_OFFSET[int(body.id.right(1))-1]*scale
    for i in spans.size():
        factors[i]=float(radii[PART_INDEX[i]])*0.001 if radii else spans[i][2]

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
    # Head is the pivot at the base of the skull, not the face centre.
    var up:Vector3=ends[0]-starts[0]
    var face:Vector3=(starts[0]-points.Neck).slide(up.normalized()).normalized()
    starts[0]+=up*0.30+face*face_offset
    ends[0]+=face*face_offset-up*0.07
    ground=body.global_position
    if body.id=="V006" and body.selected=="gate":
        ground=Vector3(points.Hips.x,ground.y,points.Hips.z)
    var offset := camera.global_position-ground
    offset.y = 0
    range_m = offset.length()
    var dot := body.global_basis.z.dot(offset.normalized())
    direction = "front" if dot>=0.54 else "back" if dot<=-0.54 else "side"

func center(part: int = 0) -> Vector3:
    # The hanging claw can overlap the thigh. Use the calf for a leg cue.
    var span: int = [1,0,7,2][part]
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

# Entry into a finite cylinder with two spherical end caps. Subtracting a
# sphere's thickness at the closest pair of points gives a later, misplaced
# contact for oblique hits on the long axis of an arm or torso.
func _entry(origin:Vector3,ray:Vector3,a:Vector3,b:Vector3,r:float) -> float:
    var axis:=b-a
    var v:=origin-a
    var l2:=axis.length_squared()
    var m:=axis.dot(ray)
    var n:=axis.dot(v)
    var k:=ray.dot(v)
    var s:=v.length_squared()-r*r
    var qa:=l2-m*m
    var qb:=l2*k-n*m
    var qc:=l2*s-n*n
    if s<=0.0 or s+l2-2*n<=0.0 or (l2>0.0000001 and n>=0.0 and n<=l2 and qc<=0.0):
        return 0.0
    if qa>0.0000001:
        var disc:=qb*qb-qa*qc
        if disc<0.0:return INF
        var t:=(-qb-sqrt(disc))/qa
        var axial:=n+t*m
        if axial>=0.0 and axial<=l2 and t>=0.0:
            return t
    var first:=k*k-s
    var second:=(k-m)*(k-m)-(s+l2-2*n)
    var hit:=INF
    if first>=0.0 and k<=0.0:
        hit=maxf(0.0,-k-sqrt(first))
    if second>=0.0 and k<=m:
        hit=minf(hit,maxf(0.0,m-k-sqrt(second)))
    return hit

func trace(ray: Vector3, padding: float = 0.0) -> Dictionary:
    var origin := camera.global_position
    var part := -1
    var limit := 40.0
    if alive:
        for i in spans.size():
            var radius := factors[i]*scale+padding
            var t := _entry(origin,ray,starts[i],ends[i],radius)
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
