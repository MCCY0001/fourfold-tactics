extends SceneTree
## Isolated profile and public interface actions. The graphical suites also
## exercise the actual rendered rectangles on mouse and touch.
const D = preload("res://data/cards.gd")
const C = preload("res://data/campaign.gd")
const Profile = preload("res://src/app/profile.gd")
const Workshop = preload("res://src/ui/deck_workshop.gd")
var m
var h
var count = 0
var failures = 0
var path = "user://ui-flow-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func check(ok, label):
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)


func setup_profile():
	m.profile = Profile.new()
	m.profile.path = path
	m.profile.volatile_mode = false
	m.profile.read_data(m)
	m.quiet = true
	m.set_volume()


func dress(piece):
	for slot in 6:
		h.activate("socket_"+str(slot))
		h.activate("wear_%d_%d" % [slot,piece])


func wardrobe():
	h.activate("heroes")
	dress(2)
	var before = h.outfit.duplicate()
	h.activate("race4")
	dress(1)
	h.activate("race0")
	check(h.outfit==before and h.trials.size()==2,"selection keeps separate trials")
	h.activate("restore")
	check(h.trials.keys()==[4] and h.outfit==[0,0,0,0,0,0],"restore one fitting")
	h.back()
	check(h.modal=="leave_closet" and not h.input.visible,"dirty close")
	m.system_back()
	check(h.modal=="" and h.section=="heroes","cancel leaving")
	h.activate("race4")
	var deck = m.deck
	m.profile.blocked = true
	h.activate("choosehero")
	check(h.section=="heroes" and h.trials.has(4),"failed write keeps fitting")
	check(m.profile.hero==0 and m.profile.outfits[4]==0 and m.deck==deck,"failed write restores team")
	h.queue_redraw()
	await process_frame
	await process_frame
	check(h.expiry>m.tick and "试穿已保留" in h.notice,"fitting status after failure")
	for x in [1026,1180,1335]:
		check(h.button_at(Vector2(x,733))=="","no reset behind failure notice")
	check(h.button_at(Vector2(1440,729))=="restore","restore remains available beside notice")
	m.profile.blocked = false
	dress(3)
	h.activate("race0")
	dress(1)
	h.back()
	h.activate("keep_all")
	setup_profile()
	check(h.section=="home" and m.profile.outfits[4]==3 and m.profile.outfits[0]==1,"both fits saved")
	check(m.profile.hero==0 and h.trials.is_empty(),"save without changing hero")


