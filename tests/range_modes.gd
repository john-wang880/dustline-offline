## Exercise the quick lessons plus alternate inputs unique to the full kit.
## UI events use viewport coordinates so the tests also work after resizing.
extends SceneTree

var page
var folder := ""
var checks := 0
var failures := 0
var available := 0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, note: String) -> void:
    checks+=1
    if not ok:
        failures+=1
        printerr("BAD_MODE ",page.weapon," ",note)

func tap(key: String="left") -> void:
    page.press(key)
    page.release(key)

func aim(zone: int) -> void:
    var axis: Vector3=(page.volume.center(zone)-page.camera.global_position).normalized()
    page.yaw=atan2(-axis.x,-axis.z)
    page.pitch=asin(axis.y)
    page._camera()

func click(button: Button) -> void:
    for down in [true,false]:
        var e:=InputEventMouseButton.new()
        e.position=button.get_global_transform_with_canvas()*(button.size*0.5)
        e.global_position=e.position
        e.button_index=MOUSE_BUTTON_LEFT
        e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        e.pressed=down
        root.push_input(e,true)

func lesson(code: String) -> bool:
    page.settings()
    var b: Button=page.panel.lessons[code]
    if code not in page.weapon_ids:
        check(b.disabled,code+" missing here")
        page.settings()
        return false
    click(b)
    check(b.button_pressed and page.weapon==code and page.target=="V005","lesson "+code)
    check(not page.exercise.is_empty() and not page.instruction.is_empty(),"lesson cue")
    check(not page.patrol and not page.crouched and not page.shot.stats.shots,"lesson reset")
    available+=1
    page.settings()
    return true

func sample(label: String) -> void:
    if not folder:
        return
    await process_frame
    page._paint(true)
    for i in 2:
        await process_frame
        await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    check(img.save_png(folder.path_join(label+".png"))==OK,label+" capture")

func shield() -> void:
    if not lesson("A002"):
        return
    var s=page.shot
    var plain=page.book.weapon(s.id)
    check(plain.hit_value()==int(s.w.dmg.h[0]),"base chest")
    print("RANGE_A002 base ",plain.hit_value()," bio ",s.hit_value())
    page.command("g")
    page.step(0.7)
    page.refocus()
    var block: float=s.enemy.rules.shieldRatio
    check(s.facing=="front" and is_equal_approx(s.sight().ratio,block),"shield preview")
    tap()
    check(is_equal_approx(page.hit_scale,block),"shield impact")
    page.step(1.0/s.rate+0.02)
    aim(2)
    check(s.sight().part==2 and s.sight().ratio==1.0,"legs exposed")
    tap()
    check(page.hit_part==2 and page.hit_scale==1.0,"leg impact")
    await sample("leg")
    page.step(1.0/s.rate+0.02)
    page.toggle("crouch",true)
    aim(2)
    check(s.sight().part==2 and is_equal_approx(s.sight().ratio,block),"legs covered")
    tap()
    check(page.hit_part==2 and is_equal_approx(page.hit_scale,block),"crouched leg")
    page.foot.z=-2.75
    page._camera()
    page.refocus()
    check(s.sight().part==0 and s.facing=="back" and s.sight().ratio==1.0,"rear bypass")
    page.step(1.0/s.rate+0.02)
    tap()
    check(page.hit_scale==1.0,"rear impact")
    var capacity: int=s.ammo
    var stock: int=s.reserve
    page.command("r")
    page.step(s.load_time*0.42)
    check(not s.loading.is_empty() and page.avatar.selected=="reload","magazine")
    page.command("q")
    check(s.loading.is_empty() and s.ready_at>s.clock,"interrupted")
    tap()
    page.step(s.load_time+s.timing.swap)
    check(s.ammo==capacity and s.reserve==stock and s.stats.reloads==0,"cancelled load cannot fire or insert")
    page.toggle("patrol",true)

