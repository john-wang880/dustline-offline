# Verify live shell/reload and skill events against actual GLB poses.
extends SceneTree

const Actor = preload("../integration/godot/archive_actor.gd")
const InputDriver = preload("../integration/godot/trial/motion_driver.gd")
const Rules = preload("../integration/godot/logic/archive_rules.gd")

var body := Actor.new()
var model := Actor.new()
var driver := InputDriver.new()
var rules := Rules.new()
var current := ""
var checked := 0
var missing := 0
var completed := 0
var pulses := 0
var marks := 0
var observed := PackedStringArray(["武器,动作初始帧,右键动作,射击片段内闪光帧,击发,扣弹,命中,换弹,检查数,错误数"])

func _initialize() -> void:
    main.call_deferred()

func proof(value: bool, label: String) -> void:
    checked += 1
    if value:
        return
    missing += 1
    if missing<16:
        printerr("FAIL ",current," ",label)

func frame() -> void:
    proof(body.animated and not body.playing,"manual sample")
    var s: Dictionary = body.record.clips[body.selected]
    proof(body.segment==body.selected,"segment")
    proof(body.frame_number()>=s.start and body.frame_number()<=s.end,"position")
    var wrist := body.skeleton.find_bone("Hand_R")
    if wrist==-1:
        wrist=body.skeleton.find_bone("Hand.R")
    proof(wrist>=0 and body.skeleton.get_bone_global_pose(wrist).is_finite(),"hand")
    marks += 1

func weapon_sample(key: String) -> void:
    current = key
    var before := checked
    var prev := missing
    var w = rules.weapon(key,"bio" if key=="D004" else "match" if key=="D002" else "challenge",{"hp":3500,"targets":3})
    var loaded := driver.configure(w,body,model)
    proof(loaded==OK and body.id==key,"load")
    if loaded!=OK:
        return
    proof(body.selected=="aim","rest")
    var first := body.frame_number()
    frame()
    if body.record.clips.has("shoot"):
        proof(not driver.flash_frames.is_empty(),"flash window")
        pulses += driver.flash_frames.size()
    if w.w.secondary=="hold":
        driver.down("right")
    driver.down("left")
    if w.thrown:
        driver.advance(0.49)
        proof(body.selected=="throw" and w.ammo==1,"windup")
    elif w.timing.spin:
        driver.advance(float(w.timing.spin)+0.02)
    elif body.record.clips.has("pull"):
        driver.advance(float(w.timing.charge)+0.08)
        proof(body.selected=="pull","bow")
    elif w.timing.charge>0 and w.id!="A117":
        driver.advance(w.timing.charge+0.06)
        proof(w.stats.shots==0 and body._field(9)<0.01 and w.charge==1.0,"hold to charge")
    elif w.id=="C032":
        proof(body.selected=="slash" and w.stats.shots==0,"saw warm up")
        driver.advance(0.58)
        proof(w.stats.shots==0 and not w.saw_running,"no early contact")
        driver.advance(0.13)
        proof(w.stats.shots==1 and w.saw_running,"first saw contact")
        var braced := body.frame_number()
        driver.advance(0.54)
        proof(w.stats.shots==5 and w.pending and absi(body.frame_number()-braced)<=2,"held saw grip")
        proof(w.saw_energy<1.0,"saw energy starts after warm up")
    elif w.melee:
        proof(body.selected=="slash","swing")
    else:
        proof(w.stats.shots==1 and body.selected=="shoot","single")
        proof(driver.flash_frames.has(body.frame_number()),"fire frame")
        proof(body._field(9)>0.05,"flash")
        if w.w.paired or w.independent_hands:
            proof(body._field(6)>0.05,"left muzzle matches opening input")
    frame()
    driver.up("left")
    if w.timing.charge>0 and w.id!="A117" and body.record.clips.has("shoot"):
        proof(w.stats.shots==1 and driver.flash_frames.has(body.frame_number()),"release fires")
    driver.up("right")
    driver.advance(0.042)
    frame()
    if w.id=="D019":
        driver.advance(3.14)
        proof(w.stats.damage==0,"Wukong fuse still running")
        driver.advance(0.03)
        proof(w.stats.damage>0,"Wukong fuse finished")
    else:
        driver.advance(1.7)
    proof(w.stats.shots>=1,"strike")
    if w.w.paired or w.independent_hands:
        var button := "right" if w.independent_hands else "left"
        driver.down(button)
        proof(w.stats.shots==2 and body._field(9)>0.05,"second shot")
        proof(body._field(6)<-0.05,"right muzzle matches second input")
        proof(body.selected==("alt" if w.independent_hands else "shoot"),"paired shot clip")
        driver.up(button)
        driver.advance(1.05)
    if w.id=="C032":
        # Sixth pulse began just before release. Its pending contact must resolve exactly once.
        proof(w.stats.shots==6 and not w.pending and body.selected=="aim" and w.saw_energy==1,"saw release")
    if w.thrown:
        proof(w.ammo==0 and body.selected=="recover","no return to full hand")
    frame()
    if not w.melee and not w.thrown and w.ammo<w.max_ammo and w.reserve>0:
        driver.tap("r")
        if not w.loading.is_empty():
            proof(body.selected in ["reload","nock"],"load")
            proof(body._field(9)<0.001,"no muzzle on reload")
            driver.advance(maxf(0.01,w.loading.until-w.clock-0.012))
            proof(not w.loading.is_empty(),"before end")
            frame()
            driver.advance(0.015)
            proof(w.loading.is_empty(),"after end")
    if w.id=="C035":
        driver.tap("r")
        driver.advance(0.34)
        proof(w.combined and body.selected=="link","joined")
        proof(absf(driver.duration-3.0)<0.0001,"joined duration")
        driver.advance(maxf(0.0,w.ready_at-w.clock+0.01))
    driver.advance(0.4)
    driver.down("right")
    var alt := body.selected
    frame()
    driver.advance(0.33)
    driver.up("right")
    driver.advance(1.41)
    if w.can_use:
        w.prime()
        driver.tap("f")
        frame()
    driver.advance(1.6)
    proof(w.ammo+w.reserve+w.stats.spent==w.total_start+w.stats.returned,"conservation")
    proof(not model.visible,"dummy")
    observed.append("%s,%d,%s,%d,%d,%d,%d,%d,%d,%d" % [key,first,alt,driver.flash_frames.size(),w.stats.shots,
        w.stats.spent,w.stats.hits,w.stats.reloads,checked-before,missing-prev])
    completed+=1

