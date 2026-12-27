extends Node

# Original, non-musical one-shots. Generate the mono PCM bank once, then only
# schedule voices during combat. Noise uses its own RNG, independent of gameplay.
const RATE := 22050
const VOICE_COUNT := 16
const PAN_STEPS := 4

var _bank := {}
var _mix := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer] = []
var _cursor := 0
var _main_bus: StringName
var _pan_buses: Array[StringName] = []


func _ready() -> void:
	_rng.seed = 49371
	_weapons()
	_movement()
	_combat()
	_interface()
	_hero_effects()
	_blades()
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


func _exit_tree() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null
	for bus in _pan_buses:
		if bus != _main_bus and AudioServer.get_bus_index(bus) > 0:
			AudioServer.remove_bus(AudioServer.get_bus_index(bus))
	if AudioServer.get_bus_index(_main_bus) > 0:
		AudioServer.remove_bus(AudioServer.get_bus_index(_main_bus))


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
	voice.bus = _pan_buses[PAN_STEPS + roundi(clampf(pan, -1.0, 1.0) * PAN_STEPS)]
	voice.stream = _bank[id]
	voice.volume_db = linear_to_db(minf(loudness, 1.0))
	match id:
		"step", "claw", "hit", "roar", "hurt", "distant":
			voice.pitch_scale = _rng.randf_range(0.9, 1.1)
		"rifle", "carbine", "pistol", "heavy", "shield":
			voice.pitch_scale = _rng.randf_range(0.955, 1.045)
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


func _save(id: String, gain: float) -> void:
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
		if voice.playing and voice.stream in [_bank.draw,_bank.swing,_bank.flick]:
			voice.stop()


func blade(cue: String, weapon: String, strong: bool = true) -> void:
	var tone := .87 if weapon=="axe" else (1.13 if weapon=="knife" else 1.)
	match cue:
		"draw": play(cue,.82,.22,tone)
		"swing","flick": play(cue,.91,-.18,lerpf(1.,tone,.28))
		"finish": play(cue,.98,0.,tone)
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
	# Thumb release, sliding steel, then the guard hitting the palm.
	_clack(0.,.84,541)
	_noise(.003,.116,1.73,218,1830,.039,.44)
	_noise(.011,.091,1.45,680,6760,.041,.52)
	_ring(.018,.139,.26,1410,2670,.043)
	_ring(.032,.124,.17,3094,4075,.028)
	_clack(.066,1.32,856)
	_ring(.068,.101,.72,278,96)
	_ring(.071,.207,.25,2409,2210)
	_ring(.073,.146,.14,4314,4130)
	_noise(.078,.127,.95,142,1950,.011,.31)
	_save("draw",.76)

	# Keep a small valley between the rush of air and the impact crack.
	_noise(0.,.098,.73,175,1350,.024,.78)
	_air(.058,.165,.62,538.,129.,3.02)
	_air(.089,.129,.63,341.,74.,2.29)
	_noise(.107,.102,.84,392,2780,.049,.17)
	_noise(.139,.067,.48,1150,6120,.022,.16)
	_save("swing",.72)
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

	# The contact is short and dry. Only a finish adds the expanding
	# metal wash, timed to the rebound of the brush stroke. Bake both
	# into a single voice so dropped frames cannot move the second attack.
	for lethal in [false,true]:
		_noise(0.,.024,3.65,1050,9710)
		_noise(.001,.048,3.3,330,3260,.002,.14)
		_ring(.0,.053,1.31,653,125)
		_ring(.002,.103,1.67,215,72,.002)
		_ring(.003,.121,.90,142,52,.004)
		_noise(.004,.122,2.48,81,968,.007,.22)
		_noise(.019,.049,1.16,718,4961,.002,.34)
		_clack(.026,.56,426)
		if lethal:
			_noise(.064,.186,1.93,1248,9230,.041,.35)
			_noise(.078,.217,1.34,480,3840,.024,.17)
			_noise(.096,.276,1.16,98,1825,.018,.21)
			_clack(.099,.64,764)
			_ring(.094,.164,.48,1852,556,.008)
			_ring(.088,.353,.35,2257,2030,.013)
			_ring(.095,.293,.24,3647,3294,.006)
			_ring(.099,.347,.15,5298,5132,.004)
			_ring(.105,.438,.17,1481,1439,.006)
			_air(.088,.177,.21,445.,111.,1.06)
			_ring(.117,.153,.47,126,59,.008)
			_noise(.123,.428,.55,532,5790,.016,.46)
			_reflections()
		_save("finish" if lethal else "bite",.89 if lethal else .81)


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
	_save("hit", 0.55)

	_clack(0, 0.82, 1020)
	_ring(0.006, 0.206, 0.53, 2933, 2857)
	_ring(0.006, 0.14, 0.25, 4791, 4784)
	_noise(0.02, 0.117, 1.55, 355, 2440, 0.006, 0.37)
	_save("headshot", 0.54)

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
