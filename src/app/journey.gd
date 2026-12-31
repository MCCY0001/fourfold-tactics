extends RefCounted
## Resolves the chosen page before reset. Profile selections always describe free play.
const C = preload("res://data/campaign.gd")
const DB = preload("res://data/cards.gd")
var story = 0
var puzzle = 0
var settled = false
var save_failed = false
var previously_clear = false
var season = 16
var route = 0
const Run = preload("res://src/app/festival_run.gd")

const Path = Run.Path
var classic = false
var identity = {}
var summary = []
var review = -1

static func modern(m):
	return m.strategy==C.FESTIVAL and not m.classic.practice and m.profile.festival.is_empty() and (not m.journey.classic or not m.profile.saga.run.is_empty())

static func save_change(m,revision,action,i=0,arg=0,opening=[]):
	var p = m.profile
	if p.saga.rev!=revision or not p.festival.is_empty(): return false
	var old = [p.saga,p.cups,p.year]
	p.saga = p.saga.duplicate(true)
	var changed = false
	match action:
		"open": changed = p.saga.run.is_empty() and Run.open.callv([p.saga]+opening)
		"finish","retreat": changed = Run.settle(p,m.g,action=="retreat")
		_: changed = Run.change(p,action,i,arg)
	var results=[]
	if changed and action=="open":
		var race=p.saga.run.race
		p.saga.run.merge(Path.stamp(p,race,i if arg==1 else -1))
	if changed and action=="finish" and m.g.research!=null:
		results=Path.commit_result(p.saga,m.journey.identity,m.g.research,m.g.winner==0,p.saga.run.result=="夺冠")
		var r=p.saga.run
		var earned=results.filter(func(line):return line.begins_with("下届") or line.begins_with("荣誉") or line.begins_with("首次击败"))
		r.fights.back().tactics=results.duplicate()
		if not earned.is_empty():r.unlocked="   ".join([r.unlocked]+earned).strip_edges()
		if r.phase=="report":p.saga.history[-1]=r.duplicate(true)
	if changed:
		p.saga.rev += 1
		if m.save_options():
			if action=="finish": m.journey.summary=results
			return true
	p.saga = old[0]
	p.cups = old[1]
	p.year = old[2]
	m.hud.tip(p.last_issue if changed else "条件不符，请检查战勋、牌组或已获得的效果")
	return false

# Journal the validated command before animation. Staged spell impacts and
# fatigue are replayed synchronously and never charged a second time.
func record(m,cmd,follow=[]):
	if not modern(m): return true
	var r = m.profile.saga.run
	if r.get("phase")!="battle": return false
	var old = r.follow
	r.journal.append(cmd.duplicate(true))
	r.follow = follow.duplicate(true)
	if m.save_options(): return true
	r.journal.pop_back()
	r.follow = old
	m.hud.tip(m.profile.last_issue)
	return false

func open_hand(m,slots):
	if modern(m):
		var test = m.g.preview_copy()
		if not test.confirm_opening(slots) or not record(m,["deal",slots]): return false
	return m.g.confirm_opening(slots)

func perform(m,cmd,follow):
	if modern(m):
		if not m.g.preview_copy().act.callv(cmd+[true]) or not record(m,cmd,follow): return false
	return m.g.act.callv(cmd+[true])

static func replay(g,r):
	for cmd in r.journal:
		if cmd[0]=="deal":
			if not g.confirm_opening(cmd[1]): return false
		elif cmd[0]=="skip": g.steps.clear()
		else:
			var args = cmd+[false,-1].slice(cmd.size()-3)
			if not g.act.callv(args+[true]): return false
			g.finish_magic()
			g.finish_fatigue(g.side)
	return true


static func valid_tour(t):
	if not t is Dictionary or not t.get("race") is int or t.race not in range(8):
		return false
	if not t.get("cards") is Array or not DB.compatible(t.cards,t.race):
		return false
	if not t.get("hp") is int or t.hp < 1 or t.hp > DB.CARDS[12].hp:
		return false
	if not t.get("round") is int or t.round not in range(C.FINALS):
		return false
	if not t.get("choice") is int or t.choice not in [-1,0,1]:
		return false
	if t.round == 0 and t.choice != 0:
		return false
	if not t.get("foes") is Array or t.foes.size() != 5:
		return false
	var seen = [t.race]
	for i in t.foes:
		if not i is int or i not in range(8) or i in seen:
			return false
		seen.append(i)
	return true


func selected(mode):
	return story if mode == C.STORY else puzzle


func pick(mode, index):
	if index not in range(C.chapters(mode).size()):
		return
	if mode == C.STORY:
		story = index
	elif mode == C.PUZZLE:
		puzzle = index


