extends SceneTree
const Battle = preload("res://src/core/battle.gd")
const Snapshot = preload("res://src/core/classic_snapshot.gd")
const Report = preload("res://src/core/battle_report.gd")
const Mastery = preload("res://data/classic_mastery.gd")
const DB = preload("res://data/cards.gd")
var count = 0
var failures = 0

func check(value,label):
	count += 1
	if not value:
		failures += 1
		printerr("FAIL ",label)

func example(id,yes):
	var g = Battle.new()
	g.reset(3,3,911,1,0,[],false,[id/3,(id/3+1)%8])
	g.obstacles = []
	g.realm.cells = []
	g.report = Report.new()
	var u
	var v
	match id:
		0,18,21:
			u = g.spawn(42 if id==0 else 78 if id==18 else 4,0,40)
			g.spawn(83 if id==21 else 4,0,39).soul = true
			g.ice[40] = {"s":0,"until":8}
			g.side = 1
			if not yes: u.armor = 4
			g.damage_after_defence(u,3)
			check(g.report.feats.is_empty(),"no preview credit")
			g.hit(40,3)
		1:
			u = g.spawn(140,0,40)
			u.shield = yes
			g.fight(u,g.spawn(4,1,41),false)
		2:
			u = g.spawn(143,0,40)
			if yes: g.begin_action(g.spawn(140,0,31))
			g.begin_action(u)
		3:
			u = g.spawn(49,0,39)
			if yes: u.hp -= 1
			g.after_spawn(g.spawn(47,0,40),false,39)
		4:
			g.fight(g.spawn(49,0,40),g.spawn(4,1,41),yes)
		5,8:
			u = g.spawn(111 if id==5 else 151,0,40)
			u.armor = 2
			g.traps[39] = {"s":0,"k":13}
			g.fight(u,g.spawn(4,1,41),false,g.attack_options(u)[0] if yes else -1)
		6:
			v = g.spawn(4,1,41)
			v.mark = g.turn
			v.shield = not yes
			g.fight(g.spawn(55,0,40),v,false)
		7:
			g.fight(g.spawn(55,0,40),g.spawn(4,1,41),false)
			if yes: g.act("step",40,39)
		9:
			g.players[0].energy = 10
			g.players[0].hand = [59]
			g.spawn(4,1,40)
			check(g.act("card",0,40,yes,-1,true),"delayed blood")
			check(g.report.feats.is_empty(),"no early blood credit")
			g.finish_magic()
		10:
			if yes: g.heroes[0].hp -= 3
			g.fight(g.spawn(61,0,40),g.spawn(4,1,41),false)
			g.spawn(124,0,31)
			g.spawn(4,1,32)
			g.end_effects()
		11:
			g.spawn(61,0,31)
			g.spawn(4,1,41).shield = not yes
			g.after_spawn(g.spawn(127,0,40),false,[31,41])
		12:
			g.spawn(4,0,31).birth = 0
			g.spawn(4,1,41).hp = 1
			g.fight(g.spawn(66,0,40),g.units[41],false)
			if yes: g.act("step",31,30)
		13:
			u = g.spawn(67,0,40)
			u.shield = not yes
			g.hit(40,1)
			u.rage = 2
			g.fight(u,g.spawn(4,1,41),false)
		14:
			g.fight(g.spawn(133,0,40),g.spawn(4 if yes else 49,1,41),false)
		15:
			u = g.spawn(4,0,39)
			g.class_magic(71,39,false,40)
			if yes: g.fight(u,g.spawn(4,1,41),false)
			check(g.act("return",40),"return to shadow")
		16:
			u = g.spawn(4,0,42 if yes else 51)
			u.rage = 2
			g.fight(g.spawn(155,0,40),g.spawn(4,1,41),false)
			check(u.rage == (4 if yes else 2),"flank grants additional rage only across the target")
		17:
			u = g.heroes[0]
			u.w = 38
			u.dur = 3
			v = g.spawn(4,1,38)
			v.hp = 20
			g.fight(u,v,false)
			if not yes: g.turn += 2
			g.fight(u,v,false)
		19:
			g.ice[42] = {"s":0 if yes else 1,"until":8}
			g.push(g.spawn(4,1,41),40)
		20:
			g.spawn(165,0,40).shield = not yes
			g.spawn(166,0,39)
			g.players[0].energy = 2
			g.end_effects()
		22:
			u = g.spawn(4,1,40)
			u.curse = 3
			u.curse_damage = 2
			u.shield = not yes
			g.side = 1
			g.fight(u,g.spawn(4,0,41),false)
		23:
			u = g.spawn(4,0,40)
			u.phantom = true
			if yes: u.birth = g.turn-2
			g.spawn(118,0,41)
			g.retain_phantoms()
	check((id in g.report.feats)==yes,[Mastery.title(id),yes])
	check(g.preview_copy().report==null,"no simulation recorder")

