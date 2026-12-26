extends SceneTree
var m
var reference
var divergence = 0


func advance_reference(cmd):
	if not reference.act.callv(cmd):
		divergence += 1


func check_settled():
	var live = m.g
	if live.pending_magic.is_empty() and not live.pending_fatigue:
		if live.realm.state()!=reference.realm.state():
			printerr("FAIL realm state mismatch at turn ",live.turn)
			divergence += 1
		for name in ["players","units","heroes","traps","ice","steps","winner","turn","side","serial","fallen","paid","drained","human_moved","grass","sprouts","forest_message"]:
			if live.get(name)!=reference.get(name):
				if not divergence: printerr("FAIL staged mismatch ",name, " turn ",live.turn)
				divergence += 1
				break


func _initialize():
	OS.set_environment("FJ_TEST", "1")
	call_deferred("go")


func go():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.quiet = true
	m.executed.connect(advance_reference)
	m.set_process(false)
	var outcomes = {}
	var total = 0
	var spells = {}
	for map in m.g.THEMES.size():
		for shape in 3:
			for alt in 2:
				var key = map * 6 + shape * 2 + alt
				for quick in [false, true]:
					m.haste = quick
					m.strategy = 0
					m.layout = shape
					m.profile.hero = (key * 3) % 8
					m.profile.trial_routes = map>=4 or (map==0 and alt==1)
					m.deck = m.DB.ROUTES[m.profile.hero][(map+alt)%3]
					m.opponent = m.DB.ROUTES[(key*3+3)%8][(map+1-alt)%3]
					m.start(732 + key, map)
					reference = m.g.preview_copy()
					reference.rng.state = m.g.rng.state
					var i = 0
					while i < 550 and (m.g.winner < 0 or m.wait > .0):
						if m.g.side == 0 and m.wait <= 0. and m.g.winner < 0:
							m.command.callv(m.g.choose())
						for e in m.g.events:
							if e.has("k"):
								spells[e.k] = true
						m._process(maxf(.01, m.wait + .01))
						check_settled()
						i += 1
						if i % 20 == 0:
							await process_frame
					if divergence or m.ai_failures or m.g.winner < 0 or not m.cues.is_empty():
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
		" card ids, all 24 terrain and size combinations"
	)
	quit()
