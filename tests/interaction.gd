extends SceneTree
var m
var checks = 0


func _initialize():
	call_deferred("exercise")


func expect(ok, label):
	if not ok:
		print("FAIL ", label)
		quit(1)
		assert(ok, label)
	checks += 1


func click(pt, pressed = true, button = 1):
	var e = InputEventMouseButton.new()
	e.position = pt
	e.button_index = button
	e.pressed = pressed
	root.push_input(e, true)


func key(k):
	var e = InputEventKey.new()
	e.keycode = k
	e.pressed = true
	root.push_input(e, true)


func move(pt):
	var e = InputEventMouseMotion.new()
	e.position = pt
	root.push_input(e, true)


func settle():
	# Let the first render register the transition even on a slow frame.
	await RenderingServer.frame_post_draw
	await create_timer(0.17).timeout
	while m.page_fade.covered():
		await process_frame
	await RenderingServer.frame_post_draw


func wait_for_action(actor = null, destination = -1):
	# Check the same 2.5 s animation budget in game time. A software
	# renderer can take longer to draw a single frame than the whole move.
	var started = m.tick
	var watchdog = Time.get_ticks_msec()+120000
	while m.wait>0. or (actor and not actor.position.is_equal_approx(m.point(destination))):
		if m.tick-started >= 2.5 or Time.get_ticks_msec()>=watchdog:
			break
		await process_frame
	expect(m.wait<=0. and m.tick-started<=2.5,"action recovered before next input")
	await RenderingServer.frame_post_draw


func press(id):
	await settle()
	expect(m.hud.buttons.has(id), "button " + id + " in " + str(m.hud.buttons.keys()))
	var center = m.hud.buttons[id].get_center()
	click(center)
	click(center, false)


func check_targets(prefix,count):
	var h = m.hud
	for n in range(1,count+1):
		var id = prefix+str(n)
		var rect = h.buttons.get(id,Rect2())
		expect(minf(rect.size.x,rect.size.y)>=48., "control size "+id)
		for edge in [rect.position+Vector2.ONE,rect.end-Vector2.ONE]:
			expect(h.button_at(edge)==id, "hit inside "+id)


func choose_hand():
	if m.intro.active:
		m._process(m.intro.SWEEP + m.intro.DURATION + .1)
	if m.strategy==m.Campaign.STORY:
		expect(m.story_view.panel=="duel" and m.g.drafting,"chapter waits for input")
		for j in 4:
			expect(m.story_view.cursor==j and not m.opening_hand.active,"one dialogue line per click")
			key(KEY_SPACE)
	var deal = m.opening_hand
	expect(deal.active and m.g.drafting, "draw lots")
	m._process(deal.LOT_TIME+.01)
	m._process(.9)
	expect(deal.phase == deal.SELECT, "can choose")
	var old = m.g.players[0].hand.duplicate()
	click(deal.center(0))
	click(deal.center(0), false)
	expect(deal.marked == [0] and old == m.g.players[0].hand, "mark only")
	key(KEY_1)
	expect(deal.marked.is_empty(), "undo redraw")
	key(KEY_ENTER)
	m._process(2.)
	expect(not deal.active and m.g.turn == 1, "opening locked in")
	for step in 180:
		if m.g.side == 0 and m.wait <= 0.:
			break
		m._process(.1)
	await settle()


func finish_for_ui():
	# Matchmaking is random and the opponent can earn armour or a ward.
	# Confirm the result state explicitly before inspecting rematch controls.
	var g = m.g
	var target = g.heroes[1]
	if m.strategy==m.Campaign.STORY:
		g.objective.conclude(g,0,"达成目标")
		expect(g.winner==0 and target.hp>0,"expedition ends with both heroes alive")
	else:
		g.hit(target.z,target.hp+2,true)
		expect(g.winner==0 and target.hp==-2,"hero overkill reached victory")
	m.hud.queue_redraw()
	await process_frame


