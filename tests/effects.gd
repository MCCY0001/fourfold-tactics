extends SceneTree
const Rules = preload("res://src/core/battle.gd")
const D = preload("res://data/cards.gd")
var g = Rules.new()
var n = 0


func ok(value, what):
	if not value:
		print("FAIL ", what)
		quit(1)
		assert(value, what)
	n += 1


func new_match():
	g.reset(3, 3, 736, 1)


func cast(k, z):
	g.players[0].hand = [k]
	g.players[0].energy = 10
	ok(g.act("card", 0, z) and g.players[0].energy == 10 - D.CARDS[k].c, "card " + str(k))


func _init():
	for deck in D.DECKS:
		ok(deck.counts.reduce(func(a, b): return a + b, 0) == D.DECK_SIZE, "deck size")
	for k in D.LIST:
		if k >= 41:
			continue
		new_match()
		if k >= 33:
			g.reset(0, 3, 736, 1, 0, [], false, [k - 33, 0])
			ok(k in g.players[0].pile + g.players[0].hand, "class preset")
		else:
			ok(D.DECKS.any(func(d): return d.counts[k] > 0), "available")
		var h = g.heroes[0]
		var z = 38
		if k in D.WEAPONS:
			z = h.z
		if k in [15, 16]:
			g.spawn(4, 1, z)
		if k == 21:
			h.hp = 19
			z = h.z
		if k == 23:
			ok(g.act("walk", 37, 38), "setup")
		if k == 24:
			g.spawn(9, 1, z)
		cast(k, z)
		if k in D.WEAPONS:
			ok(h.w == k, "equipped")
		if k in D.ARMY or k in D.BUILDINGS:
			ok(g.units[z].k == k, "deployed")
		match k:
			13, 14:
				var enemy = g.spawn(4, 1, 39)
				g.act("end")
				ok(
					(
						g.act("walk", 39, 38)
						and 38 not in g.traps
						and enemy.hp == 7 - D.CARDS[k].atk
						and enemy.ap == (1 if k == 13 else 0)
					),
					"trap"
				)
			15:
				ok(g.units[38].hp == 4, "blast")
			16:
				g.act("end")
				ok(g.units[38].ap == 0 and g.units[38].hp == 5, "cold")
			17:
				g.spawn(4, 1, 38)
				g.spawn(5, 1, 39)
				ok(g.act("hit", 37, 38) and g.units[39].hp == 1, "pierce")
			18:
				h.hp = 16
				g.spawn(4, 1, 38)
				ok(g.act("hit", 37, 38) and h.hp == 18, "heal")
			19:
				g.spawn(4, 1, 38)
				ok(g.act("hit", 37, 38) and g.units[38].slow == 1, "stun")
			20:
				var v = g.spawn(4, 1, 38)
				v.hp = 6
				ok(g.power(h, v) == 4, "execute")
			21:
				ok(h.hp == 24, "healing")
			22:
				ok(h.z == 38 and h.ap == 1, "flash")
			23:
				ok(h.ap == 1, "refresh")
			24:
				ok(g.units[38].hp == 2, "smash")
			25:
				h.hp = 16
				g.start_turn(0)
				ok(h.hp == 18, "spring")
			26:
				ok(g.power(h, g.heroes[1]) == 2, "forge")
			27:
				g.start_turn(0)
				ok(g.players[0].cap == 4 and g.players[0].energy == 4, "mine")
			28:
				g.spawn(4, 1, 39)
				g.start_turn(0)
				ok(g.act("hit", 38, 39) and g.units[39].slow == 1, "frost")
			29:
				var enemy = g.spawn(4, 1, 39)
				g.start_turn(0)
				ok(enemy.hp == 5, "totem")
			30:
				g.units[38].hp = 3
				ok(g.power(g.units[38], g.heroes[1]) == 5, "rage")
			31:
				ok(g.power(g.units[38], g.heroes[1]) == 4, "banner")
			32:
				g.spawn(4, 1, 39)
				var target = g.spawn(11, 1, 40)
				g.start_turn(0)
				ok(39 not in g.strikes(g.units[38]) and g.power(g.units[38], target) == 6, "siege")
	print("EFFECTS_OK ", n)
	quit()
