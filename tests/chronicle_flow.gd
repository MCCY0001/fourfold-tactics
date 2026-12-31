extends SceneTree
## Real profile format, disposable path, real touch/keyboard events. Never
## open or replace user://fourfold-tactics-v4.cfg, even on first-launch tests.
const Main = preload("res://main.tscn")
const C = preload("res://data/campaign.gd")
const Text = preload("res://data/chronicle.gd")
const Voices = preload("res://data/troop_voices.gd")
var m
var h
var count = 0
var failed = 0
var path = ""


func check(ok, what):
	count += 1
	if not ok:
		printerr("FAIL ",what)
		failed += 1


func key(code, held = false):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	e.echo = held
	root.push_input(e,true)


func tap(point):
	for down in [true,false]:
		var e = InputEventScreenTouch.new()
		e.pressed = down
		e.position = point
		root.push_input(e,true)


func enter():
	m = Main.instantiate()
	m.profile.path = path
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	h = m.hud


func leave():
	m.free()


func opening():
	OS.set_environment("FOURFOLD_TACTICS_TEST","0")
	enter()
	check(m.story_view.panel=="opening" and not m.profile.prologue_seen,"real first entry")
	key(KEY_RIGHT,true)
	check(m.story_view.cursor==0,"ignore key repeat")
	tap(Vector2(710,650))
	check(m.story_view.cursor==1,"one tap")
	key(KEY_LEFT)
	check(m.story_view.cursor==0,"go back")
	for i in Text.PROLOGUE.size():
		check(m.story_view.cursor==i,"opening frame")
		key(KEY_SPACE)
	check(m.profile.prologue_seen and m.screen=="menu" and m.story_view.panel=="","read to end")
	leave()
	enter()
	check(m.story_view.panel.is_empty() and m.profile.prologue_seen,"seen on reload")
	m.book = true
	h.library.open_volume(4)
	h.library.reader.select(h,"replay_opening")
	tap(m.story_view.SKIP.get_center())
	check(m.book and h.library.page==h.library.WORLD and h.library.reader.volume==4 and m.story_view.panel=="","replay in context")
	h.book_back()
	leave()
	DirAccess.remove_absolute(path)
	enter()
	m.system_back()
	leave()
	enter()
	check(m.story_view.panel=="" and m.profile.prologue_seen,"skip remembered on fresh profile")


func reading():
	var reader = h.library.reader
	for big in [false,true]:
		reader.large=big
		for v in Text.VOLUMES.size():
			reader.go(v)
			var pages = reader.pages(h.bold)
			var rebuilt = ""
			for page in pages:
				check(not page.is_empty() and not page.back().heading,"keep heading with text")
				for row in page:
					rebuilt+=row.text
					var width = h.bold.get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,row.size).x
					check(width<=reader.WIDTH and row.y<=reader.BOTTOM,["page bounds",v,row.text])
			check(rebuilt==Text.VOLUMES[v].replace("\n","").replace("## ",""),["every line",v,big])
			for i in pages.size()-1:
				reader.turn(h,1)
			check(reader.volume==v and reader.leaf==pages.size()-1,"next leaf")
		for i in 8:
			reader.go(8,h.H.ALL[i].name+" ·")
			var page = reader.locate(h.bold)[reader.leaf]
			check(page.any(func(row):return row.heading and row.text.begins_with(h.H.ALL[i].name+" ·")),["hero anchor",i])
		for chapter in C.PAGES+C.RIDDLES:
			reader.go(chapter.volume,chapter.topic)
			var linked = reader.locate(h.bold)[reader.leaf]
			check(linked.any(func(row): return row.heading and chapter.topic in row.text),["story reference",chapter.title,big])
	var tales = {}
	var speech = {}
	var crests = {}
	for k in h.D.LIST:
		var d = h.C[k]
		var info=d.lore
		check(info.land in range(8) and info.chapter in range(1,9) and info.craft in ["创生","铭刻"],["lore",k])
		check(not d.story.is_empty() and info.text.length()>=18 and info.text not in tales,["unique tale",k])
		check(d.race<0 or info.land==d.race,["homeland",k])
		tales[info.text]=true
		if k in h.D.ARMY:
			check(info.quote not in speech and k in Voices.LINES and Voices.LINES[k].size()==2,["speech",k])
			speech[info.quote]=true
		reader.card=k
		reader.related(h)
		check(reader.return_card==k and reader.volume==info.chapter and reader.card<0,"card to book")
		var anchor = reader.anchor
		var linked = reader.locate(h.bold)[reader.leaf]
		check(not anchor.is_empty() and linked.any(func(row): return row.heading and anchor in row.text),["card reference",k])
		check(not h.library.back() and reader.card==k and reader.return_card<0,"return to same card")
		check(not h.library.back() and reader.card<0,"return to gallery")
		if k in h.D.TALE_ART:
			var crop=h.source_crop(k,Rect2(0,0,300,400))
			check(crop[0] in h.TALE_SHEETS and Rect2(Vector2.ZERO,crop[0].get_size()).encloses(crop[1]),["paint",k])
			crests[[crop[0],crop[1]]]=true
	check(crests.size()==16 and tales.size()==168 and speech.size()==79,"full gallery")
	reader.large = false


