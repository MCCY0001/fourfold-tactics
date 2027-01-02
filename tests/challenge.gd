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


func protection():
	reset(1)
	var machine = g.spawn(50, 0, 38)
	var shop = g.spawn(51, 0, 29)
	var victim = g.spawn(4, 1, 39)
	machine.ap = 2
	cast(48, shop.z)
	check(shop.plate == 2 and machine.plate == 2, "plate covers adjacent soldiers")
	check(g.act("hit", 38, 39, true) and machine.armor == 2, "overload grants lasting armor")
	machine.shield = true
	var hp = machine.hp
	check(g.damage_after_defence(machine, 99) == 0 and machine.shield, "forecast spends nothing")
	g.hit(38, 99)
	check(machine.hp == hp and not machine.shield and machine.plate == 2 and machine.armor == 2, "block lethal")
	g.hit(38, 1)
	check(machine.plate == 1 and machine.armor == 2, "carry remainder, temporary first")
	g.act("end")
	check(machine.plate == 1, "temporary survives enemy turn")
	g.act("end")
	check(machine.plate == 0 and machine.armor == 2 and shop.plate == 0, "expire only temporary")
	g.hit(38, 1)
	check(machine.armor == 1 and machine.hp == hp, "lasting remainder")
	g.hit(38, 3)
	check(machine.armor == 0 and machine.hp == hp - 2, "only overflow hits health")
	victim.shield = true
	g.apply_curse(victim, 4)
	g.apply_curse(victim, 1)
	check(victim.curse_damage == 4, "stronger curse wins")
	g.act("end")
	check(g.act("hit", 39, 38) and not victim.shield and victim.curse < 0, "shield absorbs curse")
	reset(7)
	var unit = g.spawn(4, 1, 38)
	g.apply_curse(unit, 3)
	unit.armor = 1
	g.act("end")
	check(g.act("hit", 38, 37) and unit.hp == 5 and unit.curse_damage == 0, "variable recoil minus armor")
	g.apply_curse(g.heroes[0], 3)
	g.act("end")
	g.act("end")
	check(g.heroes[0].curse_damage == 0, "unused curse expires")
	reset(0)
	unit = g.spawn(67, 1, 38)
	unit.shield = true
	g.hit(38, 12)
	check(unit.rage == 0, "blocked damage does not trigger rage")
	g.hit(38, 1)
	check(unit.rage == 2, "actual loss triggers rage")
	var hero = g.heroes[1]
	hero.hp = 1
	hero.shield = true
	g.spawn(4, 1, 42)
	check(g.bomb_preview(15, hero.z).has(42), "shielded hero does not suppress splash")


func timings():
	reset(2)
	var acted = []
	var destroyed = []
	var ends = []
	g.first_action.connect(func(u): acted.append(u.id))
	g.unit_destroyed.connect(func(u): destroyed.append(u.id))
	g.turn_ending.connect(func(s): ends.append([s, g.turn, g.side]))
	var me = g.heroes[0]
	var a = g.spawn(4, 0, 28)
	var enemy = g.spawn(4, 1, 40)
	a.ap = 4
	check(not g.act("walk", 28, 40) and acted.is_empty(), "invalid move")
	g.simulate("walk", 28, 30)
	check(acted.is_empty() and a.acted_turn < 0, "preview does not act")
	check(g.act("walk", 28, 30) and acted == [a.id], "two steps one action")
	check(g.act("walk", 30, 39) and g.act("hit", 39, 40) and acted.size() == 1, "no repeat after move")
	check(g.act("skill", -1, 40, false, -1, true) and acted == [a.id, me.id], "skill is first action")
	g.finish_magic()
	check(acted.size() == 2, "spell contact is not a second action")
	g.act("end")
	check(ends == [[0, 1, 0]] and g.side == 1 and acted.size() == 2, "end before change of side")
	check(g.act("hit", 40, 39) and acted.back() == enemy.id, "attack first")
	g.act("end")
	check(g.act("hit", 39, 40) and acted.count(a.id) == 2, "new turn new opportunity")
	reset(5)
	acted.clear()
	var actor = g.spawn(4, 0, 38)
	actor.ap = 2
	cast(71, 38, false, 39)
	check(g.act("return", 39) and acted.is_empty(), "blink and return are not actions")
	g.offer_walk(actor)
	check(g.act("step", 38, 39) and acted.is_empty(), "extra move")
	g.push(actor, 38)
	check(actor.z == 40 and acted.is_empty(), "forced movement")
	check(g.act("walk", 40, 39) and acted == [actor.id], "first paid move still counts")
	destroyed.clear()
	var ghost = g.spawn(4, 0, 28)
	ghost.phantom = true
	g.hit(39, 99)
	check(destroyed == [actor.id], "unit destroyed")
	g.act("end")
	g.act("end")
	check(g.units.has(28), "phantom present until owner end")
	g.act("end")
	check(not g.units.has(28) and destroyed == [actor.id], "expiration is not destruction")


