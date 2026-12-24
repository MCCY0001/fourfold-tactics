extends SceneTree
const Match = preload("res://src/core/battle.gd")
const D = preload("res://data/cards.gd")
const Profile = preload("res://src/app/profile.gd")
var checks = 0
var bad = 0
var g = Match.new()


func check(ok, label):
	if not ok:
		print("FAIL ", label)
		bad += 1
	checks += 1


func reset(r = 6):
	g.reset(3, 2, 710, 1, 0, [], false, [r, (r + 1) % 8])
	g.players[0].energy = 10


func cast(k, z, plus = false, choice = -1):
	g.players[0].hand = [k]
	g.players[0].energy = 10
	check(g.act("card", 0, z, plus, choice), "play " + str(k))


func _init():
	check(D.LIST.size() == 88, "catalogue")
	for s in 8:
		check(D.LIST.filter(func(k): return D.allowed(k, s)).size() == 39, "race")
	for j in D.PRESETS:
		var r = maxi(0, int((j - 4) / 2))
		var page = D.preset(j, r)
		check(D.compatible(page.counts, r), "preset")
		var saved = Profile.new().make_deck(page.name, page.counts)
		check(g.reset(20, j, 10, 1, 0, saved.counts, false, [r, r]), "copy")
		for b in 2:
			var cards = g.players[b].hand + g.players[b].pile
			for k in D.LIST:
				check(cards.count(k) == page.counts[k], "precise deck")
	var rng = RandomNumberGenerator.new()
	rng.seed = 20261224
	var total = 0
	var picks = [0, 0, 0, 0, 0, 0]
	for j in 10000:
		var h = j % 8
		var rolled = D.setup(0, -1, 0, h, rng.randi_range(0, 6), rng.randi_range(0, 99))
		var v = rolled[0]
		var enemy = rolled[1]
		check(h != enemy and D.compatible(D.preset(v, enemy).counts, enemy), "roll")
		picks[v if v < 4 else 4 + v % 2] += 1
		total += int(v >= 4)
	for j in 100:
		check(D.foe(4, j) == (12 if j < 40 else 13 if j < 80 else int((j - 80) / 5)), "boundary")
		check(D.setup(1, 18, 0, 1, 3, j) == [18, 7], "override")
		for idx in 3:
			check(D.setup(2, 18, idx, 1, 3, j)[0] == [3, 1, 2][idx], "expedition")
	print("DRAW_10000 ", total, " ", picks)
	check(total >= 7800 and total <= 8200, "ratio")
	for k in D.LIST:
		var count = D.DECKS[3].counts.duplicate()
		for j in count.size():
			count[j] = 0
		for v in D.LIST:
			if v < 33 and v != k and count.reduce(func(a, b): return a + b, 0) < D.DECK_SIZE - D.cap(k):
				count[v] = 1
		count[k] = D.cap(k)
		check(D.valid(count), "cap legal")
		for v in D.LIST:
			if v != k and count[v]:
				count[v] -= 1
				break
		count[k] += 1
		check(not D.valid(count), "limit")
		reset(maxi(0, D.CARDS[k].race))
		var p = g.players[0]
		p.hand = [k]
		check(not g.act("card", 0, -1) and p.energy == 10 and p.hand == [k], "invalid " + str(k))
		if k < 41:
			continue
		var h = g.heroes[0]
		h.hp = 20
		g.spawn(10, 0, 28).ap = 1
		var a = g.spawn(4, 0, 46)
		a.ap = 2
		a.hp = 3
		g.spawn(4, 1, 39)
		var targets = g.targets(k, 0)
		check(not targets.is_empty(), "no targets " + str(k))
		if targets.is_empty():
			continue
		var z = targets[0]
		var choice = g.blink_cells(g.units[z])[0] if k in [71, 75] else -1
		var preview = g.simulate("card", 0, z, false, choice)
		check(p.energy == 10 and p.hand == [k], "preview mutation")
		check(
			g.act("card", 0, z, false, choice) and p.hand.is_empty() and p.energy == 10 - D.CARDS[k].c, "paid"
		)
		check(preview.size() == g.events.size(), "preview")
		if k not in D.SPELLS:
			check(g.units[z].k == k and g.units[z].ap == 0, "sleep")
	reset()
	var enemy = g.spawn(4, 1, 38)
	enemy.hp = 8
	cast(77, 39)
	cast(13, 39)
	g.players[0].hand = [79]
	var events = g.simulate("card", 0, 38)
	var dmg = 0
	for e in events:
		if e.t == "hit":
			dmg += e.dmg
	check(dmg == 5 and enemy.hp == 8, "preview")
	cast(79, 38)
	check(enemy.z == 39 and enemy.hp == 3 and enemy.slow == 1 and not 39 in g.traps, "ice trap")
	g.act("end")
	check(enemy.ap == 1, "slow")
	reset()
	enemy = g.spawn(4, 1, 38)
	g.spawn(11, 1, 39)
	cast(79, 38)
	check(enemy.z == 38 and enemy.hp == 5, "blocked")
	reset()
	cast(81, 38)
	enemy = g.spawn(4, 1, 40)
	g.spawn(82, 0, 41).ap = 2
	check(g.act("hit", 41, 40, true) and enemy.hp == 0, "push and altar")
	reset(0)
	var v = g.spawn(42, 0, 38)
	v.hp = 2
	cast(43, 38)
	check(v.shield and v.hp == 5, "shield")
	g.act("end")
	g.hit(38, 4)
	check(not v.shield and v.hp == 4, "formation")
	g.hit(38, 2)
	check(v.hp == 2, "once")
	reset(1)
	v = g.spawn(49, 0, 38)
	v.ap = 1
	enemy = g.spawn(4, 1, 39)
	check(g.act("hit", 38, 39, true) and enemy.hp == 3, "overload")
	g.act("end")
	g.act("end")
	check(g.strikes(v).is_empty(), "rest")
	reset(2)
	v = g.spawn(55, 0, 38)
	v.ap = 2
	enemy = g.spawn(4, 1, 39)
	cast(53, 39)
	check(g.act("hit", 38, 39) and enemy.hp == 3 and not g.steps.is_empty(), "mark")
	check(g.act("step", 38, 29) and v.used == 1 and v.ap == 1, "skate")
	reset(3)
	enemy = g.spawn(4, 1, 38)
	g.heroes[0].hp = 2
	g.players[0].hand = [59]
	check(not g.act("card", 0, 38, true) and g.heroes[0].hp == 2, "blood fail")
	g.heroes[0].hp = 6
	cast(64, 37, true)
	check(g.act("hit", 37, 38) and g.heroes[0].hp == 6, "drain")
	reset(4)
	v = g.spawn(67, 0, 38)
	v.ap = 2
	g.hit(38, 1)
	enemy = g.spawn(4, 1, 39)
	enemy.hp = 4
	cast(65, 38)
	check(g.act("hit", 38, 39) and enemy.hp == 0 and 39 in g.steps, "rage breakthrough")
	reset(5)
	enemy = g.spawn(4, 1, 38)
	cast(75, 37, false, 39)
	check(g.flank(g.heroes[0], enemy) and g.act("hit", 39, 38) and enemy.hp == 3, "pincer")
	reset(5)
	cast(71, 37, false, 39)
	g.spawn(11, 1, 37)
	check(not g.act("return", 39), "occupied shadow")
	reset(7)
	v = g.spawn(84, 0, 38)
	g.spawn(4, 0, 39)
	g.hit(39, 8)
	check(v.soul, "soul")
	v.soul = false
	enemy = g.spawn(4, 1, 39)
	cast(88, 39)
	check(g.act("step", -1, 28) and g.units[28].phantom, "ghost")
	g.hit(28, 3)
	check(not v.soul, "no recursion")
	g.act("end")
	check(g.act("hit", 39, 38) and enemy.hp == 3 and enemy.curse < 0, "curse")
	print("CHECKS ", checks, " ERRORS ", bad)
	quit(int(bad > 0))
