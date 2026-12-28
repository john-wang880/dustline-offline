extends RefCounted

# A portable, data-only overlay for local artwork and short sound effects.
# No import database, scene deserialization, script or cloud sync is needed.
const Kit=preload("res://loadouts.gd")
const Foley=preload("res://melee_audio.gd")
const Edge=preload("res://blade_feedback.gd")
const RATE=22050
const CUES={"draw":"draw","swing":"heavy","flick":"light","guard":"guard","bite":"hit","finish":"finish","seal":"stamp"}
var sounds={}
var frames=[]
var tracks={}
var combined={}
var problems=[]
var pixel_count=0
var enabled=true

func base_path():
	var base=OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"): base=ProjectSettings.globalize_path("res://")
	var portable=base.path_join("Custom")
	if DirAccess.dir_exists_absolute(portable): return portable
	return ProjectSettings.globalize_path("user://Custom")

func _frame(path:String):
	if not FileAccess.file_exists(path): return false
	var f=FileAccess.open(path,FileAccess.READ)
	if f and f.get_length()>32 and f.get_length()<=16777216:
		f.big_endian=true
		if f.get_32()==0x89504e47:
			f.seek(16)
			var w=f.get_32()
			var h=f.get_32()
			if w>0 and w<=4096 and h>0 and h<=4096 and pixel_count+w*h<=16777216:
				f.seek(0)
				var picture=Image.new()
				if picture.load_png_from_buffer(f.get_buffer(f.get_length()))==OK:
					pixel_count+=w*h
					frames.append(ImageTexture.create_from_image(picture))
					return true
	problems.append(path.get_file())
	return false

func _audio(path:String):
	if not FileAccess.file_exists(path): return
	var f=FileAccess.open(path,FileAccess.READ)
	if f and f.get_length()>44 and f.get_length()<=4194304:
		if f.get_buffer(4).get_string_from_ascii()=="RIFF":
			var wav=AudioStreamWAV.load_from_file(path,{"compress/mode":0,"force/mono":true})
			if wav and wav.get_length()>0. and wav.get_length()<=5. and wav.format in [AudioStreamWAV.FORMAT_8_BITS,AudioStreamWAV.FORMAT_16_BITS]:
				wav.loop_mode=AudioStreamWAV.LOOP_DISABLED
				return wav
	problems.append(path.get_file())

func _mono(wav):
	var bytes=wav.data
	var channels=2 if wav.stereo else 1
	var width=2 if wav.format==AudioStreamWAV.FORMAT_16_BITS else 1
	var count=bytes.size()/(channels*width)
	var mono=PackedFloat32Array()
	mono.resize(count)
	for i in count:
		var sample=0.
		for c in channels:
			var p=(i*channels+c)*width
			sample+=bytes.decode_s16(p)/32768. if width==2 else bytes.decode_s8(p)/128.
		mono[i]=sample/channels
	if wav.mix_rate==RATE: return mono
	var result=PackedFloat32Array()
	result.resize(roundi(float(count)*RATE/wav.mix_rate))
	for i in result.size():
		var cursor=float(i)*wav.mix_rate/RATE
		var a=mini(count-1,int(cursor))
		result[i]=lerpf(mono[a],mono[mini(count-1,a+1)],cursor-a)
	return result

func _combine(contact,stamp):
	# Mix the two on the same sample timeline used for the visual cue.
	var a=_mono(contact)
	var b=_mono(stamp)
	var offset=roundi(Edge.STAMP_DELAY*RATE)
	var data=PackedByteArray()
	var length=maxi(a.size(),b.size()+offset)
	data.resize(length*2)
	for i in length:
		var sample=a[i] if i<a.size() else 0.
		if i>=offset and i<offset+b.size(): sample+=b[i-offset]
		data.encode_s16(i*2,clampi(roundi(sample*32768.),-32768,32767))
	var clip=AudioStreamWAV.new()
	clip.mix_rate=RATE
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.data=data
	return clip

func _lookup(id,cue):
	return sounds.get(id,{}).get(cue,sounds.get("shared",{}).get(cue,""))

func apply(bank,loose,folder=""):
	for record in tracks:
		loose.erase(bank.get(record))
		bank.erase(record)
	frames.clear()
	tracks.clear()
	combined.clear()
	sounds.clear()
	problems.clear()
	pixel_count=0
	if folder.is_empty(): folder=base_path()
	if not DirAccess.dir_exists_absolute(folder): return
	if not _frame(folder.path_join("stamp.png")):
		for i in 60:
			if not _frame(folder.path_join("stamp/%02d.png"%i)): break
	# Prefer a current slot ID, falling back to user sounds from the old
	# loadout. Only known item names are used as directory components.
	var aliases=Kit.FROM_OLD.keys().filter(func(key): return Kit.FROM_OLD[key] in Kit.OPTIONS[2])
	var playable=Kit.OPTIONS[2]+["claymore","hero_knife"]
	for old in ["shared"]+playable+aliases:
		var id=old if old in playable else Kit.FROM_OLD.get(old,old)
		var path=folder.path_join("audio").path_join(old)
		if not DirAccess.dir_exists_absolute(path): continue
		for cue in CUES:
			if sounds.get(id,{}).has(cue): continue
			var wav=_audio(path.path_join(CUES[cue]+".wav"))
			if not wav: continue
			var label="personal/"+id+"/"+cue
			if id not in sounds: sounds[id]={}
			sounds[id][cue]=label
			bank[label]=wav
			tracks[label]=true
			if cue in ["draw","flick","swing"]: loose[wav]=true
	if sounds.is_empty(): return
	for id in playable:
		if not _lookup(id,"finish").is_empty(): continue
		var bite=_lookup(id,"bite")
		var seal=_lookup(id,"seal")
		if bite.is_empty() and seal.is_empty(): continue
		for strong in [false,true]:
			var dry=bite
			if dry.is_empty():
				var actions=Foley.action("bite",id,strong)
				dry=actions[0] if actions else ("pierce" if strong and Kit.gesture(id)=="knife" else "bite")
			var mark="stamp_only" if seal.is_empty() else seal
			var label="custom_mix/"+dry+"/"+mark
			if label not in bank:
				bank[label]=_combine(bank[dry],bank[mark])
				tracks[label]=true
			combined[id+str(strong)]=label

func cue_for(id,cue,strong=true):
	if not enabled: return ""
	if id not in ["claymore","hero_knife"]: id=Kit.FROM_OLD.get(id,id)
	if cue=="finish" and combined.has(id+str(strong)): return combined[id+str(strong)]
	return _lookup(id,cue)

func picture(age:float,duration:float):
	if not enabled or frames.is_empty() or age<0. or age>=duration: return null
	return frames[mini(frames.size()-1,floori(age/duration*frames.size()))]

func active():
	return not frames.is_empty() or not sounds.is_empty()
