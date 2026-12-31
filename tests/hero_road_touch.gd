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
	await press("race6")
	var a=Path.write(m.profile.saga,6)
	for i in 8:
		a.found[i]={"ways":["寒潮吐息"],"count":2}
		a.mastered[i]=true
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
	await press("road:pick:11")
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
	await press("road:decknext")
	await press("road:link")
	await press("road:keep")
	await press("road:versions")
	await press("road:compare")
	await press("road:record:0")
	await frame("versions")
	await press("road:rivals")
	await frame("rivals")
	await press("road:tournament")
	await frame("festival")
	await press("switch_cup")
	await frame("classic")
	await press("begin")
	check(m.screen=="battle" and m.profile.festival.get("race")==6,"classic")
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
	await press("review")
	await frame()
	check(h.buttons.has("start"),"resume")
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
	m.free()
	print("HERO_ROAD_TOUCH errors ",fails)
	quit(int(fails>0))