func _init():
	protection()
	timings()
	check(D.LIST.size() == 208 and D.PRESETS == 28, "catalogue")
	for s in 8:
		check(D.LIST.filter(func(k): return D.allowed(k, s)).size() == 82, "race")
	for j in D.PRESETS:
		var r = maxi(0, D.deck_race(j))
		var page = D.preset(j, r)
		check(D.compatible(page.counts, r), "preset")
		var saved = Profile.new().make_deck(page.name, page.counts)
		check(g.reset(20, j, 10, 1, 0, saved.counts, false, [r, r]), "copy")
		for b in 2:
			var cards = g.players[b].hand + g.players[b].pile
			for k in D.LIST:
				check(cards.count(k) == page.counts[k], "precise deck")
	for player in 8:
		for offset in 7:
			var race = (player+1+offset)%8
			var distribution = {}
			for roll in 100:
				var pair = D.setup(0,-1,0,player,offset,roll)
				check(pair[1] == race and (pair[0] < 4 or pair[0] in D.ROUTES[race]), "ai deck")
				distribution[pair[0]] = distribution.get(pair[0], 0)+1
			for idx in D.ROUTES[race]+[0,1,2,3]:
				check(distribution.get(idx,0) in ([5] if idx<4 else [40] if D.ROUTES[race].size()==2 else [26,27]), "weight")
	var rng = RandomNumberGenerator.new()
	rng.seed = 20261224
	var total = 0
	var picks = [0, 0, 0, 0, 0, 0, 0]
	for j in 10000:
		var h = j % 8
		var rolled = D.setup(0, -1, 0, h, rng.randi_range(0, 6), rng.randi_range(0, 99))
		var v = rolled[0]
		var enemy = rolled[1]
		check(h != enemy and D.compatible(D.preset(v, enemy).counts, enemy), "roll")
		picks[v if v < 4 else 4 + D.ROUTES[enemy].find(v)] += 1
		total += int(v >= 4)
	for j in 100:
		check(D.foe(4, j) == (D.ROUTES[4][int(j * D.ROUTES[4].size() / 80)] if j < 80 else int((j - 80) / 5)), "boundary")
		check(D.setup(0, 18, 0, 1, 3, j) == [18, 7], "duel keeps specified opponent")
		check(D.setup(1, 18, 0, 1, 3, j) == [D.foe(5,j), 5], "flags always rolls a fresh opponent")
		for idx in Match.Campaign.PAGES.size():
			var record = Match.Campaign.PAGES[idx]
			check(D.setup(2,18,idx,1,3,j)==[record.decks[1],record.cast[1]],"fixed cast and opposing deck")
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
		var h = g.heroes[0]
		h.hp = 20
		g.spawn(10, 0, 28).ap = 1
		var a = g.spawn(4, 0, 46)
		a.ap = 2
		a.hp = 3
		g.spawn(4, 1, 39)
		match k:
			23:
				a.ap=1
				a.spent=1
			24:g.units[28].hp-=1
			170:g.spawn(5,0,47)
			176:g.spawn(4,0,47)
			186:a.shield=true
			189:g.units[28].exhaust=true
			191:
				g.units[39].mark=g.turn
				g.spawn(4,1,40)
			196:g.spawn(60,0,38)
			202:
				h.used=2
				g.spawn(73,0,38)
			204:g.spawn(78,0,38)
		var targets = g.targets(k, 0)
		check(not targets.is_empty(), "no targets " + str(k))
		if targets.is_empty():
			continue
		var z = targets[0]
		var choice = g.blink_cells(g.units[z])[0] if k in [71, 75] else g.auto_choices(k,z) if g.required_picks(k,z) > 0 else -1
		var preview = g.simulate("card", 0, z, false, choice)
		check(p.energy == 10 and p.hand == [k], "preview mutation")
		check(
			g.act("card", 0, z, false, choice) and p.hand.is_empty() and p.energy == 10 - D.CARDS[k].c, "paid"
		)
		check(preview == g.events, ["preview vs resolution",k])
		if k not in D.SPELLS and k not in D.WEAPONS:
			check(g.units[z].k == k and g.units[z].ap == (D.CARDS[k].ap if k in [6,134,135,143,187] else 0), "sleep or charge")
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
	check(g.act("hit", 41, 40, true) and enemy.hp == -1, "push and altar")
	reset(0)
	var v = g.spawn(42, 0, 38)
	v.hp = 2
	cast(43, 38)
	check(v.shield and v.hp == 5, "shield")
	g.act("end")
	g.hit(38, 4)
	check(not v.shield and v.hp == 5 and not v.guard, "shield before formation")
	g.hit(38, 2)
	check(v.hp == 4 and v.guard, "formation still available")
	g.hit(38, 2)
	check(v.hp == 2, "only once")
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
	check(g.act("hit", 38, 39) and enemy.hp == -1 and 39 in g.steps, "rage breakthrough")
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
