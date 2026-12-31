extends RefCounted
## One live board, with an explicit boundary between a bracket and its practice copies.
const DB = preload("res://data/cards.gd")
const C = preload("res://data/campaign.gd")
const Snapshot = preload("res://src/core/classic_snapshot.gd")
const Report = preload("res://src/core/battle_report.gd")
var active = false
var practice = false
var committed = false
var source = 0
var expected = 0
var config = {}
var frames = {}
var checkpoint = {}
var counts = []
var start_round = 0
var result = {}
var earned = []
var baseline = {}
var skip_turns = false

func leave(m):
	var back = source if practice else 0
	m.g.report = null
	active = false
	practice = false
	frames = {}
	checkpoint = {}
	result = {}
	baseline = {}
	return back

static func compatible(doc, data):
	if doc.is_empty() or data.get("version")!=Snapshot.VERSION or data.get("id")!=doc.id: return false
	var cfg = doc.config
	if cfg.get("rules")!=Snapshot.VERSION or cfg.get("cards_version")!=DB.CARDS.size(): return false
	if not cfg.has_all(["race","rival","seed","first","starter","counts","opposing","stage","realm","hp","armor","foe"]): return false
	if not DB.compatible(cfg.counts,cfg.race) or not DB.compatible(cfg.opposing,cfg.rival): return false
	var opening = data.get("opening")
	if not Snapshot.valid(opening) or not opening.drafting or opening.first_side!=cfg.first: return false
	if not data.get("turns") is Dictionary: return false
	if opening.seed!=cfg.seed or opening.terrain!=cfg.realm: return false
	for seat in 2:
		var player = opening.players[seat]
		var remaining = [cfg.counts,cfg.opposing][seat].duplicate()
		if player.hand.size()+player.pile.size()!=DB.DECK_SIZE: return false
		for k in player.hand+player.pile:
			if k==DB.CRYSTAL or remaining[k]<=0: return false
			remaining[k] -= 1
	for u in opening.units.values():
		if u.race!=[cfg.race,cfg.rival][u.s]: return false
		if u.s==0 and (u.hp!=cfg.hp or u.armor!=cfg.armor): return false
	for n in data.turns:
		var d = data.turns[n]
		if not Snapshot.valid(d) or d.drafting or d.players[0].round!=n or d.first_side!=cfg.first: return false
		if d.terrain!=cfg.realm or d.turn!=2*n-1+cfg.first or d.seed!=cfg.seed: return false
		for unit in d.units.values():
			if unit.k==12 and unit.race!=[cfg.race,cfg.rival][unit.s]: return false
	return true

func launch(m, id, number=0, replacement=[]):
	var p = m.profile
	if m.screen!="menu" or active or practice: return false
	var doc = p.archive.report(p,id)
	var data = p.archive.read(p,id,"turns")
	if not p.archive.find_row(p,id).get("full",false) or not compatible(doc,data): return false
	if number!=0 and (number not in data.turns or not replacement.is_empty()): return false
	if not replacement.is_empty() and not DB.compatible(replacement,doc.config.race): return false
	practice = true
	source = id
	config = doc.config
	counts = (config.counts if replacement.is_empty() else replacement).duplicate()
	start_round = number
	checkpoint = data.opening if number==0 else data.turns[number]
	m.strategy = C.FESTIVAL
	m.stage = config.stage
	m.start(config.seed,config.realm,number==0,config.starter)
	return active

func loadout():
	return {"race":config.race,"rival":config.rival,"counts":counts,"foe":config.foe,
		"realm":config.realm,"size":1,"opposing":config.opposing}

func install(m,load,starter):
	var p = m.profile
	var g = m.g
	expected = p.classic.serial
	committed = false
	skip_turns = false
	result = {}
	baseline = {}
	earned = []
	if practice:
		if counts==config.counts:
			if not Snapshot.restore(g,checkpoint): return false
		else:
			if g.first_side!=config.first: return false
			g.heroes[0].hp = config.hp
			g.heroes[0].armor = config.armor
		checkpoint = {}
	else:
		source = 0
		start_round = 0
		counts = load.counts.duplicate()
		config = load.duplicate(true)
		config.merge({"rules":Snapshot.VERSION,"cards_version":DB.CARDS.size(),"year":p.year,"stage":m.stage,"first":g.first_side,"starter":starter,
			"seed":g.forest_seed,"hp":g.heroes[0].hp,"armor":g.heroes[0].armor,
			"run":p.festival.get("run",expected+1),"choice":p.festival.choice,
			"opposing":DB.preset(load.foe,load.rival).counts.duplicate()})
		frames = {"id":expected+1,"version":Snapshot.VERSION,"opening":Snapshot.take(g),"turns":{}}
	active = true
	g.report = Report.new()
	if start_round: g.report.opening(g)
	return true

func capture(m):
	if not active or practice or committed: return
	var g = m.g
	if g.side!=0 or g.drafting or g.winner>=0 or g.turn<1 or m.wait>0: return
	var n = g.players[0].round
	if n in frames.turns or m.intro.active or m.opening_hand.active: return
	if g.pending_fatigue or not g.pending_magic.is_empty() or not g.steps.is_empty(): return
	if not m.queued_hit.is_empty() or not m.queued_step.is_empty(): return
	frames.turns[n] = Snapshot.take(g)
	baseline[n] = {"seq":g.report.sequence,"stats":g.report.stats.duplicate(true)}

func settle(m):
	if committed: return true
	var g = m.g
	if not active or g.winner<0 or g.pending_fatigue or not g.pending_magic.is_empty(): return false
	if result.is_empty():
		result = g.report.result(g)
		result.baseline = baseline
	var p = m.profile
	if practice: return p.archive.commit(m,self)
	var tour = p.festival
	if tour.is_empty() or tour.round!=config.stage or p.year!=config.year: return false
	var old_cups = p.cups
	var next = tour.duplicate(true)
	next.run = config.run
	if not result.win or config.stage==C.FINALS-1:
		p.cups += int(result.win)
		p.festival = {}
		p.year += 1
	else:
		next.hp = result.hp[0]
		next.round += 1
		next.choice = -1
		p.festival = next
	if not p.archive.commit(m,self,skip_turns):
		p.festival = tour
		p.year = config.year
		p.cups = old_cups
		return false
	if not p.festival.is_empty():
		tour.merge(next,true)
		p.festival = tour
		m.journey.route = 0
	return true
