extends SubViewport
# An optional presentation viewport. For direct gameplay playback use
# HandPose as a child of Camera3D and sample_take() with a normalized clock.
signal completed(code: String, key: String)

const HandPose = preload("res://field_hands.gd")
const FULL = "Preview"
var pose = HandPose.new()
var eye = Camera3D.new()
var code: String:
	get: return pose.code
var entry: Dictionary:
	get: return pose.entry
var frame: float:
	get: return pose.frame
var sight: float:
	get: return pose.sight
var segment = FULL
var playing = false
var loop = false
var speed = 1.
var duration = 0.
var _elapsed = 0.
var _begin = 1
var _end = 1

static func has(key: String) -> bool:
	return HandPose.has(key)

static func info(key: String) -> Dictionary:
	return HandPose.info(key)

func _ready():
	size = Vector2i(1280,720)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(eye)
	eye.add_child(pose)
	eye.current = true

func _apply(at: float, aim: float):
	pose.sample_frame(at,aim)
	eye.fov = pose.lens
	eye.near = pose.clip_near
	render_target_update_mode = SubViewport.UPDATE_ONCE

func show_asset(key: String) -> Error:
	var status = pose.show_asset(key)
	if status != OK: return status
	play_take("aim")
	pause()
	seek_frame(floorf((_begin+_end)*.5))
	set_sights(0.)
	return OK

func play_take(key: String=FULL, repeating: bool=false, seconds: float=0.) -> Error:
	var bounds = pose.span(key)
	if bounds.is_empty() or not is_finite(seconds) or seconds<0.: return ERR_INVALID_PARAMETER
	_begin = bounds[0]
	_end = bounds[1]
	duration = seconds if seconds>0. else maxf(1.,_end-_begin)/HandPose.RATE
	segment = key
	loop = repeating
	_elapsed = 0.
	playing = true
	_apply(_begin,sight)
	return OK

func seek_frame(at: float):
	if code=="" or not is_finite(at): return
	at = clampf(at,1.,entry.frames)
	if at<_begin or at>_end:
		segment = FULL
		_begin = 1
		_end = int(entry.frames)
		duration = (_end-1.)/HandPose.RATE
	_elapsed = (at-_begin)*duration/maxf(_end-_begin,1.)
	_apply(at,sight)

func set_sights(value: float):
	if code!="" and is_finite(value): _apply(frame,clampf(value,0.,1.))

func pause(): playing = false

func resume():
	if code=="": return
	if _elapsed>=duration: seek_frame(_begin)
	playing = true

func advance(dt: float):
	if not playing or dt<=0. or not is_finite(dt): return
	_elapsed += dt*maxf(speed,0.)
	if loop:
		_elapsed = fposmod(_elapsed,duration)
	elif _elapsed>=duration:
		playing = false
		_elapsed = duration
	_apply(lerpf(_begin,_end,_elapsed/duration),sight)
	if not playing: completed.emit(code,segment)

func _process(dt: float):
	advance(dt)
