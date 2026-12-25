extends SceneTree
const Match = preload("res://src/core/battle.gd")
var game = Match.new()
var total = 0


func check(v, msg):
	total += 1
	if not v:
		print("FAIL: ", msg)
		quit(1)
		assert(v, msg)


func check_starts():
	var crystal = game.DB.CRYSTAL
	var outcomes = []
	for i in 26:
		var forced = i if i < 2 else -1
		game.reset(0, 1, 53+i, 1, 0, [], false, [], [], forced, true)
		var first = game.first_side
		var second = 1-first
		var local = game.players[0]
		var old = game.players.duplicate(true)
		if forced < 0 and first not in outcomes:
			outcomes.append(first)
		check((forced < 0 or first == forced) and game.turn == 0 and game.drafting, "pre-deal")
		check(not game.act("end") and not game.act("card",0,37), "no play before selection")
		check(not game.confirm_opening([0,0]) and not game.confirm_opening([4]) and game.players == old, "bad redraw")
		var slots = [[2,0], [], range(local.hand.size())][i%3]
		check(game.confirm_opening(slots) and not game.confirm_opening([]), "redraw exactly once")
		check(game.turn == 1 and game.side == first and not game.drafting, "first action")
		for s in 2:
			var p = game.players[s]
			var full = old[s].hand + old[s].pile
			var dealt = p.hand + p.pile
			if s == second:
				full.append(crystal)
			full.sort()
			dealt.sort()
			check(full == dealt and p.hand.size() == (5 if s == second else 3), "conserve deck")
			check(p.energy == 1 and p.cap == 1 and p.pile.size() == (16 if s == second else 17), "one energy")
		slots.sort()
		for j in old[0].hand.size():
			var expected = old[0].pile[-1-slots.find(j)] if j in slots else old[0].hand[j]
			check(local.hand[j] == expected, "replace only selected cards from pile")
		game.act("end")
		var p2 = game.players[second]
		var hero = game.heroes[second]
		check(game.side == second and p2.hand[4] == crystal and p2.energy == 1, "second hand")
		p2.energy = 10
		check(not game.act("card",4,hero.z) and p2.hand.size() == 5, "no waste at cap")
		p2.energy = 1
		check(game.act("card",4,hero.z) and not game.act("card",4,hero.z) and p2.energy == 2, "spend crystal card once")
		game.act("end")
		check(game.players[first].hand.size() == 4 and game.players[first].energy == 2, "one draw on turn two")
		game.act("end")
		check(p2.energy == 2 and p2.cap == 2 and p2.hand.size() == 5, "temporary gain expires")
	check(outcomes.size() == 2, "either side can start")


