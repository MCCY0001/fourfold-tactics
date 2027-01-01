extends SceneTree
const Path=preload("res://src/app/hero_path.gd")
var m
var h
var fails=0

class HoverProbe extends "res://src/ui/card_rules.gd":
	var elapsed=0.
	var shown=""

	func draw_note(hud,label,term,rect,size):
		shown=label
		super.draw_note(hud,label,term,rect,size)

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

func copy_in_library():
	var p=m.profile
	var original=[p.hero,m.deck,p.decks.duplicate(true)]
	await press("copy",true)
	check(h.section=="editor" and h.edit_race()==6 and h.slot<0,"copy in deck library")
	await press("prev")
	check(h.section=="decks","return to library")
	await press("copy")
	await press("cut1")
	await press("prev")
	check(h.modal=="discard","discard prompt")
	await press("no")
	check(h.draft.size()==19 and h.section=="editor","keep editing")
	await press("prev")
	await press("yes")
	check(h.section=="decks" and original==[p.hero,m.deck,p.decks],"no active loadout change on cancel")
	await press("copy")
	h.input.text="霜翼演练"
	p.blocked=true
	await press("save")
	check(h.section=="editor" and original==[p.hero,m.deck,p.decks] and h.input.text=="霜翼演练","failed save retains draft")
	p.blocked=false
	await press("save",true)
	check(h.section=="decks","save returns to library")
	check(p.hero==6 and m.deck>=Path.D.PRESETS and p.get_deck(m.deck).name=="霜翼演练","active copy")

func crown_pages():
	var a=Path.read(m.profile.saga,6)
	var cards=[]
	for k in [0,1,4,5,77,78,79,80,165,167,167]:
		cards.append({"k":k,"mod":0})
	cards.append({"k":167,"mod":1})
	var v={"cards":cards,"signs":Path.F.SIGNS.keys().slice(0,5),"name":"巡礼 · 17 年 · 逆风龙巢","length":8,"diff":0,"lane":2,"counts":[],"style":0}
	await press("road:crowns")
	await frame("empty")
	check("road:tournament" in h.buttons and not "road:extract" in h.buttons,"empty trophy cabinet")
	await press("prev")
	var decks=m.profile.decks.duplicate(true)
	var old=Path.version("旧冠军",Path.D.preset(27,6).counts)
	old.year=16
	a.crowns.append(old)
	v.year=17
	v.relics=Path.F.RELICS.keys().slice(0,4)
	v.slots=v.relics.slice(0,3)
	v.curses=["weight"]
	a.crowns.append(v)
	await press("road:crowns")
	var frozen=v.duplicate(true)
	await frame("crowns")
	check(h.rules.glossary_term("附魔-备战：")=="附魔" and h.rules.glossary_term("血契 2")=="血契","named and numbered glossary entries")
	check("road:test_crown" in h.buttons and "road:extract" not in h.buttons and "road:restore" not in h.buttons,"one action for a pilgrimage champion")
	check(h.road.index==1 and "road:item:1:10" in h.buttons and not "road:item:1:11" in h.buttons,"merge duplicates, preserve upgrades")
	for group in 2:
		var key="road:item:%d:0"%group
		await press(key,group==1)
		await frame()
		check(h.road.trophy.pinned==key and h.road.trophy.popup.has_area(),"pin icon details")
		await press("prev")
		check(h.road.page=="crowns" and h.road.trophy.pinned=="","dismiss in place")
	await press("road:record:0")
	await frame("legacy")
	check("road:restore" in h.buttons and not "road:compare" in h.buttons,"classic deck remains available")
	await press("road:restore")
	check(h.section=="editor" and h.slot==-1 and h.draft.size()==20 and h.edit_race()==6,"classic deck copy")
	await press("prev")
	check(h.road.page=="crowns" and h.road.index==0,"cancel returns to same championship")
	await press("road:record:1")
	for i in 5:
		var next=v.duplicate(true)
		next.year=18+i
		a.crowns.append(next)
	await press("road:record:0")
	check(h.road.index==0,"oldest championship on second page")
	await press("road:record:6")
	check(h.road.index==6,"back to latest championship")
	await press("road:record:1")
	a.crowns.resize(2)
	v.signs=Path.F.SIGNS.keys().slice(0,13)
	await press("road:next_items:0")
	check(h.road.trophy.pages[0]==1,"page long treasure list")
	await press("road:prev_items:0")
	v.signs=v.signs.slice(0,5)
	check(m.profile.decks==decks and v==frozen,"browsing keeps deck library and original intact")
	await press("prev")
	await press("road:rivals")
	Path.read(m.profile.saga,6).crowns.resize(0)

