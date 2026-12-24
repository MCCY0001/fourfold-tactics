extends SceneTree
const Game = preload("res://src/core/battle.gd")
const D = preload("res://data/cards.gd")


func _init():
	var data = []
	for k in D.LIST:
		var counts = []
		for j in D.PRESETS:
			counts.append(D.preset(j, maxi(0, D.CARDS[k].race)).counts[k])
		data.append([k, D.category(k), D.CARDS[k], D.info(k), D.TIPS[k], counts])
	print("CARDS_JSON ", JSON.stringify(data))
	for mode in 3:
		var turns = []
		var contacts = []
		var steps = []
		var wins = 0
		var tired = 0
		var uses = {}
		var first_stuck = 0
		for i in 128:
			var g = Game.new()
			g.reset(
				i % 4,
				int(i / 4) % 4,
				329 + i,
				mode,
				int(i / 16) % 4,
				[],
				false,
				[
					(int(i / 16) + i % 4 * 3 + int(i / 4) % 4) % 8,
					(int(i / 16) * 3 + i % 4 + int(i / 4) % 4 * 2) % 8
				],
				[0, 0]
			)
			var contact = 0
			var count = 0
			while g.winner < 0 and count < 600:
				var a = g.choose()
				if a[0] == "card":
					var k = g.players[g.side].hand[a[1]]
					uses[k] = 1 + uses.get(k, 0)
				var ok = g.act.callv(a)
				if not ok:
					print("BAD ", a)
					quit(1)
					return
				for event in g.events:
					if event.t == "hit" and not contact:
						contact = g.players[0].round
				count += 1
			if g.winner < 0:
				print("TIMEOUT ", mode, i)
				quit(1)
				return
			turns.append(g.players[0].round)
			contacts.append(contact)
			steps.append(count)
			wins += int(g.winner == 0)
			tired += int("疲劳" in g.last)
		turns.sort()
		contacts.sort()
		steps.sort()
		print(
			"BOARD ",
			Game.SIZES[mode],
			" n=128 medianRound=",
			0.5 * (turns[63] + turns[64]),
			" firstDamage=",
			0.5 * (contacts[63] + contacts[64]),
			" medianActions=",
			0.5 * (steps[63] + steps[64]),
			" p1Wins=",
			wins,
			" fatigue=",
			tired,
			" types=",
			uses.size()
		)
	quit()
