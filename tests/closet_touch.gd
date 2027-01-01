extends SceneTree
var m
var h
var n = 0
var errors = 0


func _initialize():
	if DisplayServer.get_name() == "headless":
		printerr("This suite needs a graphics device for the item thumbnails.")
		quit(1)
		return
	call_deferred("run")


func check(ok, label):
	n += 1
	if not ok:
		errors += 1
		printerr("FAIL ", label)


func tap(id):
	await process_frame
	await RenderingServer.frame_post_draw
	while m.page_fade.covered():
		await process_frame
	check(id in h.buttons, "missing " + id)
	if not id in h.buttons:
		return
	var pos = h.buttons[id].get_center()
	check(h.button_at(pos) == id, "covered " + id)
	for down in [true, false]:
		var event = InputEventScreenTouch.new()
		event.position = pos
		event.pressed = down
		root.push_input(event, true)
	await process_frame
	await RenderingServer.frame_post_draw
	while m.page_fade.covered():
		await process_frame


func touch_at(index, pos, state, twice = false):
	var e
	if state == "move":
		e = InputEventScreenDrag.new()
	else:
		e = InputEventScreenTouch.new()
		e.pressed = state == "down"
		e.double_tap = twice
		e.canceled = state == "cancel"
	e.index = index
	e.position = pos
	root.push_input(e, true)


func view_gestures():
	var v = h.viewer
	var center = v.RECT.get_center()
	touch_at(0, center, "down")
	touch_at(0, center + Vector2(-45, 60), "move")
	var angle = v.angle
	check(angle < -.8 and v.pitch > .4, "orbit and tilt")
	touch_at(1, center + Vector2(50, 60), "down")
	touch_at(1, center + Vector2(140, 60), "move")
	check(v.zoom > 1.8 and v.angle == angle, "pinch without spinning")
	touch_at(1, center + Vector2(140, 60), "up")
	touch_at(0, center + Vector2(-44, 60), "move")
	check(absf(v.angle - angle) < .02, "one finger after pinch does not jump")
	touch_at(0, center, "up")
	var saved = Vector3(v.angle, v.pitch, v.zoom)
	await tap("socket_5")
	await tap("look2")
	check(Vector3(v.angle,v.pitch,v.zoom) == saved and h.socket == 5, "set keeps camera and socket")
	await tap("wear_5_1")
	check("hall_skill" not in h.buttons and "hall_weapon" not in h.buttons, "skill text is permanent")
	for spec in h.H.ALL:
		var size = h.rules.fit(spec.desc,h.HALL_DESCRIPTION.size,20)
		check(size >= 18 and h.rules.lines(spec.desc,h.HALL_DESCRIPTION.size.x,size).size()*(size+5)<=h.HALL_DESCRIPTION.size.y,"skill fits "+spec.skill)
	check(Vector3(v.angle, v.pitch, v.zoom) == saved, "preserve hand-adjusted camera")
	touch_at(0, center, "down", true)
	touch_at(0, center, "up")
	check(v.zoom == 1. and not v.manual and v.angle == v.DEFAULT_ANGLE, "double tap restores camera")
	touch_at(0, center, "down")
	touch_at(1, center + Vector2(120, 0), "down")
	touch_at(0, center, "cancel")
	check(v.fingers.is_empty() and m.touch.active == -1, "gesture cancel")
	touch_at(0, center, "down")
	m._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(v.fingers.is_empty(), "lost focus")


func draw_setup():
	await process_frame
	await RenderingServer.frame_post_draw


func swipe_setup(p, delta):
	touch_at(0,p,"down")
	touch_at(0,p+delta,"move")
	touch_at(0,p+delta,"up")
	await draw_setup()