func pellets() -> void:
    if not lesson("A057"):
        return
    var s=page.shot
    check(absf(page.volume.range_m-10)<0.01,"shotgun range")
    page.settings()
    await sample("preset")
    page.settings()
    page.press("left")
    var n: int=int(s.w.pellets)
    check(n>1 and s.volley.size()==n,"pellet count")
    var hits:=0
    for p in s.volley:
        if p.part>=0:
            hits+=1
    check(s.pellet_hits==hits and hits>0,"pellet contact")
    check(s.stats.damage==roundi(s.hit_value()*float(hits)/n),"weighted damage")
    page.step(0.089)
    await sample("pellets")
    page.step(2.1/s.rate-0.089)
    page.release("left")
    check(s.stats.shots==3,"held auto")
    page.step(2.1/s.rate)
    check(s.stats.shots==3,"stop auto")
    page.command("reset")
    check(page.shot.stats.shots==0 and page.exercise!="","home keeps lesson")

func practice() -> void:
    if lesson("A031"):
        var s=page.shot
        if s.mount_available:
            tap("right")
            check(s.deployed and s.timing.spin==0,"braced")
            page.press("left")
            check(s.stats.shots==1,"no warm-up")
            page.step(2.1/s.rate)
            page.release("left")
            tap("right")
            check(s.stats.shots==3 and not s.deployed,"release mount")
        else:
            page.press("right")
            page.step(s.timing.spin-0.03)
            page.press("left")
            check(s.spool<1.0 and not s.stats.shots,"preheat")
            page.step(0.05)
            check(s.spool==1.0 and s.stats.shots==1,"preheat complete")
            page.step(2.1/s.rate)
            page.release("left")
            page.release("right")
            page.step(s.timing.spin)
            check(s.stats.shots==3 and s.spool==0.0,"spin down")
    if lesson("A117"):
        var s=page.shot
        tap("right")
        page.step(s.timing.charge+0.03)
        check(s.charge==1.0 and s.zoom and not page.arms.visible,"scope")
        await sample("scope")
        tap()
        check(s.stats.hits==1 and s.charge==0.0 and page.hit_value==s.hit_value(false,1.0),"scoped damage")
        tap("right")
        page.step(0.13)
        check(not s.zoom and page.arms.visible,"close scope")
    if lesson("A113"):
        var s=page.shot
        tap("right")
        check(s.pending and page.avatar.selected=="alt","blade telegraph")
        page.step(s.primary_ready-s.clock+0.02)
        check(s.stats.hits==1 and s.ammo==s.max_ammo,"blade contact")
        page.command("p")
        page.command("f")
        tap()
        check(s.stats.shots==2 and s.free_ammo and s.ammo==s.max_ammo,"active skill")
    if lesson("C035"):
        var s=page.shot
        page.command("r")
        check(s.combined and page.avatar.selected=="link","combined")
        page.step(s.ready_at-s.clock+0.02)
        page.foot.z=2.80
        page._camera()
        page.refocus()
        tap()
        page.step(s.primary_ready-s.clock+0.03)
        check(s.stats.hits==1,"extended range")
        page.command("r")
        page.step(s.ready_at-s.clock+0.02)
        tap()
        page.step(s.primary_ready-s.clock+0.03)
        check(not s.combined and s.stats.hits==1,"short reach")
    if lesson("D004"):
        var s=page.shot
        page.press("left")
        page.step(0.42)
        page.settings()
        check(not page.held and not s.held and s.ammo==1,"opening menu cancels held throw")
        page.settings()
        tap()
        page.step(0.23)
        page.command("r")
        check(not s.ammo and page.fx.charge.visible,"no midair refill")
        page.step(0.43)
        page.command("r")
        check(s.stats.hits==1 and s.ammo==1 and s.stats.returned==1,"refill")

