extends SceneTree
var checks := 0
var failures := 0
var current := ""
func _initialize() -> void:
    run.call_deferred()
func require(condition:bool, label:String) -> void:
    checks+=1
    if not condition:
        failures+=1
        if failures < 24:
            push_error(current + " " +label)
func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()!=2:
        push_error("Arguments expected path and reference JSON")
        quit(1)
        return
    var ref:Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
    require(ref.size()==8,"reference")
    for uid:String in ref:
        current = uid
        var doc := GLTFDocument.new()
        var state := GLTFState.new()
        var path:String = args[0].path_join(uid+".glb")
        var loaded := doc.append_from_file(path,state)
        require(loaded==OK,"file")
        if loaded!=OK:continue
        var model = doc.generate_scene(state,24.0,false,false)
        require(model!=null,"scene")
        if not model:continue
        root.add_child(model)
        var players = model.find_children("*","AnimationPlayer",true,false)
        var skeletons = model.find_children("*","Skeleton3D",true,false)
        var effects = model.find_children("* FX *","MeshInstance3D",true,false)
        require(skeletons.size()==1,"rig")
        if skeletons:require(skeletons[0].get_bone_count()==int(ref[uid].bones),"joints")
        require(effects.size()==int(ref[uid].fx),"fx count "+str(effects.size()))
        var slots := {}
        for fx:MeshInstance3D in effects:
            var number:int = String(fx.name).get_slice(" FX ",1).get_slice(" ",0).to_int()
            require(number > 0 and number <= int(ref[uid].fx),"FX number "+str(fx.name))
            slots[fx] = 1 << maxi(0, number-1)
        require(players.size()==1,"player")
        if players:
            var player: AnimationPlayer=players[0]
            player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
            var clips:Dictionary=ref[uid].clips
            require(player.get_animation_list().size()==clips.size(),"count")
            for key:String in clips:
                var anim=clips[key]
                require(player.has_animation(key),"name "+key)
                if not player.has_animation(key):continue
                player.play(key)
                player.advance(0.)
                require(absf(player.current_animation_length-(int(anim.num)-1)/24.) < .001,"length "+key)
                for frame in int(anim.num):
                    player.seek(frame/24.,true)
                    var active := 0
                    for fx:MeshInstance3D in effects:
                        var basis := fx.global_transform.basis
                        require(fx.global_transform.is_finite(), "finite")
                        if basis.get_scale().abs()[basis.get_scale().abs().min_axis_index()]>.00002:
                            active |= int(slots[fx])
                    require(active==int(anim.masks[frame]),key+" "+str(frame)+" active mask "+str(active)+" expected "+str(anim.masks[frame]))
        print("GODOT_LOAD ",uid," ",effects.size()," fx checks ",checks," fails ",failures)
        model.free()
    print("GODOT_ALL ",checks," fails ",failures)
    quit(int(failures>0))
