extends SceneTree
const Battle = preload("res://src/core/battle.gd")
var checks = 0
var failed = 0


func check(ok, label):
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", label)


func cycles():
	for size in 3:
		var layouts = {}
		for starter in 2:
			for number in range(1,17):
				var g = Battle.new()
				var control = Battle.new()
				g.reset(0, 1, number, size, 0, [], false, [], [], starter)
				control.reset(0, 1, number, size, 1, [], false, [], [], starter)
				var forecast = []
				var previous = []
				for round_no in range(1,9):
					check(g.side == starter and g.turn == 2*round_no-1, "one update per round")
					if round_no < 3:
						check(g.grass.is_empty() and g.sprouts.is_empty(), "no opening grass")
					elif round_no % 2 == 1:
						forecast = g.sprouts.duplicate()
						layouts[hash(forecast)] = true
						check(forecast.size() == [6,4,2][size] and previous == g.grass, "forecast count")
						for z in forecast:
							check(g.inside(z) and z not in g.obstacles and (80-z) in forecast and z not in previous and int(z/9)!=4, "symmetric clear sides")
					else:
						check(g.grass == forecast and g.sprouts.is_empty(), "forecast became cover")
						check(g.forest_message == ("方境开始长草了" if round_no==4 else "草丛换位"),"growth or rotation")
						previous = g.grass.duplicate()
					var copy = g.preview_copy()
					for t in 2:
						check(g.act("end") and control.act("end") and copy.act("end"), "turn advances")
						check(g.grass == copy.grass and g.sprouts == copy.sprouts, "stable preview")
						check(g.players[g.side].hand == control.players[g.side].hand and g.players[g.side].pile == control.players[g.side].pile, "draw stream unchanged")
						if t == 0:
							check(g.forest_message == "" and g.grass == previous, "no second trigger")
		check(layouts.size() > 1, "seed variation")


func reposition(g, u, z):
	g.units.erase(u.z)
	u.z = z
	g.units[z] = u


func concealment():
	for side in 2:
		for race in 8:
			var g = Battle.new()
			g.reset(0, 1, 93, 1, 0, [], false, [race,race], [], side)
			for step in 4: g.act("end")
			var u = g.heroes[side]
			var enemy = g.heroes[1-side]
			var tile = g.sprouts[0]
			reposition(g,u,tile)
			check(not g.concealed(u), "buds do not conceal")
			g.act("end")
			g.act("end")
			check(g.concealed(u), "pre-positioned hero hides")
			g.grass = [29,51]
			reposition(g,u,29)
			reposition(g,enemy,32)
			var archer = g.spawn(5, 1-side, 31)
			archer.ap = 3
			check(g.concealed(u) and 29 not in g.strikes(archer), "hidden from direct attack")
			check(29 not in g.attack_approaches(archer,g.routes(archer),[]), "no auto approach bypass")
			var scout = g.spawn(4,1-side,39)
			check(g.concealed(u), "diagonal is not adjacent")
			reposition(g,scout,38)
			check(not g.concealed(u) and 29 in g.strikes(archer), "shared sight")
			var another = g.spawn(4,1-side,28)
			reposition(g,scout,39)
			check(not g.concealed(u), "second scout maintains sight")
			g.hit(another.z,100,true)
			check(g.concealed(u), "last scout removed")
			g.hit(29,1)
			check(g.concealed(u) and u.hp == g.health_cap-1, "damage alone does not reveal")
			u.w = 1
			u.dur = 10
			check(g.act("hit",29,31) and not g.concealed(u), "attack reveals")
			reposition(g,u,51)
			check(not g.concealed(u), "reentry cannot shorten exposure")
			g.act("end")
			check(not g.concealed(u), "opponent can retaliate")
			g.act("end")
			check(g.concealed(u), "own turn restores concealment")


func spells_and_ai():
	var g = Battle.new()
	g.reset(0,1,8,1,0,[],false,[6,0])
	var me = g.heroes[0]
	var victim = g.spawn(4,1,29)
	var other = g.spawn(4,1,38)
	g.grass = [29,51]
	g.players[0].energy = 10
	check(g.concealed(victim) and 29 not in g.targets(15,0) and 29 not in g.skill_targets(0), "no primary target")
	check(29 not in g.options_for(146,28,[]) and not g.choices_valid(168,28,[29]), "no secondary lock")
	check(29 in g.expansion_targets(103,0) and 29 not in g.expansion_targets(100,0), "tile vs unit")
	check(29 not in g.targets(21,1), "healthy ally cannot be healed")
	var hp = victim.hp
	check(g.act("skill",-1,other.z) and victim.hp == hp-2 and g.concealed(victim), "breath splashes without reveal")
	check(29 not in g.targets(21,1), "concealment does not extend healing range")
	reposition(g, g.heroes[1], 32)
	g.act("end")
	g.players[1].energy = 2
	check(29 in g.targets(21,1) and 29 in g.skill_targets(1), "card and hero can heal ally at range three")
	check(29 not in g.class_targets(53,0) and 29 not in g.expansion_targets(154,0), "class and expansion lock")
	check(g.nearest(28,1,1,"mark") == null, "automatic mark cannot lock on")
	var tower = g.spawn(11,0,28)
	g.grass.append(28)
	check(not g.concealed(tower) and g.concealed(victim), "structures neither hide nor scout")
	g.reset(0,1,9,1,0)
	check(g.grass.is_empty() and g.sprouts.is_empty(), "fresh battle")
	g.grass = [29,51]
	reposition(g,g.heroes[1],29)
	me = g.heroes[0]
	me.ap = 3
	g.players[0].hand.clear()
	var cmd = g.choose()
	check(cmd[0] == "walk" and Battle.dist(cmd[2],29)==1, "AI moves to reveal")
	check(g.act.callv(cmd) and not g.concealed(g.heroes[1]) and g.choose()[0]=="hit", "AI attacks after scouting")


