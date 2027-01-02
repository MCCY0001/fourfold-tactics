extends SceneTree
var m
var n = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("play")


func expect(value, label):
	if not value:
		printerr("FAIL ", label)
		quit(1)
		assert(value, label)
	n += 1


func press(id):
	m.hud.buttons = {id: Rect2(0, 0, 10, 10)}
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = Vector2(2, 2)
	m._input(event)


func key(k):
	var event = InputEventKey.new()
	event.keycode = k
	event.pressed = true
	m._input(event)


func select_at(z):
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = m.board_c[z]
	m._input(event)


func play():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	var testfile = "user://hero-test-" + str(Time.get_ticks_usec()) + ".cfg"
	m.profile.path = testfile
	m.profile.volatile_mode = false
	press("heroes")
	press("wear_2_2")
	press("race5")
	expect(m.profile.outfits[0]==0 and m.hud.trials.has(0),"switch retains unsaved fit")
	press("race0")
	expect(m.hud.outfit == [0,0,2,0,0,0],"switch back restores it")
	key(KEY_ESCAPE)
	expect(m.hud.modal=="leave_closet" and m.hud.studio!=null,"first escape asks")
	key(KEY_ESCAPE)
	expect(m.hud.modal=="" and m.hud.trials.has(0),"second escape resumes")
	press("reset_view")
	expect(not m.hud.viewer.manual and m.hud.viewer.zoom==1.,"explicit recenter")
	key(KEY_ESCAPE)
	press("yes")
	expect(m.hud.section=="home" and m.hud.trials.is_empty() and m.profile.outfits[0]==0,"discard")
	for i in 8:
		press("heroes")
		expect(m.hud.section == "heroes", "hero entry")
		press("race" + str(i))
		for slot in 6:
			press("socket_"+str(slot))
			press("wear_%d_%d" % [slot,i%3])
		press("choosehero")
		expect(m.profile.hero == i and m.profile.outfits[i] == i % 3, "selection")
		await process_frame
	var profile = preload("res://src/app/profile.gd").new()
	profile.path = testfile
	profile.read_data(m)
	expect(profile.hero == 7 and profile.outfits == [0, 1, 2, 0, 1, 2, 0, 1], "persistence")
	DirAccess.remove_absolute(testfile)
	m.profile.volatile_mode = true
	m.profile.hero = 0
	m.deck = 3
	m.start(15, 0)
	m.g.heroes[0].hp = 17
	m.g.players[0].energy = 7
	key(KEY_Q)
	expect(m.casting == "skill" and 37 in m.aim, "Q preview")
	key(KEY_ESCAPE)
	expect(m.casting == "" and m.g.players[0].energy == 7, "cancel")
	key(KEY_Q)
	select_at(37)
	expect(m.g.heroes[0].hp == 21 and m.g.players[0].energy == 5, "cast")
	m.wait = 0
	key(KEY_R)
	expect(m.casting == "" and m.g.heroes[0].w == -1 and m.g.players[0].energy == 5, "R has no ability")
	m.g.players[0].hand = [33]
	key(KEY_1)
	expect(m.chosen == 0 and m.aim == [37], "select hand card")
	select_at(37)
	expect(m.g.heroes[0].w == 33 and m.g.players[0].energy == 2 and m.g.players[0].hand.is_empty(), "equip")
	var old = ConfigFile.new()
	old.set_value("storage", "decks", [{"name": "旧牌组", "counts": m.DB.DECKS[3].counts.slice(0, 33)}])
	old.save(testfile)
	profile.read_data(m)
	expect(not profile.blocked and profile.decks[0].counts == m.DB.DECKS[3].counts, "migrate")
	DirAccess.remove_absolute(testfile)
	for i in 8:
		m.profile.hero = i
		m.deck = 4 + i * 2
		m.start(40 + i, 0)
		var g = m.g
		var p = g.players[0]
		p.energy = 10
		var foe = g.spawn(4, 1, 38)
		m.sync()
		m.clear_focus()
		match i:
			0:
				p.hand = [43]
				g.heroes[0].hp = 20
				key(KEY_1)
				select_at(37)
				m._process(m.wait)
				expect(g.heroes[0].shield, "shield")
			1:
				var gun = g.spawn(49, 0, 39)
				gun.ap = 1
				m.sync()
				select_at(39)
				key(KEY_E)
				select_at(38)
				expect(gun.rest and foe.hp == 3, "armed")
			2:
				var elf = g.spawn(55, 0, 39)
				elf.ap = 2
				m.sync()
				select_at(39)
				select_at(38)
				m.wait = 0
				select_at(40)
				expect(elf.z == 40 and elf.used == 1, "free step")
			3:
				p.hand = [59]
				key(KEY_1)
				key(KEY_E)
				select_at(38)
				expect(g.heroes[0].hp == 28 and foe.hp == 7, "blood cost before hit")
				m._process(m.wait)
				expect(g.heroes[0].hp == 28 and foe.hp == 3, "paid")
			4:
				p.hand = [70]
				var orc = g.spawn(67, 0, 39)
				orc.ap = 2
				m.sync()
				key(KEY_1)
				select_at(39)
				m._process(m.wait)
				expect(orc.rage == 4, "wound and order both grant rage")
			5:
				p.hand = [71]
				key(KEY_1)
				select_at(37)
				expect(m.anchor == 37 and p.energy == 10, "pending")
				key(KEY_ESCAPE)
				expect(p.hand.size() == 1 and m.anchor == -1, "cancel blink")
				key(KEY_1)
				select_at(37)
				select_at(39)
				expect(g.heroes[0].z == 39, "blink")
				m._process(m.wait + .1)
				expect(m.focused == -1, "blink ends in neutral mode")
				key(KEY_R)
				expect(g.heroes[0].z == 39, "return needs a selected unit")
				select_at(39)
				key(KEY_R)
				expect(g.heroes[0].z == 37, "return")
			6:
				p.hand = [77, 13, 79]
				for z in [39, 39, 38]:
					m.wait = 0
					key(KEY_1)
					select_at(z)
					m._process(m.wait)
				expect(foe.z == 39 and foe.hp == 2 and foe.slow == 1, "frost")
			7:
				p.hand = [85]
				key(KEY_1)
				select_at(38)
				m._process(m.wait)
				expect(foe.curse >= g.turn, "curse")
		await process_frame
	print("HERO_INPUT_OK ", n)
	quit()
