extends SceneTree
## Run with a real graphics device. Drive the public HUD through touch, mouse and keyboard.
var m
var h
var checks = 0

func check(ok,label):
	checks += 1
	if not ok:
		printerr("FAIL ",label)
		quit(1)
		assert(ok,str(label))

func draw():
	m.tick += .35
	h.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func press(id,mouse=false):
	await draw()
	check(id in h.buttons,[id,h.buttons.keys()])
	var rect = h.buttons[id]
	check(Rect2(0,0,1600,900).encloses(rect) and h.button_at(rect.get_center())==id,id)
	for down in [true,false]:
		var e = InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
		if mouse: e.button_index = MOUSE_BUTTON_LEFT
		e.position = rect.get_center()
		e.pressed = down
		root.push_input(e,true)

func key(code):
	for down in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = down
		root.push_input(e,true)

func open_battle():
	await press("begin")
	m._process(10.)
	await press("story_next")
	await press("story_next")
	check(m.opening_hand.active,"real draw")
	m._process(4.)
	m._process(1.)
	key(KEY_ENTER)
	for i in 100:
		m._process(maxf(.1,m.wait+.02))
		if m.g.side==0 and not m.opening_hand.active and m.wait<=0 and not m.g.drafting: break
	check(not m.g.drafting and m.g.side==0 and m.g.players[0].round==1,"first action")
	m._process(.1)
	check(m.classic.frames.turns.has(1),"actionable checkpoint")

func finish(win):
	m.g.hit(m.g.heroes[int(win)].z,31,true,"疲劳")
	m.journey.settle(m)
	m.wait = 0
	m.tick += 10.

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.animals = false
	m.handheld = true
	h = m.hud
	m.profile.hero = 6
	m.deck = m.DB.ROUTES[6][0]
	await press("wc_list")
	await press("wc_enroll")
	await open_battle()
	var start = m.classic.frames.turns[1]
	finish(false)
	await press("wc_favorite")
	await press("wc_report")
	check(h.section=="warbook" and h.war.ready and h.war.row.pinned,"favorite and report")
	await press("wc_tab_5")
	await press("wc_practice_1")
	check(m.classic.practice and m.classic.Snapshot.take(m.g)==start,"untouched saved turn")
	finish(true)
	await press("wc_repeat")
	check(m.classic.practice and m.classic.Snapshot.take(m.g)==start,"repeat with same starting point")
	finish(false)
	await press("wc_compare")
	check(h.war.row.tries==2 and h.war.row.wins==1 and h.war.tab==4,"compare")
	await press("wc_copy")
	await press("wc_save")
	check(m.profile.decks.size()==1 and m.deck==m.DB.ROUTES[6][0],"save copy and retain selection")
	await press("wc_edit")
	while m.profile.decks.size()<m.profile.LIMIT:
		m.profile.decks.append(m.profile.make_deck("样本"+str(m.profile.decks.size()),h.war.doc.config.counts))
	await draw()
	check(not h.buttons.has("wc_save") and h.buttons.has("wc_try"),"trial allowed at capacity")
	await press("wc_try")
	check(m.classic.practice and m.g.drafting,"trial from full editor")
	m.lobby()
	m.handheld = false
	await press("wc_tab_2",true)
	check(h.war.tab==2,"mouse tab")
	key(KEY_ESCAPE)
	check(h.war.view=="list","keyboard report back")
	await press("wc_filter_2")
	await press("wc_enroll")
	for i in 3:
		await open_battle()
		finish(true)
		if i<2:
			await press("start")
			await press("tour_path_"+str(i))
	await press("wc_season")
	check(m.profile.cups==1 and h.war.run_id>0,"crown linked")
	await draw()
	check(h.buttons.keys().filter(func(id):return id.begins_with("wc_open_")).size()==3,"three victories")
	await press("prev")
	await press("prev")
	await press("heroes")
	await press("wc_skills")
	check(h.war.hero==6 and h.war.view=="skills","hero hall")
	await press("prev")
	check(h.section=="heroes","return hall")
	print("CLASSIC_TOUCH_OK ",checks," ERRORS 0")
	m.finish()

func _initialize():
	call_deferred("run")