func deck_flow():
	h.activate("decks")
	check(h.studio != null and h.tiles == null,"deck hero without wardrobe thumbnails")
	h.activate("heroes")
	h.activate("race3")
	h.activate("choosehero")
	check(h.section=="decks" and m.profile.hero==3 and h.visible_decks()[0]==D.ROUTES[3][0],"deck hero switch refreshes routes")
	h.activate("heroes")
	h.activate("race0")
	h.activate("choosehero")
	var first = m.deck
	var race = m.profile.hero
	m.profile.blocked = true
	h.activate("pick1")
	check(m.deck==first,"failed pick rolls back")
	m.profile.blocked = false
	h.activate("new")
	check(h.input.visible and h.active_filter()==h.deck_filter,"only draft inputs")
	var initial = h.input.text
	h.activate("inspect_4")
	check(h.modal=="inspect" and h.active_filter()==null and not h.input.visible and h.draft.is_empty(),"inspect without add")
	h.activate("detail_add")
	check(h.section_is_editor() and h.input.visible and h.draft==[4],"add from sheet")
	h.activate("add4")
	h.activate("add4")
	check(h.draft==[4,4] and "最多" in h.notice,"copies capped")
	var illegal = D.LIST.filter(func(k): return not D.allowed(k,race))[0]
	h.activate("add"+str(illegal))
	check(h.draft==[4,4] and "仅限" in h.notice,"other class rejected with a reason")
	h.activate("empty")
	check(h.modal=="empty" and h.draft.size()==2,"no destructive clear on first press")
	h.activate("yes")
	check(h.draft.is_empty(),"confirm clear")
	h.activate("undo")
	h.activate("fill")
	check(h.draft.size()==D.DECK_SIZE and Workshop.issue(h)=="","valid after undo and fill")
	h.input.text = "  "
	check("名称" in Workshop.issue(h),"empty name")
	h.input.text = D.DECKS[0].name
	check("名称" in Workshop.issue(h),"duplicate preset name")
	h.input.text = initial
	h.activate("cut1")
	check("1 张" in Workshop.issue(h),"one card missing")
	h.activate("undo")
	var draft = h.draft.duplicate()
	m.profile.blocked = true
	h.activate("save")
	check(h.section=="editor" and h.draft==draft and m.profile.decks.is_empty() and m.deck==first,"failed draft intact")
	m.profile.blocked = false
	h.activate("save")
	check(h.section=="decks" and m.deck==D.PRESETS,"retry saved")
	h.activate("copy")
	var copy_name = h.input.text
	check(copy_name!=initial and Workshop.issue(h)=="","copy is a new named draft")
	h.activate("save")
	h.activate("pick"+str(D.PRESETS))
	h.activate("copy")
	check(h.input.text not in [copy_name,initial] and h.input.text.length()<=12,"second copy uses a free name")
	h.activate("cut0")
	h.back()
	check(h.modal=="discard" and h.buttons.is_empty() and h.active_filter()==null,"no editor input behind prompt")
	h.back()
	check(h.draft.size()==D.DECK_SIZE-1,"return to editing")
	h.back()
	h.activate("yes")
	check(h.section=="decks" and m.profile.decks.size()==2,"discard retains both originals")
	var prior = m.profile.decks.duplicate(true)
	m.profile.blocked = true
	h.activate("delete")
	h.activate("yes")
	check(m.deck==D.PRESETS and m.profile.decks==prior and "失败" in h.notice,"delete failure restored")
	m.profile.blocked = false
	h.activate("delete")
	h.activate("yes")
	setup_profile()
	check(m.profile.decks.size()==1 and m.profile.decks[0].name==copy_name,"only selected deck deleted")
	h.back()


func filters():
	var bar = h.deck_filter
	bar.reset()
	bar.handle("filter_race")
	bar.handle("pick_race2")
	bar.handle("filter_rank")
	bar.handle("pick_rank4")
	bar.handle("cost_1")
	check(bar.cards(4,2).is_empty(),"no matches with cost filter")
	check(Workshop.result_card(bar.results,4)==-1,"empty filter clears previous draft preview")
	h.category = 4
	bar.handle("cost_1")
	check(bar.costs.is_empty() and bar.rank==4 and bar.race==2,"other filters kept")
	check(not bar.cards(4,2).is_empty() and bar.results.all(func(k):return D.allowed(k,2)),"recovery really produces a legal result")
	check(4 not in bar.results and Workshop.result_card(bar.results,4)==bar.results[0],"recovery shows first legal result")
	check(Workshop.result_card([4,5],5)==5,"retain choice within the visible page")
	check(Workshop.result_card([4,5],6)==4,"paging clears a card from another page")
	bar.reset()
	bar.handle("filter_rank")
	check(bar.handle("add4") and bar.menu=="","outside click cannot add")
	for hero in 8:
		bar.reset()
		for tab in 5:
			var pool = bar.cards(tab,hero)
			check(pool.all(func(k):return D.allowed(k,hero)),"profession "+str(hero))
			var allowed = D.LIST.filter(func(k):return D.allowed(k,hero) and (tab==0 or tab==D.category(k)))
			check(allowed.size()==pool.size(),"complete pool")
	bar.reset()


