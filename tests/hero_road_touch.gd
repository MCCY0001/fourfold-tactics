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
	for i in 15: m.profile.decks.append(m.profile.make_deck("已存"+str(i),Path.D.preset(27,6).counts))
	var before=m.profile.decks.duplicate(true)
	await press("road:restore")
	check(before==m.profile.decks and "15" in h.notice,"full slots protected")
	m.profile.decks.pop_back()
	await press("road:restore")
	check(h.section=="editor" and m.profile.decks.size()==15,"restore as copy")
	m.free()
	print("HERO_ROAD_TOUCH errors ",fails)
	quit(int(fails>0))