func continuation():
	m.strategy=C.STORY
	m.stage=7
	check(m.journey.next_page(m)==0,"visiting the final page first is not completion")
	m.profile.story_clear=251
	m.stage=2
	check(m.journey.next_page(m)<0,"finishing the last missing chapter")
	m.profile.story_clear=0
	m.strategy=C.DUEL
	m.profile.hero=6
	m.deck=17
	m.layout=0
	h.activate("modes")
	h.activate("game2")
	h.activate("episode_2")
	m.begin_run()
	var g=m.g
	check(m.layout==1 and m.stage==2 and g.heroes[0].race==2 and m.profile.hero==6 and m.deck==17,"story borrows correct deck")
	tap(Vector2(713,494))
	check(m.intro.active and not m.opening_hand.active,"panorama protected")
	m.intro.finish(m)
	m._process(35.)
	check(m.story_view.panel=="duel" and g.turn==0 and m.story_view.cursor==0,"no autoplay")
	m.command("end")
	for i in 4:
		check(m.story_view.cursor==i and m.story_view.panel=="duel" and g.turn==0,"line stays put")
		tap(Vector2(700,665))
	check(m.opening_hand.active and g.drafting and m.story_view.panel.is_empty(),"lot draw after story")
	g.confirm_opening([])
	m.opening_hand.active=false
	var before=g.turn
	m.story_view.objective(m)
	m.command("end")
	m._process(2.)
	check(g.turn==before and not m.can_inspect(),"goal pauses")
	key(KEY_ESCAPE)
	check(m.story_view.panel=="" and not m.battle_settings,"resume")
	g.winner=0
	m.journey.settle(m)
	m.journey.proceed(m)
	check(m.stage==3 and m.intro.active and g.heroes[0].race==3,"advance historical cast")
	g.winner=1
	m.journey.proceed(m)
	check(m.stage==3 and m.profile.story_clear==4,"retry keeps page")
	m.lobby()
	check(m.layout==0 and m.profile.hero==6 and m.deck==17,"free setup restored")
	leave()
	enter()
	check(m.layout==0 and m.profile.hero==6 and m.deck==17 and m.profile.story_clear==4,"story save isolated")
	h.activate("modes")
	h.activate("game3")
	h.activate("episode_0")
	m.begin_run()
	m.intro.finish(m)
	tap(m.story_view.SKIP.get_center())
	check(m.g.side==0 and m.g.players[0].hand==C.RIDDLES[0].hand and not m.opening_hand.active and m.g.turn==1,"fixed fragment")
	m._process(.5)
	check(not m.feedback.announced and m.feedback.empty_at<0,"no empty-pile alarm during a puzzle")
	m.command("end")
	check(m.g.winner==1 and not m.g.drafting,"one action only")
	m.journey.proceed(m)
	check(m.stage==0 and m.profile.puzzle_clear==0,"retry riddle")
	m.intro.finish(m)
	key(KEY_SPACE)
	key(KEY_SPACE)
	m.command("skill",-1,40)
	check(not m.g.pending_magic.is_empty() and m.profile.puzzle_clear==0,"no win before breath lands")
	for cmd in [["card",1,41],["card",1,41],["walk",37,38],["hit",38,40,true]]:
		for i in 35: m._process(.1)
		m.command.callv(cmd)
	for i in 45:
		m._process(.1)
	check(m.g.winner==0 and m.profile.puzzle_clear==1,"trap contact settles the fragment")
	m.lobby()
	h.activate("modes")
	h.activate("game0")
	m.begin_run()
	check(m.g.objective==null and m.layout==0 and m.g.skill_access==[true,true] and m.g.heroes[0].race==6,"no rule leakage")
	m.lobby()