func mutation_sample(key: String) -> void:
    current = key
    var w = rules.weapon("A002","bio",{"mutant":key})
    proof(driver.configure(w,body,model)==OK,"attach")
    proof(model.id==key and model.visible,"model")
    proof(driver.enemy_use(),"action")
    driver.advance(0.38)
    proof(model.selected==("switch" if key=="V008" else w.enemy.actor.ability),"clip "+model.selected)
    driver.advance(1.62)
    if key=="V004":
        proof(absf(model.opacity-0.05)<.0001,"fade with hold")
        driver.advance(4.2)
        proof(is_equal_approx(model.opacity,1.0),"opacity recovers")
    if key=="V005":
        proof(model.selected=="block","shield with hold")
        driver.tap("left")
        proof(w.stats.damage==18,"mitigation")
        driver.advance(3.8)
        proof(not w.enemy.shield,"energy depleted")
        driver.advance(0.68)
        proof(model.selected!="block","shield ended")
    if key=="V007":
        proof(not driver.enemy_evolve(),"premature evolution")
        w.enemy.final_stage(45.0)
        proof(driver.enemy_evolve() and model.id=="V008" and model.selected=="evolve","form change")
        driver.advance(2.5)
    if key=="V008":
        var hit := driver.enemy_attack()
        proof(hit.hit and hit.damage>0 and model.selected=="beam","beam")
        driver.advance(1.2)
        w.wall = true
        proof(not driver.enemy_attack().hit,"wall")
    if key=="V003":
        proof(not driver.down("left") and w.stats.shots==0,"bound")
        driver.up("left")
        driver.advance(4.02)
        proof(driver.down("left") and w.stats.shots==1,"unbound")
        driver.up("left")
    if key=="V006":
        proof(w.enemy.phase and w.enemy.ally.hp==2660,"gate")
    driver.advance(0.72)
    frame()

func main() -> void:
    var args := OS.get_cmdline_user_args()
    root.add_child(body)
    root.add_child(model)
    if body.configure(args[0])!=OK or model.configure(args[0])!=OK or rules.configure(body.catalog)!=OK:
        quit(1)
        return
    var sample := "sample" in args
    var picks := "A002 A097 A035 A023 A040 A086 A101 B013 A113 A117 A120 A125 B028 B036 C025 C032 C035 D010 D016".split(" ")
    var n := 0
    for key in rules.weapon_ids():
        if sample and key not in picks:
            continue
        n += 1
        weapon_sample(key)
        if completed%24==0:
            print("SYNC ",completed," ",current," ",checked," tests ",missing," failed")
    for key in rules.mutation_ids():
        mutation_sample(key)
    driver.detach()
    body.free()
    model.free()
    print("MOTION_INPUT ",completed," weapons 8 opponents ",pulses," flash frames ",marks," poses ",checked," checks ",missing," failures")
    if completed!=n or n==0 or missing:
        quit(1)
        return
    if args.size()>1 and args[1]!="sample":
        var log_file := FileAccess.open(args[1],FileAccess.WRITE)
        log_file.store_string("\ufeff"+"\n".join(observed)+"\n")
        log_file.close()
    quit()
