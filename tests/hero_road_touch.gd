extends SceneTree
const Path=preload("res://src/app/hero_path.gd")
var m
var h
var fails=0

func _initialize():
	call_deferred("run")

func frame(shot=""):
	m._process(.56)
	await process_frame
	await RenderingServer.frame_post_draw
	if shot!="" and "--shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/road_"+shot+".png")

func check(ok,id):
	if not ok:
		fails+=1
		printerr("FAIL ",id," ",h.buttons.keys())

func press(id,mouse=false):
	await frame()
	if not h.buttons.has(id):
		check(false,id)
		return
	var pos=h.buttons[id].get_center()
	check(h.button_at(pos)==id,id)
	for down in [true,false]:
		var e=InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
		if mouse: e.button_index=MOUSE_BUTTON_LEFT
		e.position=pos
		e.pressed=down
		root.push_input(e,true)

func edit_from_atlas():
	var p=m.profile
	var original=[p.hero,m.deck,p.decks.duplicate(true)]
	var selected=h.road.deck
	var view=[h.viewer.zoom,h.viewer.angle,h.outfit.duplicate(),h.trials.duplicate(true)]
	await press("road:edit",true)
	check(h.section=="editor" and h.edit_race()==6 and h.slot<0,"copy for previewed hero")
	await press("prev")
	check(h.section=="heroes" and h.road.page=="atlas","return to checklist")
	check(view==[h.viewer.zoom,h.viewer.angle,h.outfit,h.trials],"preview retained")
	await press("road:edit")
	await press("cut1")
	await press("prev")
	check(h.modal=="discard","discard prompt")
	await press("no")
	check(h.draft.size()==19 and h.section=="editor","keep editing")
	await press("prev")
	await press("yes")
	check(h.road.page=="atlas" and h.road.deck==selected and original==[p.hero,m.deck,p.decks],"no active loadout change on cancel")
	await press("road:edit")
	h.input.text="霜翼演练"
	p.blocked=true
	await press("save")
	check(h.section=="editor" and original==[p.hero,m.deck,p.decks] and h.input.text=="霜翼演练","failed save retains draft")
	p.blocked=false
	await press("save",true)
	check(h.section=="heroes" and h.road.page=="atlas","saved without leaving checklist")
	check(p.hero==6 and m.deck>=Path.D.PRESETS and h.road.deck==m.deck and p.get_deck(m.deck).name=="霜翼演练","active copy")

func crown_pages():
	var a=Path.read(m.profile.saga,6)
	var cards=[]
	for k in [0,1,4,5,77,78,79,80,165,167,167]:
		cards.append({"k":k,"mod":0})
	cards.append({"k":167,"mod":1})
	var v={"cards":cards,"signs":Path.F.SIGNS.keys().slice(0,5),"name":"巡礼 · 17 年 · 逆风龙巢","length":8,"diff":0,"lane":2,"counts":[],"style":0}
	a.crowns.append(v)
	await press("road:crowns")
	await frame("crowns")
	check(not h.buttons.has("road:restore"),"temporary upgrades stay in tournament")
	await press("road:flip:16")
	check(h.road.offset==15,"stack duplicate cards but keep different upgrades")
	await press("road:flip:16")
	check(h.road.offset==0 and v.cards.size()==12,"wrap without changing archive")
	var frozen=v.duplicate(true)
	var p=m.profile
	var decks=p.decks.duplicate(true)
	var initial=[p.hero,m.deck,h.road.deck]
	await press("road:extract")
	await frame("core")
	check(h.road.page=="extract" and not h.buttons.has("road:core_link") and not h.road.extraction.has("style"),"no manual association")
	check(h.road.extraction.picked.count(167)==2,"two normal copies from three upgrades")
	await press("road:core:167")
	check(167 not in h.road.extraction.picked,"toggle cards")
	await press("road:core:167",true)
	await press("road:core_edit")
	check(h.section=="editor" and h.slot==-1 and h.draft.count(167)==2 and h.edit_race()==6,"editable seed")
	await frame("draft")
	await press("prev")
	check(h.road.page=="extract" and p.decks==decks,"cancel untouched draft")
	await press("road:core_cancel")
	check(h.road.page=="crowns" and v==frozen,"cancel returns to crown")
	await press("road:extract")
	for i in range(p.decks.size(),p.LIMIT): p.decks.append(p.make_deck("占位"+str(i),Path.D.preset(27,6).counts))
	await press("road:core_edit")
	check(h.section=="heroes" and h.road.page=="extract" and "15" in h.notice,"no free slot")
	p.decks=decks.duplicate(true)
	await press("road:core_edit")
	await press("fill")
	check(h.draft.size()==20 and h.draft.count(167)==2,"fill without replacing selected cards")
	p.blocked=true
	await press("save")
	check(h.section=="editor" and p.decks==decks and [p.hero,m.deck,h.road.deck]==initial,"failed save is atomic")
	p.blocked=false
	await press("save")
	var id=Path.linked(p,6,m.deck)
	check(h.road.page=="crowns" and h.road.deck==m.deck and id>0,"extracted deck has its own history")
	check(p.decks.size()==decks.size()+1 and Path.D.compatible(p.get_deck(m.deck).counts,6) and Path.read(p.saga,6).crowns.back()==frozen,"legal deck and intact archive")
	check(Path.read(p.saga,6).styles[id].versions.size()==1,"saved version automatically")
	await press("road:rivals")
	Path.read(p.saga,6).crowns.pop_back()

