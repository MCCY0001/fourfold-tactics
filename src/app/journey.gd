extends RefCounted
## Resolves the chosen page before reset. Profile selections always describe free play.
const C = preload("res://data/campaign.gd")
const DB = preload("res://data/cards.gd")
const Tutorial = preload("res://src/app/tutorial.gd")
var story = 0
var puzzle = 0
var lesson = 0
var settled = false
var save_failed = false
var previously_clear = false
const Run = preload("res://src/app/festival_run.gd")

const Path = Run.Path
var identity = {}
var summary = []
var review = -1

static func modern(m):
	return m.strategy==C.FESTIVAL

static func save_change(m,revision,action,i=0,arg=0,opening=[]):
	var p = m.profile
	if p.saga.rev!=revision: return false
	if not p.festival.is_empty() and not p.seal_legacy(m):
		m.hud.tip("旧战纪尚未保存，请检查存档后重试")
		return false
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
	if m.guide.course != null and slots != [Tutorial.SWAP]: return false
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
	if m.strategy == C.TUTORIAL: recommend(m)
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


func recommend(m):
	lesson = maxi(0,Tutorial.recommended(m.profile.lesson_mask))


func begin(m):
	m.stage = 0
	if m.strategy == C.TUTORIAL:
		Tutorial.new().start(m,lesson)
		return
	if C.fixed(m.strategy):
		m.stage = selected(m.strategy)
	elif m.strategy == C.FESTIVAL:
		var r = m.profile.saga.run
		if r.get("phase")!="battle": return
		m.stage = 2 if Run.final_stage(r) and not r.trial else mini(1,r.stage)
		m.start(r.matchup.seed,r.matchup.realm,true)
		return
	m.start(0,-1,true)


func loadout(m, number, theme_id):
	if m.strategy == C.TUTORIAL:
		var deck = DB.ROUTES[0][2]
		# The guided finale has a scripted opening and draw order.
		var counts=DB.preset(deck,0).counts.duplicate()
		counts.fill(0)
		for k in [89,89,141,141,142,142,143,143,144,6,6,5,5,137,137,4,4,8,15,16]:counts[k]+=1
		return {"race":0,"rival":4,"deck":deck,"counts":counts,
			"foe":3,"realm":m.next_terrain(),"size":1}
	if m.strategy==C.DUEL and m.tryout!=null: return m.tryout.loadout(m)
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
		_:
			# Only seeded fixtures and captures can specify a rival.
			var options = DB.setup(m.strategy,m.opponent if number else -1,m.stage,race,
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
	previously_clear = C.fixed(m.strategy) and (clear_mask(m) & (1 << m.stage)) != 0
	settled = false
	save_failed = false
	m.g.set_objective(m.strategy,m.stage)
	if m.guide.course != null:
		m.guide.course.install(m.g)
	summary=[]
	review=-1
	if m.tryout!=null:
		m.tryout.played.clear()
		m.tryout.detail=-1
		m.tryout.issue=""
	identity=Path.identity(m,modern(m))
	m.g.research=Path.Tracker.new(identity.race,Path.read(m.profile.saga,identity.race).found)
	if modern(m):
		var r = m.profile.saga.run
		if not replay(m.g,r): return false
		m.g.research.skip_notices()
		if not r.follow.is_empty():
			if r.follow[0]=="step": m.queued_step = r.follow.slice(1)
			else: m.queued_hit = r.follow[1].duplicate()
		settle(m)
		return true
	return true


func settle(m):
	if settled or m.g.winner < 0:
		return
	if modern(m):
		settled = save_change(m,m.profile.saga.rev,"finish")
		save_failed = not settled
		return
	var won = m.g.winner == 0
	var p = m.profile
	if m.guide.course != null and not m.guide.course.current().is_empty():
		return # Commit discoveries together with the final lesson after observe().
	var old = [p.story_clear,p.puzzle_clear,p.saga,p.decks,identity.style]
	match m.strategy:
		C.STORY:
			if won: p.story_clear |= 1 << m.stage
		C.PUZZLE:
			if won: p.puzzle_clear |= 1 << m.stage
	p.saga=p.saga.duplicate(true)
	if m.tryout==null and m.strategy in [C.DUEL,C.FLAGS]:
		p.decks=p.decks.duplicate(true)
		identity.style=Path.track_deck(p,identity.race,m.deck)
	var results=Path.commit_result(p.saga,identity,m.g.research,won,false)
	if m.tryout!=null and m.tryout.race==1 and m.tryout.style_id>=0:
		var style=m.tryout.style(m)
		if m.tryout.core>=0:style.core=m.tryout.core
		else:style.erase("core")
	settled=m.save_options()
	save_failed=not settled
	if settled:
		summary=results
		if m.tryout!=null and m.tryout.style_id<0:
			Path.record_style(m.tryout.pending,identity,m.g.research,won)
		if m.tryout!=null: m.tryout.settled(m)
	else:
		p.story_clear=old[0]
		p.puzzle_clear=old[1]
		p.saga=old[2]
		p.decks=old[3]
		identity.style=old[4]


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
	if m.strategy == C.FLAGS and m.g.objective:
		return "旗印    我方 %d    对方 %d" % m.g.objective.points
	return ""


func proceed(m):
	if m.g.winner < 0:
		return
	var retry = save_failed
	settle(m)
	if not settled or retry: return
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
		select_again(m,true)
		return
	begin(m)


func select_again(m,continue_run=false):
	if save_failed: return
	var mode = m.strategy
	var previous = m.stage
	m.lobby()
	m.strategy = mode
	m.hud.go("setup")
	if C.fixed(mode): pick(mode,previous)
	if mode==C.TUTORIAL: recommend(m)
	if mode==C.FESTIVAL:
		var v=m.hud.festival_view
		v.reset()
		v.playing=continue_run and m.profile.saga.run.get("phase")!="report"
		v.at_map=v.playing
		m.intro.launch(m,true)