func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	h = m.hud
	m.handheld = true
	m.quiet = true
	await tap("settings")
	await tap("controls")
	check(h.controls_open and h.control_label() == "触控操作", "touch controls")
	await tap("control_back")
	check(h.section == "settings" and not h.controls_open, "back from touch controls")
	await tap("level_6_0")
	await tap("level_7_1")
	check(m.profile.flash == 0 and m.profile.shake == 1, "effects")
	await tap("prev")
	await tap("heroes")
	await view_gestures()
	for race in 8:
		await tap("race" + str(race))
		for group in [1,2,3,0]:
			var button = "look"+str(group)
			check(button in h.buttons and h.buttons[button].size.y >= 48., "set touch target")
			await tap(button)
			check(h.outfit == h.Wardrobe.expand(group,race) and m.profile.outfits[race] == 0, "set trial on current hero")
			var effect = h.statue.get_meta("sculpt").finery
			check((effect != null) == (group >= 2), "set effect only for legendary and glory")
			if effect:
				check(effect.multimesh.mesh.material.get_shader_parameter("glory") == (group == 3), "correct effect tier")
		check(h.viewer.span < 1.8, "default hero framing "+str(race))
		if race == 5:
			for id in 6:
				await tap("socket_5")
				await tap("wear_5_"+str(id))
				check(h.viewer.span < 1.72, "swept tail does not shrink hero "+str(id))
			await tap("restore")
		check(h.statue.get_meta("sculpt").weapon == -1,"unarmed hero")
		for slot in 6:
			await tap("socket_" + str(slot))
			await tap("wear_%d_%d" % [slot, 4 + slot % 2])
			check(h.outfit[slot] == 4 + slot % 2, "piece")
			check(h.tiles.get_child_count() == 7, "six thumbnails")
			if slot == 0 or (race == 5 and slot == 4):
				await RenderingServer.frame_post_draw
				check(h.tiles.get_texture().get_image().get_used_rect().size.x > 500, "preview pixels")
		check(h.outfit == [4, 5, 4, 5, 4, 5], "mix")
		check(m.profile.outfits[race] == 0, "preview isolated")
	await tap("race1")
	check(h.outfit == [4,5,4,5,4,5] and h.trials.size()==8, "return to each unsaved fitting")
	await tap("race7")
	var portrait = h.buttons.race7.get_center()
	touch_at(0,portrait,"down",true)
	touch_at(0,portrait,"up")
	check(m.profile.hero==7 and h.section=="heroes" and h.modal=="", "double tap equips in place")
	check(h.trials.size()==7 and 7 not in h.trials and m.profile.outfits[1]==0, "preserve all other fittings")
	await tap("race1")
	await tap("choosehero")
	check(h.modal == "keep_trials" and m.profile.hero == 7, "multi-hero choice before writes")
	await tap("no")
	await tap("race7")
	await tap("choosehero")
	await tap("yes")
	check(m.profile.outfits[1] == 0 and h.trials.is_empty(), "save only current outfit")
	check(m.profile.outfits[7] == [4, 5, 4, 5, 4, 5], "confirm")
	await tap("heroes")
	await tap("look3")
	check(h.outfit == [3,3,3,3,3,3] and m.profile.outfits[7] == [4,5,4,5,4,5], "preview over saved mix")
	await tap("restore")
	check(h.outfit == [4,5,4,5,4,5] and h.trials.is_empty(), "restore saved mix after set")
	await tap("wear_2_1")
	m.system_back()
	check(h.modal == "leave_closet", "back offers save, discard or continue")
	await tap("no")
	check(h.outfit == [4,5,1,5,4,5], "resume fitting")
	m.system_back()
	await tap("yes")
	check(m.profile.outfits[7] == [4, 5, 4, 5, 4, 5], "cancel")
	await tap("modes")
	await tap("game5")
	await draw_setup()
	check(m.screen=="menu" and "learn_4" in h.buttons,"show all lessons")
	await tap("learn_0")
	await draw_setup()
	check(m.screen=="battle" and m.guide.active(m) and not m.g.drafting and m.g.side==0,"tap tutorial starts play")
	m.lobby()
	await tap("modes")
	var wheel = h.CampaignView.MODES_RECT.get_center()
	await swipe_setup(wheel,Vector2(0,104))
	check(m.strategy==m.Campaign.TUTORIAL and m.screen=="menu","scrolling only previews tutorial")
	await swipe_setup(wheel,Vector2(0,104))
	check(m.strategy==m.Campaign.FESTIVAL, "mode wraps to last")
	await swipe_setup(wheel,Vector2(0,-104))
	m._process(.23)
	await draw_setup()
	check(m.strategy==m.Campaign.TUTORIAL and h.buttons.game5.get_center().distance_to(wheel)<1., "mode wraps to center")
	check(h.buttons.game5.size.y>h.buttons.game0.size.y and h.buttons.game0.size.y>h.buttons.game1.size.y, "mode focus scale")
	var hero = h.CampaignView.HERO_RECT.get_center()
	for id in h.buttons:
		check(id in ["prev","mode_up","mode_down","begin"] or id.begins_with("game") or id.begins_with("learn_"), "no tutorial loadout: "+id)
	await swipe_setup(hero,Vector2(-160,0))
	check(m.profile.hero==7 and h.studio==null,"tutorial has no hidden hero control")
	await swipe_setup(wheel,Vector2(0,-97))
	check(m.strategy==m.Campaign.DUEL, "mode swipe")
	for size in [2,0,1]:
		touch_at(0,Vector2(140,825),"down")
		touch_at(0,Vector2(140,825),"up")
		await draw_setup()
		check(m.layout==size and "realms" not in h.buttons and "foe" not in h.buttons,"tap board to change size")
	await swipe_setup(hero,Vector2(-160,0))
	check(m.profile.hero==0 and "pick4" in h.buttons and "pick18" not in h.buttons, "hero swipe wraps to human routes")
	var decks = h.CampaignView.DECKS_RECT.get_center()
	var start_deck = m.deck
	await swipe_setup(decks,Vector2(0,-205))
	check(h.page_start==2 and m.deck==start_deck and "pick3" in h.buttons, "deck swipe never picks the pressed row")
	await tap("pick3")
	await swipe_setup(hero,Vector2(153,0))
	check(m.profile.hero==7 and m.deck==18 and h.page_start==0 and "pick18" in h.buttons, "return to matching preset from neutral deck")
	await tap("begin")
	check(not m.guide.active(m) and h.studio==null, "normal duel drops preview and never starts lessons")
	check(m.intro.active, "duel intro")
	if m.sun_shadow:
		var figure = m.bodies[m.g.heroes[0].id].get_child(0).get_child(0).get_meta("sculpt")
		for part in figure.joints.torso.get_children():
			check(part.material_override.get_shader_parameter("venue_axis") == m.sun_shadow.key,"mixed outfit in scene lighting")
		var champion = m.g.heroes[0].duplicate()
		champion.look = 3
		var dressed = m.model.actor(champion,true)
		var glow = dressed.get_meta("sculpt").finery
		m.sun_shadow.watch(dressed,dressed.find_children("*","GeometryInstance3D",true,false))
		check(glow and not (glow.layers & m.sun_shadow.CASTER), "festival lights never cast shadows")
		dressed.free()
	touch_at(0, Vector2(800, 450), "down")
	touch_at(0, Vector2(800, 450), "up")
	check(m.intro.active and not m.opening_hand.active and m.chosen == -1, "tap cannot skip")
	m._process(m.intro.SWEEP + m.intro.DURATION + .1)
	check(m.opening_hand.active, "natural opening")
	m._process(m.opening_hand.LOT_TIME+.01)
	m._process(.9)
	var slot = m.opening_hand.center(1)
	touch_at(0, slot, "down")
	touch_at(0, slot, "up")
	check(m.opening_hand.marked == [1], "touch marks one card")
	var button = m.opening_hand.ACCEPT.get_center()
	touch_at(0, button, "down")
	touch_at(0, button, "up")
	m._process(2.6)
	check(not m.opening_hand.active and m.g.turn == 1, "touch locks in")
	for step in 180:
		if m.g.side == 0 and m.wait <= 0.:
			break
		m._process(.1)
	check(m.g.heroes[0].look == [4, 5, 4, 5, 4, 5], "battle")
	m._process(2.)
	# Let the deal's hit regions be replaced by the battle HUD before touching it.
	await process_frame
	await RenderingServer.frame_post_draw
	check(m.g.side == 0 and m.wait <= 0., "player can inspect after the deal")
	var pos = m.board_c[m.g.heroes[0].z]
	var finger = InputEventScreenTouch.new()
	finger.pressed = true
	finger.position = pos
	root.push_input(finger, true)
	check(h.preview_at(pos).is_empty(), "no tap preview")
	m.touch.started_ms -= m.touch.HOLD_MS + 1
	await process_frame
	await RenderingServer.frame_post_draw
	check(h.showing.get("id") == m.g.heroes[0].id and h.studio == null, "hold shows hero illustration")
	finger.pressed = false
	root.push_input(finger, true)
	print("FORGE_TOUCH ", n, " ERRORS ", errors)
	if errors:
		quit(1)
	else:
		m.finish()