func extras() -> void:
    page.relocate(1)
    if "A041" in page.weapon_ids:
        page.select_weapon("A041")
        var s=page.shot
        for i in 2:
            tap()
            page.step(1.0/s.rate+0.08)
        page.command("r")
        check(s.loading.get("byOne",false) and s.ammo==s.max_ammo-2,"by one")
        page.step(0.82)
        check(not s.loading.is_empty() and s.ammo==s.max_ammo-1,"first shell")
        tap()
        page.step(0.55)
        check(not s.loading and s.stats.shots==3 and s.ammo==s.max_ammo-2,"fire interrupts partial load")
        check(s.ammo+s.reserve+s.stats.spent==s.total_start,"shell conservation")
    if "A019" in page.weapon_ids:
        page.select_weapon("A019")
        var s=page.shot
        tap("right")
        tap()
        page.step(0.25)
        check(s.burst_mode and s.stats.shots==3 and s.ammo==s.max_ammo-3,"burst")
    if "A086" in page.weapon_ids:
        page.select_weapon("A086")
        var s=page.shot
        page.press("left")
        page.press("right")
        var sides:=[]
        for p in page.fx.sparks:
            if p.kind=="trace":
                sides.append(page.camera.unproject_position(p.from).x<640)
        check(sides==[true,false],"simultaneous independent origins")
        page.step(1.1/s.rate)
        page.release("left")
        page.release("right")
        check(s.arms[0]==s.capacity[0]-2 and s.arms[1]==s.capacity[1]-2,"two hands")
    if "A064" in page.weapon_ids:
        page.select_weapon("A064")
        var s=page.shot
        for span in [2.23,2.19]:
            page.foot.z=span
            page._camera()
            page.refocus()
            if "metres" in s:
                check(is_equal_approx(s.get("metres"),span),"world metres")
            tap("right")
            page.step(maxf(0.0,s.primary_ready-s.clock)+0.3)
            check(s.stats.hits==int(span<2.2),"bayonet range "+str(span))
        page.relocate(1)
    if "B034" in page.weapon_ids:
        page.select_weapon("B034")
        var s=page.shot
        tap()
        check(s.ammo==s.max_ammo and not page.held,"wait for right")
        page.press("right")
        tap()
        page.release("right")
        check(s.ammo==s.max_ammo-1 and s.stats.hits==1,"cocked")
    if "A083" in page.weapon_ids:
        page.select_weapon("A083")
        var s=page.shot
        var stock: int=s.extra
        s.part=2
        tap("right")
        page.step(0.13)
        check(s.extra==stock-1 and page.fx.charge.visible,"grenade")
        await sample("grenade")
        tap("right")
        page.step(0.24)
        check(s.extra==stock-1 and s.stats.hits==1,"cooldown")
        check(s.part==0 and page.hit_part==0,"grenade chest replaces previous leg")
        page.step(s.secondary_ready-s.clock+0.02)
        page.yaw+=1.45
        tap("right")
        var gap: float=s.volume.gap(s.landing)
        check(gap>4.0 and gap<s.values.get("grenadeRadius",9.0),"near side wall")
        page.step(0.45)
        check(s.extra==stock-2 and s.stats.hits==2,"grenade extended radius")
        page.step(s.secondary_ready-s.clock+0.02)
        page.relocate(3)
        page.yaw+=1.45
        tap("right")
        page.step(0.45)
        check(s.extra==stock-3 and s.stats.hits==2,"grenade misses")
        page.relocate(1)
    if "A093" in page.weapon_ids and page.book.data.weapons.A093.secondary=="underbarrel":
        page.select_weapon("A093")
        var s=page.shot
        var stock: int=s.extra
        tap("right")
        check(s.extra==stock-1 and s.volley.size()==int(s.values.secondaryPellets),"underbarrel shells")
        check(s.ammo==s.max_ammo and s.pellet_hits>0 and s.stats.hits==1,"immediate pellet impact")
        check(s.stats.damage==roundi(s.values.shellBioNearMax*s.pellet_hits/s.volley.size()),"underbarrel weight")
        check(s.release_at<0 and not page.fx.charge.visible,"no grenade")
        print("RANGE_A093 ",s.pellet_hits,"/",s.volley.size()," shells, ",s.stats.damage," damage")
        page.step(0.06)
        await sample("underbarrel")
    if "B028" in page.weapon_ids and page.book.data.weapons.B028.timing.load=="stream":
        page.select_weapon("B028")
        var s=page.shot
        var stock: int=s.reserve
        print("RANGE_B028 ",s.ammo,"/",s.reserve)
        for i in s.max_ammo:
            page.press("left")
            page.step(s.timing.charge+0.04)
            page.release("left")
            page.step(1.0/s.rate+0.05)
        check(not s.loading and s.ammo==mini(stock,s.max_ammo) and s.reserve==stock-s.ammo,"automatic supply")
        check(s.stats.spent==s.max_ammo,"released ammunition")
    if "B019" in page.weapon_ids:
        page.select_weapon("B019")
        var s=page.shot
        tap()
        var delay: float=s.primary_ready-s.clock
        print("RANGE_B019 ",s.max_ammo,"/",s.reserve," every ",delay)
        check(is_equal_approx(delay,1.0/s.rate),"single-shot interval")
        page.step(delay*0.75)
        tap()
        check(s.stats.shots==1,"delay enforced")
        page.step(delay*0.25+0.01)
        tap()
        check(s.stats.shots==2,"single-shot ready")
        if s.max_ammo>2 and s.reserve>0:
            while s.ammo>0 and s.stats.shots<=s.max_ammo:
                page.step(delay+0.01)
                var start: int=s.stats.shots
                tap()
                if s.stats.shots==start:
                    break
            check(not s.loading.is_empty() and is_equal_approx(s.loading.until,s.primary_ready),"automatic reload overlaps cycle")
            page.step(delay+0.01)
            check(s.ammo==s.max_ammo and not s.loading,"no extra delay")
    if "C032" in page.weapon_ids:
        page.select_weapon("C032")
        var s=page.shot
        if s.get("saw_energy")!=null:
            var before: float=s.get("saw_energy")
            page.press("left")
            page.step(s.values.sawWarm*0.95)
            check(not s.stats.shots and s.get("saw_energy")==before,"saw warms")
            page.step(0.05*s.values.sawWarm+0.20)
            check(s.get("saw_start")>=0 and s.get("saw_energy")<before and s.stats.hits>0,"saw drain")
            print("RANGE_C032 warm ",s.values.sawWarm," energy ",s.get("saw_energy"))
            await sample("saw")
            page.release("left")
            check(s.get("saw_start")<0,"saw stop")
            page.step(s.values.sawRecharge+0.1)
            check(s.get("saw_energy")==before,"saw restored")
        page.relocate(1)
    if "A125" in page.weapon_ids:
        page.select_weapon("A125")
        var s=page.shot
        page.press("left")
        page.step(s.timing.charge+0.06)
        check(s.charge==1.0 and s.ammo==s.max_ammo,"drawn")
        page.release("left")
        check(s.stats.hits==1 and s.ammo==s.max_ammo-1,"released")
    if "A120" in page.weapon_ids:
        page.select_weapon("A120")
        var s=page.shot
        page.command("p")
        page.command("f")
        check(s.stats.hits==1,"energy hit")
        page.yaw+=1.45
        page.command("p")
        page.command("f")
        check(s.stats.hits==1 and s.stats.skills==2,"energy miss")

