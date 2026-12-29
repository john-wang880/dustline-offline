## 36 seconds at 24 fps. All inputs drive the ordinary training project.
## Only the game viewport is read. An external FFmpeg handles silent H.264.
## See integration/godot/range/README.md for the run command and shot list.
extends SceneTree

const FPS := 24
const STEP := 1.0/FPS
# Weapon, opponent, initial metres, frames, HUD title, input hint.
const TAKES := [
    ["A002","V005",7.2,144,"01    点射与换弹","左键    胸部与头部    /    R  换弹"],
    ["A009","V003",18.0,96,"02    远距瞄准","右键    切换倍率    /    左键  射击"],
    ["A097","V004",8.2,96,"03    霰弹散布","左键    观察弹丸命中    /    G  隐身"],
    ["A093","V001",6.0,84,"04    下挂霰弹","右键    霰弹    /    按住左键  连射"],
    ["A086","V002",4.7,96,"05    双持","左键    左手开火    /    右键  右手开火"],
    ["D011","V006",5.4,72,"06    双响炮","松开左键    观察第二响"],
    ["D019","V005",4.5,108,"07    延时引爆","松开左键    等待引爆"],
    ["A120","V007",5.8,168,"08    终极母体","E  进化    /    G  切换    /    T  射线"]
]
var output:=""
var ffmpeg:="ffmpeg"
var page
var frames:=0
var check_only:=false
var preview:=false
var encoder:={}
var logbook:FileAccess
var started:=0
var encoded:=0
var failed:=false
var chest:=Vector3.ZERO
var head:=Vector3.ZERO
var leg:=Vector3.ZERO
var input:=""

func _initialize() -> void:
    run.call_deferred()

func die(message:String) -> void:
    failed=true
    printerr("RANGE_MOVIE_ERROR ",message)
    if encoder.has("stdio") and encoder.stdio.is_open():
        encoder.stdio.close()
    quit(3)

func begin() -> bool:
    started=Time.get_ticks_msec()
    if check_only:
        return true
    if DisplayServer.get_name()=="headless" or not output.is_absolute_path() or output.get_extension()!="mp4":
        die("use a graphics device and an absolute --mp4= path")
        return false
    var report:=output.get_basename()+".csv"
    if FileAccess.file_exists(output) or FileAccess.file_exists(report):
        die("choose an unused MP4 and CSV basename")
        return false
    var args:=PackedStringArray([
        "-nostdin","-v","error","-n","-filter_threads","1","-f","rawvideo",
        "-pix_fmt","rgb24","-s:v","1280x800","-framerate",str(FPS),"-i","pipe:0",
        "-frames:v",str(frames),"-an","-c:v","libx264","-threads","1","-preset","veryfast",
        "-crf","16","-pix_fmt","yuv420p","-g","48","-movflags","+faststart",output])
    encoder=OS.execute_with_pipe(ffmpeg,args,true)
    if not encoder.has("stdio"):
        die("ffmpeg failed")
        return false
    logbook=FileAccess.open(report,FileAccess.WRITE)
    if not logbook:
        die("cannot open report")
        return false
    logbook.store_line("frame,local_frame,input,weapon,foe,time,metres,ammo,scope,clip,pose,shots,hits,points,enemy_clip,enemy_pose")
    return true

func send_frame(local:int) -> void:
    var s=page.shot
    if absf(s.clock-(local+1)*STEP)>0.0001:
        die("simulation time drift")
        return
    if check_only:
        encoded+=1
        return
    var source:=root.get_texture().get_image()
    if source.get_size()!=Vector2i(1280,800):
        die("viewport mismatch "+str(source.get_size()))
        return
    if source.get_format()!=Image.FORMAT_RGB8:
        source.convert(Image.FORMAT_RGB8)
    if not encoder.stdio.store_buffer(source.get_data()):
        die("pipe closed at "+str(encoded))
        return
    logbook.store_line("%d,%d,%s,%s,%s,%.6f,%.3f,%d,%d,%s,%d,%d,%d,%d,%s,%d" % [
        encoded,local,input,page.weapon,page.target,s.clock,page.volume.range_m,s.ammo,s.zoom,
        page.avatar.selected,page.avatar.frame_number(),s.stats.shots,s.stats.hits,
        s.stats.damage,page.foe.selected,page.foe.frame_number()])
    encoded+=1
    if encoded%48==0:
        logbook.flush()
        print("RANGE_CAPTURE ",encoded,"/",frames," time ",float(Time.get_ticks_msec()-started)/1000," s")

func finish() -> void:
    if check_only:
        print("RANGE_MOVIE_INPUT ",encoded," frames")
        quit(int(encoded!=frames))
        return
    encoder.stdio.close()
    logbook.close()
    var began:=Time.get_ticks_msec()
    while OS.is_process_running(encoder.pid) and Time.get_ticks_msec()-began<10000:
        OS.delay_msec(50)
    var status:=OS.get_process_exit_code(encoder.pid)
    print("RANGE_MOVIE ",encoded," frames, ",output," encoder ",status)
    var saved:=FileAccess.open(output,FileAccess.READ)
    if not saved or saved.get_length()==0 or status>0 or OS.is_process_running(encoder.pid):
        die("encoder has not produced a complete video")
        return
    quit(int(encoded!=frames))

