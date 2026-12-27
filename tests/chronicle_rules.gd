extends SceneTree
const Game = preload("res://src/core/battle.gd")
const C = Game.Campaign
const Data = preload("res://data/chronicle.gd")
const PLAYS = [
	[["card",0,41],["card",0,40]],
	[["skill",-1,40],["card",0,40],["hit",40,41],["hit",40,41]],
	[["card",0,41],["skill",-1,41]],
	[["skill",-1,41],["hit",41,42]],
	[["card",0,38],["card",0,39],["hit",39,40]],
	[["card",0,31],["hit",40,42,true]],
	[["card",0,41,true],["skill",-1,41]],
	[["card",0,40],["hit",38,41]]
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
	g.set_objective(C.STORY,index)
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
	for i in C.RIDDLES.size():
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
			check(o.points[0]==0 and 80 not in o.marks,"counters isolated")
			if i == 0:
				for turn in 8:
					check(g.winner < 0 and g.act("end"),"four complete rounds")
				check(g.winner == 0 and not o.result.is_empty(),"guard wins alive")
			elif i == 4:
				if starter == 1: g.act("end")
				g.act("walk",37,38)
				g.act("end")
				check(g.heroes[0].hp==30 and g.heroes[0].z==38,"round one shelter")
				g.act("end")
				var exposed = g.preview_copy()
				check(exposed.act("end") and exposed.heroes[0].z==37 and exposed.heroes[0].hp==29,"east wind")
				check(g.act("skill",-1,37) and g.act("end") and g.heroes[0].z==38 and g.heroes[0].hp==29 and g.heroes[1].hp==28,"wall stops displacement and sends the wind back")
			elif i == 5:
				var stalled = g.preview_copy()
				for turn in 12: stalled.act("end")
				check(stalled.winner==1 and stalled.objective.points[0]==0,"energy alone cannot win")
				if starter == 1: g.act("end")
				for z in [38,29,39,31]:
					check(g.act("walk",g.heroes[0].z,z),["approach lamp",z])
					g.act("end")
					if g.winner<0: g.act("end")
				check(g.winner==0 and o.points[0]==3,"lights")
			else:
				for turn in o.limit*2:
					if g.winner<0: g.act("end")
				check(g.winner==1 and not o.result.is_empty(),["deadline",i,starter])
	for i in [0,2]:
		var g = story(i)
		var pawn = g.objective.present(g,g.objective.targets[0])
		g.hit(pawn.z,80,true)
		g.objective.observe(g)
		check(g.winner==1,"guard or cart lost")
	var a = story(1)
	for z in [29,51]:
		a.spawn(4,0,z)
		a.objective.observe(a)
	check(a.winner==0,"roll call")
	var b = story(2)
	check(b.act("walk",38,40) and b.act("end") and b.act("end") and b.act("walk",40,42) and b.winner==0,"escort")
	var hidden = story(2)
	check(hidden.act("walk",38,29),"cart leaves road")
	hidden.grass = [29,51]
	hidden.act("end")
	var blinded = hidden.observed(1,true).preview_copy(true)
	check(29 not in blinded.units and blinded.objective.targets == hidden.objective.targets,"concealed cargo has no location")
	check(blinded.act("walk",43,42) and blinded.winner==-1,"lost sight does not mean destruction")
	hidden.hit(29,20,true)
	hidden.objective.observe(hidden)
	check(hidden.winner==1 and hidden.objective.targets.is_empty(),"actual cart loss")
	var c = story(3)
	c.hit(32,5)
	check(c.heroes[0].hp==29 and c.units[31].proc,"door triggers on its own demon")
	c.hit(31,7)
	c.hit(49,7)
	c.objective.observe(c)
	check(c.winner==0,"doors")
	var mirrors = story(6)
	mirrors.spawn(4,0,31)
	mirrors.spawn(4,0,49)
	mirrors.objective.observe(mirrors)
	check(mirrors.winner<0,"two bodies do not give a reflection")
	mirrors = story(6)
	check(mirrors.act("walk",37,38) and mirrors.act("end") and mirrors.act("end"),"first step")
	check(mirrors.act("walk",38,30) and mirrors.act("end") and mirrors.act("end"),"past the column")
	check(mirrors.act("walk",30,31) and mirrors.act("skill",-1,49) and mirrors.winner==0,"story mirror leaves echo")
	var d = story(6)
	check(d.act("walk",37,38),"approach mirror")
	var fox = d.spawn(73,0,31)
	d.players[0].hand = [71]
	d.players[0].energy = 2
	check(d.act("card",0,31,false,49) and d.winner==0 and fox.shadow==31,"second reflection")
	var e = story(7)
	e.players[0].hand = [22,22]
	e.players[0].energy = 4
	e.heroes[0].ap = 2
	check(e.act("walk",37,39) and e.act("card",0,41) and e.objective.marks==[37] and e.winner<0,"pick up")
	check(e.act("end") and e.act("end") and e.act("card",0,39) and e.act("walk",39,37) and e.winner==0,"return")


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
			check(g.objective.points[starter]==2 and g.winner<0,"first two seals")
			g.act("end")
			g.act("end")
			check(g.winner==starter and g.heroes[1-starter].hp>0,"objective win")


func _init():
	check(C.PAGES.size()==8 and C.RIDDLES.size()==8 and Data.VOLUMES.size()==9,"eight volumes and preface")
	puzzles()
	scenarios()
	banners()
	print("CHRONICLE_OK ",checked," ERRORS ",errors)
	quit(int(errors>0))