func _init():
	check_starts()
	for quick in [false, true]:
		game.reset(0, 1, 1, 1, 0, [], quick)
		var troop = game.spawn(5, 0, 38)
		var tower = game.spawn(10, 1, 42)
		for turn in 22:
			var side = turn % 2
			var player = game.players[side]
			var round_no = 1 + turn / 2
			var hero = game.heroes[side]
			check(hero.hp == 30 and hero.ap == mini(3, round_no), "hero curve")
			check(player.energy == mini(10, round_no), "energy curve")
			check(player.pile.size() == 18 - side - round_no, "one draw after opening")
			if turn >= 2:
				check(troop.ap == game.C[5].ap and tower.ap == game.C[10].ap, "printed action points")
			game.act("end")
	game.reset(0, 1, 1)
	game.act("end")
	game.players[1].hand = [game.DB.CRYSTAL,4]
	check(game.choose() == ["card",0,44], "second unlocks a play")
	check(game.act.callv(game.choose()) and game.choose()[0] == "card", "crystal funds a card")
	var listed = []
	for tribe in game.DB.TRIBES:
		for k in game.DB.TRIBES[tribe]:
			check(k in game.DB.ARMY and not k in listed and game.DB.type_line(k) == "士兵 · " + tribe, "troop type")
			listed.append(k)
	check(listed.size() == game.DB.ARMY.size(), "all troops classified")
	for deck in 4:
		for seed_no in 25:
			game.reset(deck, 3 - deck, seed_no)
			var p = game.players[0]
			check(
				p.hand.size() == 3 and p.pile.size() == 17 and p.hand.any(func(k): return game.C[k].c <= 2),
				"opening"
			)
	game.reset(0, 1, 1)
	var h = game.heroes[0]
	var p = game.players[0]
	check(h.ap == 1 and p.energy == 1 and game.DB.CRYSTAL not in p.hand, "opening resources")
	check(game.players[1].hand.back() == game.DB.CRYSTAL and game.players[1].hand.size() == 5 and game.players[1].pile.size() == 16, "second")
	game.act("end")
	check(game.act("card",4,44) and not game.act("card",4,44) and game.players[1].energy == 2, "single crystal")
	game.act("end")
	check(p.round == 2 and p.energy == 2 and h.ap == 2 and p.hand.size() == 4, "second round")
	p.energy = 3 # movement + barracks fixture
	h.ap = 3
	p.hand = [9, 4, 0, 6]
	check(game.act("walk", 36, 38) and h.ap == 1 and p.energy == 3, "move")
	check(
		40 in game.targets(9, 0) and not game.act("card", 0, 41) and p.hand.size() == 4 and p.energy == 3,
		"preview"
	)
	check(game.act("card", 0, 40) and h.ap == 1 and p.energy == 0 and game.act("walk", 38, 37), "barracks")
	game.act("end")
	game.act("end")
	check(
		p.energy == 3 and h.ap == 3 and 41 in game.targets(4, 0) and 41 not in game.targets(9, 0), "support"
	)
	var barracks = game.units[40]
	game.units.erase(40)
	check(41 not in game.targets(4, 0), "destroy")
	game.units[40] = barracks
	check(game.act("card", 0, 41) and game.units[41].ap == 0 and not game.act("walk", 41, 42), "sleep")
	game.act("end")
	game.act("end")
	check(game.units[41].ap == 2 and game.act("card", 1, 39) and game.units[39].ap == 4, "charge")
	for w in 4:
		game.reset(0, 1, 4)
		var enemy = game.spawn(4, 1, 37)
		game.heroes[0].ap = 2
		game.players[0].hand = [w, 0]
		game.players[0].energy = 10
		check(game.act("card", 0, 36) and game.act("hit", 36, 37), "weapon")
		check(game.heroes[0].dur == [3, -1, 5, 0][w], "wear")
		if w == 2:
			check(game.act("hit", 36, 37), "twin")
		check(game.act("card", 0, 36) and not game.act("hit", 36, 37), "swap")
	game.reset(0, 1, 1)
	var u = game.spawn(6, 0, 10)
	game.spawn(11, 1, 19)
	check(20 not in game.routes(u) or game.routes(u)[20].size() > 1, "blocked corner")
	u.k = 7
	check(game.routes(u)[20].size() == 1 and 11 not in game.routes(u), "flight")
	game.reset(1, 0, 1)
	game.spawn(5, 0, 42).ap = 2
	game.heroes[1].hp = 2
	check(game.choose() == ["hit", 42, 44], "lethal")
	game.players[0].hand = []
	for actor in game.units.values():
		actor.ap = 0
	check(game.choose()[0] == "end", "pass")
	game.reset(1, 2, 1)
	game.heroes[0].hp = 1
	game.players[0].energy = 2
	game.spawn(4, 1, 38)
	game.players[0].hand = [4]
	check(game.choose() == ["card", 0, 37], "block")
	var action = game.choose()
	game.players[1].hand = [1, 2, 3]
	check(game.choose() == action, "hidden")
	game.reset(0, 1, 3)
	for j in 18:
		game.act("end")
	check(game.players[0].energy == 10 and game.players[0].hand.size() == 8, "cap")
	game.players[0].fatigue = 0
	game.heroes[0].hp = 25
	game.players[0].pile = []
	game.start_turn(0)
	check(game.heroes[0].hp == 24, "fatigue")
	game.reset(0, 1, 9)
	game.side = 1
	game.heroes[1].w = 0
	game.heroes[1].dur = 3
	game.heroes[1].ap = 1
	game.heroes[0].hp = 2
	game.units[41] = game.units[36]
	game.units.erase(36)
	game.heroes[0].z = 41
	game.players[1].energy = 4
	game.players[1].hand = [1]
	check(game.choose() == ["card", 0, 44], "switch to bow")
	check(game.act.callv(game.choose()) and game.act.callv(game.choose()) and game.winner == 1, "bow lethal")
	game.reset(1, 3, 77)
	game.heroes[1].hp = 1
	var caster = game.spawn(8, 0, 41)
	caster.ap = 2
	game.spawn(4, 1, 43)
	check(
		game.damage_preview(caster, 43) == {43: 3, 44: 1} and game.act("hit", 41, 43) and game.winner == 0,
		"splash"
	)
	var wins = [0, 0]
	var longest = 0
	var slow = 0
	for i in 32:
		game.reset(i % 4, int(i / 4) % 4, 101 + i)
		var steps = 0
		while game.winner < 0 and steps < 450:
			var start = Time.get_ticks_usec()
			var cmd = game.choose()
			slow = maxi(slow, Time.get_ticks_usec() - start)
			check(game.act.callv(cmd), "valid action")
			steps += 1
		check(game.winner >= 0 and not game.act("end"), "match over")
		longest = maxi(longest, steps)
		wins[game.winner] += 1
	print("PASS ", total, " checks; 32 games, wins=", wins, ", longest=", longest, ", max think (us)=", slow)
	quit()