func settings():
	h.activate("settings")
	m.environment_enabled = true
	m.profile.shake = 2
	m.profile.flash = 1
	h.activate("reduce_motion")
	check(not m.animals and m.profile.reduced_motion and m.environment_enabled,"motion opt-out independent of weather")
	setup_profile()
	check(m.profile.reduced_motion and not m.animals and m.profile.flash==1 and m.profile.shake==2,"preferences reload")
	h.activate("reduce_motion")
	check(m.animals and m.profile.shake==2,"restore previous choices")
	h.back()


func goals():
	m.strategy = C.STORY
	for i in C.PAGES.size():
		m.stage = i
		m.start(710,-1,false,0)
		var rule = m.g.objective
		var page = C.PAGES[i]
		check(rule.rule==page.rule and m.scenery==page.realm,"selected scene "+page.title)
		if rule.limit>0:
			check((str(rule.limit)+" 轮") in page.goal,"deadline in objective "+page.title)
		else:
			check("轮内" not in page.goal,"unlimited objective")
		m.lobby()
		m.strategy = C.STORY
	var tour = {"hp":29,"round":1}
	check(m.journey.health(tour,0)==30 and m.journey.health(tour,1)==30,"capped cup healing")
	m.strategy = C.FESTIVAL
	m.journey.enroll(m)
	var before = m.profile.festival.duplicate(true)
	var year = m.profile.year
	m.profile.blocked = true
	h.activate("withdraw")
	h.activate("yes")
	check(m.profile.year==year and m.profile.festival==before,"failed withdrawal restored")
	m.profile.blocked = false


func check_goals():
	var game = preload("res://src/core/battle.gd").new()
	var view = preload("res://src/ui/campaign_view.gd")
	var outcome = preload("res://src/ui/outcome.gd")
	var label = ["盾兵","鼓印","粮车","门廊","左侧筑墙","能量","一人一影","麦壳"]
	for stage in C.PAGES.size():
		var page = C.PAGES[stage]
		check(game.reset(page.decks[0],page.decks[1],778,1,page.realm,[],false,page.cast,[],0,true),"objective setup")
		game.set_objective(C.STORY,stage)
		check(game.confirm_opening([]),"deal for "+page.title)
		var o = game.objective
		var text = view.goal_label(game)
		check(label[stage] in text,"goal on board "+text)
		if o.rule=="gale":
			continue  # Ends by hero defeat.
		if o.rule=="muster":
			game.spawn(4,0,o.marks[0])
			o.observe(game)
			check("1 / 2" in view.goal_label(game),"single drum")
			game.spawn(4,0,o.marks[0])
			o.observe(game)
		elif o.rule=="guard":
			for i in o.limit*2:
				check(game.act("end"),"defend the guard")
		elif o.rule=="escort":
			check(game.act("walk",38,40) and game.act("end") and game.act("end") and game.act("walk",40,42),"escort to marker")
		elif o.rule=="breach":
			for z in o.POST:
				game.hit(z,7)
			o.observe(game)
		elif o.rule=="beacon":
			for z in [38,29,39,31]:
				check(game.act("walk",game.heroes[0].z,z) and game.act("end"),"keep energy for light")
				if game.winner<0: check(game.act("end"),"next beacon")
		elif o.rule=="mirror":
			for z in [38,30]:
				check(game.act("walk",game.heroes[0].z,z) and game.act("end") and game.act("end"),"approach mirror")
			check(game.act("walk",30,31) and game.act("skill",-1,49),"cross between mirrors")
		elif o.rule=="return":
			game.players[0].hand = [22,22]
			game.players[0].energy = 4
			game.heroes[0].ap = 2
			check(game.act("walk",37,39) and game.act("card",0,41),"collect husk")
			check(game.winner<0 and "回渡口" in view.goal_label(game),"return leg, not done")
			check(game.act("end") and game.act("end") and game.act("card",0,39) and game.act("walk",39,37),"back to shore")
		var reason = outcome.result_reason({"strategy":C.STORY,"g":game})
		check(game.winner==0 and ("航灯" if o.rule=="beacon" else label[stage]) in reason,"achieved "+reason)


