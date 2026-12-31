## Volume, contact, animation and FX checks against the actual packed rigs.
extends SceneTree

var p
var count:=0
var failures:=0
var folder:=""

func _initialize() -> void:
    run.call_deferred()

func check(ok:bool,note:String) -> void:
    count+=1
    if not ok:
        failures+=1
        if failures<24:printerr("BAD_VOLUME ",p.target," ",note)

func aim(part:int) -> void:
    var delta:Vector3=p.volume.center(part)-p.camera.global_position
    p.yaw=atan2(-delta.x,-delta.z)
    p.pitch=asin(delta.normalized().y)
    p._camera()

func fire() -> void:
    p.press("left")
    p.release("left")

func sample(label:String) -> void:
    if not folder:return
    p._paint(true)
    for i in 3:
        await process_frame
        await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    check(img.save_png(folder.path_join(p.target+"-"+label+".png"))==OK,"capture "+label)

func intersections() -> void:
    var vol=p.volume
    var a:=Vector3.DOWN
    var b:=Vector3.UP
    var forward:float=vol._entry(Vector3(0,0,5),Vector3.FORWARD,a,b,0.2)
    check(absf(forward-4.8)<0.0001,"normal hit")
    var axis:float=vol._entry(Vector3(0,2,0),Vector3.DOWN,a,b,0.2)
    check(absf(axis-0.8)<0.0001,"cap hit")
    var origin:=Vector3(0,1,2)
    var oblique:float=vol._entry(origin,-origin.normalized(),a,b,0.2)
    check(absf(oblique-0.9*origin.length())<0.0001,"oblique entry")
    check(is_inf(vol._entry(Vector3(1,0,2),Vector3.FORWARD,a,b,0.2)),"lateral miss")

func parts(code:String) -> void:
    p.select_foe(code)
    p.relocate(1)
    var v=p.volume
    check(v.spans.size()==19 and v.joints.has("Neck"),"capsules")
    for part in [0,1,2]:
        aim(part)
        var hit:Dictionary=p.shot.sight()
        check(hit.part==part,"aim "+str(part)+" found "+str(hit.part))
        check(hit.depth>1 and hit.depth<5.7 and v.gap(hit.point)<0.001,"first surface")
    for angle in [-1.45,1.45,PI]:
        p.foot=Vector3(0,1.49,3.5).rotated(Vector3.UP,angle)
        p._camera()
        aim(0)
        var hit:Dictionary=p.shot.sight()
        check(hit.part>=0 and hit.depth<4.3,"side and rear")
    p.relocate(1)
    aim(1)
    fire()
    check(p.hit_part==1 and p.shot.stats.hits==1,"head damage")
    check(p.response.lit.size()>0,"local impact")
    if code=="V003":await sample("head")
    p.step(0.21)
    check(p.response.lit.is_empty(),"pulse expired")
    p.command("reset")
    p.command("g")
    p.step(0.18)
    var s=p.shot
    check(p.foe.selected==("switch" if code=="V008" else s.enemy.actor.ability),"skill take")
    if code in ["V001","V002","V003","V004","V006","V007"]:
        check(p.response.surface.get_surface_count()==1,"ground signal")
    match code:
        "V001","V002","V003":
            if code=="V003":check(s.disarmed,"snare timer")
            if code=="V002":check(s.speed<1.0,"roar slow")
            if code=="V001":check(s.enemy.movement>1.0,"whirl speed")
            p.step(0.56)
            await sample("ability")
        "V004":
            p.step(1.05)
            check(p.foe.opacity<0.2 and s.enemy.active_now,"stealth")
            p.refocus()
            fire()
            check(s.stats.hits==1 and p.response.lit.is_empty(),"stealth preserved")
            await sample("fade")
        "V005","V007":
            p.step(0.66)
            p.refocus()
            fire()
            p.step(0.028)
            check(p.response.blocked and p.hit_scale<1.0,"block")
            await sample("ward")
            if code=="V005":
                p.toggle("crouch",true)
                p.step(0.38)
                aim(2)
                check(s.sight().part==2 and s.sight().ratio<1.0,"lowered shield")
                p.toggle("crouch",false)
        "V006":
            p.step(s.enemy.estimates.gateWindup-0.18+0.045)
            var arrival:Vector3=v.ground
            check(s.enemy.phase and absf(arrival.x)>0.48,"gate arrival")
            check(p.space.shade.position.is_equal_approx(arrival),"gate shadow")
            p.step(s.enemy.estimates.gateDuration*0.6)
            check(arrival.distance_to(v.ground)<0.10,"hold at arrival")
            await sample("gate")
            p.step(s.enemy.estimates.gateDuration*0.4+0.32)
            check(not s.enemy.phase and absf(v.ground.x)<0.11,"return to station")
        "V008":
            p.step(1.1)
            var ammo:int=s.enemy.ray_ammo
            p.command("t")
            check(s.enemy.ray_ammo==ammo-1,"beam consumes a charge")
            p.step(1.22)
            check(p.foe.selected=="beam" and s.enemy.ray_ammo==(ammo if s.enemy.estimates.beamRefill<=1.22 else ammo-1),"ray take")
            var response=p.response
            if response.beams.size()==2:
                check(response.visible_beams,"live beams")
                var first:Node3D=response.beams[0]
                var second:Node3D=response.beams[1]
                var center:=first.global_position.lerp(second.global_position,0.5)
                var end:Vector3=p.camera.to_global(Vector3(-0.16,0.06,-0.68))
                check(first.global_basis.y.normalized().dot(center.direction_to(end))>0.998,"ray direction")
                var before:=first.global_basis.y.length()
                p._paint(true)
                check(is_equal_approx(before,first.global_basis.y.length()),"no accumulated stretch")
                for ring in response.rings:
                    if ring.global_basis.y.length()>0.01:
                        var ray:=first.global_basis.y.normalized()
                        check((ring.global_position-center).cross(ray).length()<0.01,"pulse ring follows the beam")
            await sample("beam")
            for i in 3:
                var available:int=s.enemy.ray_ammo
                p.command("t")
                check(s.enemy.ray_ammo==available-1,"repeat shot")
                p.step(s.enemy.estimates.beamWait*0.4)
                if response.beams.size()==2:
                    check(response.visible_beams,"repeat shot flashes")
                p.step(s.enemy.estimates.beamWait*0.6+0.01)
            p.step(1.25)
            check(not response.visible_beams,"beam ends")

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture=") and DisplayServer.get_name()!="headless":
            folder=arg.trim_prefix("--capture=")
    if change_scene_to_file("res://range/range.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    p=current_scene
    p.set_process(false)
    if not p.enabled:
        quit(3)
        return
    p.quality("low" in OS.get_cmdline_user_args())
    intersections()
    for code in p.enemy_ids:
        await parts(code)
    print("RANGE_TARGETS ",p.enemy_ids.size()," rigs ",count," checks ",failures," errors")
    quit(int(failures>0))
