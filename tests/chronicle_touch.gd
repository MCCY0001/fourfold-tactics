extends SceneTree
## Run with a graphics device, just like interaction.gd. Use the real
## viewport button rectangles and the touch pointer for all navigation.
var m
var h
var count = 0


func check(ok, what):
	count += 1
	if not ok:
		printerr("FAIL ",what)
		quit(1)
		assert(ok,what)


func draw():
	h.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw


func tap(p):
	for down in [true,false]:
		var e = InputEventScreenTouch.new()
		e.position = p
		e.pressed = down
		root.push_input(e,true)


func swipe(from, to):
	var down = InputEventScreenTouch.new()
	down.position = from
	down.pressed = true
	root.push_input(down,true)
	var drag = InputEventScreenDrag.new()
	drag.position = to
	root.push_input(drag,true)
	var up = InputEventScreenTouch.new()
	up.position = to
	root.push_input(up,true)


func press(id):
	if m.intro.interlude:m._process(m.intro.FADE_END)
	if m.page_fade.covered():m._process(m.page_fade.END-m.page_fade.age)
	await draw()
	check(h.buttons.has(id),["missing",id,h.buttons.keys()])
	var rect = h.buttons[id]
	check(Rect2(0,0,1600,900).encloses(rect),["outside display",id])
	check(h.button_at(rect.get_center())==id,["covered",id])
	tap(rect.get_center())


func _initialize():
	call_deferred("run")


