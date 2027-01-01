extends SceneTree
const Game = preload("res://src/core/battle.gd")
const C = Game.Campaign
const Data = preload("res://data/chronicle.gd")
const PLAYS = [
	[["skill",-1,40],["card",1,41],["card",1,41],["walk",37,38],["hit",38,40,true]],
	[["card",1,31,false,49],["hit",49,40],["skill",-1,40],["card",0,40],["hit",40,41],["hit",40,41],["hit",50,41]],
	[["card",0,40],["hit",39,40],["step",39,40],["hit",38,41],["card",0,41],["skill",-1,41]],
	[["card",1,31],["skill",-1,31],["card",0,31],["hit",31,40],["step",39,40],["hit",40,41]],
	[["card",3,31],["skill",-1,39],["hit",30,40],["card",2,39],["walk",39,40],["walk",38,39],["card",1,40],["hit",40,41]],
	[["skill",-1,30],["card",0,30],["card",0,31],["hit",31,40,true],["walk",39,40],["card",2,40],["hit",40,41,false,40]],
	[["hit",31,40],["hit",31,40],["hit",49,40],["card",0,40,true],["skill",-1,40],["card",0,39],["hit",39,40]],
	[["card",0,31],["hit",38,41],["card",0,41],["walk",48,49],["hit",49,41]]
]
var checked = 0
var errors = 0


func check(ok, label):
	checked += 1
	if not ok:
		print("FAIL ",label)
		errors += 1


func story(index,starter = 0):
	var g = Game.new()
	var p = C.PAGES[index]
	check(g.reset(p.decks[0],p.decks[1],778,1,p.realm,[],false,p.cast,[],starter,true),["story",index])
	var original = g.players[0].hand+g.players[0].pile
	g.set_objective(C.STORY,index)
	var dealt = g.players[0].hand+g.players[0].pile
	original.sort()
	dealt.sort()
	check(original==dealt and g.players[0].hand.slice(0,p.opening.size())==p.opening,["reserved cards",index])
	check(g.units.size()==p.units.size()+2,["distinct starting cells",index])
	check(g.confirm_opening([]),["deal",index])
	for z in g.units.keys()+g.objective.markers(g):
		check(g.inside(z) and z not in g.obstacles,["stage",index,z])
	return g


func fragment(i):
	var g = Game.new()
	var p = C.RIDDLES[i]
	check(g.reset(3,3,i+1,1,p.realm,[],false,p.cast,[],0,true),"puzzle")
	g.set_objective(C.PUZZLE,i)
	for z in g.units:
		check(g.inside(z) and z not in g.obstacles and g.units[z].z == z,["fragment",i,z])
	for k in p.hand:
		check(g.DB.allowed(k,p.cast[0]),["class",i,k])
	return g


func puzzles():
	var wounded = fragment(2)
	check(wounded.act("hit",39,40) and wounded.winner==1 and "狂怒" in wounded.objective.result,"orc punish")
	var detour = fragment(3)
	for cmd in [["skill",-1,31],["card",2,31],["step",31,32],["hit",32,41]]:
		check(detour.act.callv(cmd),"legal rush around the gate")
	check(detour.winner==1 and detour.heroes[1].hp<=0,"rush cannot bypass the fortress")
	var echo = fragment(7)
	check(echo.in_shadow(49,1) and echo.act("card",0,31) and echo.act("hit",38,41),"clear the escort")
	echo.hit(41,30,true)
	check(echo.winner==1 and "残影" in echo.objective.result,"fox has an escape")
	for i in C.RIDDLES.size():
		if C.RIDDLES[i].has("priority"):
			var shortcut = fragment(i)
			shortcut.hit(shortcut.heroes[1].z,80,true)
			check(shortcut.winner==1,"honour priority targets")
		for live in [true,false]:
			var g = fragment(i)
			for move in PLAYS[i]:
				var args = move.duplicate()
				while args.size() < 5:
					args.append(false if args.size()==3 else -1)
				args.append(live)
				check(g.act.callv(args),[i,args,g.last,g.units.keys()])
				if not g.pending_magic.is_empty():
					check(not g.act("end"),"no actions during contact")
					g.finish_magic()
			check(g.winner == 0,[i,live,g.last,g.heroes[1].hp])
		# Each action in the reference line matters, including free steps.
		for omit in PLAYS[i].size():
			var cut = fragment(i)
			for j in PLAYS[i].size():
				if j!=omit and not cut.act.callv(PLAYS[i][j]): break
			check(cut.winner!=0,["redundant action",i,omit])
		var end = fragment(i)
		check(end.act("end") and end.winner == 1 and end.side == 0,"one action window")
		check(end.reset(0,1,4,1,0,[],false,[0,1]) and end.objective == null and end.skill_access[0],"restore duel")