func exercise():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await settle()
	expect(m.hud.section == "home", "home")
	expect("help" not in m.hud.buttons and m.hud.HOME_ITEMS.size() == 6, "compact home")
	var poster = m.poster
	var art = poster.bones.green_fist.get_child(0)
	expect(poster.visible and art.texture == poster.ART, "original artwork cutouts")
	expect(poster.BACK.get_size() == poster.ART.get_size(), "poster layers share a canvas")
	# Moving heads and ears uncover these points in the original illustration.
	var gaps = {"shade": Vector2(737,595), "orc": Vector2(947,545),
		"drake": Vector2(1242,551), "demon": Vector2(1444,564)}
	for id in gaps:
		var covered = false
		for part in poster.bones[id].get_children():
			if part is Polygon2D and part.texture == poster.BACK:
				covered = covered or Geometry2D.is_point_in_polygon(gaps[id], part.uv)
		expect(covered, "clean art behind the foreground on " + id)
	for bone in poster.bones.values():
		for part in bone.get_children():
			if part is Polygon2D:
				expect(not Geometry2D.triangulate_polygon(part.polygon).is_empty(), "valid silhouette on " + str(bone.name))
	for beat in [1.5, 3., 4.92, 5.5, 6.8]:
		poster.clock = beat
		poster.advance(0., true)
		for ear in ["ear_far", "ear_near"]:
			var anchor = poster.bones.bell.to_local(poster.bones[ear].global_position)
			expect(anchor.distance_to(poster.rest[ear]) < .01, "ear follows head on " + ear)
	var fist = poster.bones.green_fist
	var gap = func():
		return fist.to_global(Vector2(148, -54)).distance_to(poster.bones.blue_fist.to_global(Vector2(-89, -29)))
	poster.clock = 4.92
	poster.advance(0., true)
	expect(gap.call() > 45., "fists pull apart")
	poster.clock = 5.5
	poster.advance(0., true)
	expect(gap.call() < 10., "fists touch on cue")
	poster.advance(.1, false)
	expect(not poster.visible and poster.clock == 5.5, "still poster when effects are off")
	key(KEY_H)
	expect(not m.hud.controls_open, "old shortcut retired")
	await press("tutorial")
	await settle()
	expect(m.screen=="battle" and m.guide.active(m) and m.g.side==0 and not m.g.drafting, "one click to play")
	var recruit = m.hud.card_rect(0).get_center()
	if m.intro.active:
		expect(not m.guide.showing,"no tutorial overlay during fly-in")
		click(recruit)
		click(recruit,false)
		expect(m.chosen<0,"launch click cannot select a hidden card")
		m._process(m.intro.SWEEP+.01)
		await RenderingServer.frame_post_draw
		recruit=m.hud.card_rect(0).get_center()
	expect(m.feedback.count==0 and m.guide.showing,"hand ready when the first hint appears")
	click(recruit)
	click(recruit,false)
	expect(m.chosen==0 and 39 in m.aim,"starter can be selected when the board appears")
	key(KEY_ESCAPE)
	await press("guide_skip")
	expect(m.screen=="menu" and m.guide.course==null and m.profile.guide_enabled and m.hud.section=="setup","leave for lesson list")
	await settle()
	var order = m.hud.CampaignView.ORDER
	var focus = order.find(m.strategy)
	for direction in [1,-1]:
		for i in order.size():
			var wheel = m.hud.CampaignView.MODES_RECT.get_center()
			click(wheel,true,MOUSE_BUTTON_WHEEL_DOWN if direction>0 else MOUSE_BUTTON_WHEEL_UP)
			focus = posmod(focus+direction,order.size())
			await create_timer(.24).timeout
			await RenderingServer.frame_post_draw
			expect(m.strategy==order[focus],"wheel cycles in both directions")
			var current = m.hud.buttons["game"+str(m.strategy)]
			expect(current.get_center().distance_to(wheel)<1.,"mode settles at center")
			if m.strategy == m.Campaign.TUTORIAL:
				expect("learn_4" in m.hud.buttons and "road_setup" not in m.hud.buttons and m.hud.studio==null, "tutorial preview without customization")
	if m.strategy == m.Campaign.TUTORIAL:
		key(KEY_DOWN)
	key(KEY_DOWN)
	expect(m.hud.section == "setup" and m.strategy == 1, "keyboard mode selection")
	await settle()
	for id in ["foe","map","realms"]:
		expect(id not in m.hud.buttons,"no flags selector "+id)
	expect(m.hud.studio != null and "guide_toggle" not in m.hud.buttons,"3D preparation without guide toggle")
	key(KEY_LEFT)
	await press("hero_6")
	await press("deck_list")
	await settle()
	expect(m.hud.deck_open and m.hud.buttons.has("close_list") and m.hud.buttons.size()==1,"loadout owns the viewport")
	key(KEY_ENTER)
	expect(not m.hud.deck_open and m.screen=="menu" and m.hud.section=="setup","no enter through loadout")
	expect(not m.hud.buttons.has("trial_routes"), "no trial toggle")
	expect(m.hud.section == "setup" and m.profile.hero == 6 and m.deck == 16, "hero and deck together")
	await press("pick17")
	await press("game0")
	await settle()
	expect("foe" not in m.hud.buttons and "map" in m.hud.buttons and "realms" not in m.hud.buttons,"duel has only the board selector")
	expect(m.deck == 17 and m.profile.hero == 6 and m.strategy == 0, "changing mode keeps picks")
	key(KEY_RIGHT)
	await press("hero_0")
	await press("pick4")
	key(KEY_ESCAPE)
	for k in m.DB.CARD_KEYWORDS:
		expect(k in m.DB.LIST and not m.DB.CARD_KEYWORDS[k].is_empty(), "valid keyword card")
		for term in m.DB.CARD_KEYWORDS[k]:
			expect(term in m.DB.KEYWORDS, "definition " + term)
	await press("heroes")
	await press("race2")
	await press("look2")
	expect(m.hud.outfit == [2,2,2,2,2,2] and m.hud.statue.get_meta("sculpt").finery != null, "one click for legendary")
	await press("look3")
	expect(m.hud.outfit == [3,3,3,3,3,3] and m.profile.outfits[2] == 0 and m.profile.hero != 2, "glory preview only")
	await press("wear_2_2")
	expect(m.hud.outfit == [3,3,2,3,3,3] and not m.hud.statue.get_meta("sculpt").finery, "mix directly after set")
	await press("wear_2_3")
	expect(m.hud.statue.get_meta("sculpt").finery != null, "matching the sixth piece restores the effect")
	await press("look0")
	expect(2 not in m.hud.trials, "original set clears trial")
	await press("wear_2_2")
	expect(m.hud.outfit == [0, 0, 2, 0, 0, 0] and m.profile.outfits[2] == 0, "try shoulder only")
	for slot in [1,2,3]:
		await press("socket_"+str(slot))
		await press("wear_%d_3" % slot)
	await press("socket_0")
	await press("wear_0_5")
	await press("socket_4")
	await press("wear_4_4")
	await press("socket_5")
	expect(m.hud.turntable > 0. and m.hud.tiles != null, "back preview")
	await press("wear_5_5")
	expect(m.hud.outfit == [5, 3, 3, 3, 4, 5], "mix individual items")
	for removed in ["sample_weapon","hero_info"]:
		expect(removed not in m.hud.buttons, "removed control "+removed)
	await press("restore")
	expect(m.hud.outfit == [0, 0, 0, 0, 0, 0], "cancel all edits")
	expect("reset_view" in m.hud.buttons and "rotate_right" not in m.hud.buttons, "single reset arrow")
	var viewer = m.hud.viewer
	var anchor = viewer.RECT.get_center()
	var starting_angle = viewer.angle
	click(anchor)
	var drag_event = InputEventMouseMotion.new()
	drag_event.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag_event.position = anchor + Vector2(87, 54)
	root.push_input(drag_event, true)
	click(drag_event.position, false)
	expect(absf(viewer.angle - starting_angle) > .5 and viewer.pitch > .3, "drag inspection")
	click(anchor, true, MOUSE_BUTTON_WHEEL_UP)
	expect(viewer.zoom > 1., "wheel zoom")
	var dbl = InputEventMouseButton.new()
	dbl.button_index = MOUSE_BUTTON_LEFT
	dbl.position = anchor
	dbl.pressed = true
	dbl.double_click = true
	root.push_input(dbl, true)
	expect(not viewer.manual and viewer.zoom == 1., "restore whole figure")
	await settle()
	expect("hall_skill" not in m.hud.buttons and "socket_0" in m.hud.buttons, "no skill toggle in wardrobe")
	expect("hall_weapon" not in m.hud.buttons and m.hud.statue.get_meta("sculpt").weapon == -1,"only skill on unarmed hero")
	await press("look1")
	expect(m.hud.socket == 5 and m.hud.outfit == [1,1,1,1,1,1], "set preserves selected slot")
	await press("race2")
	await settle()
	expect(m.profile.hero != 2 and m.hud.trying == 2, "single click previews")
	dbl.position = m.hud.buttons.race2.get_center()
	root.push_input(dbl, true)
	click(dbl.position, false)
	expect(m.profile.hero == 2 and m.profile.outfits[2] == 1, "double click chooses hero")
	await settle()
	expect(m.hud.section=="heroes" and m.hud.trials.is_empty() and "race2" in m.hud.buttons, "double click stays in hall")
	root.push_input(dbl,true)
	click(dbl.position,false)
	expect(m.hud.section=="heroes", "double click on current hero also stays")
	await press("prev")
	await press("decks")
	await settle()
	expect(m.hud.buttons.heroes.end.x < m.hud.buttons["pick"+str(m.deck)].position.x,"deck hero on left")
	expect(m.hud.studio.get_texture().get_image().get_used_rect().has_area(),"deck hero rendered")
	expect(m.hud.statue.get_meta("sculpt").weapon == -1,"unarmed deck hero")
	await press("heroes")
	expect(m.hud.section == "heroes" and m.hud.outfit.count(1)==6,"open current hero from deck")
	await press("prev")
	expect(m.hud.section == "decks" and m.hud.statue != null,"return to deck")
	await press("prev")
	await press("book")
	await settle()
	expect(m.book, "gallery")
	await press("tab_book_1")
	await press("section_特殊机制")
	await press("word_残影")
	await press("example_72")
	expect(m.hud.library.detail == 72, "open mirror from shadow")
	key(KEY_ESCAPE)
	expect(m.book and m.hud.library.term == "残影" and m.hud.library.detail == -1, "back to term")
	await press("back")
	await press("tab_book_2")
	await press("tribe_机械")
	await press("example_50")
	expect(m.hud.library.detail == 50, "inspect a machine")
	await press("back")
	await press("back")
	await press("tab_book_3")
	await press("lesson_5")
	await press("back")
	await press("tab_book_0")
	await settle()
	check_targets("cost_",8)
	await press("cost_2")
	await press("cost_3")
	await press("type")
	await press("tab2")
	var query = m.hud.gallery_filter
	query.grab_focus()
	key(KEY_C)
	expect(m.book, "typing C does not close collection")
	query.text = "击退"
	query.text_changed.emit(query.text)
	await settle()
	expect(m.hud.buttons.has("item79") and m.hud.buttons.has("item204") and query.cards(m.group)==[79,204], "cost and effect")
	key(KEY_ESCAPE)
	expect(m.book and not query.has_focus(), "escape dismisses keyboard")
	await press("item79")
	await press("artwork")
	expect(m.hud.artwork == 79, "clean artwork")
	key(KEY_ESCAPE)
	expect(m.book and m.hud.artwork == -1 and m.entry == 79, "restore filtered selection")
	await press("back")
	await press("filters")
	await press("pick_rank4")
	await press("filters_done")
	await settle()
	expect(not m.hud.buttons.has("item79") and m.hud.buttons.has("resetbook"), "recover from zero results")
	expect("relax_filter" not in m.hud.buttons and "artwork" not in m.hud.buttons,"no empty-state actions")
	await press("resetbook")
	await press("filters")
	await press("pick_race6")
	await press("filters_done")
	await settle()
	expect(m.hud.buttons.has("item82") and not m.hud.buttons.has("item0"), "race menu")
	await press("resetbook")
	for idx in 5:
		await press("type")
		await press("tab" + str(idx))
		await settle()
		expect(m.group == idx, "category")
		var first = [0, 0, 13, 9, 4][idx]
		await press("item" + str(first))
		expect(m.entry == first, "index")
		await press("back")
		await settle()
	# A physical mouse over another card can override the selected card
	# in a hidden window. Keep the inspection pointer on the tested slots.
	m.handheld = true
	m.touch.position = m.hud.buttons.item4.get_center()
	await settle()
	expect(not m.hud.buttons.has("mechanics"), "no generic rules on shield bearer")
	m.touch.position = m.hud.buttons.item6.get_center()
	await press("item6")
	await settle()
	expect("mechanics" not in m.hud.buttons and "lookup_冲锋" in m.hud.buttons, "inline charge keyword")
	await press("lookup_冲锋")
	expect(m.hud.library.term == "冲锋" and m.hud.library.page == m.hud.library.TERMS, "charge keyword")
	key(KEY_ESCAPE)
	expect(m.entry == 6 and m.hud.library.page == m.hud.library.CARDS, "return to selected card")
	m.handheld = false
	await press("book_origin")
	await press("settings")
	await press("mixer")
	await settle()
	for row in m.hud.MIX_GROUPS.size():
		check_targets("mix_%d_"%row,10)
	await press("mix_back")
	await press("controls")
	await settle()
	expect(m.hud.controls_open and m.hud.control_label() == "键位与操作", "keyboard guide")
	expect(not m.poster.visible and m.hud.buttons.size() == 2 and "settings_origin" in m.hud.buttons, "poster paused and controls modal")
	key(KEY_TAB)
	expect(m.hud.keyboard_id=="control_back","tab stays on active modal")
	key(KEY_ENTER)
	expect(not m.hud.controls_open and m.hud.section=="settings","keyboard activates focused return")
	await press("controls")
	key(KEY_ESCAPE)
	expect(not m.hud.controls_open and m.hud.section == "settings", "back to settings")
	await press("reduce_motion")
	expect(not m.animals and m.environment_enabled,"reduced ambient motion")
	await press("reduce_motion")
	await press("level_6_1")
	await press("level_7_0")
	expect(m.profile.flash == 1 and m.profile.shake == 0, "custom impact")
	await press("option5")
	expect(not m.animals, "particles")
	await press("option5")
	await press("minus")
	expect(m.profile.volume == 70, "volume")
	await press("prev")
	await press("decks")
	await press("new")
	await settle()
	expect(m.hud.buttons.has("add35") and not m.hud.buttons.has("add33"), "class filter")
	check_targets("cost_",8)
	expect(m.hud.deck_filter.get_rect().end.x < m.hud.buttons.cost_1.position.x,"price control clears search")
	key(KEY_TAB)
	expect(m.hud.deck_filter.has_focus(),"tab to search")
	key(KEY_TAB)
	expect(m.hud.input.has_focus(),"tab to deck name")
	key(KEY_ESCAPE)
	expect(not m.hud.input.has_focus() and m.hud.section=="editor","escape dismisses editing only")
	await press("inspect_35")
	await settle()
	expect(m.hud.modal=="inspect" and not m.hud.input.visible and m.hud.draft.is_empty(),"preview cannot add")
	expect(m.hud.buttons.size()==2 and m.hud.buttons.has("detail_add"),"card detail owns input")
	key(KEY_TAB)
	expect(m.hud.keyboard_id=="no","default keyboard choice is safe")
	key(KEY_TAB)
	expect(m.hud.keyboard_id=="detail_add","tab reaches only second action")
	var reverse = InputEventKey.new()
	reverse.pressed=true
	reverse.keycode=KEY_TAB
	reverse.shift_pressed=true
	root.push_input(reverse,true)
	expect(m.hud.keyboard_id=="no","reverse keyboard traversal")
	key(KEY_ESCAPE)
	await settle()
	expect(m.hud.input.visible and m.hud.modal=="","editor restored")
	await press("filter_unit")
	await settle()
	expect(not m.hud.buttons.has("save") and not m.hud.buttons.has("add35"),"overlay captures pointer")
	key(KEY_ESCAPE)
	await press("cost_4")
	await settle()
	expect(m.hud.buttons.has("add35") and not m.hud.buttons.has("add4"), "editor filter")
	await press("clearfilters")
	await press("add35")
	await press("group4")
	await press("add4")
	await press("add4")
	await press("add4")
	expect(m.hud.draft.size() == 3, "reject third copy")
	await press("cut1")
	await settle()
	expect(m.hud.buttons.undo.size.y>=48 and not m.hud.buttons.undo.intersects(m.hud.input.get_rect()),"undo clears name field")
	await press("undo")
	expect(m.hud.draft.size()==3,"undo last removal")
	await press("cut1")
	await press("fill")
	expect(m.hud.draft.size() == 20, "auto fill")
	m.hud.input.text = "拂晓守卫"
	var testfile = "user://test-" + str(Time.get_ticks_usec()) + ".cfg"
	m.profile.path = testfile
	m.profile.volatile_mode = false
	await press("save")
	expect(m.deck == preload("res://data/cards.gd").PRESETS and m.profile.decks.size() == 1, "custom saved")
	var store = m.profile
	m.profile = preload("res://src/app/profile.gd").new()
	m.profile.path = testfile
	m.profile.read_data(m)
	expect(m.profile.shake == 0 and m.profile.flash == 1, "reload impact settings")
	expect(m.profile.get_deck(m.deck).name == "拂晓守卫" and m.profile.volume == 70, "reload")
	expect(m.profile.decks[0].counts[35] == 1, "saved elf card")
	await press("heroes")
	await press("race3")
	await press("choosehero")
	await settle()
	expect(not m.hud.buttons.has("modes"), "incompatible class")
	await press("heroes")
	await press("race2")
	await press("choosehero")
	await press("edit")
	await press("group4")
	await press("cut1")
	await press("add6")
	await press("save")
	await press("modes")
	await press("game1")
	await press("earlier")
	await press("later")
	expect(m.hud.page_start == 3 and m.deck == preload("res://data/cards.gd").PRESETS, "custom deck page")
	await press("begin")
	await settle()
	expect(
		(
			m.screen == "battle"
			and m.layout == 2
			and m.g.health_cap == 30
			and m.g.heroes[0].hp == 30
			and m.g.players[0].energy == 1
		),
		"blitz"
	)
	var custom = m.g.players[0].pile + m.g.players[0].hand
	for k in m.DB.LIST:
		expect(custom.count(k) == m.profile.decks[0].counts[k], "exact list")
	expect(m.intro.active, "intro plays")
	for at in [-1., 1., 2., 4.6]:
		m.intro.age = at
		click(Vector2(800, 450))
		click(Vector2(800, 450), false)
		for code in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE]:
			key(code)
		m.system_back()
		expect(m.intro.active and not m.opening_hand.active, "input leaves intro playing")
	key(KEY_C)
	expect(m.intro.active and m.g.turn == 0, "cannot end during intro")
	key(KEY_ESCAPE)
	await choose_hand()
	await press("battle_settings")
	key(KEY_C)
	expect(m.g.side == 0 and m.battle_settings, "no shortcut through settings")
	await settle()
	expect(m.hud.buttons.keys() == ["resume","book","battle_options","menu"],"direct encyclopedia from pause")
	await press("book")
	await press("tab_book_0")
	await press("book_origin")
	expect(m.battle_settings and not m.battle_options_open and not m.book,"shortcut remains paused")
	await press("battle_options")
	key(KEY_ESCAPE)
	expect(m.battle_settings and not m.battle_options_open,"back remains paused")
	await press("battle_options")
	await press("speed_1")
	expect(m.haste, "double speed")
	await press("speed_0")
	expect(not m.haste, "normal speed")
	await press("options_tab_1")
	await press("mixer")
	await press("mix_back")
	expect(m.hud.battle_tab == 1, "mixer returns to sound tab")
	await press("options_tab_2")
	await press("controls")
	key(KEY_C)
	await press("control_back")
	expect(m.g.side == 0 and m.battle_settings and not m.hud.controls_open, "return to paused match")
	await press("book")
	await press("back")
	expect(m.battle_settings and m.battle_options_open and not m.book, "gallery back to settings")
	await press("options_back")
	await press("menu")
	await press("leave")
	await press("decks")
	await press("delete")
	await press("yes")
	expect(m.profile.decks.is_empty(), "delete")
	DirAccess.remove_absolute(testfile)
	m.profile.volatile_mode = true
	await press("prev")
	await press("modes")
	await press("game0")
	await settle()
	click(m.hud.CampaignView.DECKS_RECT.get_center(),true,MOUSE_BUTTON_WHEEL_DOWN)
	await settle()
	expect("pick2" in m.hud.buttons,"wheel scrolls to neutral deck")
	await press("pick2")
	expect(m.deck == 2, "deck selection")
	expect(m.layout == 1, "blitz kept classic size")
	for size in [2,0,1,2,0]:
		var board = Vector2(140,825)
		expect(m.hud.button_at(board)=="map" and m.hud.button_at(Vector2(262,825))=="map","thumbnail and size share hit area")
		expect(m.hud.button_at(Vector2(482,825))=="","random realm is read-only")
		click(board)
		click(board,false)
		await settle()
		expect(m.layout==size and m.deck==2 and m.screen=="menu","resize without changing loadout")
	m.cycle = [0]
	await press("begin")
	await settle()
	expect(m.screen == "battle" and m.g.mode == 0 and m.g.terrain == 0 and m.cycle.is_empty(), "start on selected board with drawn realm")
	m._process(m.intro.SWEEP + m.intro.DURATION + .01)
	await choose_hand()
	expect(not m.intro.active and m.bodies[m.g.heroes[0].id].visible, "intro lands on board")
	var wheel = InputEventMouseButton.new()
	wheel.pressed = true
	wheel.position = m.board_c[38]
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	root.push_input(wheel, true)
	m._process(.02)
	expect(m.zoom > 1. and m.zoom < m.zoom_goal, "smooth zoom")
	for z in 81:
		expect(m.cell(m.board_c[z]) == z, "zoomed board picking")
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	root.push_input(wheel, true)
	m._process(1.)
	expect(is_equal_approx(m.zoom, 1.), "zoom reset")
	expect(m.focused == -1 and m.focus_path.is_empty(), "mulligan never starts a move")
	click(m.board_c[38], true, MOUSE_BUTTON_RIGHT)
	expect(not m.confirm, "background right-click in neutral")
	# Card input unlocks once the final opening card has arrived.
	m._process(m.wait + .01)
	expect(m.feedback.progress(m.tick, m.feedback.count - 1) == 1., "opening hand landed")
	# Preview a legal roster and a reachable enemy. A two-finger touch can
	# never manufacture a legal target for a different class or an empty spell.
	var saved_hero = m.profile.hero
	var saved_deck = m.deck
	m.profile.hero = 6
	m.deck = 16
	m.start(67,0)
	m.feedback.settle()
	var p = m.g.players[0]
	p.energy = 10
	p.hand = [16,35]
	for i in 2:
		var from = m.hud.card_rect(i).get_center()
		click(from)
		move(m.board_c[38])
		click(m.board_c[38],false)
		expect(m.chosen==-1 and not m.deployment.ghost and m.guide.notice!="","unplayable hand "+str(i))
		expect(p.energy==10 and p.hand==[16,35],"no cost on rejection")
	m.g.spawn(4,1,39)
	m.sync()
	for k in [82, 16, 13, 39]:
		p.hand = [k]
		click(m.hud.card_rect(0).get_center())
		move(m.board_c[38])
		m._process(.02)
		expect(m.deployment.ghost != null and m.deployment.ghost.visible and m.deployment.cell == 38, "miniature " + str(k))
		key(KEY_ESCAPE)
		click(m.board_c[38], false)
		expect(not m.deployment.ghost and p.energy == 10 and p.hand == [k], "no preview cost")
	m.profile.hero = saved_hero
	m.deck = saved_deck
	m.start(67,0)
	m.feedback.settle()
	p = m.g.players[0]
	p.hand = [9, 4, 0, 6, 2, 3, 5, 11]
	# Canceling a drag clears selection. Re-select before testing that inspection preserves it.
	click(m.board_c[m.g.heroes[0].z])
	await settle()
	for z in 81:
		expect(m.cell(m.board_c[z]) == z, "cell")
	key(KEY_TAB)
	var motion = InputEventMouseMotion.new()
	motion.relative = Vector2(-240, 210)
	root.push_input(motion, true)
	await settle()
	expect(m.scenic and abs(m.current_pan.x) > 0.03, "pan")
	for z in 81:
		expect(m.cell(m.board_c[z]) == z, "tilted picking")
	var up = InputEventKey.new()
	up.keycode = KEY_TAB
	up.pressed = false
	root.push_input(up, true)
	await settle()
	await settle()
	expect(not m.scenic and abs(m.current_pan.x) < 0.012, "recenter")
	key(KEY_G)
	expect(m.grid_level == 2, "lines")
	var enemy = m.g.heroes[1]
	m.hud.dismiss_preview()
	expect(m.hud.preview_at(m.board_c[enemy.z]).is_empty(), "no instant unit overlay")
	m.hud.hover_since-=m.hud.HOVER_DELAY+.02
	expect(m.hud.preview_at(m.board_c[enemy.z]).get("id")==enemy.id and m.hud.pinned.is_empty(), "reduced card hover")
	click(m.board_c[enemy.z], true, MOUSE_BUTTON_RIGHT)
	await settle()
	expect(m.hud.showing.get("id") == enemy.id and m.focused == 36, "inspect opponent")
	expect(m.hud.showing.k == 12 and m.hud.studio == null, "opponent illustration without wardrobe viewport")
	key(KEY_ESCAPE)
	expect(m.hud.pinned.is_empty() and m.focused == 36, "dismiss without canceling focus")
	expect(m.hud.card_rect(0).position.y > m.board_c[80].y + m.tile.y / 2, "hand safe")
	p.round = 3
	p.energy = 3
	m.g.heroes[0].ap = 3
	m.select_unit(36)
	click(m.board_c[38])
	var actor = m.bodies[m.g.heroes[0].id]
	await wait_for_action(actor,38)
	expect(m.wait <= 0 and actor.position.is_equal_approx(m.point(38)), "two steps before picking next card")
	expect(m.g.heroes[0].ap == 1, "move")
	var card = m.hud.card_rect(0).get_center()
	click(card)
	move(m.board_c[40])
	await settle()
	expect(m.deployment.cell == 40 and m.deployment.ghost.visible, "building preview")
	key(KEY_C)
	expect(m.g.side == 0, "cannot end mid-drag")
	key(KEY_ESCAPE)
	click(m.board_c[40], false)
	expect(not m.deployment.ghost and p.energy == 3 and p.hand.size() == 8 and 40 not in m.g.units, "cancel drag")
	click(card)
	click(card, false)
	expect(m.chosen == 0 and 40 in m.aim, "click pick")
	click(m.board_c[40], true, 2)
	expect(p.energy == 3 and 40 not in m.g.units and m.chosen == -1, "cancel")
	click(card)
	move(m.board_c[44])
	click(m.board_c[44], false)
	expect(p.energy == 3 and p.hand.size() == 8 and m.chosen == -1, "invalid drop")
	click(card)
	move(m.board_c[40])
	click(m.board_c[40], false)
	click(m.board_c[40])
	await wait_for_action()
	expect(p.energy == 0 and p.hand.size() == 7 and m.g.units[40].k == 9, "valid drop once")
	expect(m.focused == -1 and m.focus_path.is_empty(), "playing a building returns to neutral")
	click(m.board_c[37])
	expect(m.g.heroes[0].z == 38 and m.g.heroes[0].ap == 1, "no automatic hero move")
	click(m.board_c[38])
	click(m.board_c[37])
	await wait_for_action()
	expect(actor.position.is_equal_approx(m.point(37)), "retreat landed")
	expect(is_zero_approx(actor.get_child(0).rotation.y), "retreat finished turning")
	expect(m.g.heroes[0].ap == 0 and m.g.heroes[0].z == 37, "retreat")
	key(KEY_C)
	expect(m.g.side == 1, "end")
	await create_timer(0.3).timeout
	for i in 200:
		if m.g.side == 0 and m.wait == 0:
			break
		await create_timer(0.08).timeout
	expect(p.energy == 4 and m.g.side == 0, "ai pass")
	expect(m.focused == -1 and m.marks.is_empty(), "opponent handover does not select hero")
	click(m.hud.card_rect(0).get_center())
	click(m.hud.card_rect(0).get_center(), false)
	var deploy_z = -1
	for z in [41, 31, 49]:
		if z in m.aim:
			deploy_z = z
			break
	expect(deploy_z != -1, "barracks range")
	click(m.board_c[deploy_z])
	await wait_for_action()
	expect(p.energy == 2 and m.g.units.has(deploy_z) and m.g.units[deploy_z].ap == 0, "deploy")
	await finish_for_ui()
	await settle()
	expect(m.hud.buttons.has("start"), "result actions visible")
	click(m.hud.buttons.start.get_center())
	await settle()
	expect(
		m.g.winner == -1 and m.g.units.size() == 2 and m.g.heroes[0].hp == 30 and m.g.players[0].energy == 1,
		"rematch"
	)
	key(KEY_ESCAPE)
	await choose_hand()
	await press("battle_settings")
	await press("menu")
	await press("leave")
	await settle()
	expect(m.screen == "menu", "menu")
	await press("modes")
	await press("game2")
	await press("begin")
	var visited = []
	for i in m.Campaign.PAGES.size():
		key(KEY_ESCAPE)
		await choose_hand()
		await settle()
		expect(m.stage == i and m.scenery not in visited, "expedition stage")
		visited.append(m.scenery)
		m._process(m.wait + .01)
		await finish_for_ui()
		await press("start")
	expect(m.screen=="menu" and m.hud.section=="setup" and m.profile.story_clear==255,"eight chapters complete")
	expect(m.journey.story==m.Campaign.PAGES.size()-1,"return to last completed chapter")
	await press("episode_0")
	await press("begin")
	expect(m.stage == 0,"new campaign")
	for field in m.g.THEMES.size():
		for mode in 3:
			m.strategy = 0
			m.layout = mode
			m.start(110, field)
			await settle()
			expect(is_equal_approx(m.spacing.x, m.spacing.y), "square cells")
			for z in 81:
				expect(m.cell(m.board_c[z]) == (z if m.g.inside(z) else -1), "grid transform")
	m.layout = 1
	m.strategy = 0
	m.start(67, 0, true, 1)
	key(KEY_ESCAPE)
	await choose_hand()
	var hand = m.g.players[0].hand
	expect(hand.size() == 5 and hand.back() == m.DB.CRYSTAL and not m.hud.buttons.has("coin"), "extra card")
	expect(m.hud.buttons.skill == m.feedback.ResourceArt.SKILL_RECT, "skill on energy rail")
	var crystal = m.hud.card_rect(4).get_center()
	click(crystal)
	click(crystal, false)
	expect(hand.size() == 4 and m.g.players[0].energy == 2, "one tap crystal")
	m.start(67, 0)
	m.g.players[0].hand = [9, 4]
	m.g.players[0].energy = 4
	m.feedback.settle()
	await settle()
	var slot = m.hud.card_rect(0).get_center()
	var pointer = m.hud.pointer
	expect(pointer.mode_at(m.hud,slot)==pointer.Mode.HOT, "hand cursor")
	click(slot)
	expect(pointer.mode_at(m.hud,slot)==pointer.Mode.PRESS, "pressed cursor")
	move(slot + Vector2(41, 0))
	expect(pointer.mode_at(m.hud,slot)==pointer.Mode.DRAG, "drag cursor")
	await settle()
	expect(m.dragging and is_equal_approx(m.hud.drag_scale(), 1.), "drag within hand")
	move(Vector2(800, 635))
	await settle()
	expect(m.hud.drag_scale() > .5 and m.hud.drag_scale() < 1., "cross life globe")
	move(m.board_c[38])
	await settle()
	expect(m.deployment.ghost.visible and m.hud.drag_scale() < .01, "model handoff")
	click(m.board_c[38], false)
	expect(m.g.units[38].k == 9, "drop building")
	m.start(67, 0)
	var engine = m.g.spawn(50, 0, 39)
	engine.ap = 2
	m.g.spawn(4, 1, 40)
	m.sync()
	m.select_unit(39)
	click(m.board_c[40])
	await settle()
	expect(m.choice_target == 40 and not engine.rest and m.hud.buttons.size()==3,"overload waits for choice")
	await press("cancel_choice")
	expect(m.choice_target < 0 and m.focused==39 and engine.ap==2,"cancel keeps attacker")
	click(m.board_c[40])
	await press("pay")
	expect(engine.rest and m.g.units[40].hp == 7 - m.DB.CARDS[50].atk - 2, "confirm overload")
	m.start(67,0)
	m.g.obstacles = []
	m.g.players[0].hand = [96]
	m.g.players[0].energy = 5
	m.g.spawn(50,0,39)
	m.sync()
	m.pick_card(0)
	m.play_card(38)
	await settle()
	var strip = m.hud.action_strip
	expect(strip.get_center().x == 800 and strip.end.y <= 617, "centred action row above life")
	for id in ["abort","back_pick","accept_picks"]:
		expect(strip.encloses(m.hud.buttons[id]), "grouped action " + id)
	expect(pointer.mode_at(m.hud,m.board_c[39])==pointer.Mode.AIM, "legal target cursor")
	await press("back_pick")
	expect(m.anchor < 0 and m.chosen == 0, "undo entry")
	await press("abort")
	expect(m.chosen == -1, "cancel entry")
	m.g.terrain = m.g.Realm.MIRROR
	m.g.realm.cells = [39,41]
	m.sync()
	m.select_unit(39)
	await settle()
	expect(m.hud.buttons.realm_travel.get_center().x == 800, "centred travel")
	await press("realm_travel")
	expect(41 in m.g.units, "travel via new position")
	var broken = preload("res://src/app/profile.gd").new()
	broken.path = testfile
	var malformed = ConfigFile.new()
	malformed.set_value("storage", "decks", [{"counts": m.DB.DECKS[0].counts}])
	malformed.save(testfile)
	broken.read_data(m)
	expect(broken.blocked and not broken.save(m), "preserve broken profile")
	DirAccess.remove_absolute(testfile)
	print("INPUT_OK ", checks)
	m.finish()