func ordnance() -> void:
    if "D011" in page.weapon_ids and page.shot.has_method("_jump_blast"):
        page.select_weapon("D011")
        page.relocate(1)
        var s=page.shot
        tap()
        var first: Vector3=s.landing
        var right: Vector3=page.camera.global_basis.x
        page.yaw+=0.73
        page.step(s.flight_time+0.02)
        check(s.bouncing and s.pending_blast and s.stats.hits==1,"first charge")
        check(s.events.size()==1 and s.events[0].kind=="second","next blast queued")
        if s.events.is_empty():
            return
        var item: Dictionary=s.events[0]
        check(s.second_site.is_equal_approx(first+right*float(item.args.offset)),"offset fixed at release")
        check(s.second_at==item.at and s.second_at>s.bounce_at,"two timers")
        page.refocus()
        page.command("r")
        check(not s.ammo and page.fx.charge.visible,"no refill between blasts")
        page.step((s.second_at-s.clock)*0.47)
        check(page.fx.charge.position.y>first.y and s.landing==first,"jump arc")
        await sample("D011-bounce")
        var gap: float=page.volume.gap(s.second_site)
        var band: int=0 if gap<=1.1 else 1 if gap<=2.5 else 2 if gap<=4.0 else 3
        page.step(s.second_at-s.clock+0.012)
        check(s.landing==s.second_site and item.args.band==band,"second distance sampled")
        check(s.stats.hits==2 and not s.pending_blast and not page.fx.charge.visible,"second contact")
        check(page.hit_point==s.second_site,"second damage marker")
        print("RANGE_D011 ",item.args.offset," m, gap ",gap," band ",band)
        await sample("D011-second")
        page.command("r")
        check(s.ammo==1,"double refill")
        for recover in [false,true]:
            page.command("reset")
            page.relocate(2)
            s=page.shot
            page.yaw+=1.47
            tap()
            page.step(s.flight_time+0.03)
            check(s.stats.hits==0 and s.bouncing and s.events.size()==1,"first miss schedules jump")
            if s.events.is_empty():
                return
            item=s.events[0]
            if recover:
                # Move the target under the new charge after the first miss.
                page.foe.position=Vector3(s.second_site.x,0,s.second_site.z)
            page.step(s.second_at-s.clock+0.013)
            check(s.stats.hits==int(recover) and int(item.args.band)==(0 if recover else 3),"second reevaluates target")
        page.relocate(1)
    if "D019" in page.weapon_ids and "throw_delay" in page.shot:
        page.select_weapon("D019")
        page.relocate(1)
        var s=page.shot
        tap()
        var fuse: float=s.get("throw_delay")
        check(s.flight_time==fuse and fuse>1.0,"long fuse")
        page.step(0.75)
        page.command("q")
        check(s.pending_blast and not s.ammo and not s.stats.hits,"wait for fuse")
        check(page.fx.charge.visible and page.fx.charge.position.is_equal_approx(s.landing),"at rest")
        await sample("D019-fuse")
        page.step(fuse-0.76)
        check(not s.stats.hits and page.fx.charge.visible,"before fuse")
        page.step(0.02)
        check(s.stats.hits==1 and not s.pending_blast and not page.fx.charge.visible,"after fuse")
        page.command("q")
        check(s.ammo==1,"long fuse refill")
        print("RANGE_D019 delay ",fuse)