func resume_page(m):
	route = 0
	if not C.fixed(m.strategy):
		return
	var mask = clear_mask(m)
	for i in C.chapters(m.strategy).size():
		if (mask & (1 << i)) == 0:
			pick(m.strategy,i)
			return
	pick(m.strategy,0)


func clear_mask(m):
	return m.profile.story_clear if m.strategy == C.STORY else m.profile.puzzle_clear


# The first season is set in the book's closing year at Moonmirror.
# Regional qualifiers rotate independently of the eight-year host cycle.
static func host(year):
	return (year-16+5)%8


static func venue(m, selection):
	var t = m.profile.festival
	var race = host(m.profile.year) if t.round == C.FINALS-1 else next_foe(t,selection)
	return m.Game.THEME_ART.find(race)


func enroll(m):
	if not m.profile.saga.run.is_empty() or not m.profile.festival.is_empty(): return
	var foes = range(8)
	foes.erase(m.profile.hero)
	var local = host(m.profile.year)
	foes.erase(local)
	foes.shuffle()
	if local != m.profile.hero:
		foes.insert(3+randi_range(0,1),local)
	m.profile.festival = {
		"race":m.profile.hero, "cards":m.profile.get_deck(m.deck).counts.duplicate(),
		"run":m.profile.classic.serial+1, "hp":DB.CARDS[12].hp, "foes":foes.slice(0,5), "round":0, "choice":0
	}
	m.profile.festival.merge(Path.stamp(m.profile,m.profile.hero,Path.linked(m.profile,m.profile.hero,m.deck)))


static func next_foe(t, selection):
	return t.foes[0 if t.round == 0 else 2*t.round-1+selection]


static func health(t, selection):
	if t.round == 0:
		return t.hp
	return mini(DB.CARDS[12].hp,t.hp+(7 if selection == 0 else 2))


func begin(m):
	m.stage = 0
	if C.fixed(m.strategy):
		m.stage = selected(m.strategy)
	elif m.strategy == C.FESTIVAL:
		if modern(m):
			var r = m.profile.saga.run
			if r.get("phase")!="battle": return
			m.stage = 2 if Run.final_stage(r) and not r.trial else mini(1,r.stage)
			m.start(r.matchup.seed,r.matchup.realm,true)
			return
		var old = m.profile.festival.duplicate(true)
		if m.profile.festival.is_empty():
			if not DB.compatible(m.profile.get_deck(m.deck).counts,m.profile.hero):
				m.hud.tip("请先选择与英雄相符的牌组")
				return
			enroll(m)
		var t = m.profile.festival
		m.stage = t.round
		if t.choice < 0:
			t.choice = route
		if not m.save_options():
			m.profile.festival = old
			m.hud.tip("报名未保存，请检查存档后再试")
			return
	m.start(0,-1,true)


func loadout(m, number, theme_id):
	if m.classic.practice: return m.classic.loadout()
	if modern(m):
		var r = m.profile.saga.run
		var foe = r.matchup
		return {"race":r.race,"rival":foe.rival,"counts":[],"foe":DB.ROUTES[foe.rival][foe.lane],"realm":foe.realm,"size":1,"cup":Run.config(r)}
	var race = m.profile.hero
	var cards = m.profile.get_deck(m.deck).counts
	var arena = theme_id
	var foe = -1
	var rival = -1
	var size = m.normal_layout
	match m.strategy:
		C.STORY, C.PUZZLE:
			var page = C.chapters(m.strategy)[m.stage]
			race = page.cast[0]
			var match_up = DB.setup(m.strategy,-1,m.stage,race,0,0)
			rival = match_up[1]
			var decks = page.get("decks",[3,3])
			cards = DB.preset(decks[0],race).counts
			foe = match_up[0]
			arena = m.next_terrain()
			size = 1
		C.FESTIVAL:
			var t = m.profile.festival
			race = t.race
			cards = t.cards
			rival = next_foe(t,t.choice)
			foe = DB.ROUTES[rival][m.stage]
			arena = venue(m,t.choice)
			size = 1
		_:
			var options = DB.setup(m.strategy,m.opponent,m.stage,race,
				absi(number)%7 if number else randi_range(0,6),
				absi(number)%100 if number else randi_range(0,99))
			foe = options[0]
			rival = options[1]
			if arena < 0:
				arena = m.next_terrain()
			if m.strategy == C.FLAGS:
				size = 2
	return {"race":race,"rival":rival,"counts":cards,"foe":foe,"realm":arena,"size":size}


