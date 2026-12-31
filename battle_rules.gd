extends RefCounted

# These are room preferences. They survive a restart, unlike console cheats.
const KEYS=["duration","cooldown","infection_bonus","starters","squad_size"]
const LIMITS=[Vector2i(1,5),Vector2i(1,90),Vector2i(0,100),Vector2i(1,15),Vector2i(1,4)]
const DEFAULTS=[3,30,25,6,2]
const TEAMS=["各自追击","就近配合","协同围猎"]
const TEAM_HELP=["各自判断目标，不分配包抄路线","只配合身边 6 米内能看见的同伴，近身错开","分配追击目标、错开进攻角度，分路包抄"]
var cooldown:int=DEFAULTS[1]:
	set(value): cooldown=clampi(maxi(value,duration),1,90)
var duration:int=DEFAULTS[0]:
	set(value):
		duration=clampi(value,1,5)
		if cooldown<duration: cooldown=duration
var infection_bonus=25
var teamwork=0
var starters:int=DEFAULTS[3]
var squad_size:int=DEFAULTS[4]:
	set(value): squad_size=clampi(value,1,4)

# This preference is read while reserving a new round, never during the
# countdown. One participant must be human, even in a 12-player room.
func opening(size:int)->int:
	return clampi(starters,1,maxi(1,size-1))

func read(cfg:ConfigFile):
	for i in KEYS.size():
		var value=cfg.get_value("mutation",KEYS[i],DEFAULTS[i])
		set(KEYS[i],clampi(value,LIMITS[i].x,LIMITS[i].y) if value is int else DEFAULTS[i])
	var mode=cfg.get_value("mutation","teamwork",0)
	teamwork=mode if mode is int and mode>=0 and mode<TEAMS.size() else 0

func save(cfg:ConfigFile):
	for key in KEYS: cfg.set_value("mutation",key,get(key))
	cfg.set_value("mutation","teamwork",teamwork)

func coordinate(g,level:int):
	teamwork=clampi(level,0,TEAMS.size()-1)
	for f in g.fighters:
		if f==g.player or not f.infected: continue
		f.squad.disperse(f)
		f.think=0.

func reset(g):
	for i in KEYS.size(): set(KEYS[i],DEFAULTS[i])
	coordinate(g,0)

func partner(f,other)->bool:
	if teamwork==0 or other==f or not other.infected or other.respawn>0.: return false
	if teamwork==2: return true
	return f.position.distance_squared_to(other.position)<=36. and f.game.sightline(f.upper(),other.upper())