func dual() -> void:
    if "hand_indices" not in page.driver:
        return
    var pairs:=0
    for id in page.weapon_ids:
        var item: Dictionary=page.book.data.weapons[id]
        if not item.paired and not item.leftRight:
            continue
        page.select_weapon(id)
        page.relocate(1)
        var anchors: Array=page.avatar.model.find_children("*碎光*","Node3D",true,false)
        for hand in 2:
            tap("right" if hand and item.leftRight else "left")
            var pos: Vector2=page.arms.camera.unproject_position(page.arms.pulse.global_position)
            check(page.arms.pulse.visible and (pos.x<page.arms.view.size.x*0.5)==(hand==0),"flash side "+str(hand))
            var traces: Array=page.fx.sparks.filter(func(fx): return fx.kind=="trace")
            check(traces.size()==int(item.pellets) and traces.all(func(p): return p.hand==hand and p.fixed),"trace side "+str(hand))
            if anchors.size()==2 and traces:
                # Bone attachments finish updating after the pose is set.
                # Compare a real active muzzle to its recorded light and ray.
                await process_frame
                await process_frame
                var active:=anchors.filter(func(n): return n.global_basis.get_scale().length_squared()>0.00001)
                check(active.size()==1,"one physical muzzle")
                if active.size()==1:
                    var tip: Vector3=active[0].global_position
                    check(tip.distance_to(page.arms.pulse.global_position)<0.001,"muzzle position")
                    var point: Vector2=page.arms.camera.unproject_position(tip)
                    point=point/Vector2(page.arms.view.size)*Vector2(1280,800)
                    check(point.distance_to(page.camera.unproject_position(traces[0].from))<0.8,"muzzle projection")
            if id in ["A086","B013"]:
                await sample(id+("-left" if hand==0 else "-right"))
            page.step(1.0)
        pairs+=1
    print("RANGE_DUAL ",pairs," pairs")

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture=") and DisplayServer.get_name()!="headless":
            folder=arg.trim_prefix("--capture=")
    if change_scene_to_file("res://range/range.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    page=current_scene
    page.set_process(false)
    if not page.enabled:
        quit(3)
        return
    if "low" in OS.get_cmdline_user_args():
        page.quality(true)
    await shield()
    await pellets()
    await practice()
    await extras()
    await ordnance()
    await dual()
    page.select_weapon("A002")
    page.select_foe("V003")
    page.command("g")
    tap()
    check(page.shot.disarmed and not page.shot.stats.shots,"snare")
    page.step(page.shot.disable_until-page.shot.clock+0.1)
    page.refocus()
    tap()
    check(page.shot.stats.hits==1 and not page.shot.disarmed,"snare ends")
    print("RANGE_MODES ",available," lessons ",checks," checks ",failures," errors")
    quit(int(failures>0))