func install(m):
	season = m.profile.year
	previously_clear = C.fixed(m.strategy) and (clear_mask(m) & (1 << m.stage)) != 0
	settled = false
	save_failed = false
	m.g.set_objective(m.strategy,m.stage)
	summary=[]
	review=-1
	if m.classic.practice: return true
	identity=Path.identity(m,modern(m))
	m.g.research=Path.Tracker.new(identity.race,Path.read(m.profile.saga,identity.race).found)
	if modern(m):
		var r = m.profile.saga.run
		if not replay(m.g,r): return false
		m.g.research.age=0.
		if not r.follow.is_empty():
			if r.follow[0]=="step": m.queued_step = r.follow.slice(1)
			else: m.queued_hit = r.follow[1].duplicate()
		settle(m)
		return true
	if m.strategy == C.FESTIVAL:
		var t = m.profile.festival
		m.g.heroes[0].hp = health(t,t.choice)
		if t.choice == 1:
			m.g.heroes[0].armor = 4
	return true


func settle(m):
	if settled or m.g.winner < 0:
		return
	if m.classic.active:
		var prior_book = m.profile.saga
		var updates = []
		if not m.classic.practice:
			m.profile.saga = prior_book.duplicate(true)
			var victory = m.g.winner==0
			updates = Path.commit_result(m.profile.saga,identity,m.g.research,victory,victory and m.stage==C.FINALS-1)
		settled = m.classic.settle(m)
		if settled: summary = updates
		else: m.profile.saga = prior_book
		save_failed = not settled
		return
	if modern(m):
		settled = save_change(m,m.profile.saga.rev,"finish")
		save_failed = not settled
		return
	var won = m.g.winner == 0
	var p = m.profile
	var old = [p.festival.duplicate(true),p.year,p.cups,p.story_clear,p.puzzle_clear,p.saga]
	var champion = false
	match m.strategy:
		C.STORY:
			if won: p.story_clear |= 1 << m.stage
		C.PUZZLE:
			if won: p.puzzle_clear |= 1 << m.stage
	p.saga=p.saga.duplicate(true)
	var results=Path.commit_result(p.saga,identity,m.g.research,won,champion)
	settled=m.save_options()
	save_failed=not settled
	if settled:
		summary=results
	else:
		p.festival=old[0]
		p.year=old[1]
		p.cups=old[2]
		p.story_clear=old[3]
		p.puzzle_clear=old[4]
		p.saga=old[5]


# Chapters are freely selectable. Completing the last page first must not
# label the book finished, and missing pages should stay reachable.
func next_page(m):
	var total = C.chapters(m.strategy).size()
	var cleared = clear_mask(m) | (1 << m.stage)
	for step in range(1,total):
		var i = (m.stage+step)%total
		if (cleared & (1 << i)) == 0:
			return i
	return -1


func result_progress(m):
	if m.strategy==C.FESTIVAL and m.classic.practice:
		return "独立练习   ·   "+("从第 %d 轮接手"%m.classic.start_round if m.classic.start_round else "从头重练")+"   ·   不计正式成绩"
	if modern(m) and not m.g.festival.is_empty():
		var r = m.profile.saga.run
		if save_failed: return "写入失败，点继续重试"
		if r.phase=="report": return "%s  ·  正赛 %d / %d  ·  第 %d 年" % [r.result,r.stage,r.length,r.year]
		return "正赛 %d / %d   ·   生命 %d" % [r.stage,r.length,r.hp]
	if C.fixed(m.strategy):
		var n = 0
		var pages = C.chapters(m.strategy)
		var mask = clear_mask(m)
		for i in pages.size():
			if mask & (1 << i):
				n += 1
		var prefix = "远征" if m.strategy == C.STORY else "残局"
		var achievement = "首次通过" if not previously_clear else "已通过"
		var progress = achievement if m.g.winner == 0 else pages[m.stage].title
		return "%s   ·   %s进度  %d / %d" % [progress,prefix,n,pages.size()]
	if m.strategy == C.FESTIVAL:
		if m.g.winner != 0:
			return "方境 %d 年大典结束   ·   已胜 %d 场" % [season,m.stage]
		if m.stage == C.FINALS-1:
			return "方境 %d 年三战全胜   ·   累计夺冠 %d 次" % [season,m.profile.cups]
		return "已胜 %d / %d 场   ·   保留 %d 点生命" % [m.stage+1,C.FINALS,m.g.heroes[0].hp]
	if m.strategy == C.FLAGS and m.g.objective:
		return "旗印    我方 %d    对方 %d" % m.g.objective.points
	return ""


func proceed(m):
	if m.g.winner < 0:
		return
	settle(m)
	if save_failed: return
	if m.classic.active and not settled: return
	if m.classic.practice:
		m.lobby()
		return
	if C.fixed(m.strategy):
		if m.g.winner == 0:
			var next = next_page(m)
			if next < 0:
				select_again(m)
				return
			pick(m.strategy,next)
		else:
			pick(m.strategy,m.stage)
	elif m.strategy == C.FESTIVAL:
		select_again(m)
		return
	begin(m)


func select_again(m):
	var mode = m.strategy
	classic = m.classic.active
	m.lobby()
	m.strategy = mode
	m.hud.go("setup")
	resume_page(m)
