## Load every available weapon and target in the first-person scene.
## Pass "sample" after -- to exercise representative entries in a full kit.
extends SceneTree

var page
var count:=0
var checks:=0
var failures:=0
var code: String

func _initialize() -> void:
    run.call_deferred()

func check(value: bool,label: String) -> void:
    checks+=1
    if not value:
        failures+=1
        if failures<24: printerr("RANGE_FAIL ",code," ",label)

func aim(zone: int) -> void:
    var axis: Vector3=(page.volume.center(zone)-page.camera.global_position).normalized()
    page.yaw=atan2(-axis.x,-axis.z)
    page.pitch=asin(axis.y)
    page._camera()

func test_enemy(id: String) -> void:
    code=id
    page.select_foe(id)
    var shot=page.shot
    page.relocate(1)
    check(page.foe.id==id and shot.enemy.id==id,"target mounted")
    check(page.foe.visible and page.foe.animated,"live actor")
    var vol=page.volume
    for n in [0,1,2]:
        aim(n)
        var part: int = vol.trace(vol.aim()).part
        check(part==n,"ray at "+str(n)+" hit "+str(part))
    aim(1)
    page.press("left")
    page.release("left")
    check(shot.stats.hits==1 and shot.part==1,"head shot")
    page.step(0.4)
    page.command("g")
    page.step(0.26)
    check(page.foe.selected==("switch" if id=="V008" else shot.enemy.actor.ability),"ability played "+page.foe.selected)
    page.step(1.2)
    page.command("t")
    check(page.foe.selected==("beam" if id=="V008" else "light"),"strike "+page.foe.selected)
    page.step(1.3)
    if shot.disarmed:
        page.step(shot.disable_until-shot.clock+0.02)
    page.refocus()
    page.shot.enemy.hp=1
    page.shot.sync_enemy()
    page.press("left")
    page.release("left")
    page.step(0.1)
    check(page.foe.selected=="down" and shot.stats.kills==1,"knockdown")
    page.press("left")
    page.release("left")
    page.step(0.81)
    check(page.foe.selected!="down" and shot.hp==shot.target_max,"fresh target")
    check(page.shot.stats.hits==2,"no hit during takedown")

func test_weapon(id: String) -> void:
    code=id
    page.select_weapon(id)
    var s=page.shot
    check(s.id==id and page.avatar.id==id and page.avatar.animated,"equipped")
    check(page.avatar.selected=="aim","arm clip")
    var arms:=0
    var armor:=0
    for item in page.avatar.model.find_children("P*","MeshInstance3D",true,false):
        var name_ := String(item.name)
        if not name_.substr(1,3).is_valid_int(): continue
        if item.visible:
            if name_.substr(5,2) in ["04","05"]: arms+=1
            else: armor+=1
    check(arms>=4 and armor==0,"foreground "+str(arms)+" arms, "+str(armor)+" body")
    check(page.arms.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"first-person view")
    if s.w.secondary in ["hold","zoom","sight","scopeCharge"]:
        page.press("right")
        if s.w.secondary!="hold":
            page.release("right")
            page.step(0.18)
            check(s.zoom>0 and not page.arms.visible,"scope on")
    if s.id=="A117":
        page.step(s.timing.charge+0.01)
    page.press("left")
    if s.thrown:
        page.step(0.39)
        check(page.avatar.selected=="throw" and s.ammo==1,"wind-up")
    elif s.timing.spin:
        page.step(s.timing.spin+0.03)
    elif id=="C032" and s.values.has("sawWarm"):
        page.step(s.values.sawWarm+0.11)
        check(s.get("saw_energy")<1.0,"saw drained")
    elif s.timing.charge and s.id!="A117":
        page.step(s.timing.charge+0.04)
        check(s.charge>=0.99,"full charge")
    page.release("left")
    page.release("right")
    page.step(0.28)
    if s.thrown:
        check(page.fx.charge.visible and page.fx.charge.get_child_count()>0,"shell in world")
        check(page.fx.held_model!=null and not page.fx.held_model.visible,"shell handoff")
    page.step(maxf(1.7,s.flight_time+0.2) if s.thrown else 1.7)
    check(s.stats.shots>0,"shot")
    if id=="D002":
        check(s.effects.has("致盲") and s.stats.damage==0,"flash-only effect")
    else:
        check(s.stats.hits>0,"target contact")
    if s.thrown:
        page.command("r")
        page.step(1.20)
        check(s.ammo==1 and page.fx.held_model.visible,"throw re-stock")
    elif not s.melee and s.reserve>0 and s.ammo<s.max_ammo:
        if not s.loading:
            page.command("r")
        if s.loading:
            page.step(s.load_time+1.5)
            check(s.stats.reloads>0,"reload")
    check(s.ammo+s.reserve+s.stats.spent==s.total_start+s.stats.returned,"stock conservation")
    if s.w.secondary!="none":
        page.refocus()
        page.press("right")
        page.step(0.19)
        page.release("right")
        page.step(0.91)
        check(page.avatar.skeleton.global_transform.is_finite(),"secondary")
    count+=1
    if count%24==0:
        print("RANGE_SYNC ",count," ",checks," ",failures)

func run() -> void:
    if change_scene_to_file("res://range/range.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    page=current_scene
    page.set_process(false)
    if not page.enabled:
        quit(3)
        return
    for key in page.enemy_ids:
        test_enemy(key)
    page.select_foe("V005")
    var sample: bool="sample" in OS.get_cmdline_user_args()
    var picks: PackedStringArray="A002 A009 A035 A056 A069 A083 A113 A117 A120 A125 B028 B036 C025 C035 D004 D009 D010 D011 D016 D019".split(" ")
    for key in page.weapon_ids:
        if sample and key not in picks:
            continue
        test_weapon(key)
    print("RANGE_CATALOG ",count," weapons ",page.enemy_ids.size()," opponents ",checks," checks ",failures," errors")
    quit(int(failures>0))
