extends "res://tests/cards_neutral.gd"


func cases():
	check_batch(105)
	fresh(1)
	var dwarf = g.spawn(107,0,40)
	g.spawn(51,0,31)
	g.spawn(11,1,41)
	dwarf.ap = 1
	expect(g.act("hit",40,41,true) and dwarf.armor==2 and g.steps.size()>0, "native gunner receives workshop armor")
	fresh(1)
	dwarf = g.spawn(107,0,40)
	dwarf.ap = 2
	g.spawn(51,0,31)
	expect(g.overload_from(dwarf,40).get("armor")==2 and not g.overload_from(dwarf,41).has("armor"),"leaving the workshop")
	fresh(1)
	var regular = g.spawn(111,0,38)
	regular.ap = 2
	g.spawn(11,1,39)
	expect(play(52,38) and regular.salvo and g.act("hit",38,39) and not regular.salvo, "normal shot spends the spell")
	fresh(1)
	var gun = g.spawn(108,0,40)
	gun.ap = 1
	gun.over = {"splash":2}
	var primary = g.spawn(11,1,41)
	var secondary = g.spawn(11,1,42)
	var before = primary.hp
	var hits = g.simulate("hit",40,41,true)
	expect(not hits.is_empty() and gun.ap == 1 and primary.hp == before, "preview is pure")
	expect(g.act("hit",40,41,true) and primary.hp == before-3 and secondary.hp == before-2, "no implicit damage")
	g.act("end")
	g.act("end")
	expect(gun.exhaust and g.strikes(gun).is_empty(), "rest without bonus damage")
	fresh(1)
	gun = g.spawn(108,0,40)
	gun.ap = 1
	g.spawn(51,0,31)
	gun.salvo = 1
	primary = g.spawn(11,1,41)
	secondary = g.spawn(11,1,42)
	expect(g.act("hit",40,41,true) and primary.hp == before-5 and secondary.hp == before-2 and gun.armor == 2,"combine each source once")
	fresh(1)
	gun = g.spawn(108,0,40)
	gun.ap = 1
	gun.over = {"armor":3}
	primary = g.spawn(11,1,41)
	expect(g.act("hit",40,41,true) and gun.armor==3 and primary.hp==before-3, "protection only")
	fresh(1)
	var mech = g.spawn(109,0,40)
	mech.ap = 2
	g.spawn(51,0,31)
	g.spawn(11,1,41)
	var ally = g.spawn(111,0,39)
	ally.hp = 2
	expect(g.act("hit",40,41,true) and g.act("step",40,39) and ally.hp==4 and mech.armor==1,"repair after overload")
	fresh(1)
	var ram = g.spawn(111,0,40)
	ram.ap = 2
	g.spawn(51,0,31)
	var target = g.spawn(11,1,41)
	target.hp = 10
	expect(not g.act("hit",40,41,true,40),"cannot prepay with later armor")
	ram.armor = 2
	expect(g.act("hit",40,41,true,40) and target.hp==2 and ram.armor==2,"independent choices")
	fresh(1)
	g.obstacles = []
	ram = g.spawn(111,0,40)
	ram.armor = 2
	ram.ap = 2
	g.traps[41] = {"k":13, "s":1}
	g.spawn(11,1,42)
	expect(42 not in g.attack_approaches(ram,g.routes(ram),[],false,40) and ram.armor==2, "trap before payment")
	fresh(1)
	var bow = g.spawn(102,0,38)
	bow.ap=2
	g.spawn(51,0,29)
	g.spawn(11,1,39)
	expect(g.act("hit",38,39,true) and 38 not in g.targets(52,0) and 39 in g.strikes(bow),"salvo cannot refresh overload")
	fresh(7)
	g.spawn(118,0,40)
	g.spawn(118,0,42)
	for z in [39,41,31]:
		g.summon_phantom(z)
		g.units[z].birth -= 2
	g.units[31].hp = 1
	g.finish_turn()
	expect(41 in g.units and 31 in g.units and 39 not in g.units,"maximum retention and lower hp")
	fresh(7)
	expect(not play(119,38,[38]),"no duplicate landing")
	expect(play(119,38,[29,46]) and g.units[29].phantom and g.units[38].hp==2 and g.units[46].ap==0,"three spirits")