func equivalence():
	for realm in 8:
		for first in 2:
			var g = Battle.new()
			var races = [realm,(realm+2)%8]
			g.reset(DB.ROUTES[realm][first],3,432+realm,1,realm,[],false,races,[],first,true)
			var other = Battle.new()
			check(Snapshot.restore(other,Snapshot.take(g)),"restore opening")
			g.confirm_opening([0] if first else [])
			other.confirm_opening([0] if first else [])
			var captured = -1
			for i in 550:
				if g.winner>=0: break
				if g.side==0 and g.turn!=captured:
					var saved = Snapshot.take(g)
					var immutable = saved.duplicate(true)
					captured = g.turn
					check(Snapshot.restore(other,saved),"valid player turn")
					other.heroes[0].hp -= 1
					check(other.units[other.heroes[0].z].hp==other.heroes[0].hp,"hero alias")
					check(saved==immutable and Snapshot.restore(other,saved),"independent branch")
				var cmd = g.choose()
				check(other.choose()==cmd,"legal AI choices")
				check(g.act.callv(cmd) and other.act.callv(cmd),"both accept")
				check(Snapshot.take(other)==Snapshot.take(g) and other.winner==g.winner,"complete state")
			check(g.winner>=0,"no stalls")
	var g = Battle.new()
	g.reset(3,3,410,1,3,[],false,[6,1])
	var times = []
	var data = []
	for i in 30:
		var before = Time.get_ticks_usec()
		data.append(Snapshot.take(g))
		times.append(Time.get_ticks_usec()-before)
		if i+1 in [5,15,30]:
			print("snapshot sample ",i+1," rounds ",var_to_bytes(data).size()," bytes")
		g.act("end")
		g.act("end")
	times.sort()
	print("median capture (us) ",times[15])

func metrics():
	var g = Battle.new()
	g.reset(3,3,732,1,1,[],false,[0,3])
	g.report = Report.new()
	var h = g.heroes[0]
	h.hp -= 1
	g.heal(h,20)
	check(g.report.stats[0]["有效治疗"]==1,"ignore overheal")
	h.shield = true
	g.hit(h.z,4)
	h.armor = 1
	h.plate = 2
	g.hit(h.z,5)
	check(g.report.stats[0]["抵挡"]==7 and g.report.stats[1]["伤害"]==2,"shield and armor counted once")
	g.hit(h.z,2,true,"血契")
	check(g.report.stats[1]["伤害"]==2 and g.report.stats[0]["血契"]==2,"self payment separated")
	var enemy = g.heroes[1]
	enemy.hp = 3
	g.hit(enemy.z,8,false,"",49)
	check(g.report.stats[0]["伤害"]==3 and g.report.cards[49]["伤害"]==3,"overkill clamped")
	check(not g.act("end"),"illegal action")
	check(g.report.command==0,"no command when illegal")

func _initialize():
	metrics()
	for i in 24:
		example(i,false)
		example(i,true)
	var progress = {}
	for i in 24:
		var feats = {}
		feats[i] = [2,7]
		check(Mastery.advance(progress,feats,true,1)==[i] and progress[i].level==1,"learn")
		check(Mastery.advance(progress,feats,false,2)==[i] and progress[i].level==2,"master")
		check(Mastery.advance(progress,feats,true,3)==[] and Mastery.advance(progress,feats,false,4)==[],"one award")
	equivalence()
	print("CLASSIC_RULES_OK ",count," ERRORS ",failures)
	quit(int(failures!=0))