func atlas_coverage():
	await press("road:home")
	for hero in 8:
		await press("race"+str(hero))
		await press("road:atlas")
		await frame("hero"+str(hero))
		check(h.buttons.size()==14 and "nav_origin" in h.buttons and "road:edit" not in h.buttons and "road:play" not in h.buttons,"read-only atlas with back and twelve tactics")
		var levels=Path.T.tiers(hero)
		for i in 12:
			var row=Path.T.BOOK[hero][i]
			check(not row[0].is_empty() and not row[3].is_empty() and levels[i] in range(4),["name and rule",hero,i])
			var text=Path.T.highlighted(row)
			for term in row[2]:
				var entry=Path.D.ALIASES.get(term,term)
				var reference = term in h.rules.HERO_SKILLS or term in h.rules.TACTIC_CARDS
				check((entry in h.library.word_groups) == (not reference),["only keywords in dictionary",hero,i,term])
				check("**"+term+"**" in text and not h.rules.note_text(term,term).is_empty(),["atlas hover",hero,i,term])
			check("**" in text and text.replace("**","")==row[3] and h.rules.lines(text,580,26).size()<=3,["keyword rule fits",hero,i])
			check(not row[1].is_empty() and row[1].length()<=46,["short lore",hero,i])
			for part in h.card_lines(row[1],574,22):
				check(h.reading.get_string_size(part,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x<=588,["story fits",hero,i])
			await press("road:pick:"+str(i),i%2==0)
			check(h.road.pick==i and not Path.read(m.profile.saga,hero).found,"selection cannot unlock tactics")
		if hero==5:
			var book=Path.write(m.profile.saga,5)
			for i in [0,1,2,3,4,5,6,7,8,10]:
				book.found[i]={"ways":[],"count":1}
			for i in [0,1,4,6]: book.mastered[i]=true
			await press("road:pick:11")
			await frame("locked")
			await press("road:pick:10")
			await frame("bell")
			check(h.road.pick==10 and 10 not in book.mastered,"unlocked before mastery")
			var rules=h.rules
			h.rules=HoverProbe.new()
			var touch=InputEventScreenTouch.new()
			touch.position=Vector2(1097,557)
			touch.pressed=true
			root.push_input(touch,true)
			await frame("attack_tooltip")
			check(h.rules.shown=="攻击",["hover the actual highlighted attack",h.mouse,h.rules.shown])
			touch.pressed=false
			root.push_input(touch,true)
			h.rules=rules
			await press("road:pick:0")
			await frame("mastered")
		await press("prev")
	await press("road:dress")

func battle_notices():
	m.lobby()
	m.profile.hero=3
	m.deck=Path.D.ROUTES[3][0]
	m.strategy=Path.C.DUEL
	m.start(884,0)
	m.feedback.settle()
	var g=m.g
	var own=g.heroes[0]
	var cells=g.adj(own.z).filter(func(z):return z not in g.units and z not in g.obstacles)
	var target=g.spawn(4,1,cells[0])
	target.hp=6
	g.players[0].energy=10
	own.ap=3
	m.sync()
	await frame()
	check(g.act("skill",-1,target.z),"blood pact")
	check(g.act("hit",own.z,target.z),"attack after blood pact")
	m.sync()
	var tr=g.research
	check(tr.learned==[0,1,4],"one skill and one attack, three discoveries")
	await frame("notice")
	check(h.showing_tactic() and tr.notice_id()==0 and tr.notice_alpha()==1.,"first announcement")
	var elapsed=tr.age
	m.battle_settings=true
	await frame()
	check(not h.showing_tactic() and tr.age==elapsed,"pause notice under settings")
	m.battle_settings=false
	for i in [1,4]:
		tr.advance_notice(tr.NOTICE_TIME)
		await frame("notice"+str(i))
		check(h.showing_tactic() and tr.notice_id()==i,"notice follows discovery order")
	tr.advance_notice(tr.NOTICE_TIME)
	check(not h.showing_tactic() and tr.learned==[0,1,4],"no HUD replay")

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
	await press("road:home")
	await press("prev")
	check(h.section=="home","leave directly without opening outfits")
	await press("modes")
	await press("game0")
	await press("road_setup")
	await press("prev")
	check(h.section=="setup","return directly to setup")
	await press("prev")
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
	await frame()
	var dress=h.buttons["road:dress"]
	var home=h.buttons["road:home"]
	check(not dress.intersects(home) and dress.size.y>=48 and home.size.y>=48,"separate hall tabs with touch targets")
	for tab in [dress,home]:
		check(not tab.intersects(h.viewer.RECT) and not tab.intersects(h.buttons.hero_bio),"tabs clear of the turntable and biography")
	for key in ["legend","master","atlas","rivals","crowns"]:
		var id="road:"+key
		var row=h.buttons.get(id,Rect2())
		for x in [row.position.x+22,row.get_center().x,row.end.x-26]:
			check(h.button_at(Vector2(x,row.get_center().y))==id,"whole row clickable "+key)
	check(h.button_at(Vector2(1278,275))=="road:legend" and h.button_at(Vector2(1278,426))=="road:master","honor hitboxes stay on the cards")
	check(h.buttons.keys().filter(func(id):return id.begins_with("road:")).size()==7,"two modes, two honors, three home destinations")
	await press("road:legend",true)
	await frame()
	check(h.road.page=="rivals" and "road:atlas" not in h.buttons,"legend opens duel record without duplicate tabs")
	await press("prev")
	await press("road:master")
	check(h.road.page=="atlas","master opens tactics")
	await press("prev")
	check(h.trying==6 and h.viewer.zoom==1.1,"preview")
	await frame("hall")
	await press("road:atlas")
	await frame("atlas")
	await press("prev")
	check(h.road.page=="home" and h.trying==6 and h.viewer.zoom==1.1,"atlas returns to same hero")
	await press("prev")
	check(h.modal=="leave_closet" and h.road.page=="home","protect unsaved outfit on exit")
	await press("yes")
	await press("heroes")
	await press("race6")
	await press("choosehero")
	await press("decks")
	await copy_in_library()
	var id=Path.linked(m.profile,6,m.deck)
	check(id==0 and Path.read(m.profile.saga,6).styles[id].versions.size()==1,"automatic initial version")
	await press("edit")
	await press("cut1")
	await frame()
	var adds=h.buttons.keys().filter(func(key):return key.begins_with("add") and int(key.substr(3)) not in h.original)
	await press(adds[0])
	await press("save")
	check(Path.read(m.profile.saga,6).styles[id].versions.size()==2,"edit creates second version")
	await frame("decks")
	await press("road:history")
	await press("road:compare")
	await press("road:record:0")
	await frame("versions")
	for i in 4:
		await press("road:score_mode")
		check(h.road.score_filter==(i+1)%4 and h.road.compare==1 and h.road.index==0,"change filter without losing versions")
	await press("prev")
	check(h.road.page=="versions" and h.road.compare<0,"back ends comparison")
	await press("prev")
	check(h.section=="decks","back to deck library")
	await press("heroes")
	await press("road:home")
	await crown_pages()
	await frame("rivals")
	check("road:recent:0" not in h.buttons,"no replay controls in honors")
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
	check(m.screen=="battle" and m.journey.review==0,"return to recap at same page")
	await press("review")
	await press("menu")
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
	await press("modes")
	await press("game0")
	check(h.section=="setup" and m.strategy==Path.C.DUEL and m.deck==restored,"prepare saved copy")
	await press("begin")
	check(m.screen=="battle" and m.g.heroes[0].race==6 and m.journey.identity.style==new_id and m.journey.identity.cards==m.profile.get_deck(restored).counts,"return to play")
	var played=m.journey.identity.cards.duplicate()
	var before_score=Path.score(Path.read(m.profile.saga,6).styles[new_id],played)
	m.g.winner=0
	m.journey.settle(m)
	m.journey.settle(m)
	check(Path.score(Path.read(m.profile.saga,6).styles[new_id],played)==[before_score[0]+1,before_score[1]],"actual duel scored once")
	await battle_notices()
	m.free()
	print("HERO_ROAD_TOUCH errors ",fails)
	quit(int(fails>0))
