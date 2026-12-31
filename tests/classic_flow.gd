extends SceneTree
## Disposable on-disk profile, real main scene, all three entry paths and archive rotation.
const Main = preload("res://main.tscn")
const Snapshot = preload("res://src/core/classic_snapshot.gd")
const DB = preload("res://data/cards.gd")
var m
var h
var p
var path = ""
var checks = 0
var failed = 0
var graphics = false

func check(ok,label):
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ",label)

func show_page(name,button):
	if not graphics: return
	m.tick += 1
	h.queue_redraw()
	await process_frame
	await process_frame
	check(button in h.buttons and h.button_at(h.buttons[button].get_center())==button,[name,button,h.buttons.keys()])
	if OS.get_environment("CLASSIC_SCREENSHOTS")=="1":
		root.get_texture().get_image().save_png("res://build/classic_"+name+".png")

func enter():
	m = Main.instantiate()
	m.profile.path = path
	root.add_child(m)
	m.set_process(false)
	p = m.profile
	p.volatile_mode = false
	p.prologue_seen = true
	m.quiet = true
	m.animals = false
	h = m.hud
	m.story_view.panel = ""
	m.lobby()

func setup_classic():
	h.activate("wc_list")
	h.activate("wc_enroll")
	m.begin_run()
	check(m.classic.active and not m.classic.practice and m.g.drafting,"formal run")

func finish(win):
	m.intro.active = false
	m.opening_hand.active = false
	m.wait = 0
	var loser = m.g.heroes[int(win)]
	m.g.hit(loser.z,loser.hp+2,true,"疲劳")
	m.journey.settle(m)
	m.journey.settle(m)
	check(m.journey.settled and m.classic.committed,"committed")

func sixth():
	m.intro.active = false
	check(m.g.confirm_opening([]),"redraw")
	for i in 12:
		if m.g.side==0:
			m.classic.capture(m)
			if m.g.players[0].round==6: break
		m.g.act("end")
	check(m.classic.frames.turns.size()==6,"six human turns")
	var before = m.classic.frames.turns[6]
	m.g.players[0].energy -= 1
	m.classic.capture(m)
	check(before.players[0].energy==6,"stable checkpoint")
	return before

