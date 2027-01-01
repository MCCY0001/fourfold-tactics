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
	check(h.section=="heroes" and h.road.page=="atlas" and h.road.pick==11 and h.road.clue==3,"return to full clue")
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
	check(h.section=="heroes" and h.road.page=="atlas" and h.road.pick==11 and h.road.clue==3,"saved without losing clue")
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
	check(h.road.page=="extract" and h.road.extraction.style==0,"link to source style")
	check(h.road.extraction.picked.count(167)==2,"two normal copies from three upgrades")
	await press("road:core:167")
	check(167 not in h.road.extraction.picked,"toggle cards")
	await press("road:core:167",true)
	await press("road:core_link")
	check(h.road.extraction.style==-1,"optional link")
	await press("road:core_edit")
	check(h.section=="editor" and h.slot==-1 and h.draft.count(167)==2 and h.edit_race()==6,"editable seed")
	await frame("draft")
	await press("prev")
	check(h.road.page=="extract" and h.road.extraction.style==-1 and p.decks==decks,"cancel untouched draft")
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
	check(h.road.page=="styles" and h.road.deck==m.deck and Path.linked(p,6,m.deck)==0,"successful draft returns to style")
	check(p.decks.size()==decks.size()+1 and Path.D.compatible(p.get_deck(m.deck).counts,6) and a.crowns.back()==frozen,"legal deck and intact archive")
	await press("road:keep")
	await press("road:versions")
	check(h.road.index==2,"collected new build manually")
	await press("road:compare")
	await press("road:record:0")
	await frame("split")
	await press("road:rivals")
	Path.read(p.saga,6).crowns.pop_back()

func atlas_coverage():
	await press("road:home")
	for hero in 8:
		await press("race"+str(hero))
		await press("road:focus")
		for i in 12:
			await press("road:pick:"+str(i))
			h.road.clue=3
			await frame()
			var card=h.road.SAMPLE[hero][i]
			check(card==-1 or card in Path.D.LIST,["reference",hero,i,card])
			check(h.buttons.has("road:card") and h.buttons.has("road:edit") and h.buttons.has("road:play"),["actions",hero,i])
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
	await press("road:focus")
	check(h.road.pick==9,"suggest unmastered tactic")
	await press("road:methods")
	await press("road:ways:1")
	check(h.road.methods_page==1,"next methods")
	await press("road:methods")
	check(h.road.methods_page==-1,"back to condition")
	await press("road:pick:1")
	await frame("skill")
	await press("prev")
	await press("road:atlas")
	await press("road:pick:11")
	await frame()
	check(not h.buttons.has("road:card") and not h.buttons.has("road:methods"),"no spoilers")
	for i in 3: await press("road:clue")
	check(h.road.clue==3,"full clue")
	await frame("atlas")
	await edit_from_atlas()
	await press("road:styles")
	await press("road:new")
	h.input.text="逆风龙巢"
	await press("road:save")
	await press("road:keep")
	await frame("styles")
	check(not h.buttons.has("road:style:-1"),"hide empty pages")
	await press("road:scores")
	check(h.road.show_scores,"show opponents")
	await press("road:scores",true)
	check(not h.road.show_scores,"return to tactics")
	await press("road:decknext")
	await press("road:link")
	await press("road:keep")
	await press("road:versions")
	await press("road:compare")
	await press("road:record:0")
	await frame("versions")
	for i in 4:
		await press("road:score_mode")
		check(h.road.score_filter==(i+1)%4 and h.road.compare==1 and h.road.index==0,"change filter without losing versions")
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
	await press("road:styles")
	await press("road:versions")
	for i in range(m.profile.decks.size(),15): m.profile.decks.append(m.profile.make_deck("已存"+str(i),Path.D.preset(27,6).counts))
	var before=m.profile.decks.duplicate(true)
	await press("road:restore")
	check(before==m.profile.decks and "15" in h.notice,"full slots protected")
	m.profile.decks.pop_back()
	await press("road:restore")
	check(h.section=="editor" and m.profile.decks.size()==15,"restore as copy")
	var restored=m.deck
	await press("prev")
	check(h.section=="heroes" and h.road.page=="versions" and h.road.deck==restored,"return to archived version")
	await press("prev")
	check(h.road.page=="styles" and Path.linked(m.profile,6,restored)==-1,"copy has independent results")
	await press("road:link")
	var id=h.road.chosen
	var archived=Path.read(m.profile.saga,6).styles[id].versions.duplicate(true)
	await press("road:edit")
	await press("cut1")
	await press("fill")
	h.input.text="龙巢改良"
	await press("save")
	check(h.road.page=="styles" and h.road.chosen==id and h.road.deck==restored and m.profile.decks.size()==15,"edit in place")
	check(Path.linked(m.profile,6,restored)==id and Path.read(m.profile.saga,6).styles[id].versions==archived,"preserve association and frozen versions")
	await press("road:play")
	check(h.section=="setup" and m.strategy==Path.C.DUEL and m.deck==restored,"prepare saved copy")
	await press("begin")
	check(m.screen=="battle" and m.g.heroes[0].race==6 and m.journey.identity.style==id and m.journey.identity.cards==m.profile.get_deck(restored).counts,"return to play")
	var played=m.journey.identity.cards.duplicate()
	var before_score=Path.score(Path.read(m.profile.saga,6).styles[id],played)
	m.g.winner=0
	m.journey.settle(m)
	m.journey.settle(m)
	check(Path.score(Path.read(m.profile.saga,6).styles[id],played)==[before_score[0]+1,before_score[1]],"actual duel scored once")
	m.free()
	print("HERO_ROAD_TOUCH errors ",fails)
	quit(int(fails>0))
