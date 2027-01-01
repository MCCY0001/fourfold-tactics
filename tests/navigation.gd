extends "res://tests/chronicle_touch.gd"
## Real hit regions, with a deterministic end of battle for each return path.

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)


func finish_game(win=true):
	m.intro.finish(m)
	m.story_view.panel=""
	m.opening_hand.active=false
	m.g.winner=0 if win else 1
	m.wait=0.
	m.impact.final_at=m.tick-8.
	m.journey.settle(m)


func shot(name):
	await draw()
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/"+name+".png")


# Sample above the label, where a bare text link has no visible edge.
func has_button_rim(frame,rect):
	var scale=Vector2(frame.get_size())/Vector2(1600,900)
	for dy in 8:
		var lit=0
		for i in range(2,9):
			var point=rect.position+Vector2(rect.size.x*i*.1,dy)
			if frame.get_pixelv(Vector2i(point*scale)).get_luminance()>.4: lit+=1
		if lit>=5: return true
	return false


func encyclopedia_buttons():
	await press("book")
	await press("tab_book_2")
	await press("tribe_矮人")
	await shot("units")
	var frame=root.get_texture().get_image()
	for id in ["back","book_origin"]:
		var rect=h.buttons[id]
		check(has_button_rim(frame,rect),["visible when idle",id])
		for dx in [14,rect.size.x-14]:
			check(h.button_at(rect.position+Vector2(dx,rect.size.y*.5))==id,["button sides",id])
	var back=h.buttons.back
	tap(back.position+Vector2(14,back.size.y*.5))
	await draw()
	check(m.book and "tab_book_2" in h.buttons and not h.buttons.has("book_origin"),"one level back without duplicate shortcut")
	await press("tab_book_2")
	await draw()
	for i in h.buttons.size():
		key(KEY_TAB)
		if h.keyboard_id=="book_origin": break
	check(h.keyboard_id=="book_origin","keyboard reaches shortcut")
	key(KEY_ENTER)
	check(not m.book and h.section=="home","keyboard returns to menu")


func match_returns():
	var c=m.Campaign
	for mode in [c.DUEL,c.FLAGS,c.STORY,c.PUZZLE]:
		m.strategy=mode
		if c.fixed(mode): m.journey.pick(mode,2)
		var deck=m.deck
		var race=m.profile.hero
		m.begin_run()
		finish_game()
		await draw()
		if mode==c.DUEL:
			await shot("result")
			await press("result_back")
		elif mode==c.FLAGS: key(KEY_ESCAPE)
		elif mode==c.STORY: m.system_back()
		else: await press("story_select")
		check(m.screen=="menu" and h.section=="setup" and m.strategy==mode,["correct mode",mode])
		if c.fixed(mode): check(m.journey.selected(mode)==2,"retain completed page")
		else: check([m.deck,m.profile.hero]==[deck,race],"preserve selected loadout")
		m.lobby()


func pause_lookup():
	m.start(123,0)
	m.feedback.settle()
	key(KEY_ESCAPE)
	check(m.battle_settings and not m.confirm,"neutral escape pauses")
	await shot("pause")
	await press("book")
	await press("tab_book_0")
	await press("type")
	await press("tab4")
	await press("item6")
	await press("lookup_冲锋")
	await shot("charge")
	var frozen=m.tick
	m._process(1.)
	check(m.tick==frozen,"battle remains paused")
	await press("book_origin")
	check(not m.book and m.battle_settings and not m.battle_options_open,"return directly to pause")
	await press("battle_options")
	await press("options_tab_2")
	await shot("help")
	await press("controls")
	await press("settings_origin")
	check(m.battle_settings and not h.controls_open and not m.battle_options_open,"help shortcut")
	await press("menu")
	m.system_back()
	check(m.battle_settings and not m.confirm,"back from leave confirmation")
	await press("resume")
	m.profile.blocked=true
	finish_game()
	m.system_back()
	key(KEY_ESCAPE)
	await draw()
	check(m.screen=="battle" and m.journey.save_failed and not h.buttons.has("menu"),"cannot skip save")
	m.profile.blocked=false
	var board=m.g
	await press("start")
	check(m.g==board and m.journey.settled and m.screen=="battle" and m.g.winner==0,"retry only saves")
	var saved=m.profile.saga.duplicate(true)
	m.system_back()
	check(h.section=="setup" and saved==m.profile.saga,"return does not settle twice")
	m.lobby()


func origin_shortcuts():
	await press("modes")
	await press("road_setup")
	await press("road:atlas")
	await press("nav_origin")
	check(h.section=="setup","hero road to setup")
	h.activate("decks")
	await press("copy")
	await press("cut0")
	await press("nav_origin")
	check(h.modal=="discard","shortcut protects edits")
	await press("no")
	check(h.section=="editor" and h.draft.size()==19,"cancel keeps draft")
	await press("nav_origin")
	await press("yes")
	check(h.section=="setup" and h.modal=="","discard returns to source")
	m.lobby()


func championship():
	var c=m.Campaign
	m.strategy=c.FESTIVAL
	h.go("setup")
	var j=m.journey
	check(j.save_change(m,m.profile.saga.rev,"open",0,0,[0,0,3,0,m.profile.year,12]),"open tournament")
	for i in 3:
		var r=m.profile.saga.run
		if r.phase in ["gift","boon"]: check(j.save_change(m,m.profile.saga.rev,"take"),"take")
		r=m.profile.saga.run
		if r.grant: check(j.save_change(m,m.profile.saga.rev,"pass_grant"),"finish grant")
		if i>0: check(j.save_change(m,m.profile.saga.rev,"branch","camp" if i==1 else "market"),"station")
		r=m.profile.saga.run
		check(j.save_change(m,m.profile.saga.rev,"fight",r.choice),"battle")
		check(not j.Run.Camp.here(m.profile.saga.run,"market"),"no return after successful start")
		m.begin_run()
		finish_game()
		if i==2:break
		var pending=m.profile.saga.duplicate(true)
		if i==0:
			await press("result_back")
			await draw()
			check(not h.festival_view.playing and "cup:resume" in h.buttons,"pending reward in report")
			await press("cup:resume")
		else: await press("start")
		await draw()
		check("cup:chest" in h.buttons and m.profile.saga==pending,"unopened chest preserved")
		check(j.save_change(m,m.profile.saga.rev,"chest"),"open chest")
		check(j.save_change(m,m.profile.saga.rev,"take"),"receive")
	var original=m.g
	var before=m.profile.saga.history.duplicate(true)
	await press("try_crown")
	check(m.tryout!=null and m.strategy==c.DUEL,"try the winning deck")
	finish_game(false)
	await press("result_back")
	await draw()
	check(m.g==original and m.journey==j and m.strategy==c.FESTIVAL and "try_crown" in h.buttons,"restore crown result")
	await press("start")
	await draw()
	check("cup:again" in h.buttons and m.profile.saga.history==before,"return to report without duplicate award")
	await press("cup:archive")
	await press("cup:catalogue")
	await press("prev")
	check(h.festival_view.page=="archive","catalogue returns to edition")
	await press("cup:champion")
	finish_game()
	key(KEY_ESCAPE)
	await draw()
	check(h.festival_view.page=="archive" and "cup:champion" in h.buttons,"return to the same archive")


func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.reduced_motion=true
	m.handheld=true
	m.quiet=true
	m.animals=false
	h=m.hud
	await encyclopedia_buttons()
	await origin_shortcuts()
	await pause_lookup()
	await match_returns()
	await championship()
	print("NAVIGATION_OK ",count)
	m.finish()