func point(target:Vector3) -> void:
    var axis:Vector3=(target-page.camera.global_position).normalized()
    page.yaw=atan2(-axis.x,-axis.z)
    page.pitch=asin(axis.y)
    page._camera()

func tap(key:String="left") -> void:
    input+=key+" "
    page.press(key)
    page.release(key)

func command(key:String) -> void:
    input+=key+" "
    page.command(key)

func mark() -> void:
    page._camera()
    chest=page.volume.center()
    head=page.volume.center(1)
    leg=page.volume.center(2)

func warm() -> void:
    # Wait for skinning data without advancing simulation time or encoding
    # extra frames. The same warm-up is used after an in-scene evolution.
    if check_only:return
    for tick in 3:
        await process_frame
        await RenderingServer.frame_post_draw

func prepare(row:Array) -> void:
    if not page.equip(row[0],row[1]):
        die("model load "+row[0])
        return
    page.exercise=row[4]
    page.instruction=row[5]
    page.foot=Vector3(0,1.49,row[2])
    mark()
    point(chest)
    page._paint(true)
    await warm()

func advance_shot(f:int) -> void:
    input=""
    var walk:=Vector2.ZERO
    var run:=false
    if page.weapon=="A002" and f<11:
        walk=Vector2.UP
        run=true
        input="Ctrl+W "
    if page.weapon=="A097" and f<11:
        walk=Vector2.LEFT
        input="A "
    if page.weapon=="A086" and f<13:
        walk=Vector2.RIGHT
        input="D "
    page._move(walk,STEP,false,false,run)
    page.step(STEP)
    match page.weapon:
        "A002":
            var turn:=smoothstep(14,24,f)*(1.0-smoothstep(32,47,f))
            var aim:=chest.lerp(head,turn).lerp(leg,smoothstep(108,124,f))
            point(aim+Vector3(0.34,0.05,0)*(1.0-smoothstep(0,11,f)))
            if f in [14,23,30,102,126]:tap()
            if f==35:command("r")
            if f==84:command("g")
        "A009":
            var stage:=smoothstep(14,39,f)*(1.0-smoothstep(52,68,f))
            point(chest.lerp(head,stage))
            if f in [9,24,57]:tap("right")
            if f in [42,78]:tap()
        "A097":
            point(chest+Vector3(0.22,0,0)*(1.0-smoothstep(8,32,f)))
            if f in [14,32,84]:tap()
            if f==43:command("g")
        "A093":
            point(chest)
            if f in [13,66]:tap("right")
            if f==29:
                input="left-down"
                page.press("left")
            if f==41:
                input="left-up"
                page.release("left")
            if f==47:command("g")
        "A086":
            point(chest.lerp(head,0.56*sin(PI*clampf((f-25)/52.0,0,1))))
            if f==8:command("g")
            if f in [24,44,62,68,74,80]:tap()
            if f in [34,52,65,71,77,83]:tap("right")
        "D011","D019":
            var two:bool=page.weapon=="D011"
            if f==(7 if two else 5):
                input="left-down"
                page.press("left")
            if f==(26 if two else 16):
                input="left-up"
                page.release("left")
            if two and f==61:command("r")
            if not two and f==50:command("g")
        "A120":
            if f in [7,90]:command("g")
            if f==26:tap()
            if f==37:
                command("e")
                mark()
                point(chest)
            if f==116:command("t")
            if f==151:
                command("p")
                command("f")
    page._paint()

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--mp4="):
            output=arg.trim_prefix("--mp4=")
        if arg.begins_with("--ffmpeg="):
            ffmpeg=arg.trim_prefix("--ffmpeg=")
        if arg=="--check":check_only=true
        if arg=="--preview":preview=true
    if not check_only and output.is_empty():
        print("RANGE_MOVIE skipped. Supply --check or --mp4=ABSOLUTE_PATH")
        quit()
        return
    if change_scene_to_file("res://range/range.tscn")!=OK:
        die("range unavailable")
        return
    await scene_changed
    page=current_scene
    page.set_process(false)
    if not page.enabled:
        die("assets unavailable")
        return
    var list:=TAKES.slice(0,1) if preview else TAKES
    for take in list:
        if take[0] not in page.weapon_ids or take[1] not in page.enemy_ids or "V008" not in page.enemy_ids:
            die("use the Range release with all listed actors")
            return
        frames+=48 if preview else int(take[3])
    if not begin():return
    for take in list:
        await prepare(take)
        if failed:return
        for frame in (48 if preview else int(take[3])):
            advance_shot(frame)
            if not check_only:
                if page.weapon=="A120" and frame==37:
                    await warm()
                await process_frame
                await RenderingServer.frame_post_draw
            send_frame(frame)
            if failed:return
        var s=page.shot
        print("RANGE_TAKE ",page.weapon," ",page.target," shots ",s.stats.shots,
            " hits ",s.stats.hits," damage ",s.stats.damage," load ",s.stats.reloads,
            " skills ",s.stats.skills," clip ",page.foe.selected)
        if s.stats.hits==0 or (page.weapon=="A120" and page.target!="V008"):
            die("take did not complete for "+page.weapon)
            return
    finish()