func scout_retreat():
	var g = Battle.new()
	g.reset(0,1,41,1,0)
	g.grass = [29,51]
	g.spawn(4,1,29)
	var siege = g.spawn(32,0,30)
	siege.ap = 2
	var paths = g.routes(siege)
	check(29 not in g.attack_approaches(siege,paths,g.strikes(siege)), "retreat would break sight")
	g.spawn(4,0,38)
	check(29 in g.attack_approaches(siege,g.routes(siege),g.strikes(siege)), "another scout keeps sight")


func auto_lightning():
	var g = Battle.new()
	g.reset(0,1,41,1,0)
	g.grass = [29,51]
	g.spawn(167,0,31)
	var hidden = g.spawn(4,1,29)
	var hp = hidden.hp
	g.players[0].energy = 2
	g.end_effects()
	check(g.concealed(hidden) and hidden.hp == hp, "lightning cannot lock a hidden soldier")
	var seen = g.spawn(4,1,33)
	g.end_effects()
	check(hidden.hp == hp and seen.hp == hp-2, "lightning chooses a visible soldier")


func observation(side, race, z, leader):
	var g = Battle.new()
	g.reset(0,1,831,1,0,[],false,[race,race],[],side)
	g.obstacles=[]
	g.grass=[29,51]
	if leader:
		reposition(g,g.heroes[1-side],z)
	else:
		g.spawn(5,1-side,z)
	var me = g.heroes[side]
	me.ap=4
	g.players[side].energy=7
	var records=[g.routes(me),g.strikes(me),g.skill_targets(side),g.choose(-1)]
	for k in g.DB.LIST:
		if g.DB.allowed(k,race):
			records.append(g.targets(k,side))
	for depth in [0,1]:
		var job=g.Policy.new()
		job.start(g,depth)
		check(z not in job.g.units and z not in job.g.preview_copy(true).units,"unseen piece removed before search")
		var families = job.by_kind.duplicate(true)
		var steps = job.queue.duplicate(true)
		var scores = []
		for item in steps:
			scores.append(job.line(item[1],item[0]))
		var live=g.Policy.new()
		live.start(g,depth)
		var move = live.advance()
		check(move==g.choose(depth),"frame planner and simulation agree")
		records.append([families,scores,move,live.best_score,live.high])
	return records


func blind_walk():
	for s in 2:
		for race in 8:
			for leader in [false,true]:
				check(observation(s,race,29,leader)==observation(s,race,51,leader),"same public history, same paths, options and scores")
		var g=Battle.new()
		g.reset(0,1,515,1,0,[],false,[2,2],[],s)
		g.obstacles=[]
		g.grass=[29,51]
		var z = 29 if s==0 else 51
		var u = g.heroes[s]
		var victim = g.spawn(4,1-s,z)
		var archer = g.spawn(5,s,31 if s==0 else 49)
		archer.ap=2
		u.ap=3
		var paths = g.routes(u)
		var route = paths[z]
		check(g.hidden_at(z,s) and z not in g.strikes(archer),"before scouting")
		check(g.act("walk",u.z,z) and u.z==route[-2] and u.ap==4-route.size(),"stop in front and pay travelled distance")
		check(g.units[z]==victim and not g.hidden_at(z,s) and z in g.strikes(archer),"shared discovery")
		check(g.act("walk",u.z,37 if s==0 else 43) and g.hidden_at(z,s),"leaving hides again")
	for obstacle in [true,false]:
		var g=Battle.new()
		g.reset(0,1,51,0,0)
		g.obstacles=[28] if obstacle else []
		g.grass=[29,51]
		var flyer=g.spawn(7,0,27)
		flyer.ap=2
		if not obstacle: g.spawn(4,1,28)
		g.spawn(4,1,29)
		var before=g.units.duplicate(true)
		check(29 not in g.routes(flyer) and not g.act("walk",27,29) and g.units==before,"flight cannot stop on a blocker")
		flyer.ap=4
		check(g.act("walk",27,29) and flyer.z!=28 and flyer.z!=29 and g.dist(flyer.z,29)==1,"flight detours to empty scouting point")


func concealed_shadow():
	for z in [29,51]:
		var g=Battle.new()
		g.reset(0,1,117,1,0,[],false,[5,7])
		g.grass=[29,51]
		g.heroes[0].shadow=29
		g.heroes[0].shade_end=g.turn+1
		g.spawn(4,1,28)
		g.spawn(5,1,z)
		check(g.options_for(154,28,[]).is_empty() and not g.in_shadow(29,0),"shadow cannot probe cover")
		check(g.observed(0,true).options_for(154,28,[])==g.options_for(154,28,[]),"shadow search matches resolution")


func _initialize():
	concealed_shadow()
	blind_walk()
	scout_retreat()
	auto_lightning()
	cycles()
	concealment()
	spells_and_ai()
	print("FOREST_OK ", checks, " ERRORS ", failed)
	quit(int(failed > 0))
