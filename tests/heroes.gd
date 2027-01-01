extends SceneTree
const Game = preload("res://src/core/battle.gd")
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
var g = Game.new()
var n = 0


func expect(v, s):
	if not v:
		printerr("FAIL ", s)
		quit(1)
		assert(v, s)
	n += 1


func _init():
	print("HERO_DATA ", JSON.stringify([H.ALL, H.ARMS, H.LOOKS]))
	for i in 8:
		g.reset(0, 1, i + 1, 1, 0, [], false, [i, 7 - i], [2, 1])
		var h = g.heroes[0]
		expect(h.race == i and h.look == 2, "identity")
		var p = g.players[0]
		expect(not g.act("skill", -1, 37) and p.energy == 1, "skill costs two crystals")
		p.energy = 2
		h.hp = 14
		var v = g.spawn(4, 1, 38)
		var a = g.spawn(4, 1, 39)
		var target = [37, 28, 38, 38, 37, 28, 38, 38][i]
		expect(not g.act("skill", -1, 44) and p.energy == 2, "invalid")
		expect(g.act("skill", -1, target) and p.energy == 0 and h.ap == 1, "cast")
		match i:
			0:
				expect(h.hp == 18, "heal")
			1:
				expect(g.units[28].k == 11, "wall")
			2:
				expect(v.hp == 5, "arrow")
			3:
				expect(h.hp == 12 and v.hp == 3, "blood")
			4:
				expect(h.bonus == 3, "shout")
			5:
				expect(h.z == 28, "blink")
			6:
				expect(v.hp == 5 and a.hp == 5, "breath")
			7:
				expect(v.hp == 6 and v.slow == 2, "shade")
		p.energy = 10
		expect(not g.act("skill", -1, target), "cooldown")
		var special = H.BASE + i
		expect(h.w == -1 and not g.act("relic", special, h.z), "no granted weapon")
		p.hand = [H.BASE + (i + 1) % 8]
		expect(
			(
				g.targets(p.hand[0], 0).is_empty()
				and not g.act("card", 0, h.z)
				and p.energy == 10
				and p.hand.size() == 1
			),
			"wrong lineage"
		)
		p.hand = [special, special]
		p.energy = 2
		expect(not g.act("card", 0, h.z) and p.hand.size() == 2, "not enough energy")
		p.energy = 10
		expect(
			(
				g.act("card", 0, h.z)
				and h.w == special
				and p.hand == [special]
				and p.energy == 10 - D.CARDS[special].c
			),
			"equip from hand"
		)
		expect(g.act("card", 0, h.z) and p.hand.is_empty() and not g.act("card", 0, h.z), "second copy")
		g.start_turn(0)
		expect(g.skill_targets(0).is_empty(), "next turn")
		g.start_turn(0)
		expect(not g.skill_targets(0).is_empty(), "available after one turn")
		g.reset(0, 1, 71, 1, 0, [], false, [i, 7 - i], [0, 2])
		h = g.heroes[0]
		h.hp = 11
		h.ap = 2
		g.players[0].energy = 8
		g.players[0].hand = [33 + i]
		expect(g.act("card", 0, h.z), "play class weapon")
		v = g.spawn(11 if i == 4 else 4, 1, 38)
		var helper = g.spawn(9 if i == 1 else 4, 0, 28)
		helper.hp = 1
		var other = g.spawn(4, 1, 39)
		expect(g.act("hit", 37, 38), "hit")
		match i:
			0:
				expect(v.hp == 1, "lion")
			1:
				expect(helper.hp == 3, "smith")
			2:
				expect(g.weapon(h).r == 4, "bow")
			3:
				expect(v.hp == 0, "inferno")
			4:
				expect(v.hp == 0, "siege")
			5:
				expect(h.hp == 12 and g.act("hit", 37, 38), "twins")
			6:
				expect(v.slow == 1, "ice")
			7:
				expect(other.hp == 6, "splash")
	for i in [0, 4]:
		g.reset(0, 1, 26, 1, 0, [], false, [i, 3], [0, 0])
		g.heroes[0].ap = 1
		g.players[0].hand = []
		g.players[0].energy = 2
		var v = g.heroes[1]
		g.units.erase(v.z)
		v.z = 38
		v.hp = 3 if i==0 else 4
		g.units[v.z] = v
		if i == 0:
			g.players[0].energy = 3
			g.players[0].hand = [33]
		expect(
			g.act.callv(g.choose()) and g.act.callv(g.choose()) and g.winner == 0,
			"weapon card or shout lethal"
		)
	g.reset(0, 1, 77, 1, 0, [], false, [6, 2])
	g.players[0].energy = 2
	g.units.erase(43)
	g.heroes[1].z = 39
	g.heroes[1].hp = 2
	g.units[39] = g.heroes[1]
	var other = g.spawn(4, 1, 40)
	expect(g.act("skill", -1, 39) and g.winner == 0 and other.hp == 5, "finish splash")
	for i in 8:
		var special = H.BASE + i
		var opened = 0
		for j in 24:
			g.reset(0, 3, 700 + j, 1, 0, [], false, [i, (i + 1) % 8])
			var p = g.players[0]
			var all_cards = p.pile + p.hand
			expect(
				(
					g.heroes[0].w == -1
					and all_cards.size() == D.DECK_SIZE
					and p.hand.size() == 3
					and all_cards.count(special) == 1
				),
				"exact preset"
			)
			expect(
				g.players[1].hand.count(D.CRYSTAL) == 1 and (g.players[1].pile + g.players[1].hand).all(
					func(k): return k < H.BASE or k == D.CRYSTAL), "only generated card is the crystal"
			)
			if special in p.hand:
				opened += 1
		expect(opened > 0 and opened < 24, "random opening")
		var own = D.preset(0, i).counts.duplicate()
		var profile = preload("res://src/app/profile.gd").new()
		expect(profile.valid(own) and D.compatible(own, i), "valid class deck")
		expect(not g.reset(4, 1, 812, 1, 0, own, false, [(i + 1) % 8, 0]), "incompatible deck")
		own[1] -= 1
		own[H.BASE + (i + 1) % 8] = 1
		expect(not profile.valid(own), "mixed classes")
	var matches = 0
	var skills = 0
	var equips = 0
	for i in 128:
		g.reset(
			i % 4,
			int(i / 4) % 4,
			i + 903,
			i % 3,
			int(i / 3) % 4,
			[],
			i >= 64,
			[i % 8, int(i / 8) % 8],
			[0, 1]
		)
		for j in 450:
			if g.winner >= 0:
				break
			var a = g.choose()
			if a[0] == "skill":
				skills += 1
			if a[0] == "card" and g.players[g.side].hand[a[1]] >= H.BASE and g.players[g.side].hand[a[1]] != D.CRYSTAL:
				equips += 1
			if not g.act.callv(a):
				printerr("Invalid AI action ", a, " game ", i)
				quit(1)
				return
		expect(g.winner != -1, "completed")
		matches += 1
	print("HERO_OK ", n, " matches ", matches, " skills ", skills, " class_cards ", equips)
	quit()