func run():
	path = "user://classic-test-%d.cfg"%Time.get_ticks_usec()
	graphics = DisplayServer.get_name()!="headless"
	enter()
	p.hero = 6
	m.deck = DB.ROUTES[6][0]
	await show_page("home","wc_list")
	setup_classic()
	m.g.heroes[0].hp = 16
	finish(true)
	await show_page("advance","start")
	m.journey.proceed(m)
	h.activate("tour_path_1")
	m.begin_run()
	check(m.g.heroes[0].hp==18 and m.g.heroes[0].armor==4,"second armor")
	finish(true)
	m.journey.proceed(m)
	m.begin_run()
	check(m.g.heroes[0].hp==25 and m.stage==2,"final rest")
	var opening = Snapshot.take(m.g)
	var original = sixth()
	var previous = p.festival.duplicate(true)
	var before_final = p.saga.duplicate(true)
	p.blocked = true
	m.g.hit(m.g.heroes[0].z,50,true,"疲劳")
	m.journey.proceed(m)
	check(p.saga==before_final,"failed final leaves hero road untouched")
	check(m.journey.save_failed and m.screen=="battle" and p.year==16 and p.festival==previous and p.classic.rows.size()==2,"failure rolls back")
	m.lobby()
	check(m.screen=="battle","no escape past failed save")
	p.blocked = false
	m.journey.settle(m)
	await show_page("loss","wc_report")
	check(p.year==17 and p.cups==0 and p.festival.is_empty(),"loss ends year")
	check(p.classic.rows.size()==3 and p.classic.rows[0].run==p.classic.rows[2].run,"linked season")
	var road = p.saga.roads[6]
	check(road.games==3 and road.won==2 and road.cups==0 and road.rivals.size()==2,"single record after retry")
	var career = p.saga.duplicate(true)
	var id = p.classic.rows[0].id
	m.lobby()
	p.hero = 0
	m.deck = 3
	setup_classic()
	m.lobby()
	var tour = p.festival.duplicate(true)
	var prefs = [p.hero,m.deck,m.layout,m.previous]
	h.activate("wc_list")
	await show_page("list","wc_open_"+str(id))
	h.activate("wc_open_"+str(id))
	check(h.war.ready,"compatible")
	for i in 6:
		h.activate("wc_tab_"+str(i))
		await show_page("tab"+str(i),"wc_practice_6" if i==5 else "wc_edit")
	check(not m.classic.launch(m,id,7) and not m.classic.launch(m,id,3,DB.preset(3,6).counts),"invalid practice rejected")
	h.activate("wc_practice_6")
	await show_page("board","battle_settings")
	check(m.classic.practice and m.g.report!=null and not m.g.drafting,"practice turn")
	check(Snapshot.take(m.g)==original,"turn six exact")
	check(m.g.research==null,"practice never tracks hero road tactics")
	m.g.heroes[0].hp = 1
	m.lobby()
	check(h.section=="warbook" and p.classic.rows[0].tries==0,"practice abandon")
	h.activate("wc_practice_6")
	check(Snapshot.take(m.g)==original,"untouched source")
	m.g.spawn(165,0,40)
	m.g.spawn(166,0,39)
	m.g.end_effects()
	finish(true)
	await show_page("learned","wc_repeat")
	check(p.classic.progress.get(20,{}).get("level")==1,"practice learned")
	m.journey.proceed(m)
	h.activate("wc_practice_0")
	check(Snapshot.take(m.g)==opening,"opening exact")
	finish(false)
	m.lobby()
	h.activate("wc_edit")
	check(h.edit_race()==6 and h.draft.size()==20 and h.slot==-1,"uses original hero")
	var cards = DB.preset(DB.ROUTES[6][2],6).counts
	h.draft.clear()
	for k in DB.LIST:
		for i in cards[k]: h.draft.append(k)
	await show_page("editor","wc_try")
	h.activate("wc_try")
	check(m.classic.practice and m.classic.counts==cards,"alternate list")
	check(m.g.first_side==opening.first_side and m.g.players[1]==opening.players[1] and m.g.heroes[0].hp==25,"fixed opening resources")
	finish(true)
	h.war.action(h,"wc_copy")
	h.input.text = "第六轮"
	var total = p.decks.size()
	h.activate("wc_save")
	check(p.decks.size()==total+1 and p.decks.back().counts==cards,"save separate deck")
	for i in 5:
		h.activate("wc_practice_6")
		finish(i%2==0)
		m.journey.proceed(m)
	var doc = p.archive.report(p,id)
	check(doc.attempts.size()==5 and doc.attempts[0].number==8 and doc.attempts[4].number==4,"last five practices")
	await show_page("practice","wc_copy")
	check(p.classic.rows[0].tries==8 and p.classic.rows[0].wins==5 and p.classic.rows.size()==3,"cumulative")
	check(p.saga==career,"eight practice attempts leave the hero road unchanged")
	check(p.festival==tour and p.year==17 and p.cups==0 and prefs==[p.hero,m.deck,m.layout,m.previous],"no formal mutation")
	h.activate("wc_pin")
	check(p.classic.rows[0].pinned,"favorite")
	m.free()
	enter()
	check(p.saga==career,"practice isolation survives disk reload")
	check(p.festival==tour and p.classic.rows[0].pinned and p.classic.rows[0].tries==8,"reload archive")
	check(p.archive.read(p,id,"turns").turns[6]==original,"exact disk restore")
	p.hero = 6
	m.deck = DB.ROUTES[6][2]
	for i in 6:
		setup_classic()
		if i==1:
			m.g.side = 0
			m.g.spawn(165,0,40)
			m.g.spawn(166,0,39)
			m.g.players[0].energy = 2
			m.g.end_effects()
		finish(false)
		m.lobby()
	check(p.classic.progress[20].level==2,"formal loss can master")
	check(p.classic.rows.filter(func(r):return r.full).size()==6,"last 5 plus favorite")
	var old = p.classic.rows[5]
	check(not old.full and p.archive.read(p,old.id,"turns").is_empty() and not p.archive.report(p,old.id).is_empty(),"only remove checkpoints")
	h.activate("wc_list")
	h.activate("wc_open_"+str(id))
	h.activate("wc_pin")
	check(h.war.confirm_unpin and p.archive.find_row(p,id).full,"confirmation before expiry")
	h.activate("wc_pin")
	check(not p.archive.find_row(p,id).full and p.archive.report(p,id).attempts.size()==5,"unpin outside window")
	var damaged = FileAccess.open(p.archive.file(p,p.classic.rows[0].id,"turns"),FileAccess.WRITE)
	damaged.store_string("incomplete")
	damaged.close()
	h.war.open_report(h,p.classic.rows[0].id)
	check(not h.war.ready and not h.war.doc.is_empty(),"corrupt replay leaves report")
	check(p.save(m),"final save")
	m.free()
	var folder = DirAccess.open(path+".classic")
	for file in folder.get_files(): folder.remove(file)
	DirAccess.remove_absolute(path+".classic")
	DirAccess.remove_absolute(path)
	print("CLASSIC_FLOW_OK ",checks," ERRORS ",failed)
	quit(int(failed>0))

func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","0")
	call_deferred("run")