func check_timeouts():
	var game = preload("res://src/core/battle.gd").new()
	var outcome = preload("res://src/ui/outcome.gd")
	var expected = {1:"0 / 2 处鼓印",2:"粮车未到",3:"0 / 2 道门廊",5:"0 / 3 盏航灯",6:"都未点亮",7:"尚未取回麦壳"}
	for stage in expected:
		var page = C.PAGES[stage]
		var state = {"stage":stage,"strategy":C.STORY,"profile":m.profile,"g":game}
		check(game.reset(page.decks[0],page.decks[1],11,1,page.realm,[],false,page.cast),"deadline setup")
		game.set_objective(C.STORY,stage)
		var o = game.objective
		for step in o.limit*2:
			check(game.act("end"),"end "+page.title)
		check(game.winner==1 and o.result=="错过期限","actual deadline "+page.title)
		var why = outcome.result_reason(state)
		check(expected[stage] in why and "轮" not in why,"factual deadline "+why)
		check(page.title in m.journey.result_progress(state),"actual chapter, not instruction")
		if o.rule=="return":
			o.marks=[37]
			check("未回到渡口" in outcome.result_reason(state),"return trip")
		if o.rule=="mirror":
			o.points=[1,0]
			check("缺少残影" in outcome.result_reason(state),"missing shadow")
			o.points=[0,1]
			check("缺少英雄" in outcome.result_reason(state),"missing unit")


func check_examples():
	var library = h.library
	var old = library.term
	for item in [["残影",[154]],["己方回合结束时",[113,118,120,124,134,165,166,167]],["被消灭时",[91,92,125,126,149]]]:
		library.term = item[0]
		for k in item[1]:
			check(k in library.examples() and library.example_hint(k)==D.list_hint(k),"correct hint "+str(k))
	for k in [83,84,87,113,114]:
		check("收集" in library.example_hint(k),"real soul collector "+str(k))
	library.term = "残影"
	check("夹击" in library.example_hint(75) and "不能返回" not in library.example_hint(75),"another effect may grant return")
	library.term = old


func key(code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)


func check_modal_keys():
	m.strategy = C.PUZZLE
	m.stage = 0
	m.start(1,-1,false,0)
	m.feedback.settle()
	m.story_view.objective(m)
	h.buttons = {"goal_lore":Rect2(350,583,273,69),"restart_fragment":Rect2(663,583,274,69),"resume_goal":Rect2(975,583,274,69)}
	key(KEY_RIGHT)
	check(m.story_view.panel=="goal","arrow cannot dismiss objective")
	key(KEY_TAB)
	check(h.keyboard_id=="resume_goal","resume first")
	key(KEY_TAB)
	check(h.keyboard_id=="goal_lore","lore reachable")
	key(KEY_ENTER)
	check(m.book and m.story_view.return_to_goal,"inspect goal lore")
	key(KEY_ESCAPE)
	check(not m.book and m.story_view.panel=="goal","back from goal lore")
	key(KEY_ESCAPE)
	m.request_end()
	h.buttons = {"give_up":Rect2(512,489,271,70),"stay":Rect2(817,489,271,70)}
	var before = m.grid_level
	key(KEY_G)
	check(m.confirm and before==m.grid_level,"no shortcut behind confirmation")
	key(KEY_TAB)
	check(h.keyboard_id=="stay","confirmation defaults to safety")
	key(KEY_ENTER)
	check(not m.confirm and m.g.winner<0,"safe resume")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	h = m.hud
	setup_profile()
	await wardrobe()
	deck_flow()
	filters()
	settings()
	goals()
	check_goals()
	check_timeouts()
	check_examples()
	check_modal_keys()
	m.profile.volatile_mode = true
	DirAccess.remove_absolute(path)
	print("UI_FLOW_OK ",count," ERRORS ",failures)
	m.finish(1 if failures else 0)
