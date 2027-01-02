extends SceneTree
const D = preload("res://data/cards.gd")
const Store = preload("res://src/app/profile.gd")
var count = 0
var errors = 0


func check(v, text):
	count += 1
	if not v:
		printerr("FAIL ", text)
		errors += 1


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("verify")


func verify():
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	var path = "user://test-migration-" + str(Time.get_ticks_usec()) + ".cfg"
	var renamed = path + ".new-name"
	check(Store.CURRENT.ends_with("fourfold-tactics-v4.cfg"), "renamed profile")
	check(Store.profile_source(renamed,[path]) == renamed, "fresh install")
	var history=Store.Run.fresh()
	var road=Store.Path.write(history,0)
	var sid=Store.Path.create(road,"方阵")
	var previous=D.DECKS[0].counts.slice(0,169)
	var style=road.styles[sid]
	style.modern=false
	style.last=previous.duplicate()
	style.versions.append(Store.Path.version("旧牌",previous))
	road.crowns.append(Store.Path.version("冠军",previous))
	var config=ConfigFile.new()
	config.set_value("storage","slots",169)
	config.set_value("storage","version",4)
	config.set_value("chronicle","pilgrimage",history)
	var updated=Store.new()
	updated.path=path
	updated.read_chronicle(config)
	check(not updated.blocked and Store.Path.valid(updated.saga),"collection expanded before validation")
	check(updated.saga.roads.has(0) and updated.saga.roads[0].styles[sid].last==D.DECKS[0].counts,"retain previous hero deck")
	check(updated.save(m),"write current collection")
	var again=Store.new()
	again.path=path
	again.read_data(m)
	check(not again.blocked and again.saga==updated.saga,"reload current collection")
	var truncated_history=history.duplicate(true)
	truncated_history.roads[0].styles[sid].last.resize(168)
	config.set_value("chronicle","pilgrimage",truncated_history)
	again.read_chronicle(config)
	check(again.blocked,"invalid history still guarded")
	for dim in [33, 41]:
		var old = ConfigFile.new()
		var saved = []
		for i in 15:
			var cards = D.DECKS[i % 4].counts if dim == 33 else D.preset(i % 4, 6).counts
			var old_counts = cards.slice(0, dim)
			for j in 5:
				old_counts[old_counts.find(1)] = 0
			saved.append({"name": "旧牌" + str(i), "counts": old_counts})
		old.set_value("storage", "decks", saved)
		old.set_value("storage", "selected", 18)
		old.set_value("heroes", "active", 6)
		old.set_value("heroes", "outfits", [2, 0, 1, 2, 2, 1, 2, 1])
		old.set_value("settings", "volume", 53)
		old.set_value("settings", "previous", 7 if dim == 33 else 88)
		old.set_value("settings", "effects", false)
		old.save(path)
		var p = Store.new()
		p.path = path
		p.read_data(m)
		check(m.deck == D.PRESETS + 14 and p.decks.size() == 15 and p.get_deck(m.deck).name == "旧牌14", "selection")
		check(p.hero == 6 and p.outfits[6] == 2 and p.volume == 53 and not m.animals, "cosmetics")
		check(m.previous == (7 if dim == 33 else -1), "eighth realm or invalid fallback")
		check(p.save(m), "save")
		check(Store.profile_source(renamed,[path]) == path, "existing v4 fallback")
		check(Store.profile_source(path,[renamed]) == path, "new name first")
		var q = Store.new()
		q.path = path
		q.read_data(m)
		for i in 15:
			check(
				q.decks[i].name == saved[i].name and D.valid(q.decks[i].counts) and range(dim).all(func(k): return q.decks[i].counts[k] >= saved[i].counts[k]),
				"counts"
			)
		check(
			q.hero == 6 and q.outfits[6] == 2 and q.volume == 53 and not m.animals and m.deck == D.PRESETS + 14, "reload"
		)
	# v3 raw selection 20 means the first saved deck, even after preset 20 ships.
	for width in [89, 105, 121, 137, 153, 169]:
		if width > D.CARDS.size():
			continue
		var data = ConfigFile.new()
		var saved = []
		for j in Store.LIMIT:
			saved.append({"name":"备份%d" % j, "counts":D.DECKS[j%4].counts.slice(0, width)})
		data.set_value("storage","decks",saved)
		data.set_value("storage","slots",width)
		data.set_value("storage","version",3 if width==89 else 4)
		data.set_value("storage","custom",true)
		for j in [0,14]:
			data.set_value("storage","selected",j+20 if width==89 else j)
			data.save(path)
			for repeat in 2:
				var fresh = Store.new()
				fresh.path = path
				fresh.read_data(m)
				check(not fresh.blocked and m.deck == D.PRESETS+j, "selected custom")
				check(fresh.get_deck(m.deck).counts == D.DECKS[j%4].counts, "retained recipe")
				check(fresh.save(m), "round trip %d" % width)
	var corrupt = ConfigFile.new()
	corrupt.set_value("storage", "decks", [{"name": "异常", "counts": [1, 2]}])
	corrupt.save(path)
	var broken = Store.new()
	broken.path = path
	broken.read_data(m)
	check(broken.blocked and not broken.save(m), "damaged")
	DirAccess.remove_absolute(path)
	m.profile = Store.new()
	m.profile.volatile_mode = false
	m.profile.path = path
	for i in D.PRESETS:
		m.profile.hero = maxi(0, D.deck_race(i))
		m.deck = i
		m.hud.edit_deck(i, true)
		check(m.hud.draft.size() == D.DECK_SIZE, "copied")
		var removed = m.hud.draft.pop_back()
		for k in D.LIST:
			if k != removed and D.allowed(k, m.profile.hero) and m.hud.draft.count(k) < D.cap(k):
				m.hud.draft.append(k)
				break
		m.hud.persist()
		check(m.deck == D.PRESETS, "saved custom")
		m.profile = Store.new()
		m.profile.path = path
		m.profile.read_data(m)
		check(m.deck == D.PRESETS and m.profile.decks.size() == 1, "reloaded")
		m.start(i + 10, 0)
		var cards = m.g.players[0].hand + m.g.players[0].pile
		for k in D.LIST:
			check(m.hud.draft.count(k) == cards.count(k), "cards")
		m.lobby()
		m.profile.decks.clear()
		await process_frame
	DirAccess.remove_absolute(path)
	var models = {}
	for k in D.BUILDINGS + D.ARMY:
		if k < 41:
			continue
		var obj = m.model.actor({"k": k, "s": 0})
		var data = obj.multimesh
		# The headless rendering server discards GPU buffer writes. Check the source transforms too.
		m.model.faction_piece(k)
		var parts = m.model.cubes
		check(data.instance_count > 6 and data.instance_count == parts.size(), "geometry " + str(k))
		if k in D.ARMY:
			# The animation proxy is hidden. Check the visible rig, including its held gear.
			var signature = []
			for joint in obj.get_meta("sculpt").joints.values():
				for part in joint.get_children():
					signature.append(part.mesh.get_rid())
			models[hash(signature)] = 1
		else:
			models[hash(parts)] = 1
		m.model.cubes = []
		obj.free()
	print("UNIQUE MODELS ", models.size())
	check(models.size() == D.ARMY.size()+D.BUILDINGS.size()-16, "model variation")
	print("UPGRADE ", count, " ERRORS ", errors)
	quit(int(errors > 0))