func atlas_coverage():
	await press("road:home")
	for hero in 8:
		await press("race"+str(hero))
		await press("road:atlas")
		await frame("hero"+str(hero))
		var tabs=["road:atlas","road:rivals","road:crowns","road:edit","road:play","prev"]
		check(h.buttons.size()==tabs.size() and tabs.all(func(id):return id in h.buttons),["passive atlas",hero])
		var levels=Path.T.tiers(hero)
		for i in 12:
			var row=Path.T.BOOK[hero][i]
			check(not row[0].is_empty() and not row[3].is_empty() and levels[i] in range(4),["name and rule",hero,i])
			for part in h.card_lines(row[3],510,21):
				check(h.reading.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x<=515,["rule fits",hero,i])
		if hero==5:
			var book=Path.write(m.profile.saga,5)
			for i in [0,1,2,3,4,5,6,7,8,10]:
				book.found[i]={"ways":[],"count":1}
			for i in [0,1,4,6]: book.mastered[i]=true
			await frame("bell")
			check(h.button_at(Vector2(360,310))=="" and h.button_at(Vector2(970,612))=="","no hidden hits")
		await press("prev")
	await press("road:dress")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	m.handheld=true
	h=m.hud
	await press("heroes")
	await atlas_coverage()
	await press("race6")
	var a=Path.write(m.profile.saga,6)
	for i in 8:
		a.found[i]={"ways":["寒潮吐息"],"count":2}
		a.mastered[i]=true
	a.found[9]={"ways":["风峡枪兵 → 鸣雷翼龙","龙翼风暴 → 鸣雷翼龙","霜径幼龙","鸣雷翼龙"],"count":4}
	a.recent=["变招 · 群龙共鸣   余能 ×1","发现 · 引雷入阵   风峡枪兵 → 鸣雷翼龙 ×1"]
	a.cups=1
	a.rivals={0:true,1:true,2:true,3:true,4:true}
	h.activate("look1")
	h.viewer.manual=true
	h.viewer.zoom=1.1
	h.viewer.angle=.77
	await press("road:home",true)
	check(h.trying==6 and h.viewer.zoom==1.1,"preview")
	await frame("hall")
	await press("road:atlas")
	await frame("atlas")
	await edit_from_atlas()
	var id=Path.linked(m.profile,6,m.deck)
	check(id==0 and Path.read(m.profile.saga,6).styles[id].versions.size()==1,"automatic initial version")
	await press("road:edit")
	await press("cut1")
	await frame()
	var adds=h.buttons.keys().filter(func(key):return key.begins_with("add") and int(key.substr(3)) not in h.original)
	await press(adds[0])
	await press("save")
	check(Path.read(m.profile.saga,6).styles[id].versions.size()==2,"edit creates second version")
	await press("prev")
	await press("prev")
	await press("prev")
	if h.modal=="leave_closet": await press("yes")
	await press("decks")
	await frame("decks")
	await press("road:history")
	await press("road:compare")
	await press("road:record:0")
	await frame("versions")
	for i in 4:
		await press("road:score_mode")
		check(h.road.score_filter==(i+1)%4 and h.road.compare==1 and h.road.index==0,"change filter without losing versions")
	await press("prev")
	check(h.section=="decks","back to deck library")
	await press("heroes")
	await press("road:home")
	await crown_pages()
	await frame("rivals")
	await press("road:recent:0")
	await press("road:recent:-1")
	check(h.road.recent_page==-1,"close history")
	await press("road:tournament")
	await frame("festival")
	check(not h.buttons.has("switch_cup") and h.buttons.has("cup:len:3"),"single tournament")
	await press("cup:len:3")
	await press("cup:open")
	m.tick+=3.
	await press("cup:peek:0:0")
	await press("cup:take:0")
	m.tick+=3.
	await press("cup:fight:0")
	check(m.screen=="battle" and m.profile.saga.run.get("race")==6,"pilgrimage")
	m.intro.finish(m)
	m.story_view.panel=""
	m.opening_hand.active=false
	m.g.winner=0
	m.journey.settle(m)
	m.wait=0.
	m.impact.final_at=m.tick-8.
	m.journey.summary=["荣誉达成 · 传奇与宗师","掌握 · 引雷入阵   龙翼风暴 → 鸣雷翼龙 ×1"]
	await frame("result")
	await press("review")
	await frame("review")
	check(h.road.highlights(m.journey.summary)[0]==["荣誉达成","传奇与宗师"],"honor priority")
	await press("review")
	await frame()
	check(h.buttons.has("start"),"resume")
	m.journey.summary=["冠军构筑已收藏 · 巡礼 · 17 年 · 推冰留雷","变招 · 群龙共鸣   风峡枪兵 → 鸣雷翼龙 ×1",
		"发现 · 引雷入阵   风峡枪兵 → 鸣雷翼龙 ×1","变招 · 蓄势   余能 ×4","运用 · 寒潮   寒潮吐息 ×4",
		"运用 · 双霜   寒潮吐息 ×3","运用 · 逆风   风峡枪兵 ×1"]
	var saved=m.journey.summary.duplicate()
	var items=h.road.highlights(saved)
	check(items.size()==3 and items[0]==["发现","引雷入阵"] and items[2][1]=="群龙共鸣、蓄势","group by result")
	check(h.road.record_text("首次击败 · 铃   大典对手 6 / 5").ends_with("6 / 7"),"old target")
	await press("review")
	await frame("highlights")
	await press("review_full")
	check(m.journey.review==1,"full review")
	await press("review_full")
	check(m.journey.review==2,"full review page 2")
	await press("review_full")
	check(m.journey.review==0 and m.journey.summary==saved,"summary preserves original")
	await press("review_full")
	await press("review")
	check(m.journey.review==-1,"close full review")
	await press("review")
	await press("review_atlas")
	await frame()
	check(h.section=="heroes" and h.trying==6 and h.road.page=="atlas","return to hero")
	await press("prev")
	await press("prev")
	await press("prev")
	if h.section!="decks":await press("decks")
	await press("road:history")
	for i in range(m.profile.decks.size(),15): m.profile.decks.append(m.profile.make_deck("已存"+str(i),Path.D.preset(27,6).counts))
	var before=m.profile.decks.duplicate(true)
	await press("road:restore")
	check(before==m.profile.decks and "15" in h.notice,"full slots protected")
	m.profile.decks.pop_back()
	await press("road:restore")
	check(h.section=="editor" and m.profile.decks.size()==14,"draft before save")
	await press("prev")
	check(h.section=="decks" and h.road.page=="versions" and m.profile.decks.size()==14,"cancel preserves slots")
	await press("road:restore")
	await press("save")
	var restored=m.deck
	var new_id=Path.linked(m.profile,6,restored)
	check(h.road.page=="versions" and new_id>=0 and new_id!=h.road.chosen and m.profile.decks.size()==15,"copy has independent results")
	await press("prev")
	var archived=Path.read(m.profile.saga,6).styles[new_id].versions.duplicate(true)
	await press("edit")
	h.input.text="龙巢改良"
	await press("save")
	check(Path.linked(m.profile,6,restored)==new_id and Path.read(m.profile.saga,6).styles[new_id].versions==archived,"rename preserves history")
	await press("heroes")
	await press("road:home")
	await press("road:atlas")
	await press("road:play")
	check(h.section=="setup" and m.strategy==Path.C.DUEL and m.deck==restored,"prepare saved copy")
	await press("begin")
	check(m.screen=="battle" and m.g.heroes[0].race==6 and m.journey.identity.style==new_id and m.journey.identity.cards==m.profile.get_deck(restored).counts,"return to play")
	var played=m.journey.identity.cards.duplicate()
	var before_score=Path.score(Path.read(m.profile.saga,6).styles[new_id],played)
	m.g.winner=0
	m.journey.settle(m)
	m.journey.settle(m)
	check(Path.score(Path.read(m.profile.saga,6).styles[new_id],played)==[before_score[0]+1,before_score[1]],"actual duel scored once")
	m.free()
	print("HERO_ROAD_TOUCH errors ",fails)
	quit(int(fails>0))
