extends "res://tests/combat_hands.gd"

const REVISED=["A001","A002","A009","A012","A034","A040","A051","A061","A069","A086","A091","A093","A097","A113","A117","A120","A125","B003","B010","B013","B036","C002","C021","C025","C032","C035","D001","D002","D010","D016"]

func inspect():
	var frames=0
	var effects=0
	var count=0
	var tracks=0
	for id in REVISED:
		place(id)
		var p=g.hands.pose
		check(p.entry.edition==2 and p.entry.model.length()==64 and p.entry.source.length()==64,"paired edition "+id)
		var lamps=[]
		for i in p._graph.extras.size():
			if int(p._graph.extras[i][2]) in [2,3]:
				lamps.append(p._mounts[p._graph.parts.size()+i][0])
		check(lamps.size()==p.entry.emitters,"separate effect meshes "+id)
		effects+=lamps.size()
		var seen={}
		var last=0
		for clip in p.entry.clips:
			check(clip.start==last+1 and clip.end>=clip.start,"contiguous take "+clip.key)
			count+=1
			last=int(clip.end)
			var glow=0
			for f in range(clip.start,clip.end+1):
				p.sample_frame(f,0.,67.,.198)
				frames+=1
				check(p.transform.is_finite() and p.frame==f,"valid frame "+id+" "+str(f))
				for l in lamps:
					if l.visible:
						glow+=1
						seen[l]=true
						check(l.transform.is_finite(),"finite animation")
			if clip.key=="shoot": check(glow>0,"fire FX in firing segment")
			if clip.key=="aim": check(glow==0,"idle without lingering flash")
		tracks+=seen.size()
		check(last==p.entry.frames and seen.size()==lamps.size(),"all emitters active "+id)
		if id=="A113":
			check(p.span("shoot")==[24,43] and p.span("reload")==[109,144],"shorter draw and reload %s %s"%[p.span("shoot"),p.span("reload")])
	check(tracks==142 and effects==142 and frames==4152 and count==165,"thirty updated timelines")

func deployed():
	place("A097")
	var p=g.hands.pose
	var stock=[]
	for m in p._mounts: stock.append(m[0].mesh)
	var groups=p.entry.primed.mounts
	var closed=[]
	p.sample_take("aim",.5)
	for x in groups: closed.append(p._mounts[int(x)][0].transform)
	var caster=View.Marks.muzzle(p)
	for pass_num in 3:
		g.skills.energy.A097=1.
		g.power()
		advance(36)
		g._camera(DT)
		check(g.skills.awoken and p.form=="H003" and g.hands.visible,"charged "+str(pass_num))
		p.sample_take("aim",.5)
		check(View.Marks.muzzle(p).distance_to(caster)<.00001,"stable muzzle during deployment")
		for j in groups.size():
			check(not p._mounts[int(groups[j])][0].transform.is_equal_approx(closed[j]),"deployed panel")
		var before=g.mag[0]
		tap(L)
		g._camera(DT)
		check(g.announce_time<=0. or g.announcement!=g.skills.ARMED,"clear the consumed charge message")
		check(not g.skills.awoken and p.form=="A097" and g.mag[0]==before,"one free discharge")
		p.sample_take("aim",.5)
		for i in stock.size():
			check(stock[i]==p._mounts[i][0].mesh,"no old geometry or duplicate index range")
		for j in groups.size():
			check(p._mounts[int(groups[j])][0].transform.is_equal_approx(closed[j]),"closed panel")
		advance(75)

func focus_variants():
	place("A117")
	var p=g.hands.pose
	for rank in range(4):
		g.skills.kills.A117=rank
		var normal="A117" if not rank else "H%03d"%(9+rank)
		var charged="H002" if not rank else "H%03d"%(12+rank)
		var closed={}
		for key in [normal,charged,normal]:
			g.skills.focus=1. if key==charged else 0.
			g.skills.shape(g,"A117")
			g._camera(DT)
			check(p.form==key and g.hands.visible,"live M96 "+key)
			p.sample_take("aim",.5,0.,67.,View.DEPTH)
			for n in p.entry.focused.mounts:
				var node=p._mounts[int(n)][0]
				if not closed.has(node): closed[node]=node.transform
				else: check(node.transform.is_equal_approx(closed[node])==(key==normal),"moving focus part "+key)
			check(p._mounts[3][0].mesh==p.Bank.get_model(key).parts.r_mag,"independent feed "+key)
			var muzzle=View.Marks.muzzle(p)
			check(muzzle.is_finite() and not muzzle.is_zero_approx(),"muzzle "+key)
			p.sample_take("reload",.5,0.,67.,View.DEPTH)
			check(p._mounts[3][0].visible and p.transform.is_finite(),"reload "+key)

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await physics_frame
	await physics_frame
	g.change_map(true)
	g.start()
	await physics_frame
	g.field_animation=true
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	inspect()
	deployed()
	focus_variants()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
