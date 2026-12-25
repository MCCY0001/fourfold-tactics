extends "res://tests/cards_neutral.gd"


func cases():
	check_batch(105)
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
