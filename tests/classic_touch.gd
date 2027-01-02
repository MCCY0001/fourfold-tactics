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
	if id=="review" and m.journey.review<0:
		check(rect.end.y<h.buttons.start.position.y and rect.end.x<1262,"review stays above actions and inside the centered ribbon")
		for other in h.buttons:
			if other!=id:check(not rect.intersects(h.buttons[other]),["review overlaps",other])
	check(Rect2(0,0,1600,900).encloses(rect) and h.button_at(rect.get_center())==id,id)
	for down in [true,false]:
		var e = InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
		if mouse: e.button_index = MOUSE_BUTTON_LEFT
		e.position = rect.get_center()
		e.pressed = down
		root.push_input(e,true)

func forge_flow():
	m.lobby()
	var a=m.journey.Path.write(m.profile.saga,1)
	var style=m.journey.Path.create(a,"借甲反冲")
	var cards=m.DB.preset(m.DB.ROUTES[1][2],1).counts
	check(m.Tryout.launch(m,1,cards,style,"借甲反冲"),"launch foundry")
	for round_id in 2:
		m.intro.finish(m)
		m.story_view.panel=""
		m.opening_hand.active=false
		m.g.research.forge.record(m.g.research,8,"临时甲增伤",[111,48])
		m.g.research.forge.damage_gain["临时甲增伤"]=2
		m.g.winner=1
		m.journey.settle(m)
		m.wait=0.
		m.impact.final_at=m.tick-8.
		await press("review")
		await press("review")
		if round_id==0:
			await press("try_edit")
			await draw()
			var drafted=h.draft.duplicate()
			var rect=h.buttons.cut0
			for down in [true,false]:
				var pointer=InputEventMouseButton.new()
				pointer.button_index=MOUSE_BUTTON_LEFT
				pointer.position=rect.get_center()
				pointer.pressed=down
				root.push_input(pointer,true)
				if down:await create_timer(.55).timeout
			check(h.draft==drafted and drafted[0]==m.tryout.draft_core,"hold pins without cutting")
			await press("cut1")
			check(h.draft.size()==19,"tap still cuts")
			await press("undo")
			await press("save")
	check(m.tryout.style(m).signature=="临时甲增伤","auto signature")
	await press("review")
	await press("review_deck")
	await press("road:sign_list")
	await press("road:signature:0")
	await draw()
	check(h.road.page=="versions" and h.road.sign_page<0,"signature belongs to deck")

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
	const Legacy=preload("res://tests/legacy_records.gd")
	check(Legacy.add(m.profile),"old report")
	m.profile.classic.progress[18]={"level":2,"origin":1}
	await draw()
	check(not h.buttons.has("wc_list"),"no standalone entry")
	await press("modes")
	await press("game4")
	await press("cup:archive")
	await press("cup:legacy:1")
	for i in range(1,5):
		await press("cup:tab:"+str(i),i==2)
		check(h.festival_view.legacy.tab==i,"read-only details")
	await press("cup:close_report")
	await press("cup:back")
	await press("cup:len:3")
	await draw()
	check("cup:len:5" in h.buttons and "cup:len:8" in h.buttons and not h.buttons.has("switch_cup"),"one enrollment")
	m.lobby()
	await press("heroes")
	await press("race6")
	await press("road:home")
	var a=m.journey.Path.write(m.profile.saga,6)
	m.journey.Path.crown(a,{"year":17,"cards":[{"k":79,"mod":0}],"signs":[],"lane":0,"length":3,"diff":0},true)
	await press("road:crowns")
	await press("road:test_crown")
	check(m.screen=="battle" and m.tryout!=null,"one click")
	m.intro.finish(m)
	m.story_view.panel=""
	m.opening_hand.active=false
	m.g.winner=0
	m.journey.settle(m)
	m.wait=0.
	m.impact.final_at=m.tick-8.
	await press("try_save")
	await press("try_edit")
	check(h.testing_deck() and not h.input.visible,"no naming")
	await press("prev")
	await press("try_edit")
	await press("cut1")
	await draw()
	var add=h.buttons.keys().filter(func(id):return id.begins_with("add") and int(id.substr(3)) not in h.original)
	check(not add.is_empty(),"available replacement")
	await press(add[0])
	await press("save")
	check(m.screen=="battle" and m.tryout.previous.size()>0,"edit starts rematch")
	m.intro.finish(m)
	m.story_view.panel=""
	m.opening_hand.active=false
	m.g.winner=1
	m.journey.settle(m)
	m.wait=0.
	m.impact.final_at=m.tick-8.
	await press("try_delta")
	m.system_back()
	check(m.tryout.detail<0 and m.screen=="battle","dismiss changes before leaving")
	await press("try_save")
	var expected=m.tryout.counts.duplicate()
	await press("review")
	await press("review_deck")
	await draw()
	check(h.road.page=="versions" and not h.buttons.has("road:link") and h.road.index==1,"current bookmarked deck")
	await press("prev")
	check(m.screen=="battle" and m.journey.review==0,"review returns from deck history")
	m.system_back()
	check(m.journey.review<0 and m.tryout!=null,"back to trial result")
	await press("result_back")
	check(m.tryout==null and h.section=="heroes" and h.road.page=="crowns" and h.trying==6,"back to championship")
	await press("nav_origin")
	await press("decks")
	await press("road:collection")
	await press("road:test_version")
	check(m.screen=="battle" and m.journey.identity.cards==expected,"same list after revisiting")
	m.intro.finish(m)
	m.story_view.panel=""
	m.opening_hand.active=false
	m.g.winner=1
	m.journey.settle(m)
	m.wait=0.
	m.impact.final_at=m.tick-8.
	m.system_back()
	check(m.screen=="menu" and h.section=="decks" and h.road.page=="versions" and h.road.index==1,"version source restored")
	await forge_flow()
	print("CLASSIC_TOUCH_OK ",checks," ERRORS 0")
	m.finish()

func _initialize():
	call_deferred("run")
