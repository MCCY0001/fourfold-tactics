extends RefCounted
## Only stable states from the classic ruleset. No nodes, visuals, AI or pending actions.
const DB = preload("res://data/cards.gd")
const VERSION = 2
const FIELDS = [
	"first_side","side","turn","serial","mode","terrain","obstacles","forest_seed",
	"forest_message","health_cap","grass","sprouts","traps","ice","units","players",
	"paid","drained","human_moved","fallen","talents","skill_access","drafting","last"
]
const REALM = ["cells","forecast","used","halted","message"]

static func take(g):
	var d = {"version":VERSION,"seed":g.rng.seed,"state":g.rng.state,"realm":{}}
	for key in FIELDS:
		d[key] = g.get(key)
	for key in REALM:
		d.realm[key] = g.realm.get(key)
	return d.duplicate(true)

static func valid(d):
	if not d is Dictionary or d.get("version") not in [1,VERSION] or not d.has_all(FIELDS):
		return false
	if not d.get("seed") is int or not d.get("state") is int or not d.get("realm") is Dictionary or not d.realm.has_all(REALM):
		return false
	if d.mode!=1 or d.terrain not in range(8) or d.first_side not in [0,1] or not d.units is Dictionary:
		return false
	if not d.drafting is bool or not d.turn is int or not d.serial is int: return false
	if not d.drafting and (d.side!=0 or d.turn<1): return false
	if d.drafting and (d.turn!=0 or d.units.size()!=2): return false
	for key in ["traps","ice"]:
		if not d[key] is Dictionary: return false
		for z in d[key]:
			var cell = d[key][z]
			if z not in range(81) or not cell is Dictionary or cell.get("s") not in [0,1]: return false
			if key=="ice" and not cell.get("until") is int: return false
			if key=="traps" and cell.get("k") not in [13,14,175]: return false
	if not d.players is Array or d.players.size()!=2: return false
	for p in d.players:
		if not p is Dictionary or not p.has_all(["hand","pile","energy","cap","round","fatigue"]): return false
		if not p.hand is Array or not p.pile is Array or not p.round is int: return false
		for k in p.hand + p.pile:
			if k not in DB.LIST and k!=DB.CRYSTAL: return false
	var heroes = [false,false]
	var ids = {}
	for z in d.units:
		var u = d.units[z]
		if z not in range(81) or not u is Dictionary or u.get("z")!=z or not u.has_all(["id","s","hp","k","ap","used"]): return false
		if not u.id is int or not u.hp is int or u.id>d.serial or u.id<1: return false
		if u.id in ids or u.s not in [0,1] or u.hp<=0 or (u.k!=12 and u.k not in DB.ARMY and u.k not in DB.BUILDINGS): return false
		ids[u.id] = true
		if u.k==12:
			if heroes[u.s] or u.get("race") not in range(8): return false
			heroes[u.s] = true
	return heroes[0] and heroes[1]

static func restore(g, saved):
	if not valid(saved): return false
	var d = saved.duplicate(true)
	if d.version==1:
		for p in d.players:
			p.hand=p.hand.map(func(k):return DB.CRYSTAL if k==169 else k)
	for key in FIELDS:
		g.set(key,d[key])
	g.realm = g.Realm.new()
	for key in REALM:
		g.realm.set(key,d.realm[key])
	g.heroes = [null,null]
	for u in g.units.values():
		if u.k==12: g.heroes[u.s] = u
	g.rng.seed = d.seed
	g.rng.state = d.state
	g.winner = -1
	g.objective = null
	g.blitz = false
	g.pending_magic = {}
	g.pending_fatigue = 0
	g.steps = {}
	g.events = []
	g.active_structures = {}
	g.protection = []
	g.report = null
	return true