func cup():
	h.activate("modes")
	h.activate("game4")
	# An existing pre-upgrade tournament remains playable, including non-pilots.
	m.journey.enroll(m)
	m.begin_run()
	var t=m.profile.festival
	check(m.journey.valid_tour(t) and m.stage==0 and t.race==6,"valid draw")
	var invalid=t.duplicate(true)
	invalid.foes[2]=invalid.foes[3]
	check(not m.journey.valid_tour(invalid),"reject duplicated foe")
	var saved=t.cards.duplicate()
	m.g.winner=0
	m.g.heroes[0].hp=13
	m.journey.settle(m)
	m.journey.settle(m)
	check(t.hp==13 and t.round==1 and t.choice==-1 and m.profile.cups==0,"waiting for choice once")
	m.lobby()
	m.profile.hero=2
	m.deck=8
	m.save_options()
	leave()
	enter()
	check(m.profile.festival==t and m.profile.puzzle_clear==1,"bracket persisted")
	h.activate("modes")
	h.activate("game4")
	h.activate("tour_path_1")
	m.begin_run()
	check(m.g.heroes[1].race==t.foes[2] and m.g.heroes[0].hp==15 and m.g.heroes[0].armor==4,"armor path")
	check(m.g.heroes[0].race==6 and m.profile.hero==2 and m.profile.festival.cards==saved,"locked enrollment")
	m.g.winner=0
	m.g.heroes[0].hp=12
	m.journey.proceed(m)
	m.begin_run()
	check(m.profile.year==16 and m.scenery==7,"Moonmirror hosts the final")
	check(m.g.heroes[1].race==t.foes[3] and m.g.heroes[0].hp==19 and m.g.heroes[0].armor==0,"rest path")
	m.g.winner=0
	m.journey.proceed(m)
	check(m.profile.cups==1 and m.profile.year==17 and m.profile.festival.is_empty() and m.layout==0,"crowned")
	m.journey.enroll(m)
	m.begin_run()
	m.g.winner=1
	m.journey.proceed(m)
	check(m.profile.cups==1 and m.profile.festival.is_empty(),"loss ends cup")
	m.journey.enroll(m)
	m.begin_run()
	m.lobby()
	h.activate("modes")
	h.activate("game4")
	h.activate("withdraw")
	h.activate("no")
	check(not m.profile.festival.is_empty(),"cancel withdrawal")
	h.activate("withdraw")
	h.activate("yes")
	check(m.profile.festival.is_empty(),"withdraw")
	leave()
	enter()
	check(m.profile.year==19 and m.profile.cups==1 and m.profile.festival.is_empty() and m.profile.hero==2 and m.deck==8,"cup remains, selections survive")


func _initialize():
	call_deferred("run")


func run():
	path="user://chronicle-test-%d.cfg" % Time.get_ticks_usec()
	opening()
	reading()
	continuation()
	cup()
	leave()
	DirAccess.remove_absolute(path)
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	print("CHRONICLE_FLOW_OK ",count," ERRORS ",failed)
	quit(int(failed>0))
