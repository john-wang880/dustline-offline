## Optional native render timing. Run with --disable-vsync and a real display.
## Warm up each path before measuring identical movement and firing sequences.
extends SceneTree

var page
var samples:=60

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--frames="):
            samples=clampi(int(arg.trim_prefix("--frames=")),16,600)
    if change_scene_to_file("res://range/range.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    page=current_scene
    page.set_process(false)
    if not page.enabled:
        quit(3)
        return
    if DisplayServer.get_name()=="headless":
        var cpu:=PackedFloat64Array()
        for i in 360:
            if i%120==0: page.press("left")
            if i%120==38:
                page.release("left")
                page.command("r")
            var began:=Time.get_ticks_usec()
            page.yaw=0.053*sin(float(i)*0.03)
            page.step(1.0/30)
            cpu.append(float(Time.get_ticks_usec()-began)/1000.0)
        cpu.sort()
        print("RANGE_SIM 360 updates, no renderer   %.3f ms median   %.3f ms p95" % [cpu[180],cpu[342]])
        quit()
        return
    print("RANGE_GPU ",RenderingServer.get_video_adapter_name()," ",root.size)
    for low in [false,true]:
        page.quality(low)
        page.command("reset")
        var times := PackedFloat64Array()
        var start := Time.get_ticks_usec()
        for i in range(-12,samples):
            if i==0: page.press("left")
            if i==20:
                page.release("left")
                page.command("r")
            page.yaw=0.076*sin(float(i)*0.093)
            page.step(1.0/24.0)
            await process_frame
            await RenderingServer.frame_post_draw
            var now := Time.get_ticks_usec()
            if i>=0:
                times.append(float(now-start)/1000.0)
            start=now
        page.release("left")
        var sum := 0.0
        for t in times:
            sum+=t
        times.sort()
        print("RANGE_TIMING %s   %d frames   %.1f fps   %.2f ms median   %.2f ms p95" % [
            "low" if low else "standard",times.size(),1000*times.size()/sum,times[times.size()>>1],times[int(0.95*times.size())]])
    quit()
