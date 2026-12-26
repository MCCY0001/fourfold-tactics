extends SceneTree
const Battle = preload("res://src/core/battle.gd")
const D = preload("res://data/cards.gd")
var g = Battle.new()
var own
var them
var team
var depth
var checks = 0
var errors = 0
var context = ""


func check(test, label):
	checks += 1
	if not test:
		errors += 1
		printerr("FAIL ",context," ",team," ",depth," ",label)


func at(n):
	return 80-n if team else n


func reset(r, hand = [], energy = 0, skills = false):
	var races = [r,0] if not team else [0,r]
	g.reset(1,1,993,0,0,[],false,races,[],team)
	g.talents = skills
	g.obstacles = []
	own = g.heroes[team]
	them = g.heroes[1-team]
	own.ap = 0
	g.players[team].hand = hand.duplicate()
	g.players[team].energy = energy


func put(k, z, ap = 0, enemy = false):
	var u = g.spawn(k,1-team if enemy else team,at(z))
	u.ap = ap
	if ap: u.birth = g.turn-2
	return u


func relocate(u,z):
	g.units.erase(u.z)
	u.z = at(z)
	g.units[u.z] = u


func choose():
	var before = hash([g.units,g.players,g.traps,g.steps,g.side,g.events,g.rng.state,g.ice])
	var cmd = g.choose(depth)
	check(before==hash([g.units,g.players,g.traps,g.steps,g.side,g.events,g.rng.state,g.ice]),"pure")
	var shadow = g.preview_copy()
	shadow.rng.seed = 1328
	shadow.players[1-team].hand.fill(0)
	shadow.players[team].pile.reverse()
	shadow.players[1-team].pile.reverse()
	check(shadow.choose(depth)==cmd,"hidden cards")
	var sliced = g.Policy.new()
	sliced.start(g,depth)
	sliced.advance(0)
	check(sliced.advance()==cmd,"slicing")
	check(g.ai_stats.nodes<=(256 if depth else 64),"budget")
	return cmd


func play():
	var cmd = choose()
	check(g.act.callv(cmd),["illegal",cmd])
	return cmd


func heroes():
	for r in 8:
		context = "skill"+str(r)
		reset(r,[],2,true)
		relocate(them,38)
		match r:
			0: own.hp=5
			1:
				own.hp=1
			2,3,6: them.hp=2
			4:
				relocate(them,37)
				them.hp=4
				own.ap=1
			5:
				own.ap=1
				them.hp=1
			7:
				own.hp=1
				relocate(them,44)
				put(4,38,0,true)
		var cmd = play()
		check(cmd[0]=="skill",cmd)
		if r in [4,5] and g.winner<0: play()
		if r in [2,3,4,5,6]: check(g.winner==team,"finish")
		reset(r,[],2,true)
		if r==5: relocate(them,37)
		check(choose()[0]=="end","conserve")


func _init():
	for s in 2:
		team = s
		for d in 2:
			depth = d
			heroes()
			routes()
	print("DECISIONS_OK ",checks," checks, ERRORS ",errors)
	quit(int(errors>0))


func routes():
	pass