func scenarios():
	for starter in 2:
		for i in C.PAGES.size():
			var g = story(i,starter)
			var o = g.objective
			var clone = g.preview_copy()
			clone.objective.points[0] = 97
			clone.objective.marks.append(80)
			var tracked=o.targets.duplicate()
			clone.objective.targets.clear()
			check(o.points[0]==0 and 80 not in o.marks and o.targets==tracked,"counters isolated")
			clone.hit(clone.heroes[1].z,80,true)
			check(clone.winner==1 and clone.fallen_hero().s==1 and not clone.objective.result.is_empty(),"enemy lethal cannot skip "+o.rule)
			for turn in o.limit*2:
				check(g.winner<0 and g.act("end"),["no idle win or early timeout",i,turn])
			check(g.winner==1 and o.result=="错过期限",["deadline",i,starter])

	# A substitute on the bridge, or arriving without an adjacent ally, never counts.
	var a = story(0)
	a.act("walk",39,40)
	a.act("end")
	a.act("end")
	check(a.objective.points[0]==0,"shield alone")
	a.act("walk",38,39)
	a.act("end")
	var break_line = a.preview_copy()
	break_line.hit(39,30,true)
	break_line.act("end")
	check(break_line.objective.points[0]==0,"enemy broke formation")
	a.act("end")
	check(a.objective.points[0]==1 and a.winner<0,"hold once")
	a.act("end")
	a.act("end")
	check(a.winner<0 and a.objective.points[0]==2,"two holds are insufficient")
	a.act("end")
	a.act("end")
	check(a.winner==0,"hold three times")
	for i in [0,2]:
		var g = story(i)
		var pawn = g.objective.present(g,g.objective.targets[0])
		g.hit(pawn.z,80,true)
		g.objective.observe(g)
		check(g.winner==1,"guard or cart lost")

	var drums = story(1)
	for z in [29,51]:
		drums.hit(z,20,true)
		drums.spawn(133,0,z)
	check(not drums.objective.runner(drums,29) and drums.objective.runner(drums,51),"near and far")
	check(drums.act("walk",37,46) and drums.winner<0,"must hold to end")
	check(drums.act("end") and drums.winner==0,"two distant orcs")

	var b = story(2)
	var skip = b.preview_copy()
	skip.objective.points[0]=2
	check(skip.act("walk",38,40) and skip.act("end") and skip.act("end") and skip.act("walk",40,42) and skip.winner<0,"cannot skip northern checkpoint")
	for route in [[38,40],[40,31],[31,41],[41,42]]:
		check(b.act("walk",route[0],route[1]) and b.winner<0,["arrival alone",route])
		b.act("end")
		b.act("end")
	check(b.objective.marks==[42],"east bank is now active")
	b.spawn(11,1,40)
	b.players[0].energy = 7
	b.players[0].hand = [53,57,53]
	check(b.act("card",0,40) and b.act("card",0,40) and b.objective.points[0]==1,"spell consumed one mark")
	check(b.act("card",0,40) and b.objective.points[0]==1,"applying a mark does not count")
	check(b.act("skill",-1,40) and b.winner==0,"skill consumed second mark")
	var hidden = story(2)
	hidden.grass = [38]
	hidden.act("end")
	var blinded = hidden.observed(1,true).preview_copy(true)
	check(38 not in blinded.units and blinded.objective.targets == hidden.objective.targets,"concealed cargo has no location")
	check(blinded.act("walk",43,42) and blinded.winner==-1,"lost sight does not mean destruction")

	var c = story(3)
	c.hit(32,20,true)
	check(c.heroes[0].hp==12 and c.units[31].proc,"door triggers on its own demon")
	var wrong = c.preview_copy()
	wrong.hit(31,8)
	check(wrong.winner==1,"breaking an unsealed gate loses")
	check(c.act("card",1,46,true) and c.paid,"oath")
	c.hit(31,7)
	wrong = c.preview_copy()
	wrong.act("end")
	wrong.act("end")
	wrong.hit(49,8)
	check(wrong.winner==1,"old blood payment expires")
	c.hit(49,8)
	c.objective.observe(c)
	check(c.winner==0,"two gates under one oath")

	var wind = story(4)
	for z in [31,49]: wind.hit(z,30,true)
	wind.objective.observe(wind)
	check(wind.winner<0 and wind.act("walk",37,38),"towers alone")
	wind.act("end")
	wind.act("end")
	var exposed = wind.preview_copy()
	check(exposed.act("end") and exposed.heroes[0].z==37 and exposed.heroes[0].hp==wind.heroes[0].hp-1 and exposed.objective.points[0]==0,"exposed")
	check(wind.act("skill",-1,37) and wind.act("end") and wind.heroes[0].z==38 and wind.heroes[1].hp==28,"wall returns wind")
	check(37 not in wind.units,"first wall shattered")
	for i in 3: wind.act("end")
	var repeat = wind.preview_copy()
	check(repeat.act("skill",-1,37) and repeat.act("end") and repeat.objective.points[0]==1 and repeat.winner<0,"no second credit for same row")
	check(wind.act("walk",38,47) and wind.act("skill",-1,46) and wind.act("end"),"second row")
	check(wind.winner==0 and wind.objective.points[0]==2,"two gusts and two towers")

	var lamps = story(5)
	check(lamps.act("walk",38,29) and lamps.act("end") and lamps.objective.points[0]==0,"too little energy")
	lamps.act("end")
	lamps.spawn(111,1,30)
	check(not lamps.objective.can_light(lamps),"machine blocks light")
	lamps.hit(30,70,true)
	for z in lamps.objective.LIGHTS:
		if z!=29: lamps.spawn(165,0,z)
		check(lamps.objective.marks==[z] and lamps.act("end"),"one lamp per turn")
		if lamps.winner<0: lamps.act("end")
	check(lamps.winner==0,"light all three")

	var mirrors = story(6)
	for z in [31,49]:
		mirrors.hit(z,30,true)
		mirrors.spawn(73,0,z)
	mirrors.objective.observe(mirrors)
	check(mirrors.objective.first_mirror<0,"two bodies do not give a reflection")
	mirrors.units.erase(49)
	mirrors.units[31].shadow=49
	mirrors.units[31].shade_end=mirrors.turn
	mirrors.objective.observe(mirrors)
	mirrors.players[0].hand=[71]
	mirrors.players[0].energy=2
	check(mirrors.act("walk",37,38) and mirrors.act("card",0,31,false,49) and mirrors.winner<0,"same turn reversal")
	mirrors.act("end")
	mirrors.act("end")
	mirrors.units[49].shadow=31
	mirrors.units[49].shade_end=mirrors.turn
	mirrors.objective.observe(mirrors)
	check(mirrors.winner==0,"opposite sides on another turn")

	var e = story(7)
	e.players[0].hand = [22,22]
	e.players[0].energy = 4
	e.heroes[0].ap = 2
	check(e.act("walk",37,39) and e.act("card",0,41) and e.objective.marks==[41],"no phantom")
	e.summon_phantom(40)
	e.objective.observe(e)
	check(e.objective.marks==[37] and e.winner<0,"pick up")
	check(e.act("end") and e.act("end") and e.act("card",0,39) and e.act("walk",39,37),"return to landing")
	e.summon_phantom(28)
	e.objective.observe(e)
	check(e.winner<0,"return needs a second passenger")
	e.summon_phantom(46)
	e.objective.observe(e)
	check(e.winner==0,"return with both passengers")


