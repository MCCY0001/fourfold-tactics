extends SceneTree
var m


func _initialize():
	OS.set_environment("FJ_TEST", "1")
	call_deferred("go")


func go():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.quiet = true
	m.set_process(false)
	var outcomes = {}
	var total = 0
	var spells = {}
	for map in 4:
		for shape in 3:
			for alt in 2:
				var key = map * 6 + shape * 2 + alt
				for quick in [false, true]:
					m.haste = quick
					m.strategy = 0
					m.layout = shape
					m.profile.hero = (key * 3) % 8
					m.deck = 4 + m.profile.hero * 2 + alt
					m.opponent = 4 + ((key * 3 + 3) % 8) * 2 + 1 - alt
					m.start(732 + key, map)
					var i = 0
					while i < 550 and (m.g.winner < 0 or m.wait > .0):
						if m.g.side == 0 and m.wait <= 0. and m.g.winner < 0:
							m.command.callv(m.g.choose())
						for e in m.g.events:
							if e.has("k"):
								spells[e.k] = true
						m._process(maxf(.01, m.wait + .01))
						i += 1
						if i % 20 == 0:
							await process_frame
					if m.g.winner < 0 or not m.cues.is_empty():
						printerr("FAIL stalled ", key)
						quit(1)
						return
					var signature = [m.g.winner, m.g.players[0].round, m.g.players[1].round]
					for actor in m.g.units.values():
						signature.append([actor.z, actor.k, actor.w, actor.hp, actor.ap, actor.dur])
					if quick and outcomes[key] != signature:
						printerr("FAIL speed divergence ", key)
						quit(1)
						return
					outcomes[key] = signature
					total += 1
					await process_frame
	print(
		"PLAYBACK_OK ",
		total,
		" games, ",
		outcomes.size(),
		" matched pairs, ",
		spells.size(),
		" card ids, all 12 terrain and size combinations"
	)
	quit()
