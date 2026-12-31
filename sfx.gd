extends Node

# Original, non-musical one-shots. Generate the mono PCM bank once, then only
# schedule voices during combat. Noise uses its own RNG, independent of gameplay.
const Kit=preload("res://loadouts.gd")
const STAMP_DELAY := preload("res://blade_feedback.gd").STAMP_DELAY
const MeleeAudio=preload("res://melee_audio.gd")
const RATE := 22050
const VOICE_COUNT := 16
const PAN_STEPS := 4

var _bank := {}
var loose := {}
var personal=preload("res://personal_media.gd").new()
var _mix := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer] = []
const SAW=preload("res://foley/saw_drive.wav")
var _motor: AudioStreamPlayer
# Keep the announcer independent of the positional voice pool. Collapse
# simultaneous kills to the highest tier and never talk over a prior line.
const CALLS={
	2:preload("res://foley/call_2.wav"),3:preload("res://foley/call_3.wav"),
	4:preload("res://foley/call_4.wav"),5:preload("res://foley/call_5.wav"),
	6:preload("res://foley/call_6.wav"),7:preload("res://foley/call_seven.wav"),
	8:preload("res://foley/call_eight.wav"),9:preload("res://foley/call_nine.wav"),
	10:preload("res://foley/call_ten.wav"),11:preload("res://foley/call_godlike.wav"),
	"爆头":preload("res://foley/call_head.wav"),
	"斩杀":preload("res://foley/call_blade.wav"),"感染":preload("res://foley/call_infect.wav")
}
const RESULT_CALLS=[preload("res://foley/call_mutants.wav"),preload("res://foley/call_humans.wav")]
var pending_result:AudioStream
var result_delay=0.
var _caller:=AudioStreamPlayer.new()
var _paused=false
var calls_enabled=true:
	set(value):
		calls_enabled=value
		if not value:
			pending_call=null
			pending_result=null
			_caller.stop()
			_caller.stream_paused=false
var pending_call:AudioStream
var call_delay=0.
var _cursor := 0
var _main_bus: StringName
var _pan_buses: Array[StringName] = []


func _ready() -> void:
	_rng.seed = 49371
	_weapons()
	_movement()
	_combat()
	_awards()
	_interface()
	_hero_effects()
	_blades()
	_short_blade()
	_infected_pulse()
	preload("res://firing_audio.gd").render(self)
	MeleeAudio.render(self)
	_stamp()
	_save("stamp_only",.74)
	_surfaces()
	_reform()
	preload("res://strain_audio.gd").render(self)
	for cue in MeleeAudio.loose_sounds(): loose[_bank[cue]]=true
	_bank["saw_brake"]=preload("res://foley/saw_brake.wav")
	_rng.randomize()

	# Only the effects from this instance go through this limiter. All buses
	# are placed after their destinations, as required by Godot's mix order.
	_main_bus = StringName("DustlineSFX" + str(get_instance_id()))
	var master := _add_bus(_main_bus, &"Master")
	var limiter := AudioEffectLimiter.new()
	limiter.ceiling_db = -1.0
	limiter.threshold_db = -1.0
	AudioServer.add_bus_effect(master, limiter)
	for i in range(-PAN_STEPS, PAN_STEPS + 1):
		if i == 0:
			_pan_buses.append(_main_bus)
			continue
		var bus := StringName(str(_main_bus) + "_" + str(i))
		var panner := AudioEffectPanner.new()
		panner.pan = float(i) / PAN_STEPS
		AudioServer.add_bus_effect(_add_bus(bus, _main_bus), panner)
		_pan_buses.append(bus)
	# A sustained motor must neither steal a kill cue nor disappear when
	# another fighter fires. Its stream loops only past the starter click.
	_motor=AudioStreamPlayer.new()
	_motor.bus=_main_bus
	_motor.stream=SAW
	_motor.volume_db=-7.4
	add_child(_motor)
	_caller.bus=_main_bus
	_caller.volume_db=-3.4
	add_child(_caller)
	for i in VOICE_COUNT:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func _add_bus(bus: StringName, destination: StringName) -> int:
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, destination)
	return index


func announce(chain:int,action:String):
	if not calls_enabled: return
	pending_call=CALLS[mini(chain,11)] if chain>1 else CALLS.get(action)
	call_delay=.275 if action=="斩杀" else .095

func outcome(human:bool):
	if not calls_enabled: return
	pending_result=RESULT_CALLS[int(human)]
	result_delay=.4
	# A third line would overrun the five-second intermission. Keep
	# the line already playing and the result in that exceptional case.
	if _caller.playing and pending_call:
		var left=_caller.stream.get_length()-_caller.get_playback_position()
		if left+pending_call.get_length()+pending_result.get_length()+.26>5.:
			pending_call=null

func _process(dt:float):
	if _paused or (not pending_call and not pending_result): return
	if pending_result: result_delay-=dt
	if pending_call: call_delay-=dt
	if _caller.playing:
		result_delay=maxf(result_delay,.13)
		return
	if pending_call:
		if call_delay>0.: return
		_caller.stream=pending_call
		pending_call=null
		result_delay=maxf(result_delay,.13)
	else:
		if result_delay>0.: return
		_caller.stream=pending_result
		pending_result=null
	if DisplayServer.get_name()!="headless": _caller.play()

func _exit_tree() -> void:
	_caller.stop()
	saw_off()
	for voice in _voices:
		voice.stop()
		voice.stream = null
	for bus in _pan_buses:
		if bus != _main_bus and AudioServer.get_bus_index(bus) > 0:
			AudioServer.remove_bus(AudioServer.get_bus_index(bus))
	if AudioServer.get_bus_index(_main_bus) > 0:
		AudioServer.remove_bus(AudioServer.get_bus_index(_main_bus))