func banners():
	for arena in 8:
		for starter in 2:
			var g = Game.new()
			g.reset(3,3,42,2,arena,[],true,[3,7],[],starter)
			g.set_objective(C.FLAGS,0)
			check(g.free_cell(31) and g.free_cell(49),"two legal posts")
			g.spawn(4,starter,31)
			g.spawn(4,starter,49)
			g.act("end")
			check(g.objective.points==[0,0] and g.objective.guards.size()==2,"one turn only primes flags")
			g.act("end")
			var ghost = g.preview_copy()
			ghost.act("end")
			check(g.objective.marks==[31,49] and g.objective.guards.size()==2,"isolated preview")
			g.act("end")
			check(g.objective.points[starter]==2 and g.winner<0,"first two seals")
			check(g.objective.marks==ghost.objective.marks and g.objective.marks.size()==2,"deterministic posts")
			for z in g.objective.marks:
				check(g.free_cell(z) and z not in [31,49] and z not in g.grass,"new post on clear tile")
				g.spawn(4,starter,z)
			g.act("end")
			g.act("end")
			g.act("end")
			g.act("end")
			check(g.winner==starter and g.heroes[1-starter].hp>0,"objective win")
	var g = Game.new()
	g.reset(3,3,42,2,0,[],true,[1,7],[],0)
	g.set_objective(C.FLAGS,0)
	g.obstacles=[]
	g.grass.clear()
	g.move_to(g.heroes[0],30,[30])
	g.players[0].energy=9
	check(31 not in g.targets(9,0) and 39 in g.targets(9,0) and 31 in g.targets(4,0),"no construction on flags")
	check(31 not in g.skill_targets(0) and 39 in g.skill_targets(0),"no wall on flag")
	var u=g.spawn(4,0,31)
	g.act("end")
	g.move_to(u,32,[32],true)
	g.move_to(u,31,[31],true)
	g.act("end")
	g.act("end")
	check(g.objective.points==[0,0] and 31 in g.objective.guards,"forced move resets occupation")
	g.hit(31,100,true)
	check(31 not in g.objective.guards,"death cancels occupation")
	g.move_to(g.heroes[0],31,[31])
	g.act("end")
	g.act("end")
	check(g.objective.points==[0,0],"replacement starts over")
	g.act("end")
	g.act("end")
	check(g.objective.points==[1,0] and 49 in g.objective.marks,"hero scores after two turns")
	var fresh=g.objective.marks.back()
	for z in 81:
		if g.free_cell(z) and z!=49 and z not in g.realm.cells:
			check(mini(g.dist(fresh,31),g.dist(fresh,g.heroes[1].z))>=mini(g.dist(z,31),g.dist(z,g.heroes[1].z)),"maximize nearest distance")
	g.objective.marks=[49]
	for z in 81:
		if g.free_cell(z) and z not in [19,49]:g.obstacles.append(z)
	g.objective.finish(g)
	check(g.objective.marks==[49],"wait when only isolated squares remain")
	g.obstacles.erase(30)
	g.objective.finish(g)
	check(g.objective.marks==[49,30],"restore missing flag once reachable")


func _init():
	check(C.PAGES.size()==8 and C.RIDDLES.size()==8 and Data.VOLUMES.size()==9,"eight volumes and preface")
	puzzles()
	scenarios()
	banners()
	print("CHRONICLE_OK ",checked," ERRORS ",errors)
	quit(int(errors>0))
