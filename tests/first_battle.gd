extends SceneTree
## Tutorial assertions use the same command path as a real battle. Fixtures
## control only the initial board and do not replace the decision engine.
const Profile = preload("res://src/app/profile.gd")
const Result = preload("res://src/ui/outcome.gd")
const D = preload("res://data/cards.gd")
const C = preload("res://data/campaign.gd")
var m
var g
var p
var guide
var hints
var count = 0
var failures = 0
var commands = []


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, what):
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL ", what)


func key(code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func click(pos):
	for down in [true, false]:
		var event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = down
		root.push_input(event, true)


func settle():
	for i in 90:
		m._process(.06)
		if (
			m.wait <= 0
			and not m.intro.active
			and not m.intro.covered(m)
			and not m.page_fade.covered()
			and m.queued_step.is_empty()
			and m.queued_hit.is_empty()
			and g.pending_magic.is_empty()
		):
			break


func board(hand, energy = 1, race = 0, mode = C.TUTORIAL):
	m.profile.hero = race
	m.deck = 4 + 2 * race
	m.layout = 1
	m.strategy = mode
	m.stage = 0
	m.start(11, 0)
	g = m.g
	if mode == C.TUTORIAL:
		# Exercise other professions' card prompts outside the fixed starter matchup.
		g.heroes[0].race = race
	p = g.players[0]
	g.obstacles = []
	m.hud.g = g
	m.hud.buttons.clear()
	m.feedback.settle()
	if mode in [C.DUEL,C.TUTORIAL]:
		p.energy = energy
		p.cap = energy
		p.hand = hand.duplicate()
	hints.dirty = true
	commands.clear()
	settle()


func tutorial_profile():
	m.strategy = C.TUTORIAL
	var path = "user://ux-check-%d-%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	var current = m.profile
	var profile = Profile.new()
	profile.path = path
	m.profile = profile
	profile.read_data(m)
	check(profile.guide_enabled and not profile.guide_done, "new profile opts into guidance")
	profile.prologue_seen = true
	profile.story_clear = 13
	profile.lesson_mask = 17
	profile.puzzle_clear = 7
	profile.volume = 40
	check(profile.save(m), "isolated save")
	var file = ConfigFile.new()
	check(file.load(path) == OK, "read back profile")
	profile.lesson_mask = 0
	profile.read_data(m)
	check(profile.lesson_mask == 17, "partial lesson progress persists")
	file.erase_section_key("settings", "lessons")
	file.erase_section_key("settings", "guide")
	file.erase_section_key("settings", "guide_done")
	check(file.save(path) == OK, "simulate older save")
	profile = Profile.new()
	profile.path = path
	m.profile = profile
	profile.read_data(m)
	check(not profile.guide_enabled and profile.guide_done and not profile.blocked, "no retroactive tutorial")
	check(
		(
			profile.story_clear == 13 and profile.lesson_mask == 0
			and profile.puzzle_clear == 7
			and profile.prologue_seen
			and profile.volume == 40
		),
		"keep settings and progress"
	)
	guide.toggle(m)
	var resume = Profile.new()
	resume.path = path
	resume.read_data(m)
	check(resume.guide_enabled and not resume.guide_done, "opt back in survives reload")
	guide.toggle(m)
	resume.read_data(m)
	check(not resume.guide_enabled and not resume.guide_done, "skip survives reload")
	guide.toggle(m)
	for action in ["walk", "card", "end"]:
		guide.observe(m, action, true)
	guide.observe(m, "hit", false)
	check(not profile.guide_done, "opponent cannot teach by example")
	guide.observe(m, "hit", true)
	resume.read_data(m)
	check(
		resume.guide_done and not resume.guide_enabled and resume.story_clear == 13, "completion saved once"
	)
	check(
		resume.decks == profile.decks and resume.volume == 40, "tutorial does not overwrite other preferences"
	)
	DirAccess.remove_absolute(path)
	m.profile = current
	m.quiet = true
	m.set_volume()


func advice():
	hints.update(g)
	guide.advance(m)
	return guide.guidance(m, g)


func play_lesson(index):
	var course = guide.course
	var enemy_start = -1.
	var seats = [[30,30],[30,30],[30,26],[23,21],[16,15],[7,8]]
	g = m.g
	if m.intro.active:
		check(m.intro.age<0. and not m.guide.showing,"venue before lesson "+str(index))
		m._process(m.intro.SWEEP+.01)
	if index==4:
		m.intro.finish(m)
		m._process(m.opening_hand.LOT_TIME+.01)
		m._process(1.)
		check(m.opening_hand.active and g.drafting and g.players[0].hand==[137,5,144],"real opening")
		key(KEY_1)
		key(KEY_ENTER)
		check(m.opening_hand.marked.is_empty() and g.drafting,"reject wrong redraw")
		key(KEY_3)
		key(KEY_ENTER)
		m._process(3.)
		check(g.players[0].hand==[137,5,16] and g.players[0].pile.size()==17,"redraw from full deck")
	for i in 1500:
		m._process(.08)
		if course.cleared_at >= 0.: break
		if g.side or m.wait>0 or course.current().is_empty(): continue
		if enemy_start>=0.:
			var elapsed = m.tick-enemy_start
			check(m.ai_speed == (course.OPPONENT_RATE if index==4 else 1.),"only the final opponent accelerates")
			if index==4 and g.turn==13:
				check(elapsed<13.,["last response tempo",elapsed])
			enemy_start = -1.
		var cmd = course.current()
		var step = course.step
		if index==4 and g.players[0].round>1 and course.page().steps[step-1][0]=="end":
			check([g.heroes[0].hp,g.heroes[1].hp]==seats[g.players[0].round-2],"round damage "+str(g.players[0].round))
		check(not guide.guidance(m,g).is_empty(),["cue",index,step])
		match cmd[0]:
			"end":
				enemy_start = m.tick
				key(KEY_C)
			"skill":
				key(KEY_Q)
				check(m.aim==[cmd[2]],"skill target")
				click(m.board_c[cmd[2]])
			"card":
				key(KEY_1+cmd[1])
				check(m.aim==[cmd[2]],["single target",index,step,m.aim])
				click(m.board_c[cmd[2]])
			_:
				if m.focused!=cmd[1]: click(m.board_c[cmd[1]])
				check(cmd[2] in m.focus_path or cmd[2] in m.marks,["legal target",index,step,cmd])
				if index==3 and cmd[0]=="walk" and cmd[2]==42:
					check(course.spending(m)=="行动点    4 → 1","charge leaves one attack")
				click(m.board_c[cmd[2]])
		if course.step != step+1:
			check(false,["stuck",index,step,cmd,m.focused,m.wait,m.guide.notice])
			return false
	check(course.current().is_empty() and course.cleared_at>=0.,["lesson complete",index,course.step])
	if course.cleared_at<0.: return false
	m._process(4.)
	check(guide.course==course and m.profile.lesson_mask & (1<<index),"wait for player at result")
	match index:
		0: check(32 not in g.units and g.heroes[0].hp==28 and g.units[40].hp==1,"hold road")
		1: check(41 not in g.units and 32 not in g.units and g.formed(g.units[40]),"reform")
		2: check(g.units[40].hp==4 and 41 not in g.units and 42 not in g.units,"rescue and slow")
		3: check(g.units[42].k==6 and g.units[42].ap==0 and 43 not in g.units,"charge")
		4: check(g.winner==0 and g.heroes[1].hp==0 and g.heroes[0].hp==7 and g.turn==13,"exact lethal")
	return true


func quick_start():
	m.profile.hero = 6
	m.deck = 17
	m.layout = 0
	m.opponent = 8
	m.cycle = [1,2]
	key(KEY_ENTER)
	g = m.g
	check(m.screen == "battle" and guide.active(m), "first home action enters tutorial")
	check(m.intro.active and m.intro.orbs.is_empty() and not m.opening_hand.active and not g.drafting, "venue without opening decisions")
	check(g.side == 0 and g.turn == 1 and g.mode == 1 and g.terrain == g.FOREST, "standard board, blue starts")
	check(g.heroes[0].race == 0 and g.heroes[1].race == 4 and g.players[0].deck == 24 and g.players[1].deck == 3, "fixed lineup")
	var hand = g.players[0].hand.duplicate()
	settle()
	check(hand[0] == 137 and points_to(advice(),m.hud.card_rect(0)), "first hint points to affordable recruit")
	check("蓝方" in advice()[1] and "生命归零" in advice()[1],"teach sides and objective before deploy")
	key(KEY_C)
	check(g.side == 0 and guide.course.step == 0, "cannot skip the first exercise")
	key(KEY_1)
	check("击退弓手" in advice()[1] and "费用" in advice()[1] and "能量" in advice()[1],"distinguish exercise and explain price")
	check(m.aim == [39] and guide.course.spending(m) == "能量    1 → 0", "only the taught gold tile and price")
	key(KEY_ESCAPE)
	check(guide.course.step == 0 and g.players[0].energy == 1, "cancel does not progress")
	key(KEY_1)
	click(m.board_c[39])
	settle()
	check("card" in guide.progress and guide.course.actor()==37, "deployment leads to movement")
	m.command("walk",37,28)
	check(guide.course.step==1 and g.heroes[0].z==37,"cannot stray from path")
	guide.open_notes(m)
	m._process(3.)
	check(guide.course.level==0,"pause")
	guide.close_notes(m)
	for i in 5:
		if i>0:
			m.journey.lesson=i
			m.begin_run()
		if not play_lesson(i): return
		check(m.profile.guide_done==(i==4) and m.profile.lesson_mask==((1<<(i+1))-1),"incremental completion")
	check(not m.profile.guide_enabled and guide.course.graduated,"final graduation")
	m.lobby()
	check(m.hud.home_items()[0][0]=="modes","regular home after graduation")
	m.strategy=C.TUTORIAL
	m.journey.lesson=4
	m.profile.lesson_mask=0
	m.profile.guide_enabled=true
	m.profile.guide_done=false
	m.begin_run()
	if not play_lesson(4): return
	check(m.profile.lesson_mask==16 and not m.profile.guide_done and guide.course.following(16)==0,"final first")
	m.lobby()
	check("1 / 5" in m.hud.home_items()[0][1],"resume by lesson count")
	m.hud.activate("tutorial")
	check(guide.course.level==0,"home resumes first missing")
	m.lobby()
	check([m.layout,m.profile.hero,m.deck] == [0,6,17] and m.cycle == [1,2], "duel selections survive tutorial and replay")
	m.strategy = C.FLAGS
	var flags = m.journey.loadout(m,1,-1)
	check(flags.size == 2 and flags.realm == 2 and flags.rival == 0 and flags.foe == 4, "flags uses narrow arena and random rival")
	m.strategy = C.DUEL
	var duel = m.journey.loadout(m,1,-1)
	check(duel.size == 0 and duel.realm == 1 and m.cycle.is_empty(), "duel keeps size and draws the next realm")
	m.opponent = -1


func hand_and_lesson():
	board([16, 137], 1)
	var initial = advice()
	check("费用" in initial[1],"introduce cost before first paid card")
	check(
		initial.size() == 3 and D.CARDS[137].n in initial[0] and initial[2] == m.hud.card_rect(1),
		"first prompt points to playable card"
	)
	var revision = hints.revision
	for i in 7:
		advice()
	check(
		hints.revision == revision and commands.is_empty() and p.energy == 1 and g.heroes[0].ap == 1,
		"reading is side effect free"
	)
	key(KEY_2)
	m.hud.mouse = m.hud.card_rect(1).get_center()
	check(m.hud.indicator.preview(m.hud).is_empty(), "no arrow back to resting hand")
	m.hud.mouse = m.board_c[39]
	check(not m.hud.indicator.preview(m.hud).is_empty(), "arrow remains on board")
	check(m.chosen == 1 and not m.aim.is_empty() and advice().is_empty(), "select first playable card")
	check("1 → 0" in guide.card_lesson(m, 137), "selection explains payment")
	key(KEY_1)
	check(
		m.chosen < 0 and m.aim.is_empty() and "还差 1 点" in guide.notice,
		"invalid replacement disarms previous selection"
	)
	click(m.board_c[39])
	check(
		commands.is_empty() and p.hand == [16, 137] and guide.progress.is_empty(),
		"wrong click cannot consume previous card"
	)
	key(KEY_2)
	key(KEY_ESCAPE)
	check(m.chosen < 0 and commands.is_empty() and p.energy == 1, "selection does not teach or spend")
	key(KEY_2)
	click(m.board_c[39])
	settle()
	var move = advice()
	check(
		"card" in guide.progress and move.size() == 3 and move[2] == m.board_c[37],
		"teaches only after accepted deployment"
	)
	click(m.board_c[37])
	var step = advice()
	check(step.size() == 3 and "蓝格" in step[0] and not m.focus_path.is_empty(), "focus teaches movement")
	click(m.board_c[38])
	settle()
	var end = advice()
	check(hints.drained and end.size() == 3 and end[2] == m.hud.NEXT_RECT, "done points to end")
	check("一轮" in end[1] and "10 点" in end[1] and "新兵" not in end[1],"first end explains the round instead of repeating summon")
	key(KEY_C)
	check(g.side == 1 and advice().is_empty(), "no active guide on opponent side")
	var hand_before = p.hand.size()
	var pile_before = p.pile.size()
	m.wait = 0.
	m.command("end")
	settle()
	var refill = advice()
	check(
		p.hand.size() == hand_before + 1 and p.pile.size() == pile_before - 1 and p.energy == 2,
		"rules replenished normal draw"
	)
	check(
		refill.size() == 3 and "抽了 1 张牌" in refill[1] and ("能量补到 %d 点" % p.energy) in refill[1],
		"hand and energy refill"
	)
	check("行动点" in refill[1] and "绿框" in refill[1],"connect draw with new action points")
	check(refill[2] in [m.board_c[38],m.board_c[39]],"point to an actionable unit")
	var foe = g.spawn(4, 1, 29)
	m.sync()
	m.select_unit(38)
	var aim = advice()
	check(aim.size() == 3 and "红框" in aim[0] and 29 in m.marks, "valid attack prompt")
	var hp = foe.hp
	click(m.board_c[29])
	settle()
	var landed = advice()
	check(
		landed.size() == 3 and ("%d → %d" % [hp, foe.hp]) in landed[0],
		"actual life change survives automatic refocus"
	)
	check(m.profile.guide_done and not m.profile.guide_enabled and guide.supplement, "lesson complete")
	check(guide.totals == {"card": 1, "walk": 1, "hit": 1}, "only player's real actions counted")
	check(commands.size() == 5 and g.winner < 0, "guide never submits an action")
	board([137],1,0,C.DUEL)
	check(
		not guide.active(m) and advice().is_empty() and guide.notice == "" and guide.progress.is_empty(),
		"no repetition next match"
	)
	board([137],1,0,C.TUTORIAL)
	check(guide.active(m) and m.profile.guide_done, "explicit tutorial replays after completion")
	check(not guide.supplement and guide.progress.is_empty(), "fresh lesson on replay")
	guide.open_notes(m)
	var frozen = m.tick
	m._process(2.)
	key(KEY_C)
	check(
		m.tick == frozen and m.battle_settings and guide.notes_open and g.side == 0,
		"notes pause and own hotkeys"
	)
	m.system_back()
	check(not m.battle_settings and not guide.notes_open, "direct back to board")
	m.battle_settings = true
	m.settings_action("guide_notes")
	key(KEY_ESCAPE)
	check(m.battle_settings and not guide.notes_open, "notes return to their caller")
	key(KEY_ESCAPE)
	check(not m.battle_settings and not m.confirm, "resume without abandoning game")
	m.command("hit", 37, 70)
	check(guide.progress.is_empty(), "invalid command cannot advance")
	guide.toggle(m)
	check(advice().is_empty() and not guide.active(m), "skip removes cues")
	guide.toggle(m)


func points_to(cue, target):
	return cue.size() == 3 and typeof(cue[2]) == typeof(target) and cue[2] == target


func first_steps():
	var deal = m.opening_hand
	deal.original = [137,4,5]
	deal.select_cards(m)
	deal.elapsed = .6
	for i in deal.original.size():
		check(deal.card_at(deal.center(i)) == i,"opening card hit area")
	board([16],1)
	m.select_unit(37)
	var cue = advice()
	check(points_to(cue,m.board_c[38]),"one clear step towards public opponent")
	g.traps[38]={"s":1,"k":13}
	hints.dirty=true
	m.select_unit(37)
	cue=advice()
	check(cue.size()==3 and cue[2]!=m.board_c[38],"no arrow onto known trap")
	check(g.heroes[0].ap==1 and g.players[0].energy==1 and commands.is_empty(),"teaching neither moves nor pays")
	board([],1)
	var enemy = g.spawn(4,1,38)
	enemy.shield = true
	m.sync()
	m.command("hit",37,38)
	settle()
	check("圣盾" in guide.first_hit[0] and enemy.hp==7,"blocked hit lesson respects actual result")


func slowed_second_seat():
	board([],1)
	check(g.reset(0,0,11,1,0,[],false,[0,0],[],1,false),"late seat reset")
	p=g.players[0]
	p.hand=[9,10,15,22,D.CRYSTAL]
	p.pile=[15]
	g.players[1].hand=[16,9,10]
	for cmd in [["walk",43,42],["end",-1,-1],["card",4,37],["card",3,39],["walk",39,40],["end",-1,-1],["card",0,40],["end",-1,-1]]:
		var local = g.side==0
		var kind = "crystal" if cmd[0]=="card" and g.players[g.side].hand[cmd[1]]==D.CRYSTAL else cmd[0]
		check(g.act(cmd[0],cmd[1],cmd[2]),["valid second-seat sequence",cmd])
		guide.observe(m,kind,local)
	m.sync()
	var cue=advice()
	check(g.heroes[0].ap==0 and hints.actors.is_empty() and hints.playable.is_empty() and hints.skill_ready,"only skill is legal")
	check(points_to(cue,m.feedback.ResourceArt.SKILL_RECT) and "技能" in cue[1] and "可出的牌" not in cue[1],"teach skill when slow leaves no other action")
	for race in [0,4]:
		board([],1)
		check(g.reset(0,0,11,1,0,[],false,[race,0],[],1,false),"second seat keeps crystal")
		p = g.players[0]
		p.hand = [10,7,8,11,D.CRYSTAL]
		p.pile = [6]
		g.players[1].hand = [16,9,11]
		for cmd in [["walk",43,42],["end",-1,-1],["card",3,28],["walk",37,38],["end",-1,-1],["walk",42,41],["card",0,38],["end",-1,-1]]:
			var local = g.side==0
			check(g.act(cmd[0],cmd[1],cmd[2]),["second-seat frost sequence",cmd])
			guide.observe(m,cmd[0],local)
		m.sync()
		cue = advice()
		var target = m.feedback.ResourceArt.SKILL_RECT if race==0 else m.hud.NEXT_RECT
		check(hints.actors.is_empty() and hints.skill_ready==(race==0) and hints.playable==[3] and hints.after_crystal.is_empty(),"only crystal with no follow up")
		check(points_to(cue,target) and ("技能" if race==0 else "结束行动") in cue[1],"draw recap skips unhelpful crystal")
		check("行动点为 0" in cue[1],"explain a frozen turn")
		m.tick += 5.
		check(points_to(advice(),target) and D.CRYSTAL in p.hand,"keep a consistent recommendation")


func opening_context():
	board([D.CRYSTAL, 9, 0], 1)
	var cue = advice()
	check(
		points_to(cue, m.board_c[37]) and p.energy == 1 and "水晶" in cue[1],
		"no affordable follow-up with one more energy"
	)
	m.command("walk", 37, 38)
	settle()
	cue = advice()
	check(
		not hints.drained and points_to(cue, m.hud.NEXT_RECT) and "水晶" in cue[1],
		"can end without spending an unhelpful crystal"
	)
	board([D.CRYSTAL, 13, 4], 1)
	cue = advice()
	check(
		points_to(cue, m.hud.card_rect(0)) and "盾兵" in cue[1] and p.energy == 1,
		"preview the exact playable follow-up without spending"
	)
	key(KEY_1)
	settle()
	cue = advice()
	check(
		points_to(cue, m.hud.card_rect(1)) and "盾兵" in cue[0] and p.energy == 2,
		"crystal shifts the hand and preserves the named soldier"
	)
	board([D.CRYSTAL, 16], 1)
	g.grass = [39]
	g.spawn(4, 1, 39)
	m.sync()
	cue = advice()
	check(guide.lesson == "terrain" and "草" in cue[1], "open terrain is explained before the next action")
	m._process(4.6)
	cue = advice()
	check(g.hidden_at(39, 0) and points_to(cue, m.board_c[37]), "hidden foe cannot prompt frost or crystal")
	g.spawn(4, 0, 38)
	m.sync()
	cue = advice()
	check(points_to(cue, m.hud.card_rect(0)) and "寒霜弹" in cue[1], "scouting enables a real follow-up")
	board([D.CRYSTAL, 14], 1)
	cue = advice()
	check(points_to(cue, m.hud.card_rect(1)), "prefer an affordable play over the crystal")
	key(KEY_2)
	check("金色空格" in guide.card_lesson(m, 14), "trap goes on a highlighted empty square")
	click(m.board_c[39])
	settle()
	cue = advice()
	check(
		"新兵" not in cue[1] and points_to(cue, m.board_c[37]) and 39 in g.traps,
		"trap is not a recruit"
	)
	board([11], 1)
	key(KEY_1)
	click(m.board_c[39])
	settle()
	cue = advice()
	check("新兵" not in cue[1] and points_to(cue, m.board_c[37]), "wall is not a recruit")
	m.select_unit(39)
	cue = advice()
	check("建筑" in cue[0] and "用完" not in cue[1], "static wall has not spent movement")
	board([137], 1)
	key(KEY_1)
	click(m.board_c[39])
	settle()
	cue = advice()
	check("新兵" in cue[1] and points_to(cue, m.board_c[37]), "explain waiting only after a real recruit")
	m.select_unit(39)
	cue = advice()
	check("下次" in cue[1] and "用完" not in cue[1], "new recruit did not spend any points")
	board([6], 4)
	key(KEY_1)
	click(m.board_c[39])
	settle()
	cue = advice()
	check(39 in hints.movable and "新兵" not in cue[1], "charge available immediately")


func next_action_after_deploying():
	board([137],1)
	m.command("walk",37,38)
	settle()
	key(KEY_1)
	click(m.board_c[39])
	settle()
	var done = advice()
	check(hints.drained and "新兵" in done[1] and "一轮" in done[1],"when moving first, explain the last recruit")
	click(m.board_c[39])
	var selected = advice()
	check("新兵" in selected[0] and "下次" in selected[1] and points_to(selected,m.hud.NEXT_RECT),"inspect a waiting recruit even with no actions")
	# The last scout has spent its point. None of the prompts may send the
	# player looking for a green frame that does not exist.
	for extra in [[D.CRYSTAL], [D.CRYSTAL, 11], [11], []]:
		var energy = 3 if extra.is_empty() else (2 if extra == [11] else 1)
		board([137] + extra, energy)
		if extra.is_empty():
			g.heroes[0].hp -= 1
		m.command("walk", 37, 38)
		settle()
		key(KEY_1)
		click(m.board_c[39])
		settle()
		var free = advice()
		if extra == [11]:
			check("费用" not in free[1] and "下方是你的手牌" not in free[1],"avoid repeating orientation after a real play")
		if extra == [D.CRYSTAL]:
			check(points_to(free, m.hud.NEXT_RECT) and "水晶" in free[1], "can still save after a paid card")
		m.select_unit(39)
		var cue = advice()
		check(
			not hints.drained and hints.actors.is_empty() and "绿框" not in cue[1] and "下次" in cue[1],
			"no imaginary actor after moving first " + str(extra)
		)
		if extra == [D.CRYSTAL]:
			check(points_to(cue, m.hud.NEXT_RECT) and "结束" in cue[1], "keep the crystal and end")
		elif extra == [D.CRYSTAL, 11]:
			check(
				points_to(cue, m.hud.card_rect(0)) and "水晶" in cue[1] and "石墙" in cue[1],
				"crystal can fund a second play"
			)
			check(points_to(free, m.hud.card_rect(0)) and "石墙" in free[1], "show the follow-up before ending")
			key(KEY_1)
			settle()
			cue = advice()
			check(
				points_to(cue, m.hud.card_rect(0)) and "石墙" in cue[0] and p.hand == [11] and p.energy == 1,
				"after an earlier paid play the crystal still leads to the promised card"
			)
			key(KEY_1)
			check("1 → 0" in guide.card_lesson(m, 11), "preview cost of second play")
			m.system_back()
			check(points_to(advice(), m.hud.card_rect(0)) and p.energy == 1, "cancel keeps the new point")
			key(KEY_1)
			click(m.board_c[37])
			settle()
			check(
				not guide.first_card(m) and points_to(advice(), m.hud.NEXT_RECT) and p.energy == 0,
				"another successful command clears the follow-up"
			)
		elif extra == [11]:
			check(points_to(cue, m.hud.card_rect(0)) and "石墙" in cue[1], "a second playable card")
		else:
			check(points_to(cue, m.feedback.ResourceArt.SKILL_RECT) and "技能" in cue[1], "skill only")


func alternatives():
	board([16], 1)
	var cue = advice()
	check(
		cue.size() == 3 and points_to(cue, m.board_c[37]) and "没有" in cue[1], "no affordable card offers movement"
	)
	m.select_unit(37)
	m.command("walk", 37, 38)
	settle()
	check("walk" in guide.progress and "card" not in guide.progress, "out of order movement counts")
	board([D.CRYSTAL, 16], 1)
	cue = advice()
	check(
		points_to(cue, m.board_c[37]) and "水晶" in cue[1] and hints.playable == [0],
		"no frost target: teach movement, leave the crystal playable"
	)
	key(KEY_1)
	settle()
	check(
		"crystal" in guide.progress and "card" not in guide.progress and p.energy == 2,
		"crystal is not the first paid play"
	)
	check(hints.playable.is_empty() and "目标" in hints.card_issue(g, 16), "cost alone is insufficient")
	g.spawn(4, 1, 38)
	m.sync()
	hints.update(g)
	check(hints.playable == [0] and hints.card_issue(g, 16) == "", "target creation updates playability")
	p.energy = 10
	check("能量已满" in hints.card_issue(g, D.CRYSTAL), "crystal at cap")
	board([21], 3)
	check("受伤" in hints.card_issue(g, 21) and "受伤" in hints.skill_issue(g), "healing requires a wounded ally")
	check(not m.pick_card(0), "healing blocked without target")
	g.heroes[0].hp -= 2
	check(m.pick_card(0), "wounded ally enables healing")
	m.clear_focus()
	board([], 1, 0, C.FLAGS)
	check(not guide.active(m) and advice().is_empty(), "non-duel goal owns instructions")


func silhouette_picks():
	board([141],6,D.crest(141))
	var ally = g.spawn(4,0,39)
	m.sync()
	var head = m.board_c[39] - Vector2(0,m.tile.y*.68)
	check(m.cell(head)==30 and m.action_cell(head)==39,"select a visible piece above its base")
	check(m.action_cell(m.board_c[28])==28,"hero does not intercept empty tile center")
	key(KEY_1)
	click(m.board_c[38])
	check(m.action_cell(head)==39 and m.action_cell(m.board_c[30])==30,"second pick resolves to visible model only")
	click(head)
	check(m.card_picks==[39] and p.energy==6,"model pick does not charge")
	check(30 in m.aim and m.action_cell(head)==30,"a legal destination takes priority over a model")
	click(m.board_c[30])
	settle()
	check(ally.z==30 and p.hand.is_empty() and p.energy==6-D.CARDS[141].c,"one deployment and one relocation")
	board([],1)
	g.spawn(138,0,14)
	g.grass=[28]
	m.sync()
	var top = m.board_c[14]-Vector2(0,m.tile.y*.68)
	check(m.cell(top)<0 and m.action_cell(top)==14,"top row head above board")
	check(m.hud.inspect_at(top).get("z")==14,"same target for inspection")
	m.hud.buttons["test_block"] = Rect2(top-Vector2(20,20),Vector2(40,40))
	check(m.action_cell(top)==-1 and m.hud.inspect_at(top).is_empty(),"overlay prevents top-row selection")
	m.hud.buttons.clear()
	var centre=m.board_c[28]
	check(m.hud.inspect_at(centre).get("tile")==28,"hero below does not cover terrain centre")
	click(centre)
	check(m.hud.pinned.get("tile")==28 and m.focused<0,"tap empty grass for details")
	m.hud.dismiss_preview()
	m.select_unit(37)
	click(top)
	check(m.focused==14 and m.action_cell(top)==14,"first rank accepts visible head when switching units")
	board([16],4)
	var target = g.spawn(4,1,39)
	m.sync()
	key(KEY_1)
	check(m.action_cell(head)==39,"cast on visible enemy head")
	m.cancel()
	g.grass = [39]
	m.sync()
	check(g.hidden_at(39,0) and m.action_cell(head)==30,"a hidden model never redirects the pointer")
	g.grass.clear()
	g.spawn(5,0,30)
	m.sync()
	key(KEY_1)
	check(m.action_cell(head)==30 and target.z==39,"occupied neighbor remains distinct")


func choices():
	for kind in [50,82,111,151]:
		board([],5,0,C.DUEL)
		var actor = g.spawn(kind,0,39)
		actor.ap = 2
		if kind == 111: actor.armor = 2
		if kind == 151: g.traps[30] = {"s":0,"k":13}
		var target = g.spawn(4,1,40)
		m.sync()
		m.select_unit(39)
		m.attack_target(40)
		check(m.choice_target==40 and actor.ap==2 and target.hp==7,["wait before attacking",kind])
		check(m.hud.choice_actions().size()==3,["three actions",kind])
		var decline={50:"不使用超载",82:"不使用击退",111:"不消耗护甲",151:"不拆陷阱"}
		check(m.hud.choice_actions()[0][1]==decline[kind],["explicit alternative",kind])
		key(KEY_ESCAPE)
		check(m.focused==39 and actor.ap==2 and m.choice_target<0,["abort attack",kind])
		m.attack_target(40)
		key(KEY_E)
		settle()
		check(actor.ap==1 and target.hp<7,["resolve attack",kind])
		if kind==50: check(actor.rest,"overload rests")
		if kind==82: check(target.z==41,"push after choice")
		if kind==111: check(actor.armor==0,"pay armor")
		if kind==151: check(30 not in g.traps,"pay selected trap")

	board([59], 5, D.crest(59))
	g.spawn(4, 1, 38)
	m.sync()
	var hero = g.heroes[0]
	var hp = hero.hp
	key(KEY_1)
	click(m.board_c[38])
	check(m.choice_target == 38 and commands.is_empty(), "unpaid blood contract")
	check(m.hud.choice_actions()[0][1]=="不使用血契","distinguish unpaid cast from cancel")
	key(KEY_ESCAPE)
	check(
		m.chosen == 0 and m.choice_target < 0 and 38 in m.aim and hero.hp == hp and p.energy == 5,
		"blood back keeps original card"
	)
	click(m.board_c[38])
	key(KEY_ENTER)
	settle()
	check(commands.size() == 1 and not commands[0][3] and hero.hp == hp, "ordinary option costs no life")
	board([59], 5, D.crest(59))
	g.spawn(4, 1, 38)
	g.heroes[0].hp = g.blood_price(59)
	m.sync()
	key(KEY_1)
	key(KEY_E)
	check(not m.enhanced and "至少" in guide.notice, "cannot arm lethal blood payment")
	click(m.board_c[38])
	settle()
	check(
		p.hand.is_empty() and g.heroes[0].hp == g.blood_price(59) and commands.size() == 1,
		"ordinary spell still works"
	)
	board([141], 6, D.crest(141))
	g.spawn(4, 0, 39)
	m.sync()
	key(KEY_1)
	click(m.board_c[38])
	m.hud.mouse = m.board_c[38]
	check(m.hud.indicator.preview(m.hud).is_empty(), "accepted deployment is not an invalid pick")
	click(m.board_c[39])
	m.hud.mouse = m.board_c[39]
	check(m.hud.indicator.preview(m.hud).is_empty(), "accepted ally is not an invalid destination")
	m.hud.mouse = m.board_c[37]
	check(m.hud.indicator.preview(m.hud)==[[39,m.hud.mouse,null]], "mark a genuinely blocked next square")
	check(
		m.anchor == 38 and m.card_picks == [39] and p.energy == 6 and commands.is_empty(),
		"relocation not committed before destination"
	)
	key(KEY_C)
	check(m.anchor == 38 and g.side == 0, "cannot end through choice")
	check(D.CARDS[4].n in guide.prompt(g,141,m.anchor,m.card_picks),"relocation names the chosen unit")
	m.hud.hovering = m.hud.subject_at(m.board_c[39])
	m.hud.hover_since = m.tick-1.
	check(m.hud.preview_at(m.board_c[39]).is_empty(),"hovering the previous target cannot cover destinations")
	click(m.board_c[37])
	check(m.card_picks == [39] and guide.notice != "" and p.energy == 6, "invalid step stays recoverable")
	key(KEY_ESCAPE)
	check(m.card_picks.is_empty() and m.anchor == 38 and guide.notice == "", "back restores prior targets")
	click(m.board_c[39])
	m.accept_picks()
	settle()
	check(
		(
			38 in g.units
			and 39 in g.units
			and g.steps.is_empty()
			and commands.size() == 1
			and p.energy == 6 - D.CARDS[141].c
		),
		"skip drops entire optional pair"
	)
	board([119], 10, D.crest(119))
	key(KEY_1)
	click(m.board_c[38])
	click(m.board_c[39])
	var choice = guide.accept_label(119, m.card_picks)
	check("2" in choice and not 38 in g.units and p.energy == 10, "partial group confirms exact count")
	m.accept_picks()
	settle()
	check(
		g.units[38].phantom and g.units[39].phantom and commands.size() == 1, "one payment for both summons"
	)
	board([71], 5, D.crest(71))
	g.spawn(4, 0, 38)
	m.sync()
	key(KEY_1)
	click(m.board_c[38])
	m.accept_picks()
	check(m.anchor == 38 and commands.is_empty(), "mandatory destination cannot be skipped")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(m.chosen < 0 and p.energy == 5 and not m.confirm, "cancel blink without payment")


func paused_guide():
	board([137], 1)
	var tick = m.tick
	m.battle_settings = true
	m.settings_action("book")
	var rules = m.hud.rules
	for page in ["gallery", "dictionary"]:
		var subject = [page, 137]
		check(not rules.ready(subject, m.tick), "keyword respects initial delay " + page)
		m._process(.1)
		check(not rules.ready(subject, m.tick), "brief hover " + page)
		m._process(.22)
		check(rules.ready(subject, m.tick) and m.tick == tick, "paused battle permits reading " + page)
	m.system_back()
	m.system_back()
	m.pick_card(0)
	m.play_card(39)
	settle()
	guide.toggle(m)
	m.command("walk", 37, 38)
	settle()
	guide.toggle(m)
	check(guide.totals == {"card": 1, "walk": 1, "hit": 0}, "match counts outlive disabled lessons")
	check(
		guide.progress.is_empty() and not guide.opening,
		"restart lessons without pretending the game just began"
	)
	board([D.CRYSTAL], 1)
	key(KEY_1)
	check(guide.totals.card == 1 and "card" not in guide.progress, "crystal counted as a use only")
	board([137], 1)
	check(guide.totals.card == 0 and guide.totals.walk == 0, "new game clears entire match totals")


func terrain_and_resources():
	board([137], 3)
	g.heroes[0].ap = 3
	g.ice[38] = {"s": 1, "until": g.turn + 2}
	var frost = g.preview_copy()
	check(frost.act("walk",37,38) and frost.heroes[0].ap == 1,"enemy frost deducts a second action")
	g.ice.clear()
	g.traps[38] = {"k": 14, "s": 1}
	var snare = g.preview_copy()
	check(snare.act("walk",37,38) and snare.heroes[0].ap == 0,"snare consumes remaining actions")
	g.traps.clear()
	check(g.heroes[0].ap == 3 and g.heroes[0].z == 37,"previews never spend real actions")
	for realm in g.Realm.TITLES.size():
		g.terrain = realm
		g.sprouts = [29] if realm == g.Realm.GROVE else []
		g.realm.forecast = [] if realm == g.Realm.GROVE else [29]
		g.realm.cells = []
		g.grass = []
		guide.reset(true)
		hints.dirty = true
		var forecast = advice()
		check(
			forecast.size() == 3 and forecast[0] == g.Realm.FORECAST[realm] and "生效" in forecast[1],
			"forecast " + str(realm)
		)
		g.realm.forecast = []
		g.sprouts = []
		g.grass = [29] if realm == g.Realm.GROVE else []
		g.realm.cells = [] if realm == g.Realm.GROVE else [29]
		hints.dirty = true
		var actual = advice()
		check(actual.size() == 3 and actual[0] == g.Realm.TITLES[realm], "activation " + str(realm))
		var born = guide.lesson_end
		hints.dirty = true
		advice()
		check(guide.lesson_end == born, "no repeated lesson " + str(realm))
	board([137], 1)
	var hidden = g.spawn(4, 1, 29)
	g.grass = [29]
	m.sync()
	var prior = advice()
	g.units.erase(hidden.z)
	m.sync()
	check(prior == advice(), "guide cannot infer a concealed unit")


func free_actions():
	board([71],2,5)
	guide.supplement = true
	var hero = g.heroes[0]
	hero.ap = 0
	key(KEY_1)
	click(m.board_c[37])
	m.hud.mouse = m.board_c[37]
	check(m.hud.indicator.preview(m.hud).is_empty(),"resting over the teleport source")
	click(m.board_c[38])
	settle()
	var cue = advice()
	check(hero.z == 38 and g.can_return(hero) and hero.ap == 0, "free action after blink at zero AP")
	check(points_to(cue,m.board_c[38]) and "返回残影" in cue[1] and "铃" in cue[1], "identify the returning actor")
	var box = Rect2(22,813,209,50)
	m.hud.buttons.rewind = box
	m.select_unit(38)
	cue = advice()
	check(points_to(cue,box) and "不花行动点" in cue[1], "point to the actual return control")
	g.ice[37] = {"s":1,"until":g.turn+1}
	var icy = advice()
	check(points_to(icy,null) and "霜地" in icy[0] and "失去" not in icy[1], "no charge below zero")
	hero.ap = 2
	check("失去 1" in advice()[1], "return can cost one point on enemy ice")
	hero.ap = 0
	g.ice.clear()
	for terrain in [g.Realm.FIRE,g.Realm.ICE]:
		g.terrain = terrain
		g.realm.cells = [37]
		var terrain_hint = advice()
		check(points_to(terrain_hint,null) and "免费" not in terrain_hint[0], "danger over free return")
	g.terrain = g.Realm.GROVE
	g.realm.cells = []
	var expires = hero.shade_end
	hero.shade_end = -1
	check(advice().is_empty(), "no expired return")
	hero.shade_end = expires
	g.spawn(4,0,37)
	check(advice().is_empty(), "cannot return to an occupied tile")
	m.select_unit(37)
	check(advice().is_empty(), "no hint on a different unit")
	g.units.erase(37)
	m.sync()
	m.select_unit(38)
	check(points_to(advice(),box) and commands.size()==1, "preview does not spend the shadow")
	click(box.get_center())
	settle()
	check(hero.z==37 and hero.ap==0 and p.energy==0 and commands.size()==2, "return costs no action or energy")
	check(guide.lesson!="rewind" and not g.can_return(hero), "consumed hint clears")
	board([75],3,5)
	guide.supplement = true
	key(KEY_1)
	click(m.board_c[37])
	click(m.board_c[38])
	settle()
	check(g.heroes[0].shadow == 37 and not g.can_return(g.heroes[0]) and "rewind" not in guide.progress, "a shadow alone cannot grant return")

	for offscreen in ["zoom","pan","notice"]:
		board([71],2,5)
		guide.supplement = true
		key(KEY_1)
		click(m.board_c[37])
		click(m.board_c[38])
		if offscreen=="zoom":
			m.zoom = 1.24
			m.zoom_goal = 1.24
		elif offscreen=="pan":
			m.pan_offset = Vector3(.32,0,0)
		else:
			guide.tell(m,"落点无效")
		settle()
		check(advice().is_empty() and not guide.progress.has("rewind"), "defer while hidden "+offscreen)
		m.tick += 5.1
		m.zoom = 1.
		m.zoom_goal = 1.
		m.pan_offset = Vector3.ZERO
		m.position_view()
		check(points_to(advice(),m.board_c[38]) and guide.lesson_end>m.tick, "start only after recentering "+offscreen)

	for theme in [g.Realm.MIRROR,g.Realm.RAIL]:
		board([],1)
		guide.supplement = true
		g.terrain = theme
		var u = g.spawn(4,0,39)
		u.ap = 0
		var exit = g.realm.exit_at(theme,39)
		g.realm.cells = [39,exit]
		m.sync()
		cue = advice()
		var label = "月镜传送" if theme==g.Realm.MIRROR else "矿轨滑行"
		check(points_to(cue,m.board_c[39]) and label in cue[1], "identify free travel "+label)
		m.hud.buttons.realm_travel = box
		m.select_unit(39)
		check(points_to(advice(),box), "travel button "+label)
		u.ap = 2
		m.select_unit(39)
		if theme==g.Realm.RAIL:
			check(exit in m.focus_path, "free exit is also reachable by paid walk")
		for k in [13,14]:
			g.traps[exit] = {"s":1,"k":k}
			var danger = advice()
			check(points_to(danger,null) and D.CARDS[k].n in danger[1], "show the actual trap "+label)
			check(("归零" in danger[1])==(k==14) and "免费" not in danger[0], "only a snare removes AP")
			m.clear_focus()
			check(points_to(advice(),m.board_c[39]), "warn on the actor, never point to the hazardous square")
			m.select_unit(39)
			g.traps[exit].s = 0
			check(points_to(advice(),box), "no warning on friendly trap")
		g.traps.clear()
		g.ice[exit] = {"s":1,"until":g.turn+1}
		check(hints.landing_risk(g,u,exit)=="霜地", "ground unit on hostile frost")
		check(hints.landing_risk(g,{"s":0,"k":g.FLY[0]},exit)=="", "flying unit ignores hostile frost")
		g.ice.clear()
		u.ap = 0
		m.select_unit(39)
		g.realm.halted[u.id] = true
		check(advice().is_empty(), "halted movement clears cue "+label)
		g.realm.halted.clear()
		guide.lesson_end = m.tick
		check(advice().is_empty(),"temporary suggestion ends "+label)
		hints.dirty = true
		check(advice().is_empty(),"no repeated travel lesson "+label)
		click(box.get_center())
		settle()
		check(u.z==exit and u.ap==0 and g.realm.destination(g,u)<0, "actual travel "+label)


func newly_open_rail():
	for cancel_first in [false,true]:
		board([],0)
		guide.supplement = true
		g.terrain = g.Realm.RAIL
		g.realm.cells = [30,31,49,50]
		var hero = g.heroes[0]
		g.units.erase(hero.z)
		hero.z = 31
		hero.ap = 3
		g.units[31] = hero
		var soldier = g.spawn(4,0,30)
		soldier.ap = 0
		m.sync()
		check(g.realm.destination(g,soldier)<0, "blocked rail")
		advice()
		click(m.board_c[31])
		click(m.board_c[32])
		settle()
		check(m.focused==32 and g.realm.destination(g,soldier)==31 and advice().is_empty(), "acting hero retains focus")
		if cancel_first:
			m.cancel()
			check(points_to(advice(),m.board_c[30]),"after clearing focus, point to the soldier")
		var rect = Rect2(22,807,209,52)
		m.hud.buttons.realm_travel = rect
		click(m.board_c[30])
		check(points_to(advice(),rect) and guide.lesson=="realm_travel", "switching actors discovers the newly open rail")
		click(rect.get_center())
		settle()
		check(soldier.z==31 and soldier.ap==0 and commands.size()==2 and commands[1][0]=="travel","one voluntary free slide")


func result_checks():
	board([], 1, 0, C.PUZZLE)
	var hand = p.hand.duplicate()
	key(KEY_C)
	check(m.confirm and m.ending_puzzle and g.winner < 0, "end asks before forfeiting puzzle")
	key(KEY_C)
	key(KEY_1)
	check(p.hand == hand and m.chosen < 0 and commands.is_empty(), "no hotkey through confirmation")
	m.system_back()
	check(not m.confirm and not m.ending_puzzle and g.winner < 0, "dismiss puzzle confirmation")
	m.request_end()
	m.hud.buttons = {"give_up": Rect2(520, 490, 252, 66)}
	click(Vector2(600, 510))
	check(
		g.winner == 1 and commands.size() == 1 and "行动结束" in Result.result_reason(m), "actual puzzle defeat"
	)
	m._process(12.)
	key(KEY_ESCAPE)
	check(
		m.screen == "menu" and not m.confirm and not m.ending_puzzle,
		"settled escape cannot show abandon warning"
	)
	board([], 1)
	g.units.erase(g.heroes[1].z)
	g.heroes[1].z = 38
	g.units[38] = g.heroes[1]
	g.heroes[1].hp = 1
	m.sync()
	m.command("hit", 37, 38)
	check(g.winner == 0 and "击败对方" in Result.result_reason(m), "winner from the public finishing hit")
	m._process(11.)
	m.system_back()
	check(m.screen == "menu" and guide.progress.is_empty(), "Android result back clears match cues")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	guide = m.guide
	hints = m.hud.turn_hints
	m.executed.connect(func(cmd): commands.append(cmd))
	tutorial_profile()
	quick_start()
	hand_and_lesson()
	first_steps()
	slowed_second_seat()
	opening_context()
	next_action_after_deploying()
	alternatives()
	silhouette_picks()
	choices()
	paused_guide()
	terrain_and_resources()
	free_actions()
	newly_open_rail()
	result_checks()
	print("FIRST_BATTLE_OK ", count, " ERRORS ", failures)
	if failures:
		quit(1)
	else:
		m.finish()