# Freeze in-flight samples on the simulation clock. Menu sounds started
# after the pause can still play, including the resume button click.
func pause_match(paused:bool) -> void:
	_paused=paused
	if _caller.playing or _caller.stream_paused: _caller.stream_paused=paused
	if paused: saw_off()
	for voice in _voices:
		if voice.playing or voice.stream_paused:
			voice.stream_paused = paused


func saw_on():
	if not _motor or DisplayServer.get_name()=="headless": return
	_motor.play()

func saw_off(brake:bool=false,pressure:float=1.):
	if not _motor or not _motor.playing: return
	_motor.stop()
	if brake: play("saw_brake",.42*clampf(pressure,.25,1.),.074,.82+.18*pressure)

func clear_match() -> void:
	pending_call=null
	pending_result=null
	_paused=false
	_caller.stop()
	_caller.stream_paused=false
	saw_off()
	for voice in _voices:
		if voice.stream_paused or voice.playing:
			voice.stop()
			voice.stream_paused = false


func play(id: String, loudness: float = 1.0, pan: float = 0.0, pitch: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless": return
	if loudness <= 0.0 or not _bank.has(id) or _voices.is_empty():
		return
	# Prefer idle channels. Under heavy fire replace the quietest active one.
	var slot := _cursor
	for i in VOICE_COUNT:
		var j := (_cursor + i) % VOICE_COUNT
		if not _voices[j].playing:
			slot = j
			break
		if _voices[j].volume_db < _voices[slot].volume_db:
			slot = j
	_cursor = (slot + 1) % VOICE_COUNT
	var voice := _voices[slot]
	voice.stop()
	voice.stream_paused = false
	voice.bus = _pan_buses[PAN_STEPS + roundi(clampf(pan, -1.0, 1.0) * PAN_STEPS)]
	voice.stream = _bank[id]
	voice.volume_db = linear_to_db(minf(loudness, 1.0))
	match id:
		"step","claw","plank","rung":
			voice.pitch_scale = pitch * _rng.randf_range(.972,1.028)
		"hit", "roar", "hurt", "distant":
			voice.pitch_scale = pitch * _rng.randf_range(0.9, 1.1)
		"rifle", "carbine", "pistol", "heavy", "shield":
			voice.pitch_scale = pitch * _rng.randf_range(0.955, 1.045)
		_:
			voice.pitch_scale = pitch
	voice.play()


# Add a band of turbulence. A moving two-pole filter gives a passing blade,
# grinding metal and the pressure wave of a shot different spectral profiles.
func _noise(at: float, length: float, gain: float, low: float, high: float, attack: float = 0.0, sweep: float = 1.0) -> void:
	var offset := roundi(at * RATE)
	var count := roundi(length * RATE)
	if _mix.size() < offset + count:
		_mix.resize(offset + count)
	var rise := maxi(1, roundi(attack * RATE))
	var fall := 1.0 / maxi(1, count - rise)
	var hi := 1.0 - exp(-TAU * high / RATE)
	var lo := 1.0 - exp(-TAU * low / RATE)
	var hi_delta := (1.0 - exp(-TAU * high * sweep / RATE) - hi) / count
	var lo_delta := (1.0 - exp(-TAU * low * sweep / RATE) - lo) / count
	var fast := 0.0
	var slow := 0.0
	for i: int in count:
		var white := _rng.randf_range(-1.0, 1.0)
		fast += hi * (white - fast)
		slow += lo * (white - slow)
		var env := float(i) / rise if i < rise else (count - i) * fall
		_mix[offset + i] += (fast - slow) * gain * env * env
		hi += hi_delta
		lo += lo_delta


# Single damped resonance with a continuous pitch bend, in Hz.
func _ring(at: float, length: float, gain: float, start: float, finish: float, attack: float = 0.0) -> void:
	var offset := roundi(at * RATE)
	var count := roundi(length * RATE)
	if _mix.size() < offset + count:
		_mix.resize(offset + count)
	var rise := maxi(1, roundi(attack * RATE))
	var fall := 1.0 / maxi(1, count - rise)
	var phase := 0.0
	var base := TAU * finish / RATE
	var bend := TAU * (start - finish) / RATE
	for i: int in count:
		var env := float(i) / rise if i < rise else (count - i) * fall
		var f := 1.0 - float(i) / count
		phase += base + bend * f * f * f
		_mix[offset + i] += sin(phase) * gain * env * env


# Original dry recordings, trimmed to mono PCM16. Author the moments of
# contact in the same clock as the procedural underlayer. The sample is
# mixed once at load time, before limiting or any user-supplied override.
const STEEL_DRAW=preload("res://foley/steel_draw.wav")
const STEEL_THUNK=preload("res://foley/steel_thunk.wav")
const STEEL_MASS=preload("res://foley/steel_mass.wav")
const STEEL_RING=preload("res://foley/steel_ring.wav")
const STEEL_SWISH=preload("res://foley/steel_swish.wav")

func _layer(clip:AudioStreamWAV,at:float,volume:float,rate:float=1.) -> void:
	var pcm:=clip.data
	assert(clip.mix_rate==RATE and not clip.stereo and clip.format==AudioStreamWAV.FORMAT_16_BITS)
	var offset:=roundi(at*RATE)
	var count:=floori((.5*pcm.size()-1.)/rate)
	if _mix.size()<count+offset: _mix.resize(offset+count)
	for i in count:
		var k:=i*rate
		var byte:=2*int(k)
		var sample:=lerpf(pcm.decode_s16(byte),pcm.decode_s16(byte+2),k-int(k))
		_mix[i+offset]+=sample*volume/32768.

func _detail(id:String) -> void:
	var cut=id.trim_suffix("_finish")
	match cut:
		"draw": _layer(STEEL_DRAW,.002,1.37,.973)
		"unsheathe": _layer(STEEL_DRAW,.009,1.19,1.21)
		"twin": _layer(STEEL_DRAW,.011,.72,1.13)
		"hew": _layer(STEEL_SWISH,.130,1.43,1.07)
		"sail": _layer(STEEL_SWISH,.142,1.46,.91)
		"swing": _layer(STEEL_SWISH,.137,1.43,1.)
		"axewind": _layer(STEEL_SWISH,.053,1.38,.942)
		"cross": _layer(STEEL_SWISH,.070,1.04,1.297)
		"flick": _layer(STEEL_SWISH,.003,.76,1.54)
		"lunge": _layer(STEEL_SWISH,.151,.92,1.187)
		"pierce","twin_bite","bite","hew_bite","finish": _layer(STEEL_THUNK,0.,2.35,1.034 if cut!="twin_bite" else 1.23)
		"punch","bash": _layer(STEEL_MASS,0.,1.94,1.27)
		"guard": _layer(STEEL_RING,.0,1.31,1.31)
		"kill": _layer(STEEL_MASS,.001,1.08,1.174)
		"streak": _layer(STEEL_DRAW,.014,.76,1.06)
		"critical": _layer(STEEL_RING,.0,.71,1.73)
		"capture": _layer(STEEL_MASS,.0,1.06,.69)

func _save(id: String, gain: float) -> void:
	_detail(id)
	var bytes := PackedByteArray()
	bytes.resize(_mix.size() * 2)
	var dc := 0.0
	for i: int in _mix.size():
		var x := _mix[i]
		dc += 0.005 * (x - dc)
		x -= dc
		# Gentle soft clipping keeps the crack clear over the bass transient.
		var value := x * gain / (1.0 + absf(x))
		bytes.encode_s16(i * 2, roundi(value * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = false
	wav.data = bytes
	_bank[id] = wav
	_mix.clear()


func _clack(at: float, gain: float, pitch: float) -> void:
	_noise(at, 0.026, 1.8 * gain, 1200, 9600)
	_ring(at, 0.026, 0.40 * gain, pitch * 2.34, pitch * 2.32)
	_ring(at + 0.003, 0.055, 0.6 * gain, pitch, pitch * 0.92)
	_noise(at + 0.005, 0.055, 1.8 * gain, 135, 1300)


# Two early reflections off the courtyard walls. Longer paths lose more
# high frequencies. Bake them before adding the shooter's close mechanicals.
func _reflections() -> void:
	var first := roundi(0.031 * RATE)
	var second := roundi(0.121 * RATE)
	var dry := _mix.duplicate()
	var count := dry.size()
	_mix.resize(count + second)
	var near_wall := 0.0
	var far_wall := 0.0
	for i: int in count:
		near_wall += 0.46 * (dry[i] - near_wall)
		far_wall += 0.21 * (near_wall - far_wall)
		_mix[i + first] += 0.23 * near_wall
		_mix[i + second] -= 0.098 * far_wall
	_noise(0.058, 0.358, 0.74, 105, 1710, 0.012, 0.32)


func _weapons() -> void:
	# Dry muzzle crack, expanding pressure wave, shoulder thump and bolt.
	_noise(0, 0.024, 3.4, 1500, 9600)
	_noise(0, 0.062, 3.1, 390, 4650, 0.0005, 0.24)
	_noise(0.002, 0.125, 4.1, 130, 1850, 0.002, 0.35)
	_ring(0.001, 0.072, 0.82, 241, 132, 0.001)
	_noise(0.013, 0.2, 3.9, 53, 710, 0.005, 0.48)
	_reflections()
	var report := _mix.duplicate()
	_ring(0.003, 0.134, 1.34, 149, 64, 0.004)
	_clack(0.046, 0.26, 1168)
	_clack(0.071, 0.32, 673)
	_save("rifle", 0.88)

	# Distant combat has a muffled, diffuse report without a local bolt.
	_mix = report
	_noise(0.022, 0.43, 1.25, 95, 1120, 0.044, 0.32)
	var air := 0.0
	var wall := 0.0
	for i: int in _mix.size():
		air += 0.34 * (_mix[i] - air)
		wall += 0.27 * (air - wall)
		_mix[i] = wall
	_save("distant", 0.68)

	# A shorter, sharper bark over two hollow wooden stock resonances.
	_noise(0, 0.037, 3.6, 950, 8930, 0, 0.39)
	_noise(0.001, 0.087, 4.2, 255, 3300, 0.002, 0.25)
	_noise(0.008, 0.167, 3.4, 83, 1160, 0.002, 0.27)
	_ring(0.002, 0.108, 1.36, 166, 81, 0.003)
	_ring(0.005, 0.064, 0.83, 374, 302)
	_ring(0.006, 0.074, 0.45, 617, 575)
	_reflections()
	_clack(0.062, 0.39, 1263)
	_clack(0.091, 0.46, 466)
	_ring(0.092, 0.058, 0.34, 297, 234)
	_save("carbine", 0.85)

	_noise(0, 0.024, 4.5, 1650, 10200)
	_noise(0.001, 0.079, 3.1, 425, 4200, 0, 0.35)
	_ring(0.002, 0.105, 0.96, 310, 77)
	_noise(0.016, 0.174, 2.2, 65, 1250)
	_clack(0.05, 0.40, 1654)
	_noise(0.112, 0.219, 0.82, 120, 2100, 0.002, 0.4)
	_save("pistol", 0.79)

	_melee()
	_reload()
	_clack(0, 0.79, 1450)
	_noise(0.026, 0.12, 0.76, 970, 7300, 0.05)
	_clack(0.105, 0.97, 721)
	_ring(0.11, 0.18, 0.14, 3588, 3580)
	_save("ammo", 0.49)


# Stop the pre-impact layers when switching out. The impact and the
# resulting ring belong to the hit and can finish over the next weapon.
func cancel_blade() -> void:
	for voice in _voices:
		if voice.playing and voice.stream in loose:
			voice.stop()


func blade(cue: String, weapon: String, strong: bool = true) -> void:
	var custom=personal.cue_for(weapon,cue,strong)
	if not custom.is_empty():
		play(custom,.94 if strong or cue=="finish" else .79)
		return
	var layers=MeleeAudio.action(cue,weapon,strong)
	if layers:
		play(layers[0],layers[1],layers[2],layers[3])
		return
	var rate:=1.
	if weapon in Kit.META and weapon in Kit.EDGES:
		var edge=Kit.EDGES[weapon]
		weapon=Kit.gesture(weapon)
		rate=clampf((.2 if weapon=="axe" else .30)/edge.wind,.424,1.943)
	if weapon=="knife":
		match cue:
			"draw":
				play("unsheathe",.86,.22)
				return
			"swing":
				play("lunge",.95,.15,rate)
				return
			"bite","finish":
				if strong:
					play("pierce" if cue=="bite" else "pierce_finish",.98)
					return
	var tone := .87 if weapon=="axe" else (1.13 if weapon=="knife" else 1.)
	match cue:
		"draw": play(cue,.82,.22,lerpf(1.,tone,.53))
		"swing": play("axewind" if weapon=="axe" else "swing",.91,-.18,rate)
		"flick": play(cue,.91,-.18,lerpf(1.,tone,.28))
		"finish": play(cue,.98) # The confirmation is locked to the HUD for all blades.
		_: play(cue,.92 if strong else .76,0.,tone*(1. if strong else 1.09))


# Turbulent air through a swept band of pressure. A resonator keeps the
# displacement in the low mids even when the edge is moving quickly.
func _air(at:float, length:float, peak:float, start:float, end:float, level:float) -> void:
	var offset := roundi(at*RATE)
	var count := roundi(length*RATE)
	if _mix.size()<offset+count: _mix.resize(offset+count)
	var low := 0.
	var band := 0.
	for i in count:
		var u := float(i)/count
		var freq := lerpf(start,end,smoothstep(.08,.93,u))
		var step := TAU*freq/RATE
		var pressure := _rng.randf_range(-1.,1.)
		band += step*(pressure-low-.46*band)
		low += step*band
		var env := smoothstep(0.,peak,u)*(1.-smoothstep(peak,1.,u))
		_mix[offset+i] += level*env*band


func _blades() -> void:
	# A catch gives way to a rising scrape. The guard locks just before
	# READY. Let the last trace of the steel die under the pull-back.
	_clack(0.,.31,534)
	_air(.004,.107,.54,449.,128.,1.77)
	_noise(.008,.095,.84,290,2540,.03,.48)
	_noise(.016,.071,.93,878,6480,.034,1.28)
	_ring(.018,.062,.19,1631,3127,.025)
	_ring(.024,.064,.15,2320,4672,.028)
	_ring(.043,.048,.15,812,1614,.009)
	_clack(.082,.76,816)
	_ring(.083,.076,.84,271,115)
	_ring(.084,.137,.20,2876,2830)
	_ring(.085,.089,.13,4593,4501)
	_air(.078,.096,.19,377.,135.,.90)
	_noise(.082,.068,.78,109,1871,.006,.35)
	_save("draw",.60)

	# A fast sweep with a concentrated low-mid crest as the wrist turns.
	_noise(0.,.09,.61,145,1170,.039,.42)
	_air(.053,.176,.64,493.,128.,3.99)
	_air(.081,.137,.62,365.,65.,3.35)
	_air(.115,.094,.51,306.,88.,1.92)
	_noise(.094,.12,.49,234,1520,.062,.14)
	_noise(.136,.059,.20,780,3700,.016,.2)
	_save("axewind",.68)

	# Underhand pull, a quiet apex, then a short rush across the sight.
	# The last 12 ms stay clear for a possible contact. The 300 ms clock
	# must not be pitch-shifted when the player changes blade.
	_noise(.0,.096,.46,148,1580,.028,.48)
	_air(.004,.101,.39,337.,162.,.94)
	_noise(.015,.079,.38,686,3820,.022,.34)
	_air(.134,.160,.73,675.,114.,2.46)
	_air(.179,.12,.62,534.,76.,3.45)
	_air(.21,.08,.57,354.,71.,2.14)
	_noise(.174,.119,.78,353,3220,.074,.155)
	_noise(.223,.058,.46,1375,6930,.029,.49)
	_save("swing",.70)
	_air(.0,.113,.49,915.,210.,2.03)
	_noise(.004,.103,1.44,362,4406,.049,.24)
	_noise(.032,.064,.7,1200,6350,.018,.3)
	_save("flick",.64)

	_clack(0.,1.53,1165)
	_noise(0.,.057,2.6,1970,9450,0.,.45)
	_ring(.001,.159,.69,2172,2032)
	_ring(.004,.127,.42,3403,3276)
	_ring(.008,.141,.64,398,111)
	_save("guard",.79)

	# Both contacts have the same dry attack. Leave a gap, then print
	# the confirmation into the same PCM buffer as the hit. Even a slow
	# frame cannot turn the two into a chord or double-trigger the strike.
	for lethal in [false,true]:
		_noise(0.,.020,2.45,980,7680)
		_noise(.001,.044,2.75,245,2440,.002,.17)
		_ring(.0,.038,1.08,546,194)
		_ring(.002,.083,1.65,242,88,.002)
		_ring(.004,.087,1.08,161,66,.004)
		_noise(.004,.091,2.42,66,966,.005,.27)
		# A thin tearing layer slides across the much shorter body hit.
		_noise(.002,.062,1.89,887,5840,.008,.21)
		_noise(.018,.049,1.14,369,3148,.006,.13)
		_noise(.015,.048,1.17,707,4468,.003,.31)
		_clack(.021,.49,346)
		if lethal:
			_stamp()
		_save("finish" if lethal else "bite",.74 if lethal else .70)


func _short_blade() -> void:
	# Two small clicks separated by the glide over the lip of the sheath.
	_clack(.0,.39,873)
	_noise(.006,.070,.97,548,3750,.024,.41)
	_noise(.016,.068,1.27,1082,7515,.036,1.24)
	_ring(.013,.070,.37,1287,2630,.020)
	_ring(.023,.053,.20,2865,5003,.016)
	_air(.009,.077,.57,514.,151.,1.82)
	_clack(.073,.85,904)
	_ring(.074,.078,.63,336,139)
	_ring(.075,.166,.32,3194,3113)
	_ring(.073,.148,.17,1640,1631)
	_ring(.074,.134,.11,2233,2200)
	_ring(.076,.116,.13,5120,4994)
	_save("unsheathe",.62)

	# The brief cuff sound recedes before a narrow inwards rush.
	_noise(0.,.118,.38,172,1722,.046,.27)
	_air(.018,.091,.49,402.,126.,.57)
	_noise(.054,.047,.36,1015,4668,.01,.34)
	_air(.157,.138,.78,717.,128.,2.64)
	_air(.192,.102,.69,488.,83.,3.85)
	_air(.224,.067,.59,276.,84.,3.27)
	_noise(.182,.106,1.21,441,4884,.072,.25)
	_noise(.235,.050,.68,1066,8250,.023,.19)
	_save("lunge",.68)

	# A dry snap, a low thump and a short scrape on withdrawal. Keep
	# a silent gap in front of the common, sample-locked kill accent.
	for lethal in [false,true]:
		_noise(.0,.017,3.15,1283,8812,.0,.42)
		_noise(.001,.037,3.06,288,3321,.001,.25)
		_ring(.0,.041,1.34,682,213)
		_ring(.002,.071,1.53,275,87,.001)
		_ring(.003,.083,1.68,173,67,.003)
		_noise(.002,.068,2.86,86,974,.006,.46)
		_noise(.013,.056,1.61,566,5280,.009,.18)
		_noise(.024,.046,1.06,680,3143,.007,.31)
		_clack(.026,.45,492)
		_ring(.021,.069,.82,105,46,.008)
		_ring(.026,.045,.17,1139,883)
		if lethal: _stamp()
		_save("pierce_finish" if lethal else "pierce",.78)


func confirm(chain:int,critical:bool,infection:bool) -> void:
	if infection: play("capture",.76,0.,1.+.018*mini(4,chain-1))
	elif chain>1: play("streak",.82,0.,1.+.038*mini(5,chain-2))
	elif critical: play("critical",.84)
	else: play("kill",.81)

# Original mechanical confirmations. Short consonant snap for the head,
# two spaced ratchet catches for a chain, low pitched rush for infection.
func _awards() -> void:
	_clack(0.,.72,1230.)
	_ring(.001,.11,.81,341.,72.,.002)
	_noise(.009,.059,1.28,1220.,8680.,.003,.62)
	_ring(.018,.094,.27,4308.,3236.)
	_ring(.037,.232,.39,2614.,2431.,.004)
	_noise(.043,.166,.81,260.,1900.,.004,.44)
	_save("critical",.74)
	_air(.0,.117,.61,577.,94.,.91)
	_noise(0.,.038,1.41,816.,7944.,.001,.55)
	_ring(.008,.157,.59,309.,79.,.002)
	_clack(.021,.55,806.)
	_clack(.078,.79,1350.)
	_ring(.081,.281,.27,1807.,1783.,.003)
	_ring(.083,.206,.21,3184.,3158.,.003)
	_noise(.078,.246,1.18,524.,4130.,.003,.18)
	_ring(.078,.182,.72,211.,58.,.004)
	_save("streak",.74)
	_noise(.0,.064,1.8,670.,6740.,.002,.36)
	_air(.004,.181,.96,504.,81.,1.21)
	_ring(.011,.31,.7,186.,53.,.004)
	_noise(.017,.27,1.36,110.,840.,.012,.5)
	_save("capture",.79)

func _stamp() -> void:
	# A short scrape opens into a steel impact with a deeper aftershock.
	# The tonal partials decay at different rates. The top dies first.
	var at := STAMP_DELAY
	_layer(STEEL_RING,at,1.05,.943)
	_ring(at+.009,.142,.54,173.,59.,.004)
	_ring(at+.003,.034,.31,2650.,720.)
	_air(at,.095,.49,446.,128.,.62)
	# The leading edge of the seal has its own metal tick, in sync
	# with the first visible stroke, ahead of the heavier resonance.
	_noise(at,.031,.93,1437,8247,.002,.61)
	_ring(at+.002,.109,.24,3552,2764,.002)
	_ring(at+.004,.076,.17,5250,4336,.001)
	_noise(at,.175,.95,1210,7810,.052,.48)
	_noise(at+.025,.211,.89,395,4680,.038,.22)
	_air(at+.018,.187,.29,581.,112.,1.21)
	_clack(at+.055,.58,713)
	_ring(at+.046,.138,.19,2916,835,.015)
	_ring(at+.055,.264,.32,2320,2256,.006)
	_ring(at+.057,.198,.16,3721,3621,.003)
	_ring(at+.061,.101,.082,5500,5277,.002)
	_ring(at+.065,.381,.19,1511,1480,.005)
	# Inharmonic tail from two edges of the same steel plate.
	_ring(at+.073,.405,.098,1707,1681,.009)
	_ring(at+.081,.351,.09,2775,2766,.004)
	_ring(at+.058,.235,.49,301,113,.004)
	_ring(at+.063,.377,.105,1056,1033,.008)
	_noise(at+.057,.31,1.25,76,1320,.027,.13)
	_ring(at+.062,.256,.72,187,68,.016)
	_ring(at+.083,.301,.68,126,56,.023)
	_noise(at+.094,.364,.54,345,4420,.017,.31)
	# Quiet, uneven reflections of just the metal accent. Keep the dry
	# contact out of the delay so there is a clean break before the seal.
	var first := roundi(at*RATE)
	var dry := _mix.slice(first)
	for echo in [Vector2(.029,.17),Vector2(.071,-.12),Vector2(.113,.061)]:
		var offset := first+roundi(echo.x*RATE)
		_mix.resize(offset+dry.size())
		var wall := 0.
		for i in dry.size():
			wall += .43*(dry[i]-wall)
			_mix[offset+i] += wall*echo.y


func _melee() -> void:
	# Three staggered, rough passes through the air, no metal.
	_noise(0, 0.306, 2.93, 66, 1220, 0.089, 0.24)
	_ring(0.02, 0.216, 0.64, 360, 58, 0.049)
	for i: int in 3:
		var at := 0.035 + 0.026 * i
		_noise(at, 0.111, 1.62, 480, 4180, 0.015, 0.22)
		_ring(at, 0.093, 0.22, 782 - i * 108, 171, 0.014)
	_save("claw", 0.63)

	# Longer wind-up, then a broad, low-frequency snap on the downswing.
	_noise(0, 0.23, 1.58, 108, 1050, 0.102, 2.1)
	_noise(0.062, 0.33, 3.48, 74, 1510, 0.065, 0.13)
	_ring(0.045, 0.267, 0.84, 418, 54, 0.078)
	_noise(0.109, 0.125, 1.81, 610, 6870, 0.014, 0.16)
	_ring(0.117, 0.231, 1.25, 152, 49, 0.007)
	_noise(0.142, 0.274, 1.71, 83, 724, 0.02, 0.35)
	_save("heavy", 0.77)


func _reload() -> void:
	# Thumb latch, rails sliding free and cartridges rattling in the box.
	_noise(0, 0.19, 0.64, 375, 3400, 0.051)
	_clack(0.079, 0.51, 1406)
	_clack(0.128, 0.63, 715)
	_noise(0.135, 0.211, 1.13, 375, 2400, 0.053, 2.15)
	_ring(0.143, 0.117, 0.15, 1148, 1784, 0.039)
	_clack(0.269, 0.63, 549)
	_clack(0.291, 0.35, 1531)
	_clack(0.327, 0.25, 1225)

	# Glove movement, palm strike to seat the magazine, bolt and spring.
	_noise(0.416, 0.32, 1.16, 224, 2380, 0.167, 0.54)
	_noise(0.554, 0.148, 0.66, 1320, 6240, 0.079, 0.56)
	_clack(0.712, 0.81, 822)
	_clack(0.752, 0.92, 474)
	_ring(0.75, 0.124, 0.94, 257, 115)
	_noise(0.76, 0.099, 1.32, 92, 994)
	_noise(0.884, 0.162, 1.15, 600, 5870, 0.046, 0.45)
	_clack(0.912, 0.57, 1670)
	_ring(0.923, 0.096, 0.19, 1743, 811, 0.012)
	_clack(0.989, 0.91, 1482)
	_clack(1.032, 1.22, 611)
	_ring(1.033, 0.104, 0.63, 303, 154)
	_ring(1.038, 0.146, 0.11, 3536, 3388)
	_save("reload", 0.57)
	# Separate mechanical transients can follow the player's reload
	# clock through haste, cancellation, a paused thrust or single loads.
	_noise(0.,.181,.67,420.,3500.,.027)
	_clack(.047,.64,1420.)
	_clack(.106,.47,782.)
	_noise(.127,.135,.84,414.,3200.,.028,1.65)
	_save("unlatch",.49)
	_clack(0.,.85,781.)
	_clack(.027,.83,433.)
	_noise(.016,.098,1.27,95.,1340.)
	_ring(.01,.094,.77,261.,116.)
	_save("mag_seat",.61)
	_clack(.0,.76,1767.)
	_ring(.002,.077,.45,914.,612.)
	_clack(.048,.72,581.)
	_save("shell_seat",.54)
	_noise(0.,.085,.78,510.,4410.)
	_ring(.019,.14,.47,462.,238.)
	_clack(.009,.5,1228.)
	_save("round_seat",.42)
	_noise(.0,.086,1.11,572.,6480.,.021)
	_clack(.036,.76,1631.)
	_clack(.075,1.08,559.)
	_ring(.075,.106,.52,288.,161.)
	_save("bolt_close",.55)


func _surfaces() -> void:
	# Fast heel, a hollow deck resonance and the scuff of loose grain.
	_noise(0, .044, 1.87, 137, 1760, .002)
	_ring(.001, .095, .42, 196, 85, .002)
	_ring(.008, .131, .134, 282, 238, .004)
	_noise(.023, .12, .58, 220, 3200, .017, .23)
	_noise(.046, .091, 1.18, 93, 860, .005, .41)
	_ring(.05, .11, .22, 120, 68, .003)
	_save("plank",.42)

	# Boot on a hollow metal rung.
	_noise(0, .046, 1.58, 500, 4870, .001)
	_noise(.012, .089, 1.36, 115, 1072, .004)
	_ring(.003, .161, .26, 860, 787, .002)
	_ring(.002, .112, .18, 1421, 1386, .001)
	_ring(.007, .154, .15, 354, 325, .002)
	_noise(.047, .064, .64, 1700, 4910, .003)
	_save("rung",.32)


# An inhaled rasp, two dry joints and a low, short body impact. Leave the
# bright band used by blade confirmation clear, especially after a group kill.
func _reform() -> void:
	_noise(0.,.291,1.45,145,946,.09,2.45)
	_noise(.024,.214,.67,690,1870,.079,1.84)
	_noise(.104,.082,1.3,120,1350,.001,.72)
	_noise(.142,.062,1.16,290,3070,.002,.38)
	_ring(.135,.165,.32,245,56,.006)
	_noise(.144,.388,2.51,61,386,.012,.74)
	_noise(.175,.32,.84,312,1920,.012,.41)
	for i in 11:
		var t=i*.021+.156
		_noise(t,.073,.77-i*.041,120,890,.004,.6)
	_ring(.152,.34,.242,116,53,.033)
	_save("reform",.66)

func _movement() -> void:
	# Two-part boot contact and short sand scuff.
	_noise(0, 0.094, 2.1, 85, 710, 0.004)
	_ring(0.002, 0.092, 0.39, 146, 62)
	_noise(0.012, 0.122, 0.45, 680, 6400, 0.016, 0.45)
	_noise(0.043, 0.107, 1.32, 115, 1720, 0.006, 0.44)
	_save("step", 0.35)

	_noise(0, 0.124, 1.8, 97, 985, 0.012)
	_noise(0.012, 0.21, 0.89, 580, 5400, 0.034, 0.23)
	_noise(0.028, 0.305, 1.56, 80, 650, 0.091, 2.2)
	_save("jump", 0.39)

	_noise(0, 0.36, 2.15, 59, 1030, 0.06, 0.21)
	_noise(0, 0.22, 0.64, 830, 8400, 0.054, 0.31)
	_ring(0, 0.31, 0.5, 251, 34, 0.033)
	_save("dash", 0.58)


func _combat() -> void:
	# Shield rupture: pressure collapses under a spray of uneven fragments.
	_noise(0, 0.071, 2.52, 740, 9420)
	_ring(0.001, 0.138, 0.8, 331, 56)
	_noise(0.009, 0.341, 2.6, 109, 2380, 0.013, 0.18)
	_ring(0.014, 0.207, 0.37, 2056, 295)
	for i: int in 12:
		var at := 0.008 + i * i * 0.0026 + _rng.randf_range(0, 0.017)
		var freq := _rng.randf_range(2360, 7240)
		var gain := 0.33 - 0.022 * i
		_noise(at, 0.022, gain * 4.9, 1830, 9160)
		_ring(at, 0.11, gain, freq, freq * 0.95)
	_save("shield", 0.65)

	_noise(0, 0.046, 2.2, 350, 8900)
	_ring(0, 0.068, 0.65, 1480, 277)
	_noise(0.012, 0.092, 1.55, 126, 1850)
	_ring(.002,.082,.92,212.,76.,.002)
	_ring(.002,.018,.54,3800.,1280.)
	_save("hit", 0.63)

	_clack(0, 0.82, 1020)
	_ring(0.006, 0.206, 0.53, 2933, 2857)
	_ring(0.006, 0.14, 0.25, 4791, 4784)
	_noise(0.02, 0.117, 1.55, 355, 2440, 0.006, 0.37)
	_ring(.002,.091,.83,290.,82.)
	_ring(.024,.097,.23,4220.,3690.,.001)
	_save("headshot", 0.62)

	_noise(0, 0.05, 2.25, 820, 8500)
	_ring(0.003, 0.145, 1.02, 474, 69)
	_noise(0.029, 0.18, 1.59, 180, 2750, 0.011, 0.61)
	_ring(0.039, 0.215, 0.31, 1984, 2093)
	_ring(0.039, 0.161, 0.11, 3358, 3490)
	_save("kill", 0.63)

	_noise(0, 0.151, 2.8, 130, 1810, 0.007, 0.18)
	_ring(0.007, 0.252, 1.38, 175, 42)
	_noise(0.024, 0.3, 1.12, 215, 1150, 0.018)
	_ring(0.044, 0.205, 0.29, 402, 137)
	_save("hurt", 0.72)

	# Irregular larynx pulses excite breath noise for a rasping creature cry.
	_noise(0, 0.73, 2.34, 122, 1720, 0.109, 0.31)
	_noise(0.086, 0.53, 0.61, 418, 4600, 0.11, 0.37)
	var phase := 0.0
	for i in _mix.size():
		var t := float(i) / RATE
		var env := minf(t * 11.0, 1.0) * (1.0 - t / 0.73)
		phase += TAU / RATE * (112 - 89 * t + 9 * sin(52 * t) + _rng.randf_range(-20, 20))
		var throat := sin(phase + sin(phase * 0.47)) + 0.51 * sin(3.04 * phase)
		_mix[i] = _mix[i] * (0.75 + 0.32 * throat) + env * throat * 0.88
	_save("roar", 0.69)

	_noise(0, 0.46, 1.58, 87, 1420, 0.142, 2.85)
	_ring(0, 0.33, 0.52, 77, 340, 0.129)
	_noise(0.156, 0.45, 2.26, 68, 2240, 0.004, 0.16)
	_ring(0.164, 0.47, 1.18, 176, 43)
	_noise(0.184, 0.49, 0.56, 2300, 9300, 0.016, 0.23)
	_save("transform", 0.66)

	_clack(0, 0.67, 1320)
	_noise(0.028, 0.41, 0.71, 1510, 8120, 0.017, 0.57)
	_ring(0.078, 0.35, 0.26, 460, 1720, 0.056)
	_save("heal", 0.46)


func _interface() -> void:
	_ring(0, 0.053, 0.58, 1260, 1170)
	_noise(0, 0.024, 0.25, 2600, 8910)
	_save("tick", 0.44)

	_clack(0, 0.67, 1310)
	_ring(0.009, 0.067, 0.28, 2135, 1893)
	_save("select", 0.37)

	_noise(0, 0.247, 1.41, 180, 1920, 0.102, 2.3)
	_clack(0.121, 0.95, 920)
	_ring(0.123, 0.286, 0.82, 245, 61)
	_noise(0.148, 0.24, 0.91, 190, 1920)
	_save("start", 0.58)

	# Win and loss are contrasting mechanical stings, without a tune.
	_noise(0, 0.35, 1.64, 160, 1400, 0.153, 3.9)
	_clack(0.161, 1.05, 721)
	_ring(0.162, 0.38, 0.85, 205, 69)
	_noise(0.172, 0.55, 0.73, 630, 6900, 0.019, 0.67)
	_ring(0.17, 0.486, 0.27, 1760, 1802)
	_ring(0.17, 0.421, 0.12, 3141, 3188)
	_save("win", 0.63)

	_clack(0, 0.79, 411)
	_noise(0.01, 0.67, 1.94, 70, 1520, 0.047, 0.16)
	_ring(0.01, 0.64, 0.74, 243, 39, 0.036)
	_ring(0.025, 0.52, 0.38, 392, 66, 0.032)
	_save("lose", 0.63)

func _hero_effects():
	# Percussive transients are synthesised locally from the same noise bank.
	for i in 4:
		var pitch=[1.,1.15,.81,.73][i]
		_noise(0.,.062,3.7,418,9600)
		_noise(.01,.245,3.1,80,1800*pitch,.007,.26)
		_ring(0.,.135,.91,310*pitch,42)
		_ring(.006,.22,.85,150*pitch,36)
		_ring(.014,.096,.39,[1821,2553,1361,964][i],428)
		_clack(.046,.76,940)
		if i>=2:
			_noise(.036,.36,2.15,80,730,.004,.17)
			_ring(.027,.27,.82,169,31)
		_save(["ember","frost","comet","surge"][i],.75)
	_noise(.001,.052,3.16,630,8400)
	_noise(.006,.12,1.79,240,1890,.002,.27)
	_ring(.008,.17,.92,352,67)
	_clack(.058,.74,1140)
	_save("jade",.68)
	_clack(.004,.81,1160)
	_ring(.011,.126,.52,2632,2144)
	_save("clink",.5)
	_noise(0.,.23,1.9,175,2260,.042,.16)
	_clack(.062,.61,592)
	_save("throw",.57)
	_noise(0.,.11,3.12,240,9700)
	_noise(.008,.52,4.08,94,1740,.012,.15)
	_ring(.012,.46,1.59,173,25)
	_noise(.034,.86,2.7,45,566,.015,.13)
	_noise(.102,.55,1.37,420,3280,.04,.36)
	for i in 9:
		_clack(.127+_rng.randf_range(.03,.46),.25,_rng.randf_range(750,2860))
	_save("blast",.89)


func cancel_charge() -> void:
	for voice in _voices:
		if voice.stream==_bank.prime:
			voice.stop()
			voice.stream_paused=false

func _infected_pulse() -> void:
	_air(.0,.45,.80,187.,743.,2.3)
	_noise(.01,.42,1.1,289,1930,.30,2.27)
	_ring(.018,.406,.51,92,349,.33)
	_ring(.06,.378,.14,664,1897,.34)
	_noise(.34,.105,1.16,1268,7710,.047,.21)
	_save("prime",.52)
	_ring(.0,.22,1.60,211,47,.003)
	_ring(.0,.147,.77,977,109)
	_ring(.004,.182,.30,1357,71)
	_air(.012,.289,.30,710.,83.,3.2)
	_noise(.0,.121,2.81,792,6165,.002,.17)
	_noise(.01,.322,1.83,73,1406,.05,.24)
	_noise(.10,.21,.97,1717,8066,.078,.42)
	_save("pulse",.8)