func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.quiet=true
	m.handheld=true
	m.set_process(false)
	h=m.hud
	var reader=h.library.reader
	m.story_view.show_panel(m,"opening")
	for i in 2: await press("story_next")
	await press("story_prev")
	check(m.story_view.cursor==1,"single page back")
	await press("story_skip")
	await press("heroes")
	await press("race5")
	await press("hero_bio")
	await draw()
	check(m.book and reader.volume==8 and reader.leaf>0,"character lookup")
	await press("back")
	check(h.section=="heroes" and h.trying==5,"keep fitting")
	await press("prev")
	await press("book")
	await press("tab_book_0")
	await draw()
	var origin = h.buttons.item0.get_center()
	var held=InputEventScreenTouch.new()
	held.pressed=true
	held.position=origin
	root.push_input(held,true)
	m.touch.started_ms-=m.touch.HOLD_MS+1
	await draw()
	check(h.library.atlas.hovering=="0","long press previews a card")
	held.pressed=false
	root.push_input(held,true)
	check(h.library.detail<0,"long press does not open a card")
	swipe(origin+Vector2(0,305),origin)
	await draw()
	check(h.library.detail<0 and h.library.atlas.scrolls[0]>0,"drag scrolls without selecting")
	var id=h.buttons.keys().filter(func(k):return k.begins_with("item"))[0]
	await press(id)
	await draw()
	check(not h.buttons.has("card_tale") and not h.buttons.has("show_card_art"),"no story or illustration buttons")
	check(h.buttons.story_text.position.y==536 and h.buttons.story_text.end.y<=766,"inline story below rules")
	await press("artwork")
	check(h.artwork==h.library.detail,"card face opens illustration")
	tap(Vector2(100,100))
	await press("story_text")
	await press("back")
	check(h.library.detail==int(id.substr(4)),"restore card from its story")
	await press("back")
	await draw()
	check(h.library.atlas.scrolls[0]==305. and h.buttons.has(id),"restore scrolled row")
	swipe(origin,origin+Vector2(0,305))
	await press("item0")
	await press("story_text")
	await draw()
	check(reader.card==0,"a weapon also has a readable story")
	await press("back")
	await press("back")
	await press("type")
	await press("tab4")
	await press("item6")
	await draw()
	var keyword = h.buttons["lookup_冲锋"].get_center()
	var hold = InputEventScreenTouch.new()
	hold.pressed = true
	hold.position = keyword
	root.push_input(hold,true)
	m.touch.started_ms -= 1000
	await draw()
	check(m.touch.subject.get("slot","") == "lookup_冲锋", "hold keyword for definition")
	hold.pressed = false
	root.push_input(hold,true)
	check(h.library.page == h.library.CARDS, "releasing a held keyword stays on card")
	await press("lookup_冲锋")
	check(h.library.term=="冲锋" and h.library.page==h.library.TERMS,"card to dictionary")
	await press("example_6")
	await press("back")
	await press("back")
	check(m.group==4 and m.entry==6 and h.library.page==h.library.CARDS,"back to card")
	await press("back")
	await press("item4")
	await press("story_text")
	check(reader.card==4 and not h.active_filter(),"lore panel owns input")
	await press("show_painting")
	check(h.artwork==4,"full illustration")
	tap(Vector2(100,100))
	await press("related_volume")
	check(reader.volume==1 and reader.return_card==4,"associated chapter")
	await draw()
	var first = reader.leaf
	swipe(Vector2(954,343),Vector2(968,713))
	check(reader.leaf==first,"vertical slip keeps page")
	swipe(Vector2(954,343),Vector2(208,360))
	check(reader.leaf==first+1 and reader.volume==1,"swipe ending in contents turns once")
	swipe(Vector2(700,350),Vector2(1223,342))
	check(reader.leaf==first,"reverse swipe")
	await press("pgnext")
	await press("font_size")
	await press("font_size")
	check(reader.leaf==first+1,"round-trip type size retains text")
	await press("font_size")
	await press("replay_opening")
	await press("story_skip")
	check(m.book and reader.large and reader.volume==1,"replay returns")
	await press("back")
	check(reader.card==4,"restore from history")
	await press("back")
	check(m.book and m.group==4 and m.entry==4,"restore original group")
	await press("back")
	await press("back")
	await press("tab_book_4")
	for i in reader.Book.VOLUMES.size():
		await press("volume_"+str(i))
		await draw()
		check(reader.volume==i,"volume by title")
	await press("book_origin")
	await press("modes")
	await press("mode_down")
	m._process(.25)
	await press("game2")
	for i in 8:
		await press("episode_"+str(i))
		await draw()
		check(m.journey.story==i,"story selection")
	await press("page_background")
	await draw()
	check(reader.volume==8 and reader.leaf>0,"closing volume")
	await press("back")
	await press("episode_1")
	await press("begin")
	m._process(10.)
	check(m.story_view.panel=="duel" and m.g.drafting,"voiced introduction before dialogue")
	for i in 4:
		check(m.story_view.cursor==i,"click pacing")
		await press("story_next")
	check(m.opening_hand.active and m.g.drafting,"deal")
	m._process(m.opening_hand.LOT_TIME+.01)
	m._process(1.)
	tap(m.opening_hand.ACCEPT.get_center())
	m._process(3.)
	for step in 160:
		if m.g.side==0 and m.wait<=0.: break
		m._process(.25)
	check(not m.opening_hand.active and m.g.side==0,"no skipped actions")
	await press("objective")
	await press("goal_lore")
	check(m.book and reader.card==69 and m.battle_settings,"mission card")
	await press("back")
	check(not m.battle_settings and m.story_view.panel=="goal","mission lore returns to objective")
	await press("resume_goal")
	await press("battle_settings")
	await press("battle_options")
	await press("options_tab_2")
	await press("realm_story")
	await draw()
	check(m.book and reader.volume==4,"arena history")
	await press("back")
	m.system_back()
	check(m.battle_settings and not m.battle_options_open,"back from options stays paused")
	await press("resume")
	check(m.can_inspect(),"return to board")
	m.history.clear()
	for i in 22:
		m.history.add(m.g,m.history.unit_label(m.g.heroes[0]),"移动",{"name":"1 格"},0,{"action_round":mini(i+1,11)})
	m.history.add(m.g,m.history.unit_label(m.g.heroes[0]),"部署",m.history.card_label(4,0))
	await draw()
	check(m.history.panel.size.y<=64 and not m.history.expanded and h.buttons.has("log_toggle"),"one compact event")
	await press("log_toggle")
	await draw()
	var start=m.history.panel.get_center()
	var turn=m.g.turn
	swipe(start,start+Vector2(0,155))
	await draw()
	check(m.history.offset>0 and m.g.turn==turn and not m.book,"scroll older without tapping through")
	# From the first visible event we have enough travel to cross every
	# remaining row, including a page where each event has a divider.
	swipe(m.history.panel.position+Vector2(74,88),h.end_button().get_center())
	await draw()
	check(m.g.turn==turn and m.history.expanded and not m.history.can_go_back,"swipe to oldest entry without ending turn")
	m.system_back()
	await draw()
	check(not m.history.expanded and m.history.offset==0 and not m.battle_settings,"back collapses to latest entry")
	await press("log_toggle")
	await draw()
	var row = h.buttons.keys().filter(func(id):return id.begins_with("tale_4_"))
	check(not row.is_empty(),"inspect public action")
	await press(row[0])
	check(m.book and reader.card==4,"deployed troop's story")
	await press("back")
	check(not m.book and m.can_inspect(),"direct return from troop to match")
	await press("battle_settings")
	await press("menu")
	await press("leave")
	await press("modes")
	await press("mode_up")
	m._process(.25)
	await press("game3")
	await press("episode_0")
	await press("begin")
	m._process(10.)
	await draw()
	check(not h.buttons.has("story_skip"),"no dialogue shortcut")
	for i in m.story_view.lines.size():await press("story_next")
	check(not m.g.drafting and m.g.turn==1,"riddle")
	await draw()
	check(h.buttons.objective.get_center().x==800 and h.buttons.objective.position.y==h.CampaignView.SCORE_BOX.position.y,"riddle below the opponent")
	await press("objective")
	check(m.story_view.panel=="goal","the whole riddle bar opens the original hints")
	await press("restart_fragment")
	check(m.feedback.count==0 and m.feedback.started<0,"instant restart, no re-deal")
	await draw()
	check(m.g.players[0].hand==m.Campaign.RIDDLES[0].hand and m.g.turn==1 and m.story_view.panel=="" and m.wait==0.,"quick retry")
	await press("skill")
	tap(m.board_c[40])
	for frame in 62: m._process(.04)
	for cast in 2:
		await draw()
		tap(h.card_rect(1).get_center())
		await draw()
		check(m.chosen==1 and 41 in m.aim,["trap or ice",cast,m.aim])
		tap(m.board_c[41])
		for frame in 62: m._process(.04)
	for z in [37,38]:
		await draw()
		tap(m.board_c[z])
	for frame in 50: m._process(.04)
	await draw()
	if m.focused != 38: tap(m.board_c[38])
	tap(m.board_c[40])
	await press("pay")
	for frame in 154: m._process(.04)
	check(m.g.winner==0 and m.profile.puzzle_clear==1,"wind/iron trap")
	await press("story_select")
	await press("game4")
	await press("cup:len:3")
	await press("cup:open")
	m.tick+=3.
	await press("cup:peek:0:0")
	await press("cup:take:0")
	m.tick+=3.
	await press("cup:fight:0")
	m._process(10.)
	await press("story_next")
	await press("story_next")
	check(m.opening_hand.active,"festival has an opening deal")
	m.opening_hand.active=false
	m.g.confirm_opening([])
	m.g.heroes[0].hp=13
	m.g.winner=0
	m.wait=0.
	m.tick+=9.
	m.journey.settle(m)
	await press("start")
	m._process(1.)
	await draw()
	check("cup:chest" in h.buttons and m.profile.festival.is_empty(),"pilgrimage reward")
	await press("cup:settings")
	await press("abandon_festival")
	await press("no")
	check(not m.profile.saga.run.is_empty(),"keep run")
	await press("abandon_festival")
	await press("yes")
	check(m.profile.saga.run.is_empty() and m.profile.saga.history.back().result=="退赛","deliberate withdrawal")
	await draw()
	check("cup:open" in h.buttons and "road_setup" not in h.buttons,"direct signup after withdrawal")
	print("CHRONICLE_TOUCH_OK ",count)
	m.finish()
