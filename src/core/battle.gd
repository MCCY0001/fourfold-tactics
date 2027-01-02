extends RefCounted

signal first_action(unit)
signal unit_destroyed(unit)
signal turn_ending(player)
signal festival_triggered(id)

const DB = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
const C = DB.IN_PLAY
const HAND_LIMIT = 8
const RETURN_NOW = 1
const RETURN_NEXT = 2
var report = null
var talents = false
var skill_access = [true, true]
var ai_stats = {}
# Visual contact data for reductions that may not produce a hit.
var protection = []
const Policy = preload("res://src/core/ai_policy.gd")
const Frontier = preload("res://src/core/frontier.gd")
const ROCKS = [11, 15, 30, 32, 48, 50, 65, 69]
const SIZES = [Vector2i(9, 9), Vector2i(7, 7), Vector2i(7, 5)]
const STONES = [ROCKS, [20, 24, 56, 60], [22, 58]]
# IDs 0–3 stay compatible with old preferences. Theme never grants race bonuses.
const Realm = preload("res://src/core/realm_event.gd")
var realm = Realm.new()
const FOREST = 0
const THEMES = ["森林遗迹", "霜翼冰巢", "断链祭坛", "暮钟渡口", "狮心王都", "蒸汽铸城", "战鼓峡谷", "月镜水庭"]
const THEME_ART = [2, 6, 3, 7, 0, 1, 4, 5]
const Campaign = preload("res://data/campaign.gd")
const Objective = preload("res://src/core/objective.gd")
const MODES = Campaign.MODES
var objective
var research = null
const Hex=preload("res://src/core/festival_hex.gd")
const V=preload("res://src/core/festival_vows.gd")
const Festival = preload("res://src/core/festival_rules.gd")
var festival = {}
# Each terrain uses half-turn symmetry so either army can reach a flank.
const FIELDS = [
	STONES,
	[[12, 68, 14, 66, 29, 51, 33, 47, 40], [21, 59, 32, 48, 40], [30, 50, 40]],
	[[19, 61, 21, 59, 23, 57, 25, 55, 38, 42], [22, 58, 30, 50, 38, 42], [21, 59, 38, 42]],
	[[10, 70, 16, 64, 22, 58, 28, 52, 34, 46], [13, 67, 29, 51, 33, 47], [29, 51, 33, 47]],
	[[19,61,25,55,21,59,23,57], [20,60,24,56,31,49], [29,51,33,47]],
	[[12,68,22,58,28,52,33,47], [21,59,25,55,29,51], [21,59,33,47]],
	[[11,69,15,65,20,60,24,56,40], [20,60,24,56,40], [30,50,32,48]],
	[[13,67,19,61,25,55,30,50,32,48], [13,67,28,52,34,46], [22,58,29,51]]
]
# One half of each layout. Reflect about tile 40 for the opposing side.
# The central rank is always open, even on a narrow board.
const GROVES = [
	[[20,21,33], [23,24,29], [22,28,34], [12,25,31], [14,19,31]],
	[[29,23], [33,21], [22,32], [30,34], [28,31]],
	[[29], [33], [21], [23], [30], [32]]
]
var grass = []
var sprouts = []
var forest_seed = 0
var forest_message = ""
var terrain = 0
var obstacles = ROCKS
var health_cap = C[12].hp
var pending_fatigue = 0
var blitz = false
var mode = 0
var traps = {}


func inside(z):
	var sz = SIZES[mode]
	return z >= 0 and z < 81 and abs(z % 9 - 4) <= int(sz.x / 2) and abs(int(z / 9) - 4) <= int(sz.y / 2)


var side = 0
var winner = -1
var units = {}
var heroes = []
var players = []
var serial = 0
var events = []
var pending_magic = {}
# Display-only source IDs, never consulted by rules or predictions. Record
# the provider before a hit, movement or turn change can remove its target.
var active_structures = {}
var last = ""
var rng = RandomNumberGenerator.new()


static func dist(a, b):
	return absi(a % 9 - b % 9) + absi(int(a / 9) - int(b / 9))


static func adj(a, diag = false):
	var v = []
	for j in range(-1, 2):
		for i in range(-1, 2):
			if i == 0 and j == 0:
				continue
			if not diag and i * j != 0:
				continue
			var z = a + i + 9 * j
			if z >= 0 and z < 81 and a % 9 + i >= 0 and a % 9 + i < 9:
				v.append(z)
	return v


var first_side = 0
var drafting = false


# Interactive matches draw lots. Simulations can specify either side explicitly.
func reset(deck_a, deck_b, number, layout = 0, scene = 0, custom = [], fast = false, races = [], looks = [], starter = 0, prepare = false, opposing_counts = [], cup = {}):
	research = null
	if not cup.is_empty() and (races.size()!=2 or not Festival.valid(cup.cards) or not Festival.valid(cup.enemy)):
		return false
	if not opposing_counts.is_empty() and (races.size()!=2 or not DB.compatible(opposing_counts,races[1])):
		return false
	if (
		not custom.is_empty()
		and (custom.size() != DB.CARDS.size() or not DB.compatible(custom, races[0] if races.size() == 2 else -1))
	):
		return false
	for s in 2:
		if not cup.is_empty() or (s==0 and not custom.is_empty()) or (s==1 and not opposing_counts.is_empty()):
			continue
		var index = [deck_a, deck_b][s]
		if (
			index < 0
			or index >= DB.PRESETS
			or (index >= 4 and (races.size() != 2 or DB.deck_race(index) != races[s]))
		):
			return false
	report = null
	turn = 0
	if not festival.is_empty():
		skill_access = [true,true]
	festival = {}
	if objective != null and objective.rule == "riddle":
		skill_access = [true,true]
	objective = null
	protection.clear()
	fallen = [-10, -10]
	ice = {}
	steps = {}
	talents = races.size() == 2
	terrain = scene
	realm = Realm.new()
	grass = []
	sprouts = []
	forest_seed = number
	forest_message = ""
	obstacles = FIELDS[scene][layout]
	blitz = fast
	health_cap = C[12].hp
	pending_fatigue = 0
	mode = layout
	traps = {}
	rng.seed = number
	first_side = rng.randi_range(0, 1) if starter < 0 else starter
	drafting = prepare
	side = first_side
	winner = -1
	serial = 0
	players = []
	units = {}
	heroes = []
	events = []
	pending_magic = {}
	active_structures.clear()
	last = ""
	for s in 2:
		var deck = [deck_a, deck_b][s]
		var counts = custom if s == 0 else opposing_counts
		var pile = []
		if cup.is_empty():
			if counts.is_empty():
				counts = DB.preset(deck, races[s] if talents else -1).counts
			pile = deck_pile(s,counts)
		else:
			pile = (cup.cards if s==0 else cup.enemy).duplicate(true)
		for j in range(pile.size() - 1, 0, -1):
			var h = rng.randi_range(0, j)
			var tmp = pile[h]
			pile[h] = pile[j]
			pile[j] = tmp
		var locked=0
		if s==0 and not cup.is_empty():
			var prepared=cup.get("prepared",-1)
			pile=Festival.F.Enchant.arrange(pile,prepared)
			locked=pile.filter(func(c):return c.mod==17 or c.id==prepared).size()
		var p = {"deck": deck, "hand": [], "pile": pile, "energy": 1, "cap": 1, "round": 0, "fatigue": 0}
		if not cup.is_empty():
			p.stock = pile
			p.tags = []
			pile = pile.map(func(c):return c.k)
			p.pile = pile
		players.append(p)
		heroes.append(spawn(12, s, 40 + (2 * s - 1) * int(SIZES[mode].x / 2)))
		heroes[s].hp = health_cap
		heroes[s].race = races[s] if talents else s
		heroes[s].look = looks[s] if looks.size() == 2 else 0
		heroes[s].ready = 1
		for j in mini(pile.size(),3 + int(s != first_side)-int(s==0 and cup.get("rules",1)>=3 and "forget" in cup.curses)):
			draw_card(s)
		if locked<p.hand.size() and p.hand.all(func(k): return not opening_play(k)):
			for j in pile.size():
				if opening_play(pile[j]):
					if p.has("stock"):
						p.stock.append(p.tags.pop_back())
						p.tags.append(p.stock.pop_at(j))
					pile.append(p.hand.pop_back())
					p.hand.append(pile.pop_at(j))
					break
	if not cup.is_empty(): Festival.install(self,cup)
	if not drafting:
		begin_play()
	return true


func set_objective(strategy, chapter):
	if strategy in [Campaign.FLAGS, Campaign.STORY, Campaign.PUZZLE]:
		objective = Objective.new()
		objective.prepare(self, strategy, chapter)


func deck_pile(_s, counts):
	var pile = []
	for k in DB.LIST:
		for count in counts[k]:
			pile.append(k)
	return pile


func begin_play():
	players[1-first_side].hand.append(DB.CRYSTAL)
	if not festival.is_empty(): players[1-first_side].tags.append({})
	drafting = false
	start_turn(first_side)


# Set the discards aside until every replacement has arrived. Identical
# copies in the remaining deck are legal, but no discarded copy can return.
func redraw(player, slots):
	var returned = []
	var tags = []
	for slot in slots:
		if player.has("stock"):
			tags.append(player.tags[slot])
			player.tags[slot] = player.stock.pop_back()
		returned.append(player.hand[slot])
		player.hand[slot] = player.pile.pop_back()
	for k in returned:
		var at = rng.randi_range(0, player.pile.size())
		player.pile.insert(at,k)
		if player.has("stock"): player.stock.insert(at,tags.pop_front())


func hand_cost(s,i):
	var p=players[s]
	var k=p.hand[i]
	if not p.has("tags") or k==DB.CRYSTAL:return C[k].c
	if s==0 and festival.has("v"):return V.cost(self,k,p.tags[i])
	return Festival.F.Enchant.cost(k,p.tags[i])

func card_targets(s,i):
	var p=players[s]
	if s==0 and Hex.active(self):
		if Hex.card_price(self,p.tags[i])>=heroes[0].hp:return []
		if p.tags[i].has("rite"):return Hex.targets(self,p.tags[i])
	if s==0 and festival.has("v") and p.tags[i].has("summon"):return V.spaces(self,heroes[0].z)
	return targets(p.hand[i],s)


func card_life(i):
	var p=players[side]
	var k=p.hand[i]
	if side or not festival.has("v"):return blood_price(k)
	return V.price(self,blood_price(k))+2*int(V.can_pay_blood(self,k,p.tags[i]))


func opening_discards(s):
	var out = []
	for i in players[s].hand.size():
		if hand_cost(s,i) > 2 + int(first_side != s):
			out.append(i)
	return out.slice(0,players[s].pile.size())


func confirm_opening(slots):
	if not drafting or slots.size()>players[0].pile.size():
		return false
	var used = []
	for i in slots:
		if not i is int or i < 0 or i >= players[0].hand.size() or i in used:
			return false
		used.append(i)
	used.sort()
	# Decide from the opponent's own hand before replacing either player's cards.
	var replace = opening_discards(1)
	redraw(players[0], used)
	redraw(players[1], replace)
	if report: report.opening(self,used)
	begin_play()
	return true


func spawn(k, s, z):
	serial += 1
	var u = {
		"k": k,
		"s": s,
		"z": z,
		"hp": C[k].hp,
		"id": serial,
		"ap": 1 if k == 12 else (C[k].ap if k in [6, 134, 135, 143, 187] else 0),
		"bonus": 0,
		"slow": 0,
		"spent": 0,
		"used": 0,
		"w": -1,
		"dur": 0
	}
	u.merge(
		{
			"guard": false,
			"plate": 0,
			"shield": false,
			"armor": 0,
			"proc": false,
			"birth": turn,
			"phantom": false,
			"soul": false,
			"blessed": false,
			"mark": -1,
			"curse": -1,
			"curse_damage": 0,
			"acted_turn": -1,
			"shade_end": -1,
			"shadow": -1,
			"returning": 0,
			"skate": 0,
			"overloaded": -1,
			"rest": false,
			"exhaust": false,
			"rage": 0,
			"brand": 0,
			"boost": 0,
			"salvo": 0,
			"flank": 0,
			"shatter": 0,
			"charge": 0,
			"steal": 0
		}
	)
	units[z] = u
	return u


func draw_card(s, staged = false):
	var p = players[s]
	if p.pile.is_empty():
		pending_fatigue = p.fatigue + 1
		if not staged:
			finish_fatigue(s)
	else:
		var k = p.pile.pop_back()
		if p.has("stock"):
			var card = p.stock.pop_back()
			if p.hand.size() < HAND_LIMIT: p.tags.append(card)
		if p.hand.size() < HAND_LIMIT:
			p.hand.append(k)
			if report:
				report.inc(s,"抽牌")
				if s==0: report.card_stat(k,"到手",1)
		else:
			events.append({"t": "burn", "k": k})


# In a live match the warning precedes the hit, including lethal damage.
# Simulations resolve the same draw synchronously.
func finish_fatigue(s):
	if pending_fatigue <= 0 or s != side or winner >= 0:
		return
	var amount = pending_fatigue
	pending_fatigue = 0
	players[s].fatigue = amount
	hit(heroes[s].z, amount, true, "疲劳")
	last = "牌库耗尽 · 疲劳伤害 " + str(amount)


# An expedition can be lost even when the opposing hero was the casualty.
func fallen_hero():
	return heroes[1] if heroes[1].hp <= 0 else heroes[0]


func action_cap(u):
	return clampi(players[u.s].round, 1, C[12].ap) if u.k == 12 else C[u.k].ap


# Only the presentation of overkill changes. Effects that depend on life
# actually removed (including drain) never benefit from excess damage.
static func displayed_amount(e):
	if e.t == "hit" and e.unit.k not in DB.BUILDINGS:
		return e.get("force",e.dmg)
	return e.dmg


func fatigue_loss():
	var loss = 0
	for e in events:
		if e.t == "hit" and e.source == "疲劳" and e.id == heroes[side].id:
			loss += displayed_amount(e)
	return loss


# Trigger at most once per actor, after validating an action and before
# resolving it. Neither previews nor rejected commands change live state.
func begin_action(u):
	if u.acted_turn != turn:
		if DB.unit_type(u.k,u.phantom)=="人类":
			for a in units.values():
				if a.s!=u.s or a.id==u.id: continue
				if a.k==142 and not a.proc and dist(a.z,u.z)<=2:
					a.proc = true
					active_structures[a.id] = true
					u.plate += 2
			if u.k==143 and human_moved:
				if report and not u.shield: report.award(self,2,u.s,u.id)
				u.shield = true
			human_moved = true
		u.acted_turn = turn
		first_action.emit(u)


func finish_turn():
	if report: report.inc(side,"保留能量",players[side].energy)
	turn_ending.emit(side)
	realm.finish(self)
	if winner >= 0:
		return
	end_effects()
	retain_phantoms()
	if festival.has("v"):V.finish(self)
	if Hex.active(self):Hex.finish(self)
	for u in units.values():
		if due(u) or (u.get("spirit",false) and u.s==side and turn>=u.birth+2):
			hit(u.z, u.hp, true, "消散")
	if not festival.is_empty() and winner<0:
		if side==0:
			Festival.Relics.charge(festival,"wake",maxi(0,players[0].energy-festival.get("v",{}).get("refund",0)))
			Festival.Prayers.pulse(self,"end")
		if players[side].energy>=2 and Festival.fire(self,side,"watch"): heroes[side].armor += 2
		if players[side].energy>=2 and Festival.fire(self,side,"wake"): festival.wake=true
		if side==0 and festival.limit>0 and players[side].round>=festival.limit:
			winner = 1
			last = "试炼超时"
	if objective != null:
		objective.finish(self)


# The absolute turn is also the status clock. Only a pair of turns advances
# the shared round, independent of which seat won the opening draw.
func round_number():
	return maxi(1, (turn+1)/2)


static func round_label(number,seat):
	return "第 %d 轮 · %s" % [number,"我方" if seat==0 else "对方"]


func action_label():
	return round_label(round_number(),side)


func start_turn(s, staged = false):
	side = s
	field_start(s)
	var p = players[s]
	p.round += 1
	p.energy = mini(10, p.round)
	for u in units.values():
		if u.s == s:
			u.ap = maxi(0, action_cap(u) - u.slow)
			u.slow = u.get("next_slow",0)
			u.erase("next_slow")
			u.used = 0
			u.spent = 0
			u.bonus = 0
	if festival.has("v"):V.begin(self)
	if Hex.active(self):Hex.begin(self)
	for u in units.values():
		if u.s != s:
			continue
		if u.k == 27:
			if p.energy < 10:
				if report: report.inc(s,"额外能量")
				active_structures[u.id] = true
			p.energy = mini(p.energy + 1, 10)
		if u.k in [25, 29]:
			for z in adj(u.z):
				if z not in units:
					continue
				var v = units[z]
				if u.k == 25 and v.s == s and v.k not in DB.BUILDINGS:
					heal(v, 2, u.id)
				if u.k == 29 and v.s != s:
					active_structures[u.id] = true
					hit(z, 2, false, "", u.k)
					if winner >= 0:
						last = "雷纹碑击败英雄"
						return
	if not festival.is_empty(): Festival.begin(self,s)
	Frontier.dawn(self)
	p.cap = p.energy
	last = action_label()
	if p.round > 1:
		if s==0 and festival.has("v") and V.dawn(self):return
		draw_card(s, staged)
		if s==0 and festival.has("v"):V.rescue(self)


func free_cell(z):
	return inside(z) and not units.has(z) and z not in obstacles


func hidden_at(z, viewer):
	return z in grass and z in units and units[z].s != viewer and concealed(units[z])


func unscouted(z, viewer):
	if z not in grass:
		return false
	for n in adj(z):
		if n in units and units[n].s==viewer and units[n].k not in DB.BUILDINGS:
			return false
	return true


# Placement, blink and push highlights must not act as occupancy detectors.
# Unknown cover is open to walking and area spells. A precise landing needs sight.
func landing_cell(z, viewer):
	return free_cell(z) and not unscouted(z,viewer)


func passable(z, viewer):
	return free_cell(z) or hidden_at(z,viewer)


static func can_step_diagonally(u):
	return u.k in FLY or u.k in [6, 73, 90, 96, 151, 177]


func routes(u):
	var out = {}
	if u.ap < 1 or u.k in DB.BUILDINGS or u.id in realm.halted:
		return out
	var q = [u.z]
	var visited = {u.z: []}
	var distance=1 if u.get("limited",false) else u.ap
	if not u.s and u.k in DB.ARMY and u.k not in FLY and Hex.ready(self,"permafrost"):distance=maxi(1,distance-1)
	while not q.is_empty():
		var a = q.pop_front()
		if visited[a].size() >= distance:
			continue
		if (
			a != u.z
			and u.k not in FLY
			and ((a in traps and traps[a].s != u.s) or (a in ice and ice[a].s != u.s) or (terrain == Realm.ICE and a in realm.cells))
		):
			continue
		for z in adj(a, can_step_diagonally(u)):
			if not inside(z) or visited.has(z):
				continue
			if u.k not in FLY:
				if not passable(z,u.s):
					continue
				if dist(z, a) > 1 and not passable(a - a % 9 + z % 9,u.s) and not passable(z - z % 9 + a % 9,u.s):
					continue
			# Never cross into opaque cover diagonally. The last orthogonal
			# step is the shared scouting position even for flying units.
			if unscouted(z,u.s) and (dist(a,z)>1 or not passable(a,u.s)):
				continue
			visited[z] = visited[a] + [z]
			q.append(z)
			if passable(z,u.s):
				out[z] = visited[z]
	if u.get("morning",-1)==turn:
		for a in units.values():
			if a.s==u.s and a.k in DB.BUILDINGS:
				for z in V.spaces(self,a.z):out[z]=[z]
	return out


func flag_at(z):
	return objective != null and objective.rule == "flags" and z in objective.marks


const DEPLOY_RANGE = 2


func targets(k, s):
	if k == DB.CRYSTAL:
		return [heroes[s].z] if players[s].energy < 10 else []
	if not DB.allowed(k, heroes[s].race) and (festival.is_empty() or k not in DB.LIST):
		return []
	var hero = heroes[s].z
	if k == 22 and heroes[s].id in realm.halted:
		return []
	if k in DB.WEAPONS:
		return [hero]
	if k >= 89 and k != 175 and k in DB.SPELLS:
		return expansion_targets(k, s)
	if k in NEW_MAGIC:
		return class_targets(k, s)
	var out = []
	if k in [15, 16, 21, 23, 24]:
		for v in units.values():
			if dist(v.z, hero) > C[k].r and not V.reach(self,k,s,v.z):
				continue
			if k==24 and v.s==s and v.k in DB.BUILDINGS and v.hp<maxhp(v):out.append(v.z)
			if v.s == s and v.k not in DB.BUILDINGS:
				if k == 21 and v.hp < maxhp(v):
					out.append(v.z)
				if k == 23 and v.spent > 0 and v.ap < action_cap(v):
					out.append(v.z)
			if v.s != s and not concealed(v) and (k in [15, 16] or (k == 24 and v.k in DB.BUILDINGS)):
				out.append(v.z)
		return out
	for z in 81:
		if k in DB.BUILDINGS and flag_at(z):
			continue
		if landing_cell(z,s) and not traps.has(z) and dist(z, hero) <= DEPLOY_RANGE:
			out.append(z)
	if k in DB.ARMY:
		for u in units.values():
			if u.k == 9 and u.s == s:
				for z in adj(u.z):
					if landing_cell(z,s) and not traps.has(z) and not out.has(z):
						out.append(z)
	return V.targets(self,k,out) if festival.has("v") and s==0 else out


func weapon(u):
	if u.has("spectral"):
		var profile=C[u.spectral].duplicate()
		profile.atk=2
		return profile
	return C[u.w if u.w >= 0 else u.k]


# With no defender, show only the attack available before choosing a target.
func power(u, v=null):
	var atk = u.get("rite_power",weapon(u).atk) + u.bonus + extra_attack(u, v)+int(u.get("enchant",0)==8)
	if u.w == 36 and u.hp * 2 <= maxhp(u):
		atk += 3
	if v!=null and u.w == 37 and v.k in DB.BUILDINGS:
		atk += 5
	if v!=null and (u.w==20 or u.k==174 or (u.k==93 and v.k in DB.ARMY)) and v.hp<maxhp(v):
		atk += 2
	if u.k == 30 and u.hp <= 3:
		atk += 3
	if u.w == 33 and formed(u):
		atk += 3
	if u.k == 31 and formed(u):
		atk += 2
	if u.k not in DB.BUILDINGS and neighbors(u,26):
		atk += 1
	if v!=null and u.k == 32 and v.k in DB.BUILDINGS:
		atk *= 2
	if drum_ready(u):
		atk += 1
	return atk + mark_bonus(v)


func drum_ready(u):
	return terrain == Realm.DRUM and u.k not in DB.BUILDINGS and u.z in realm.cells and u.z not in realm.used


func maxhp(u):
	if u.k==12 and not festival.is_empty(): return festival.cap[u.s]
	return 2 if u.phantom or u.get("spirit",false) else (health_cap if u.k == 12 else C[u.k].hp+u.get("extra_hp",0))


func heal(u, n, provider_id = -1):
	if u.hp <= 0 or winner >= 0:
		return false
	if not festival.is_empty() and u.k==12 and u.s==0 and "night" in festival.curses:
		if mini(n,maxhp(u)-u.hp)>1:Hex.trigger(self,"night")
		n = mini(n,1)
	if u.s==0 and u.k==12 and u.hp<maxhp(u) and Hex.has(self,"wither"):
		Hex.trigger(self,"wither")
		n=maxi(0,n-1)
	var amount = mini(n, maxhp(u) - u.hp)
	if amount <= 0:
		return false
	u.hp += amount
	if report: report.healing(self,u,amount,provider_id)
	if not festival.is_empty() and u.s==side:
		if u.s==0:
			if u.k in DB.BUILDINGS or u.k in MACHINES:Festival.Relics.charge(festival,"gear",1)
			Festival.Prayers.pulse(self,"heal",u)
		if Festival.fire(self,u.s,"lion"): u.shield = true
		if (u.k in DB.BUILDINGS or u.k in MACHINES) and Festival.fire(self,u.s,"heat"):u.armor+=2
	if u.k not in DB.BUILDINGS and not u.blessed and neighbors(u, 44):
		signal_neighbor(u, 44)
		u.shield = true
		u.blessed = true
	# Source is captured only on a real gain. The same unit can be healed
	# by a banner, a spring and then hurt by fatigue in one turn change.
	var event = {
		"t": "heal", "id": u.id, "z": u.z, "dmg": amount, "before": u.hp - amount, "after": u.hp, "unit": u
	}
	if provider_id >= 0:
		event.provider_id = provider_id
		if units.values().any(func(a): return a.id==provider_id and a.k in DB.BUILDINGS):
			active_structures[provider_id] = true
	events.append(event)
	V.healing(self,u,amount,n-amount)
	return true


# An attacker can be eligible without an enemy currently in range.
func attack_available(u):
	return not u.exhaust and u.get("bandaged",-1)!=turn and u.used<V.range_limit(self,u)


func strikes(u):
	if u.ap<=0 or not attack_available(u):return []
	if festival.has("v") and u.s==0:
		var legal=V.enemies(self,u)
		if u.get("mirror",-1)==turn:
			for origin in u.origins:
				for z in V.enemies(self,u,origin):
					if z not in legal:legal.append(z)
		return legal
	var out = []
	for v in units.values():
		if u.k == 102 and v.k == 12:
			continue
		if u.k in [32,183] and dist(u.z, v.z) < 2:
			continue
		if u.w in [17,171] and u.z % 9 != v.z % 9 and int(u.z / 9) != int(v.z / 9):
			continue
		var reach = 2 if u.k==137 and formed(u) else weapon(u).r
		if v.s != u.s and dist(u.z, v.z) <= reach and not concealed(v):
			out.append(v.z)
	return out


# Use the same movement and targeting rules as two manual commands.
# Fixed defenses have no paths, so they only offer their direct shots.
func attack_approaches(u, paths, direct, plus = false, payment = -1):
	var plans = {}
	if paths.is_empty() or u.ap < 2 or not attack_available(u):
		return plans
	var costs = {}
	var scouting = not grass.is_empty() and adj(u.z).any(func(n): return n in grass)
	for dst in paths:
		var cost = paths[dst].size() + int(u.k not in FLY and dst in ice and ice[dst].s != u.s)
		if cost >= u.ap:
			continue
		var probe = u.duplicate()
		probe.z = dst
		probe.ap -= cost
		var threatened = dst in traps and traps[dst].s != u.s
		var board = self
		if scouting or threatened or plus or payment >= 0:
			# A mine can remove a soldier without ending the game. Moving away
			# from a workshop can also make the requested overload unavailable.
			var test = observed(u.s).preview_copy()
			if not test.act("walk", u.z, dst) or test.winner >= 0 or dst not in test.units:
				continue
			# Retreating from the last scouting position can hide the target.
			board = test
			probe = test.units[dst]
			if payment>=0 and not test.valid_attack_choice(probe,dst if probe.k==111 else payment):
				continue
			if plus and test.alt_name(probe) == "":
				continue
		for target in board.strikes(probe):
			if target in direct or concealed(units[target]):
				continue
			# Prefer a safe approach. BFS breaks ties consistently.
			var score = cost + (100 if threatened else 0)
			if score < costs.get(target, 1000):
				plans[target] = dst
				costs[target] = score
	return plans


func damage_preview(u, z):
	var v = units[z]
	var hits = {z: power(u, v)+Hex.strike(self,u,v,false)}
	var lethal = v.k == 12 and damage_after_defence(v, hits[z]) >= v.hp
	if u.w == 17 and not lethal:
		var n = z + int((z - u.z) / dist(u.z, z))
		if n in units and dist(n, z) == 1 and units[n].s != u.s:
			hits[n] = 3 if units[n].k in DB.ARMY else 2
	if (u.k == 8 or u.w == 40 or (u.w == 104 and v.k in DB.ARMY)) and not lethal:
		for n in adj(z):
			if units.has(n) and units[n].s != u.s:
				hits[n] = 1
				if units[n].k == 12 and damage_after_defence(units[n], 1) >= units[n].hp:
					break
	return hits


func bomb_preview(k, z, bonus=0):
	var dmg = {z: C[k].atk+bonus}
	if k==101 and units[z].k in DB.BUILDINGS:dmg[z]+=2
	if k in [15,101] and not (units[z].k == 12 and damage_after_defence(units[z], dmg[z]) >= units[z].hp):
		for n in adj(z):
			if n in units and units[n].s != side:
				dmg[n] = 1+bonus
				if units[n].k == 12 and damage_after_defence(units[n], dmg[n]) >= units[n].hp:
					break
	return dmg


# mark is the inclusive expiry turn. Strength belongs to that window only.
func mark_bonus(u):
	return u.get("mark_power", 2) if u != null and u.mark >= turn else 0


func give_mark(u, amount = 2, duration = 2):
	if amount <= 0 or u.hp <= 0:return
	u.mark_power = mark_bonus(u) + amount
	u.mark = maxi(u.mark, turn + duration)


# Moving a mark is not spending it. Spending a stack is one trigger,
# regardless of the number of sources that contributed to its strength.
func take_mark(u, spend = false):
	var amount = mark_bonus(u)
	u.mark = -1
	u.erase("mark_power")
	if spend and amount > 0:
		V.mark(self, u, amount)
		if objective != null:objective.spend_mark(self)
	return amount


func apply_curse(u, amount, duration = 1):
	u.curse_damage = (u.curse_damage if u.curse >= turn else 0) + amount
	u.curse = maxi(u.curse, turn + duration)


# Shared with unit inspection. Only an actual loss past armour spends the use.
func guard_amount(u):
	match u.k:
		42: return 1 if formed(u) else 0
		78: return 2 if u.z in ice and ice[u.z].s==u.s else 0
		106: return 2 if beside(u,true) else 0
		169: return 0 if beside(u,false) else 1
		183: return 1 if beside(u,true) else 0
	return 0


# Evaluate defence without spending it when the AI estimates lethal damage.
# Temporary plates expire first, so spend them before lasting armour.
func damage_after_defence(v, dmg, spend = false):
	if dmg <= 0:
		return 0
	if v.shield:
		if spend:
			v.shield = false
			if festival.has("v"):V.broken(self,v)
			if report: report.block(self,v,dmg,-1,"圣盾")
		return 0
	if not v.s and Hex.active(self) and festival.v.hex.purged>=2 and V.ready(self,"clearheart",true):
		if spend:V.fire(self,"clearheart",true)
		dmg=maxi(0,dmg-3)
	var temporary = mini(v.plate, dmg)
	var lasting = mini(v.armor, dmg - temporary)
	if spend:
		v.plate -= temporary
		if report:
			report.block(self,v,temporary,-1,"临时甲")
			report.block(self,v,lasting,-1,"护甲")
		Festival.spend_armor(v,lasting)
	dmg -= temporary + lasting
	if dmg <= 0:
		return 0
	if side != v.s and not v.guard:
		var reduction = guard_amount(v)
		if reduction:
			if spend:
				v.guard = true
				if report: report.block(self,v,mini(dmg,reduction),v.k)
				if v.k == 106: active_structures[v.id] = true
			dmg -= reduction
	if dmg > 0 and v.k not in DB.BUILDINGS:
		var lamp = nearest(v.z, v.s, 1, "lamp")
		if lamp:
			if spend:
				active_structures[lamp.id] = true
				lamp.soul = false
				V.soul(self,lamp)
				if report: report.block(self,v,mini(dmg,3),lamp.k)
				if not festival.is_empty() and v.s==0 and "soul" in festival.signs:
					festival.soul=true
					Festival.note(self,0,"引渡者之灯","soul")
			dmg -= 3
	if dmg > 0 and terrain == Realm.FLAG and v.k not in DB.BUILDINGS and v.z in realm.cells and v.id not in realm.used:
		if spend:
			realm.used[v.id] = true
			if report: report.block(self,v,1,-1,"王旗")
		dmg -= 1
	return maxi(0, dmg)


func hit(z, dmg, pure = false, source = "", source_card = -1):
	if not units.has(z) or winner >= 0 or dmg <= 0:
		return
	var v = units[z]
	if not pure:
		var old_armor = v.plate + v.armor
		var observe=research!=null and research.forge!=null and not v.s and old_armor>0
		var previous_plate=v.plate
		var incoming=dmg
		var necessary=false
		if observe and side==1 and not v.shield:
			var bare=v.duplicate()
			bare.plate=0
			bare.armor=0
			necessary=damage_after_defence(bare,dmg)>0
		var flag_ready = terrain == Realm.FLAG and z in realm.cells and v.id not in realm.used
		dmg = damage_after_defence(v, dmg, true)
		var lost = old_armor - v.plate - v.armor
		if observe and lost>0: research.forge.blocked(self,v,incoming,previous_plate,old_armor-previous_plate,dmg,necessary,source)
		var flag = flag_ready and v.id in realm.used
		if lost or flag or (source=="地火" and dmg==0):
			protection.append({"t":"armour","z":z,"id":v.id,"amount":lost,"before":old_armor,"flag":flag,"source":source,"index":events.size(),"hidden":hidden_at(z,0)})
		if dmg == 0:
			return
	if v.k in [67,132]:
		v.rage += 2
		if report and v.k==67: v.rage_from_damage = true
	if v.k in DB.ARMY:
		for n in adj(v.z):
			var totem = units.get(n)
			if totem and totem.s == v.s and totem.k == 68:
				active_structures[totem.id] = true
				v.rage += 1
	var before = v.hp
	v.hp = maxi(0,before-dmg) if v.k in DB.BUILDINGS else before-dmg
	if report: report.damage(self,v,mini(before,dmg),source,source_card)
	events.append(
		{
			"t": "hit",
			"z": z,
			"id": v.id,
			"dmg": mini(before,dmg),
			"force": dmg,
			"source": source,
			"before": before,
			"after": v.hp,
			"unit": v,
			"dead": v.hp <= 0
		}
	)
	if not festival.is_empty() and v.s==0 and source=="血契" and v.k==12:
		Festival.Relics.charge(festival,"coal",mini(before,dmg))
		Festival.Prayers.pulse(self,"blood")
	if source_card >= 0:
		events.back().source_card = source_card
	V.harm(self,v,mini(before,dmg),source)
	if v.hp <= 0:
		if objective != null:
			objective.guards.erase(z)
		units.erase(z)
		V.loss(self,v,source)
		if v.k == 12:
			if objective != null:
				objective.hero_fell(self, v.s)
			if winner < 0:
				winner = 1 - v.s
		if source != "消散":
			unit_destroyed.emit(v)
			on_destroyed(v)
			if not festival.is_empty():Festival.F.Enchant.on_death(self,v)
		if v.k in DB.ARMY and not v.phantom and not v.get("spirit",false):
			if not festival.is_empty() and v.s==0:
				festival.fallen=v.k
				Festival.Prayers.pulse(self,"loss",v)
			fallen[v.s] = turn
			var collector = nearest(z, v.s, 2, "soul")
			if collector:
				if collector.k == 83:
					active_structures[collector.id] = true
				collector.soul = true


func skill_targets(s):
	var result = []
	var hero = heroes[s]
	var free=s==0 and V.extra_skill(self)
	if not talents or not skill_access[s] or winner >= 0 or (not free and (players[s].round < hero.ready or players[s].energy < H.COST)):
		return result
	var race = hero.race
	if not s and Hex.active(self) and hero.hp<=Hex.skill_price(self)+(V.price(self,2) if race==3 and not free else 0):return result
	if race == 3 and not free and hero.hp <= (V.price(self,2) if s==0 else 2):
		return result
	if race == 5 and hero.id in realm.halted:
		return []
	if race == 5 or race == 1:
		for z in 81:
			if race == 1 and flag_at(z):
				continue
			if landing_cell(z,s) and z not in traps and dist(hero.z, z) <= H.RANGE[race]:
				result.append(z)
		return result
	for u in units.values():
		if dist(hero.z, u.z) > H.RANGE[race] and not (s==0 and race==0 and V.link(self,u.z)):
			continue
		if race == 0 and u.s == s and u.k not in DB.BUILDINGS and u.hp < maxhp(u):
			result.append(u.z)
		if (
			race == 4
			and u.s == s
			and u.k not in DB.BUILDINGS
			and u.ap > 0
			and attack_available(u)
		):
			result.append(u.z)
		if race in [2, 3, 6, 7] and u.s != s and not concealed(u):
			result.append(u.z)
	return result


func skill_preview(s, z):
	var race = heroes[s].race
	var damage = [0, 0, 2, 4, 0, 0, 2, 1][race]
	var hits = {}
	if damage == 0:
		return hits
	hits[z] = damage + mark_bonus(units.get(z))
	if race == 6:
		for n in adj(z):
			if n in units and units[n].s != s:
				hits[n] = damage
	return hits


func cast_skill(z, staged = false):
	if z not in skill_targets(side):
		return false
	var p = players[side]
	var hero = heroes[side]
	var r = hero.race
	if r in [2, 3, 6, 7]:
		hero.revealed = true
	begin_action(hero)
	var free=side==0 and V.extra_skill(self)
	if free:festival.v.erase("free_until")
	else:p.energy-=H.COST
	if report:
		report.inc(side,"技能")
		if side==0: report.note(self,"施放技能  ·  "+H.ALL[r].skill,hero.id)
		if not free:report.inc(side,"能量消耗",H.COST)
	if not free:hero.ready = p.round + 2
	last = H.ALL[r].name + " · " + H.ALL[r].skill
	events.append({"t": "skill", "z": z, "race": r})
	if not side and Hex.active(self):
		Hex.hurt(self,2,"thirst",true)
		Hex.hurt(self,1,"offering")
	if r==3 and not free:
		paid = true
		hit(hero.z,V.price(self,2),true,"血契")
	if staged and r in [2, 3, 6, 7]:
		pending_magic = {"t": "skill", "z": z}
	else:
		resolve_skill(z)
	return true


func resolve_skill(z):
	var hero = heroes[side]
	var r = hero.race
	var source=maxhp(units[z])-units[z].hp if r==0 else hero.z
	var old_shadow=[hero.shadow,hero.shade_end,hero.returning]
	match r:
		0:
			heal(units[z], 4)
		1:
			spawn(11, side, z)
		4:
			units[z].bonus = 3
		5:
			var from = hero.z
			move_to(hero,z,[z])
			# The two story mirrors remember a single crossing until the
			# end of this action. No free return is granted by the room.
			if objective != null and objective.rule=="mirror" and side==0 and from in objective.marks and z in objective.marks:
				hero.shadow = from
				hero.shade_end = maxi(hero.shade_end,turn)
		_:
			if r == 7:
				units[z].slow += 2
			var area = skill_preview(side, z)
			var victim = units[z]
			var before_skill = victim.hp
			var marked_target = take_mark(victim, true) > 0
			# Resolve collateral targets of the same breath before the final hero hit.
			if z == heroes[1 - side].z:
				for n in area:
					if n != z:
						hit(n, area[n])
				hit(z, area[z])
			else:
				for n in area:
					hit(n, area[n])
			if report and marked_target and victim.hp<before_skill: report.award(self,6,side,hero.id,victim.id)
	V.skill(self,r,z,source,old_shadow)
	if not side and Hex.count(self)>=2 and V.fire(self,"wisdom",true):Hex.draw(self)


# A live cast reserves its cost immediately. Until the contact frame no other
# action can change the target. AI search and previews resolve in one call.
func finish_magic():
	var cast = pending_magic
	pending_magic = {}
	if cast.is_empty():
		return
	if cast.t == "skill":
		resolve_skill(cast.z)
		if side==0 and not festival.is_empty():Festival.Prayers.pulse(self,"skill")
	else:
		resolve_spell(cast.k, cast.z, cast.plus, cast.choice,cast.get("seal",0))
	if festival.has("v"):
		V.flush(self)
		festival.v.erase("attacker")
	if objective != null:
		objective.observe(self)
	if research != null: research.resolved(self)


func resolve_spell(k, z, plus, choice,seal=0):
	if not side and festival.has("v") and k in [21,23,41,43] and z in units and units[z].get("sealed",-1)==turn and not festival.v.has("echoing"):
		units[z].erase("sealed")
		var adjacent=V.near(self,z).filter(func(a):return V.friend(a) and (k!=21 or a.hp<maxhp(a)) and (k!=23 or (a.spent>0 and a.ap<action_cap(a))))
		V.offer(self,"marshal","echo",null,adjacent.map(func(a):return a.z),"传递"+C[k].n,k)
	if k >= 89:
		expansion_spell(k, z, choice)
	elif k >= 41:
		class_magic(k, z, plus, choice, seal)
	elif k == 21:
		heal(units[z], 5)
	elif k == 22:
		move_to(heroes[side], z, [z])
	elif k == 23:
		var u = units[z]
		var extra = mini(mini(2, u.spent), action_cap(u) - u.ap)
		u.spent -= extra
		u.ap += extra
	elif k==24 and units[z].s==side:
		heal(units[z],2)
	elif k in [15, 16, 24]:
		var damage_map = bomb_preview(k, z,int(seal==13))
		if k == 16:
			units[z].slow += 2
			if seal==14:units[z].next_slow=units[z].get("next_slow",0)+2
		for n in damage_map:
			hit(n, damage_map[n])
	else:
		traps[z] = {"s": side, "k": k}


func act(t, a = -1, z = -1, plus = false, choice = -1, staged = false):
	if festival.has("v") and festival.v.has("drawing") and t!="answer":return false
	if report:
		if not pending_magic.is_empty() or drafting or winner>=0 or pending_fatigue: return false
		report.origin = -1
		report.command += 1
	if research != null and pending_magic.is_empty(): research.begin(self,t,a,z,plus,choice)
	var saved=[]
	var shields=[]
	var energy=0
	if Hex.active(self):
		shields=units.values().filter(func(a):return not a.s and a.shield).map(func(a):return a.id)
		energy=players[0].energy
	if festival.has("v"):
		var v=festival.v
		saved=[v.chain,v.responses,v.get("attacker",-1)]
		if t!="answer":
			v.chain={}
			v.responses=[]
		v.attacker=units[a].id if t=="hit" and a in units else heroes[side].id
	var ok = resolve_action(t, a, z, plus, choice, staged)
	if saved:
		if ok:
			Hex.after(self,shields)
			if not side and t in ["skill","relic"] and energy>0 and not players[0].energy:Hex.hurt(self,2,"hunger",true)
			V.flush(self)
			for cell in steps.keys():
				var origin=steps[cell][0]
				if origin>=0 and origin not in units:steps.erase(cell)
		else:
			festival.v.chain=saved[0]
			festival.v.responses=saved[1]
		if not ok and saved[2]>=0:festival.v.attacker=saved[2]
		elif pending_magic.is_empty():festival.v.erase("attacker")
	if ok and not festival.is_empty() and side==0:
		if t in ["skill","relic"] and pending_magic.is_empty():Festival.Prayers.pulse(self,t)
		if t=="travel":Festival.Prayers.pulse(self,"warp")
	if not ok and report: report.command -= 1
	if ok and objective != null:
		objective.observe(self)
	if ok and research != null: research.resolved(self)
	return ok


func resolve_action(t, a, z, plus, choice, staged):
	if drafting or winner != -1 or pending_fatigue or not pending_magic.is_empty():
		return false
	var p = players[side]
	events = []
	protection.clear()
	active_structures.clear()
	if t=="answer":return festival.has("v") and side==0 and V.Answers.resolve(self,a,z)
	if t=="cross":return a in units and V.cross(self,units[a],z)
	if t=="potion":
		if side!=0 or festival.get("potions",0)<=0 or not steps.is_empty() or heroes[0].hp>=maxhp(heroes[0]):return false
		if not heal(heroes[0],4):return false
		festival.potions-=1
		last="饮用 · 治疗药剂"
		Festival.note(self,0,last,"flask")
		return true
	if t=="relic":return Festival.Relics.activate(self,a,z,choice)
	if t == "travel":
		return a in units and realm.travel(self,units[a],z)
	if t == "step":
		return bonus_step(a, z)
	if t == "return":
		if a not in units or units[a].s != side or not can_return(units[a]):
			return false
		var w = units[a]
		steps.clear()
		var origin=w.z
		if not side and Hex.trigger(self,"shards"):w.ap-=1
		move_to(w, w.shadow, [w.shadow], false, true)
		if side==0 and not festival.is_empty():
			Festival.Prayers.pulse(self,"return",w)
			if origin in realm.cells:Festival.Prayers.pulse(self,"warp",w)
		w.shade_end = -1
		if report: report.returned(self,w)
		w.returning = 0
		V.returned(self,w,origin)
		if w.hp>0:Frontier.returned(self,w)
		if w.hp>0 and Festival.fire(self,side,"mirror"):
			w.armor += 2
			heroes[side].ap += 1
		last = "回影"
		return true
	if t == "end":
		if not Frontier.finish(self,choice):return false
		finish_turn()
		if winner < 0:
			# Both halves of the handover share a batch. Keep outgoing
			# damage and healing under the seat that just finished.
			for event in events:
				if event.t in ["hit","heal"]:
					event.action_round = round_number()
					event.action_side = side
			start_turn(1 - side, staged)
		return true
	if t == "skill":
		if z not in skill_targets(side):
			return false
		steps.clear()
		return cast_skill(z, staged)
	if t == "card":
		if a < 0 or a >= p.hand.size():
			return false
		var k = p.hand[a]
		if k == DB.CRYSTAL:
			if plus or z not in targets(k, side):
				return false
			p.hand.remove_at(a)
			if p.has("tags"): p.tags.remove_at(a)
			steps.clear()
			p.energy += 1
			if report: report.use_card(self,k,0)
			p.cap = maxi(p.cap, p.energy)
			events.append({"t": "crystal", "k": k, "z": z})
			last = C[k].n
			return true
		if k not in DB.LIST or hand_cost(side,a) > p.energy or z not in card_targets(side,a):
			return false
		var modern=side==0 and festival.has("v")
		var rite=modern and p.tags[a].has("rite")
		var summon=modern and p.tags[a].has("summon")
		if not rite and not summon and (k >= 89 or k in [9,41,47]) and not choices_valid(k,z,choice):
			return false
		if k in [71, 75] and choice not in blink_cells(units[z]):
			return false
		var paid_cost=hand_cost(side,a)
		if modern and V.shortage(self,k,p.tags[a]) and not V.ready(self,"oath"):plus=true
		if k==194 and plus!=(selected_cells(choice).size()==2):return false
		if plus:
			var life=card_life(a)
			if k not in [59,60,64,121,122,194] or heroes[side].hp <= life+(Hex.card_price(self,p.tags[a]) if modern else 0):
				return false
			if modern:V.pay(self,k,p.tags[a],true)
			hit(heroes[side].z, life, true, "血契")
			paid = true
		elif modern:V.pay(self,k,p.tags[a],false)
		steps.clear()

		p.hand.remove_at(a)
		p.energy -= paid_cost
		if report:
			report.origin = k
			report.use_card(self,k,paid_cost)
		var card = p.tags.pop_at(a) if p.has("tags") else {}
		if not side and Hex.active(self):
			Hex.play(self,card)
			if winner>=0:return true
			if rite:
				festival.plays[card.id]=festival.plays.get(card.id,0)+1
				Hex.cast(self,card,z)
				return true
		if summon:
			V.summon(self,z,card.summon)
			last="逆流之钟 · 引魂"
			return true
		var inherited=V.prepare(self,k,z,card)
		var seal=card.get("mod",0)
		if side==0 and "burden" in festival.get("curses",[]) and not festival.has("burden"):seal=0
		if not card.is_empty() and k not in DB.ARMY and not card.get("refit",false):
			Festival.deployed(self,side,card,z,plus)
		if k in DB.SPELLS:
			if k in [15, 16, 24, 53, 57, 59, 77, 79, 85, 88, 100, 101, 103, 154, 156, 182, 191, 204, 207]:
				heroes[side].revealed = true
			events.append({"t": "effect", "k": k, "z": z})
			last = C[k].n + " · " + ("施放" if k not in [13,14,175] else "布设")
			if staged and k not in [13, 14, 175, 22, 71, 75]:
				pending_magic = {"t": "card", "k": k, "z": z, "plus": plus, "choice": choice}
				if seal:pending_magic.seal=seal
			else:
				resolve_spell(k, z, plus, choice,seal)
			return true
		if k in DB.WEAPONS:
			V.replace_weapon(self,heroes[side],card)
			heroes[side].w = k
			heroes[side].dur = card.get("left",C[k].dur+int(seal==16))
			if not side and heroes[side].dur>0 and Hex.trigger(self,"crack",true):heroes[side].dur=maxi(1,heroes[side].dur-1)
			if not festival.is_empty():heroes[side].tempered=seal==16
			heroes[side].blood_bolt = turn+2 if k == 122 and plus else -1
		else:
			after_spawn(spawn(k, side, z), plus, choice)
			if seal==15:Festival.F.Enchant.deploy(self,units.get(z),card)
			if k==121 and plus: heroes[side].armor += 2
			if not card.is_empty() and k in DB.ARMY: Festival.deployed(self,side,card,z,plus)
			V.enter(self,units.get(z),card,inherited)
			if Hex.active(self):Hex.entered(self,units.get(z))
		events.append({"t": "card", "z": z, "k": k})
		last = ("我方" if side == 0 else "敌方") + ("装备" if k in DB.WEAPONS else "部署") + " · " + C[k].n
		return true
	if not units.has(a) or units[a].s != side:
		return false
	var u = units[a]
	if t == "walk":
		var paths = routes(u)
		if not paths.has(z):
			return false
		var route = []
		for n in paths[z]:
			if hidden_at(n,u.s):
				break
			route.append(n)
		if route.is_empty() or not free_cell(route.back()):
			return false
		begin_action(u)
		u.ap -= route.size()
		if report: report.inc(side,"移动格数",route.size())
		u.spent += route.size()
		steps.clear()
		var teleport=u.get("morning",-1)==turn and dist(u.z,route.back())>1 and route.size()==1
		u.erase("limited")
		u.erase("morning")
		move_to(u,route.back(),route,false,teleport)
		if teleport:V.log_event(self,"morning")
		else:
			V.terrain(self,u,a,route)
			Frontier.walked(self,u,a,route,true)
			Hex.walk(self,u,route)
			V.intercept(self,u)
		if side==0 and not festival.is_empty():Festival.Prayers.pulse(self,"walk",u)
		if u.hp>0 and u.z in realm.cells and Festival.fire(self,side,"trail"): u.ap += 1
		last = C[u.k].n + " · 移动 " + str(route.size()) + " 格"
		return true
	if t == "hit" and z in strikes(u):
		if not valid_attack_choice(u, choice):
			return false
		if plus and (alt_name(u) == "" or (u.k==178 and not close_throw(u,units[z]))):
			return false
		steps.clear()
		u.revealed = true
		begin_action(u)
		var paired = not festival.is_empty() and flank(u,units[z])
		fight(u, units[z], plus, choice)
		if not festival.is_empty(): Festival.strike(self,u,paired)
		return true
	return false


# Temporary effects live with the match, never in the saved decks.
var ice = {}
var steps = {}
var paid = false
var drained = false
var human_moved = false
var turn = 0
var fallen = [-10, -10]
const FLY = [7, 61, 82, 97, 124, 167, 168]
const MACHINES = DB.MACHINES
const NEW_MAGIC = [41, 43, 48, 52, 53, 57, 59, 64, 65, 70, 71, 75, 77, 79, 85, 88]


func signal_neighbor(u, k):
	for n in adj(u.z):
		if n in units and units[n].s == u.s and units[n].k == k:
			active_structures[units[n].id] = true


func neighbors(u, k):
	for n in adj(u.z):
		if n in units and units[n].s == u.s and units[n].k == k:
			return true
	return false


func beside(u, building):
	for n in adj(u.z):
		if n in units and units[n].s == u.s and (units[n].k in DB.BUILDINGS) == building:
			return true
	return false


func nearest(z, s, r, kind, exclude = -1):
	var best = null
	var rank = 99999
	for v in units.values():
		if v.id == exclude or v.s != s or dist(z, v.z) > r:
			continue
		if kind == "lamp" and (v.k != 83 or not v.soul):
			continue
		if kind == "lightning" and v.k not in DB.ARMY:
			continue
		if kind in ["mark", "curse", "lightning"] and concealed(v):
			continue
		if kind == "mark" and v.mark >= turn:
			continue
		if kind == "curse" and (v.curse >= turn or v.k in DB.BUILDINGS):
			continue
		if kind == "soul" and (v.k not in [83,84,87,113,114,206] or v.soul):
			continue
		var score = dist(z, v.z) * 4000 + v.hp * 100 + v.z
		if score < rank:
			best = v
			rank = score
	return best


func freeze_ground(z, s):
	if inside(z) and z not in obstacles and (z not in units or units[z].k not in DB.BUILDINGS):
		ice[z] = {"s": s, "until": turn + 2}


func advance_realm(s):
	forest_message = ""
	if terrain != FOREST:
		realm.advance(self,s)
		return
	if s != first_side:
		return
	var next_round = round_number()
	var stage = Realm.phase(next_round)
	if stage == Realm.Phase.QUIET:
		return
	if stage == Realm.Phase.PREVIEW:
		var layouts = GROVES[mode].filter(func(group):
			return not group.any(func(z): return z in grass))
		var index = posmod(hash([forest_seed, mode, next_round]), layouts.size())
		sprouts = []
		for z in layouts[index]:
			sprouts.append(z)
			sprouts.append(80 - z)
		forest_message = "嫩芽初现"
	elif not sprouts.is_empty():
		grass = sprouts
		sprouts = []
		forest_message = "方境开始长草了" if next_round == Realm.FIRST_ACTIVE_ROUND else "草丛换位"


func private_event(e, viewer):
	if grass.is_empty():
		return false
	if e.t=="walk":
		return e.side!=viewer and (e.hidden or e.prior.get(e.id,false))
	if e.t in ["hit","heal"]:
		return e.unit.s!=viewer and concealed(e.unit) and not (e.get("dead",false) and e.unit.k==12)
	if e.t=="armour":
		return e.get("hidden",false)
	return e.has("z") and hidden_at(e.z,viewer) and e.t not in ["skill","effect"]


func cover_state():
	var state = {}
	for z in grass:
		if z in units:
			state[units[z].id] = concealed(units[z])
	return state


func concealed(unit):
	if unit.get("unseen",false): return true
	if unit.s==1 and festival.has("v") and festival.v.has("scout") and festival.v.scout[0]==turn and unit.z in festival.v.scout[1]:return false
	if grass.is_empty() or unit.z not in grass or unit.k in DB.BUILDINGS or unit.get("revealed", false):
		return false
	# Derive from occupancy: death, displacement and multiple scouts require
	# no separate bookkeeping and departures cannot end attack exposure.
	for z in adj(unit.z):
		var scout = units.get(z)
		if scout and scout.s != unit.s and scout.k not in DB.BUILDINGS:
			return false
	return true


func field_start(s):
	turn += 1
	paid = false
	drained = false
	human_moved = false
	steps.clear()
	for z in ice.keys():
		if ice[z].until < turn:
			ice.erase(z)
	for u in units.values():
		u.guard = false
		if u.curse < turn:
			u.curse_damage = 0
		u.proc = false
		u.blessed = false
		if u.s == s:
			u.revealed = false
			for key in ["boost", "steal", "flank", "shatter", "charge", "salvo", "skate"]:
				u[key] = 0
			u.erase("attack_bonuses")
			# The mirror opens on this turn boundary, not on the turn it was left.
			u.returning = (u.returning & RETURN_NEXT) if u.shade_end == turn else 0
			u.plate = 0
			u.exhaust = u.rest
			u.rest = false
			if u.k == 81:
				active_structures[u.id] = true
				for z in adj(u.z):
					freeze_ground(z, s)
	advance_realm(s)
	for u in units.values():
		if u.s != s:
			continue
		if u.k == 110:
			for n in adj(u.z):
				if n in units and units[n].s == s and units[n].k in MACHINES:
					heal(units[n],3,u.id)
		if u.k == 45:
			for n in adj(u.z):
				if n in units and units[n].s == s and units[n].k not in DB.BUILDINGS:
					var v = units[n]
					if heal(v, 1, u.id) and formed(v):
						v.shield = true
		if u.k == 54:
			var v = nearest(u.z, 1 - s, 3, "mark")
			if v:
				active_structures[u.id] = true
				give_mark(v)
		if u.k == 86:
			var v = nearest(u.z, 1 - s, 3, "curse")
			if v:
				active_structures[u.id] = true
				apply_curse(v, C[86].curse)


func can_push(a, b):
	return a % 9 == b % 9 or int(a / 9) == int(b / 9)


func push_pos(a, b):
	if a == b or not can_push(a, b):
		return -1
	var z = b + int((b - a) / dist(a, b))
	return z if landing_cell(z,side) and dist(b, z) == 1 else -1


func push(u, origin):
	if u.hp <= 0 or winner >= 0 or u.k in DB.BUILDINGS:
		return
	if festival.has("v") and festival.v.has("gust") and u.id in festival.v.gust:return
	var z = push_pos(origin, u.z)
	if z<0 and side==0 and u.s==1 and can_push(origin,u.z) and origin!=u.z and V.ready(self,"blizzard"):
		var cell=u.z+int((u.z-origin)/dist(u.z,origin))
		var other=units.get(cell)
		if other and other.s==1 and other.k in DB.ARMY and dist(cell,u.z)==1 and not concealed(other) and push_pos(u.z,cell)>=0:
			V.fire(self,"blizzard")
			push(other,u.z)
			z=push_pos(origin,u.z)
	if z < 0:
		return
	if festival.has("v") and festival.v.has("gust"):festival.v.gust.append(u.id)
	move_to(u, z, [z], true)
	if u.s!=side and u.k in DB.ARMY and heroes[side].get("obelisk",-1)!=turn:
		for cell in adj(z):
			var stone=units.get(cell)
			if stone and stone.s==side and stone.k==29:
				heroes[side].obelisk=turn
				active_structures[stone.id]=true
				if u.hp>0 and winner<0:hit(z,1,false,"雷纹碑",29)
				break
	if not side and u.hp>0 and u.s and z in ice and ice[z].s==0 and V.fire(self,"frost"):u.limited=true
	if report and u.z==z and z in ice and ice[z].s==side and u.s!=side:
		report.award(self,19,side,-1,u.id)
	if not festival.is_empty() and side==0 and u.s!=side:Festival.Prayers.pulse(self,"push",u)
	if u.hp>0 and u.s!=side and z in ice and ice[z].s==side and Festival.fire(self,side,"frost"):
		u.slow += 2
	if u.hp <= 0 or winner >= 0 or z not in ice or ice[z].s == u.s:
		return
	# All adjacent altars saw the same first arrival. Spend their triggers
	# together, then stop dealing damage as soon as that enemy dies.
	var triggers = 0
	for n in adj(z):
		var altar = units.get(n)
		if altar and altar.s != u.s and altar.k == 81 and not altar.proc:
			active_structures[altar.id] = true
			altar.proc = true
			triggers += 1
	for i in triggers:
		if u.hp <= 0 or winner >= 0: break
		hit(z, 2, false, "", 81)


func move_to(u, z, route, forced = false, returning = false):
	var a = u.z
	u.moved=turn
	var prior = cover_state()
	var mirror = not forced and not returning and neighbors(u, 72)
	if not forced and not returning and u.k==153:
		u.shadow = a
		u.shade_end = turn+2 if mirror else turn
		u.returning = RETURN_NOW | (RETURN_NEXT if mirror else 0)
		if mirror: signal_neighbor(u,72)
	elif mirror or (not forced and not returning and u.k == 76):
		signal_neighbor(u, 72)
		u.shadow = a
		u.shade_end = turn + 2
		u.returning = RETURN_NEXT if mirror else 0
	if objective != null:
		objective.guards.erase(a)
	units.erase(a)
	units[z] = u
	u.z = z
	if report and u.s==0 and u.k==12:
		report.note(self,"我方英雄%s  ·  %d → %d"%["被击退" if forced else "移动",a,z],u.id)
	events.append({"t": "walk", "id": u.id, "path": route, "origin":a, "side":u.s, "prior":prior, "hidden":concealed(u)})
	if z in traps and traps[z].s != u.s:
		var k = traps[z].k
		events.back().triggered = k
		traps.erase(z)
		if k == 14:
			u.ap = 0
		var hp=u.hp
		hit(z, C[k].atk, false, "", k)
		V.trap(self,u,z,hp-u.hp)
		if k==175 and u.hp>0:u.slow += 2
	if u.hp > 0 and z in ice and ice[z].s != u.s and u.k not in FLY:
		if forced:
			u.slow += 1
		else:
			if u.ap>0 and research!=null: research.ice_loss=u.id
			u.ap = maxi(u.ap - 1, 0)
	realm.land(self,u)
	V.terrain(self,u,a,[])
	if not festival.is_empty(): Festival.home_ground(self,u)


func in_shadow(z, s):
	if z in units or unscouted(z,s):
		return false
	for u in units.values():
		if u.s == s and u.shade_end >= turn and u.shadow == z:
			return true
	return false


func flank(u, v):
	if dist(u.z, v.z) != 1:
		return false
	var n = 2 * v.z - u.z
	return (
		inside(n)
		and dist(n, v.z) == 1
		and ((n in units and units[n].s == u.s and units[n].k not in DB.BUILDINGS) or in_shadow(n, u.s))
	)


func class_targets(k, s):
	var h = heroes[s].z
	var out = []
	if k == 77:
		for z in 81:
			if inside(z) and z not in obstacles and dist(h, z) <= 3:
				out.append(z)
		return out
	for v in units.values():
		if dist(h, v.z) > C[k].r and not V.reach(self,k,s,v.z):
			continue
		var b = v.k in DB.BUILDINGS
		if v.s != s:
			if concealed(v):
				continue
			if k in [53, 57, 59] or (not b and (k in [85, 88] or (k == 79 and can_push(h, v.z)))):
				out.append(v.z)
		elif k == 48 and b:
			out.append(v.z)
		elif k == 52 and (v.k in MACHINES or b) and C[v.k].atk > 0 and v.ap > 0 and attack_available(v) and v.overloaded!=turn:
			out.append(v.z)
		elif not b:
			if k == 43 and v.hp < maxhp(v):
				out.append(v.z)
			if k in [41, 64, 65] and v.ap > 0 and attack_available(v):
				out.append(v.z)
			if k == 70 and v.k != 12 and v.ap > 0 and v.hp > 1:
				out.append(v.z)
			if k in [71, 75] and v.id not in realm.halted and not blink_cells(v).is_empty():
				out.append(v.z)
	return out


func blink_cells(u):
	var out = []
	if u.id in realm.halted:
		return out
	for z in 81:
		if dist(z, u.z) <= 2 and landing_cell(z,u.s) and z not in traps:
			out.append(z)
	return out


func after_spawn(u, plus, choice):
	if u.k in DB.ARMY:
		signal_neighbor(u, 9)
	var z = u.z
	if u.k in Frontier.HINTS:
		Frontier.entry(self,u,selected_cells(choice))
		return
	if u.k==177 and adj(z).any(func(n):return n in traps and traps[n].s==side):u.armor+=1
	if u.k >= 89:
		expansion_entry(u, choice)
		return
	match u.k:
		46:
			for a in adj(z):
				if a in units and units[a].s == side and units[a].k not in DB.BUILDINGS and heal(units[a], 2):
					units[a].shield = true
		47:
			var picks = selected_cells(choice)
			if not picks.is_empty():
				if heal(units[picks[0]], 2) and report: report.award(self,3,u.s,u.id)
		60:
			if plus:
				u.brand = 2
				u.plate+=1
		78:
			freeze_ground(z, side)
		81:
			for n in adj(z):
				freeze_ground(n, side)


func repairs(z):
	var out = []
	for a in adj(z):
		if a in units and units[a].s == side and units[a].k in DB.BUILDINGS and units[a].hp < maxhp(units[a]):
			out.append(a)
	return out


# A stronger application of the same buff replaces its own contribution.
# Independent cards and festival bonuses must survive in either play order.
func next_attack_bonus(u,k,amount):
	if not u.has("attack_bonuses"): u.attack_bonuses = {}
	var previous = u.attack_bonuses.get(k,0)
	if amount>previous:
		u.boost += amount-previous
		u.attack_bonuses[k] = amount


func class_magic(k, z, plus, choice, seal = 0):
	var u = units.get(z)
	var s = side
	match k:
		41:
			var cells=selected_cells(choice)
			if cells:Frontier.shift(self,u,cells[0])
			else:next_attack_bonus(u,k,2 if formed(u) else 1)
		43:
			if heal(u, 3):
				u.shield = true
		48:
			heal(u, 3)
			u.plate += C[48].armor
			for n in adj(z):
				if n in units and units[n].s == s and units[n].k in DB.ARMY:
					units[n].plate += C[48].armor
		52:
			u.salvo = 1
		53:
			if u.mark >= turn:
				hit(z, 1)
			give_mark(u, 2, 4 if seal == 14 else 2)
		57:
			var bonus = take_mark(u, true)
			if not bonus:give_mark(u)
			var old_hp = u.hp
			hit(z, C[k].atk + bonus)
			if report and bonus and u.hp<old_hp: report.award(self,6,side,-1,u.id)
			offer_skate(heroes[s])
		59:
			hit(z, (3 if u.k==12 else 4) if plus else 2)
			if report and plus and paid: report.award(self,9,side,-1,u.id)
		64:
			next_attack_bonus(u,k,4 if plus else 2)
			u.steal = maxi(u.steal, 3 if plus else 2)
		65:
			u.shatter = 1
			next_attack_bonus(u,k,1)
		70:
			hit(z, 1)
			u.rage += 2
			u.charge = 1
			offer_walk(u)
		71, 75:
			# A new blink replaces the old shadow. The spell and an adjacent
			# mirror can both authorize a return, but share a single shadow.
			u.returning = 0
			move_to(u, choice, [choice])
			u.shadow = z
			if report: report.blink(self,u,z,k)
			u.shade_end = turn + (2 if k == 75 or (u.returning & RETURN_NEXT) != 0 else 0)
			if k == 71:
				u.returning |= RETURN_NOW
			else:
				u.flank = 1
		77:
			for a in [z] + adj(z):
				freeze_ground(a, s)
		79:
			hit(z, 2)
			push(u, heroes[s].z)
		85, 88:
			apply_curse(u, C[k].curse, 3 if seal == 14 else 1)
			hit(z, 1 if k == 85 else 2)
			if k == 88 and fallen[s] >= turn - 1 and winner < 0:
				for n in adj(heroes[s].z):
					if free_cell(n) and n not in traps:
						steps[n] = [-1, "幻魂"]


func can_return(u):
	if not u.s and Hex.ready(self,"shards") and not u.ap:return false
	return (
		u.id not in realm.halted
		and u.shade_end >= turn
		and landing_cell(u.shadow,u.s)
		and u.shadow not in traps
		and ((u.returning & RETURN_NOW) != 0 or (u.returning == RETURN_NEXT and u.shade_end == turn) or (u.k == 76 and u.used > 0))
	)


func offer_walk(u, why = "移动", dest = -1):
	if winner >= 0 or u.hp <= 0 or u.k in DB.BUILDINGS or u.id in realm.halted:
		return
	for n in adj(u.z):
		if (dest == -1 or n == dest) and free_cell(n):
			if why == "游射" and u.k not in [55,58,148,192] and u.w!=147:
				signal_neighbor(u, 56)
			if n in steps and steps[n][0] != u.z:
				var group = steps[n]
				if group.size() == 2:
					group.append({})
				if group[2] is Dictionary:
					group[2][u.z] = why
			else:
				steps[n] = [u.z, why]


func offer_skate(u, exclude = -1):
	offer_walk(u, "游射")
	for n in steps:
		if steps[n][0] == u.z:
			steps[n].append(exclude)


func bonus_step(a, z):
	if z not in steps:
		return false
	var info = steps[z]
	if info[0] != a:
		if info.size() < 3 or not info[2] is Dictionary or not info[2].has(a):
			return false
		info = [a, info[2][a]]
	steps.clear()
	if info[1] in ["封灯","分轨"]:
		var giver=units[a]
		if info[1]=="封灯":
			giver.soul=false
			units[z].shield=true
			V.soul(self,giver)
		else:
			units[giver.rail].proc=true
			pay_armor(giver,1)
			Frontier.shift(self,giver,z)
			if giver.hp>0:giver.plate+=2
		Frontier.dawn(self)
		last=info[1]
		return true
	if info[1] in ["维修","转甲"]:
		var source = units[a]
		var target = units[z]
		if info[1] == "维修":
			pay_armor(source,1)
			heal(target,2,source.id)
		else:
			source.proc=true
			var temp = pay_armor(source,2)
			target.plate += temp
			target.armor += 2-temp
		last = C[source.k].n + " · " + info[1]
		return true
	if info[1] == "幻魂":
		var w = spawn(4, side, z)
		w.hp = 2
		w.phantom = true
		Festival.phantom(self,w)
		events.append({"t": "card", "id": w.id, "z": z, "k": 4})
	else:
		var u = units[a]
		move_to(u, z, [z])
		Frontier.walked(self,u,a,[z],false)
		if info[1]=="撞城" and u.hp>0: heal(u,2)
		if report and info[1]=="游射": report.award(self,7,u.s,u.id)
		if report and info[1]=="移动" and [u.id,report.command] in report.advance_ids: report.award(self,12,u.s,u.id)
		if info[1] == "游射":
			u.skate += 1
			if u.k==192 and u.hp>0 and not u.proc:
				u.proc=true
				for n in Frontier.allies(self,side,a,true):
					if n!=z:offer_walk(units[n],"补位",a)
			if info.size() > 2 and info[2] is int and info[2] >= 0 and u.hp > 0:
				var x = nearest(z, 1 - side, 3, "mark", info[2])
				if x:
					give_mark(x)
		if info[1] == "鼓舞" and u.hp < maxhp(u):
			u.rage += 2
	last = info[1] + " · " + ("幻魂入场" if a < 0 else C[units[z].k].n if z in units else "阵亡")
	return true


const AttackEffects = preload("res://src/core/attack_effects.gd")


func overload_effects(u):
	var effects=AttackEffects.resolve(self,u)
	if u.get("borrow",-1)==turn and not u.exhaust and u.overloaded!=turn:
		effects=effects.duplicate()
		AttackEffects.merge(effects,C[51].grant_over)
	return effects


func overload_from(u, cell):
	if cell < 0 or cell == u.z:
		return overload_effects(u)
	var test = preview_copy()
	if not test.act("walk", u.z, cell) or not test.units.has(cell) or test.winner >= 0:
		return {}
	return test.overload_effects(test.units[cell])


func overload(u):
	return not overload_effects(u).is_empty()


func alt_name(u):
	if overload(u):
		return "超载"
	if (u.k==178 and not u.used) or u.k in [80,82,163] or u.w==164:
		return "击退"
	return ""


func extra_attack(u, v):
	var b = u.boost + u.brand + u.rage
	if v!=null:
		if v.k in DB.BUILDINGS:
			if u.k==89:b+=1
			if u.w==3:b+=9
			if u.w in [99,171] or u.k==197:b+=2
		if u.w==181 and v.k in DB.ARMY and dist(u.z,v.z)==1:b+=1
		if v.k in DB.ARMY:
			if u.k == 95 and v.hp == maxhp(v): b += 1
			if u.k == 133 and far(u): b += 2
		if u.w==162 and v.z in ice and ice[v.z].s==u.s: b+=2
		if u.w==164 and v.k not in DB.BUILDINGS and hard_backstop(u.z,v.z): b+=2
		if u.w==159 and u.used==1 and adj(v.z).any(func(n): return n in units and units[n].s==u.s and DB.unit_type(units[n].k)=="灵狐"): b+=2
		if u.k==145 and v.mark>=turn: b+=1
		if u.w == 116 and v.curse >= turn: b += 2
		if u.k == 66 and v.k in DB.BUILDINGS: b += 1
	if u.k==157 and heroes[u.s].used>=2: b+=2
	if u.k==138 and formed(u): b+=2
	if u.k==140 and u.shield: b+=2
	if u.k==148:
		var attacker=u.s if v==null else side
		if adj(u.z).any(func(n): return n in units and units[n].s!=attacker and units[n].k in DB.ARMY): b+=1
	if u.w == 122 and u.get("blood_bolt",-1)>=turn: b += 2
	if u.k == 132 and u.hp<=4: b += 1
	if u.k == 47 and beside(u, true):
		b += 1
	if u.k == 46:
		for n in adj(u.z):
			if n in units and units[n].s == u.s and units[n].k not in DB.BUILDINGS and units[n].shield:
				b += 1
				break
	if u.k in [84,87,114] and u.soul:
		b += 2
	if v!=null and flank(u, v):
		if u.k in [73,76]: b+=2
		if u.flank: b+=3
		b+=flank_flags(u)
	elif u.flank:
		b += 1
	return b


func flank_flags(u):
	var count = 0
	for z in adj(u.z):
		var flag = units.get(z)
		if flag and flag.s==u.s and flag.k==74: count+=1
	return count


func close_throw(u,v):
	return u.k==178 and not u.used and v.k in DB.ARMY and dist(u.z,v.z)==1

func fight(u, v, plus, choice = -1):
	var start=V.attack_origin(self,u,v.z)
	var shout=u.get("shout",-1)==turn
	var line=formed(u)
	var blade=u.w
	var opposing=v.w
	var z = v.z
	var effects = overload_effects(u) if plus else {}
	var armed = not effects.is_empty()
	if report: report.attack(self,u,v,armed,choice)
	var knock = plus and (close_throw(u,v) or u.k in [80,82,163] or u.w==164) and v.k not in DB.BUILDINGS and can_push(u.z, z)
	var splash = effects.get("splash", 0)
	var marked = v.mark >= turn
	var skater = u.w==147 or u.k in [55,58,148,192] or neighbors(u, 56)
	var pincer = flank(u, v)
	var partner=units.get(2*z-u.z) if pincer else null
	if partner and (partner.s!=side or partner.k not in DB.ARMY):partner=null
	var steal = u.steal
	if u.k==195:steal=maxi(steal,3 if heroes[side].hp*2<=maxhp(heroes[side]) else 1)
	# Red Echo grants drain to this attack, even when a shield absorbs the hit.
	if not u.s and festival.has("v") and festival.v.paid:
		steal = maxi(steal, festival.v.paid)
		festival.v.paid = 0
	if u.has("cup") and u.cup[0]==turn:
		steal=maxi(steal,u.cup[1])
		u.erase("cup")
	var drains = []
	var pool = null
	for n in adj(u.z):
		var a = units.get(n)
		if not a or a.s != side or u.k in DB.BUILDINGS:
			continue
		if a.k == 62 and not a.proc:
			drains.append(a)
		if a.k == 63:
			pool = a
			var boosted=paid and heroes[side].get("pool",-1)!=turn
			steal = maxi(steal,3 if boosted else 1)
			if boosted:heroes[side].pool=turn
	if drains:
		steal = maxi(2, steal)
	var was_loaded = u.soul and u.k in [84,87,114]
	var hits = damage_preview(u, z)
	Hex.strike(self,u,v,true)
	var beat = drum_ready(u)
	if beat:
		realm.used[u.z] = true
	hits[z] += effects.get("damage", 0)
	if choice!=-1 and u.k==151:
		traps.erase(choice)
		hits[z]+=2
	if choice != -1 and u.k == 111:
		pay_armor(u,2)
		hits[z] += 2
	if was_loaded and u.k == 114:
		splash = maxi(1, splash)
	if splash:
		for n in adj(z):
			if n in units and units[n].s != side:
				hits[n] = maxi(hits.get(n, 0), splash)
	u.ap -= 1
	u.used += 1
	u.spent += 1
	if u.k not in DB.BUILDINGS:
		signal_neighbor(u, 26)
	events.append({"t": "swing", "drum":beat, "id": u.id, "a": start, "z": z, "r": 2 if u.k==137 and formed(u) else weapon(u).r})
	if armed:
		u.rest = true
		u.overloaded = turn
		if effects.has("armor"):
			signal_neighbor(u, 51)
			if research!=null and research.forge and not u.s: research.forge.fired(self,u,effects.armor)
			u.armor += effects.armor
	u.blood_bolt = -1
	if v.k in DB.ARMY and (u.w==19 or (u.k==28 and dist(u.z,z)==1)):
		v.slow += 2
	elif u.w in [19,39] or u.k==28 or (u.k==135 and far(u)) or (v.k in DB.ARMY and ((u.w==181 and dist(u.z,z)==2) or (u.k==174 and v.hp<maxhp(v)))):
		v.slow += 1
	var hp = v.hp
	u.rage = 0
	if report: u.erase("rage_from_damage")
	if marked:take_mark(v, true)
	for n in hits:
		if winner >= 0:
			return
		if n==z:hits[n]=V.guard(self,u,v,hits[n],true)
		if n==z and choice!=-1 and u.k==111 and not u.s and research!=null and research.forge:
			# Compare the same target and defence state before committing damage.
			var base=damage_after_defence(v,hits[n]-2)
			research.forge.extra=mini(v.hp,damage_after_defence(v,hits[n]))-mini(v.hp,base)
		hit(n, hits[n])
		if report and n==z and marked and v.hp<hp: report.award(self,6,u.s,u.id,v.id)
		# A lethal hit skips all post-attack effects. Keep the decisive hit for the archive.
		if winner >= 0 and Hex.active(self):
			for i in range(events.size() - 1, -1, -1):
				var event = events[i]
				if event.t == "hit" and event.id == heroes[1 - winner].id and event.dead:
					var cause = C[u.k].n + (" · 超载" if armed else " · 攻击")
					last = (event.source if event.source != "" else cause) + " −" + str(event.dmg)
					break
			return
	if winner >= 0:
		return
	var actual = hp - maxi(0,v.hp)
	if actual>0 and u.hp>0 and u.get("enchant",0)==11 and u.get("sip",-1)!=turn:
		u.sip=turn
		heal(u,1)
		Festival.note(self,u.s,"血饮")
	if u.w == 18:
		heal(u, 2)
	if u.w == 38:
		heal(u, 1)
	if u.w == 34:
		for n in adj(u.z):
			if n in units and units[n].s == side and units[n].k in DB.BUILDINGS:
				heal(units[n], 2)
	if u.w >= 0 and u.dur > 0:
		u.dur -= 1
		if u.dur == 0:
			u.w = -1
	if u.k == 123: steal = maxi(1,steal)
	if u.k == 61:
		steal = maxi(steal, 2)
	for drain in drains:
		drain.proc = true
		active_structures[drain.id] = true
	if steal > 0:
		var spill=mini(steal,actual)+heroes[side].hp-maxhp(heroes[side])
		if not side and spill>0 and V.fire(self,"drain"):festival.v.discount=spill
		var plus_heal=0
		if not side and actual>0 and heroes[0].hp<maxhp(heroes[0]) and Hex.active(self):
			if festival.v.hex.erase("revive"):plus_heal=2
			if festival.v.hex.erase("leech"):plus_heal+=1
		var restored = heal(heroes[side], mini(steal, actual)+plus_heal)
		if restored:
			drained = true
		if restored and pool:
			active_structures[pool.id] = true
	if pincer and u.k==155:
		var ally = units.get(2*z-u.z)
		if ally and ally.s==side and ally.k in DB.ARMY:
			if report: report.award(self,16,u.s,u.id,ally.id)
			ally.rage += 2
	var flags = flank_flags(u) if pincer else 0
	if flags:
		signal_neighbor(u, 74)
		var a = units.get(2 * z - u.z)
		if a and a.s == side:
			for i in flags: heal(a, 1)
	if was_loaded:
		if u.k == 84:
			heal(u, 1)
		u.soul = false
		V.soul(self,u)
	if u.k == 87 and v.hp > 0 and v.k not in DB.BUILDINGS:
		apply_curse(v, C[87].curse)
	if knock and v.hp > 0:
		var n = push_pos(u.z, v.z)
		var frozen = n in ice and ice[n].s == side
		push(v, u.z)
		if u.k == 82 and n >= 0:
			freeze_ground(z, side)
			if frozen and v.hp > 0 and winner < 0:
				hit(n, 2)
	if winner >= 0:
		return
	if v.hp <= 0 and effects.has("repair") and v.k in DB.BUILDINGS:
		heal(u, effects.repair)
	u.brand = 0
	u.boost = 0
	u.erase("attack_bonuses")
	u.steal = 0
	u.flank = 0
	u.salvo = 0
	if u.k == 94:
		hit(u.z, 1, false, "灰烬")
	if u.hp > 0 and u.curse >= turn:
		var recoil = u.curse_damage
		u.curse = -1
		u.curse_damage = 0
		hit(u.z, recoil, false, "怨咒")
	if winner >= 0 or u.hp <= 0:
		return
	if effects.has("withdraw"):
		offer_walk(u,"撤离")
	if u.k in [109,112]:
		offer_service(u)
	if v.hp <= 0:
		if u.charge:
			offer_walk(u)
		if u.shatter or u.k==130:
			offer_walk(u, "撞城" if u.k==130 and v.k in DB.BUILDINGS else "突破", z)
		if u.k == 66:
			for n in adj(u.z):
				if n in units and units[n].s == side and units[n].birth < turn:
					offer_walk(units[n])
					if report: report.advance_ids.append([units[n].id,report.command+1])
		for a in units.values():
			if a.s == side and a.k == 69 and dist(a.z, u.z) <= 2 and not a.proc:
				active_structures[a.id] = true
				a.proc = true
				for other in units.values():
					if (
						other.s == side
						and other.id != u.id
						and dist(other.z, a.z) <= 2
						and other.birth < turn
					):
						offer_walk(other, "鼓舞")
				break
	u.shatter = 0
	V.combat(self,u,v,actual,armed,start,z,line,shout,blade,opposing)
	if winner<0 and u.hp>0:Frontier.after_attack(self,u,v,z,partner)
	if marked and actual>0 and not side and V.fire(self,"hunt"):skater=true
	if marked and actual>0 and Festival.fire(self,side,"hunt"): offer_walk(u)
	if armed and Festival.fire(self,side,"gear"): u.shield=true
	if skater:
		offer_skate(u, v.id if marked and u.k == 58 else -1)
	last = C[u.k].n + (" · 超载" if armed else " · 攻击") + " −" + str(actual)


# Score legal decisions from the public board and the active player's hand.
func choose(depth = 0):
	if depth < 0:
		return rank_actions()
	if drafting or winner >= 0 or pending_fatigue or not pending_magic.is_empty():
		return ["end", -1, -1]
	if festival.has("v"):
		var response=V.Answers.plan(self)
		if response:return response
	if side==0 and not festival.is_empty():
		var action=Festival.Relics.plan(self)
		if not action.is_empty():return action
	return Policy.new().decide(self, depth)


# Without a scorer this preserves the frozen fourth-edition control.
func rank_actions(ai = null):
	if ai != null and ai.g != self:
		return ai.g.rank_actions(ai)
	if ai == null:
		var known = observed(side,true)
		if known != self: return known.rank_actions()
	if drafting or winner >= 0 or pending_fatigue or not pending_magic.is_empty():
		return ["end", -1, -1]
	var p = players[side]
	var me = heroes[side]
	var enemy = heroes[1 - side]
	if ai:
		ai.free_actions()
	elif not steps.is_empty():
		var best_step = -1
		var gain = -99
		for n in steps:
			var start = steps[n][0]
			var benefit = dist(enemy.z, start) - dist(enemy.z, n) if start >= 0 else 20
			if steps[n][1] in ["维修","转甲"]: benefit = 20
			if n in traps and traps[n].s != side:
				benefit -= 10
			if benefit > gain:
				gain = benefit
				best_step = n
		if gain >= 0:
			return ["step", steps[best_step][0], best_step]
	for w in units.values():
		if (
			not ai
			and w.s == side
			and w.used > 0
			and can_return(w)
			and dist(w.shadow, enemy.z) > dist(w.z, enemy.z)
			and w.hp <= 6
		):
			return ["return", w.z, w.shadow]
	var best = ["end", -1, -1]
	var score = 0.0
	var danger = []
	for v in units.values():
		if v.s != side and weapon(v).atk >= me.hp and dist(v.z, me.z) <= weapon(v).r + C[v.k].ap - 1:
			danger.append(v)
	for u in units.values():
		if u.s != side:
			continue
		for z in strikes(u):
			var v = units[z]
			var base = power(u, v)
			var effects = overload_effects(u)
			var over = not effects.is_empty() and not v.shield and v.hp > damage_after_defence(v, base)
			var dest = push_pos(u.z, z)
			var knock = (close_throw(u,v) or u.k in [80,82,163] or u.w==164) and v.k not in DB.BUILDINGS and dest >= 0
			if ai:
				ai.attack(u, v, base, effects, dest)
				continue
			var actual = damage_after_defence(v, base + (effects.get("damage", 0) if over else 0))
			var kill = actual >= v.hp
			if kill and DB.unit_type(v.k)=="恶魔" and neighbors(v,126):
				var probe = preview_copy()
				if probe.act("hit",u.z,z,over or knock) and probe.winner==1-side: continue
			var value = 80 + mini(v.hp, actual) * 3 + (24 if kill else 0)
			if v.k == 12:
				value += 10000 if kill else 42
			if u.k == 8 and damage_after_defence(enemy, 1) >= enemy.hp and enemy.z in damage_preview(u, z):
				value += 10000
			if v in danger and kill:
				value += 240
			if value > score:
				score = value
				best = ["hit", u.z, z, true] if over or knock else ["hit", u.z, z]
				var options = attack_options(u)
				if not options.is_empty() and not v.shield and not kill:
					best = ["hit",u.z,z,over or knock,options[0]]
	if score > 500:
		return best
	if ai and ai.best_score >= 10000:
		return ai.best
	if talents:
		for z in skill_targets(side):
			var rank = 0.
			match me.race:
				0:
					rank = 22 + mini(maxhp(units[z]) - units[z].hp, 4) * 14
				1:
					if danger.size() and dist(z, enemy.z) < dist(me.z, enemy.z) and dist(z, me.z) == 1:
						rank = 40
				4:
					var targets_now = strikes(units[z])
					rank = 95 if not targets_now.is_empty() else 0
					if enemy.z in targets_now and damage_after_defence(enemy, power(units[z], enemy) + 3) >= enemy.hp:
						rank = 10000
				5:
					rank = 42 if dist(z, enemy.z) < dist(me.z, enemy.z) - 1 else 0
				_:
					var hits = skill_preview(side, z)
					for n in hits:
						rank += hits[n] * 12
						if damage_after_defence(units[n], hits[n]) >= units[n].hp:
							rank += 10000 if n == enemy.z else 35
						if n == enemy.z:
							rank += 20
			if ai:
				ai.skill(z, rank, danger)
				continue
			if rank > score:
				score = rank
				best = ["skill", -1, z]
	# Simulate spending the generated card before scoring the remaining hand.
	var slot = p.hand.find(DB.CRYSTAL)
	if slot >= 0 and p.energy < 10:
		var probe = preview_copy(ai != null)
		probe.act("card", slot, me.z)
		var option = probe.rank_actions() if not ai else probe.choose(int(ai.deep))
		if (option[0] == "card" and probe.hand_cost(side,option[1]) > p.energy) or (option[0] == "skill" and H.COST > p.energy):
			return ["card", slot, me.z]
	var seen = []
	for i in p.hand.size():
		var k = p.hand[i]
		var key=[k,p.tags[i].get("mod",0),p.tags[i].get("rite",-1),hand_cost(side,i)] if p.has("tags") else k
		if (not DB.allowed(k, me.race) and (festival.is_empty() or k not in DB.LIST)) or key in seen or hand_cost(side,i) > p.energy:
			continue
		seen.append(key)
		if (
			k in DB.WEAPONS
			and (k != 17 or me.z % 9 == enemy.z % 9 or int(me.z / 9) == int(enemy.z / 9))
			and me.ap > 0
			and me.used < (2 if k in [2, 38, 159] else 1)
			and not concealed(enemy)
			and dist(me.z, enemy.z) <= C[k].r
			and damage_after_defence(enemy, C[k].atk) >= enemy.hp
		):
			return ["card", i, me.z]
		if k in DB.WEAPONS and me.w != -1 and (me.w == k or me.used >= 1 or weapon(me).atk >= C[k].atk):
			if ai and k in [2,38,159] and me.w not in [2,38,159] and me.ap>0 and me.used<=1:
				ai.offer(["card",i,me.z], 131 if dist(me.z,enemy.z)==1 else 26)
			continue
		if ai and k == DB.CRYSTAL:
			continue
		for z in card_targets(side,i):
			var d = dist(z, enemy.z)
			var value = (
				(
					[
						44,
						53,
						46,
						39,
						32,
						38,
						49,
						49,
						47,
						27,
						33,
						11,
						0,
						16,
						14,
						65,
						60,
						46,
						49,
						52,
						53,
						46,
						0,
						31,
						45,
						29,
						27,
						25,
						31,
						33,
						40,
						37,
						40,
						54,
						48,
						59,
						52,
						56,
						55,
						54,
						53
					][k]
					- d
				)
				if k <= 40
				else role_score(k, z, me, enemy)
			)
			var option = k in [59,60,64,121,122,194] and me.hp > blood_price(k)+2
			if k==122:
				option = option and me.used==0 and me.ap>0 and not me.exhaust and units.values().any(func(v): return v.s!=side and dist(v.z,me.z)<=C[k].r and not concealed(v) and not v.shield)
			var dest = -1
			if k in [71, 75]:
				var cells = blink_cells(units[z])
				for n in cells:
					if dest < 0 or dist(n, enemy.z) < dist(dest, enemy.z):
						dest = n
				if not ai and (dist(dest, enemy.z) >= d or units[z].ap == 0):
					continue
			if k == 21:
				value += mini(maxhp(units[z]) - units[z].hp, 5) * 5
			if k == 22:
				value = 22 if d + 1 < dist(me.z, enemy.z) else -1
			if k==24 and units[z].s==side:
				value+=10
			elif k in [15, 16, 24]:
				var hits = bomb_preview(k, z)
				for target in hits:
					var actual = damage_after_defence(units[target], hits[target])
					if target == enemy.z and actual >= enemy.hp:
						return ["card", i, z]
					if units[target].hp <= actual:
						value += 40
					value += hits[target] * 3
				if k == 16 and units[z].slow > 0:
					value -= 18
			if k in [13, 14, 175]:
				for v in units.values():
					if v.s != side and dist(v.z, z) == 1:
						value += 8
			if k in DB.WEAPONS:
				var can_reach = me.ap > 0 and me.used < 1 and d <= C[k].r and not concealed(enemy)
				if can_reach and damage_after_defence(enemy, C[k].atk) >= enemy.hp:
					value = 900
				elif can_reach:
					value += 115
				elif d > 4:
					value -= 20
			else:
				if k in [11, 4] and dist(z, me.z) == 1:
					for v in danger:
						if dist(v.z, z) < dist(v.z, me.z) and weapon(v).r == 1:
							value += 200
				if k == 6 and d < 4:
					value += 90
				if k == 11 and danger.is_empty():
					value -= 8
			if k==194:option=me.hp>3 and not options_for(k,z,[]).is_empty()
			if ai:
				ai.card(i,k,z,value,option,dest)
				continue
			if value > score:
				score = value
				if k >= 89 or k in [9,47]:
					best = ["card", i, z, option, [] if k==194 and not option else auto_choices(k,z)]
				else:
					best = ["card", i, z, option, dest] if option or dest >= 0 else ["card", i, z]
	for u in units.values():
		if u.s != side or u.ap < 1 or (u.used > 0 and (not ai or not ai.reposition(u))):
			continue
		if ai and ai.hold(u):
			continue
		var paths = routes(u)
		var rr = weapon(u).r
		for z in paths:
			var length = paths[z].size()
			var d = dist(z, enemy.z)
			var gain = dist(u.z, enemy.z) - d
			var value = gain * 3.0 - length * 0.2
			if u.k == 12 and me.hp < 9:
				value = -length
			if u.s == side and (u.k in [55,58,148,192] or u.w==147) and d <= rr and length < u.ap:
				value += 10
			if length < u.ap and d <= rr and (not concealed(enemy) or d == 1):
				var damage = power(u, enemy)
				if terrain in [Realm.FLAG,Realm.DRUM] and not realm.cells.is_empty():
					# The killing blow is delivered from z, not the departure tile.
					if terrain == Realm.DRUM:
						damage -= int(drum_ready(u))
						if z in realm.cells and z not in realm.used:
							damage += 1
					damage = damage_after_defence(enemy,damage)
				value = 800 if damage >= enemy.hp else 68
			elif length < u.ap:
				for v in units.values():
					if v.s != side and dist(z, v.z) <= rr and (not concealed(v) or dist(z, v.z) == 1):
						value = maxf(value, 35 - length)
			if gain > 0 and u.k in [42, 46] and beside_at(z, side, false):
				value += 1.5
			if gain > 0 and u.k == 47 and beside_at(z, side, true):
				value += 1.5
			if z in grass and u.z not in grass and not u.get("revealed", false):
				value += 2.5
			if z in sprouts and u.z not in sprouts:
				value += 1.
			if not grass.is_empty() and enemy.get("unseen",false):
				for n in adj(z):
					if unscouted(n,side) and not units.has(n):
						value = maxf(value, 32. - length)
			if z in traps and traps[z].s != side:
				value = 0.0
			if ai:
				ai.walk(u,z,length,value)
				continue
			if value > score:
				score = value
				best = ["walk", u.z, z]
	return ai.best if ai else best


func beside_at(z, s, b):
	for n in adj(z):
		if n in units and units[n].s == s and (units[n].k in DB.BUILDINGS) == b:
			return true
	return false


func role_score(k, z, me, enemy):
	var u = units.get(z)
	var d = dist(z, enemy.z)
	if k >= 89:
		return expansion_score(k,z)
	if k in DB.ARMY:
		var support = (k == 47 and beside_at(z, side, true)) or (k in [42, 46] and beside_at(z, side, false))
		return 44 + C[k].c * 3 - d + (9 if support else 0)
	if k in DB.BUILDINGS:
		var dense = 0
		for a in adj(z):
			if a in units and units[a].s == side:
				dense += 1
		return 27 + 5 * dense - d + (21 if k in [49, 80, 86] else 0)
	if k in [41, 52, 64, 65, 70]:
		return 144 if not strikes(u).is_empty() else (13 if d <= u.ap + weapon(u).r - 1 else -2)
	if k == 43:
		return 27 + mini(3, maxhp(u) - u.hp) * 16
	if k == 48:
		return 6 + (maxhp(u) - u.hp) * 10
	if k == 53:
		return 68 - d
	if k in [71, 75]:
		return 48 if u.ap > 0 else -1
	if k == 77:
		return 19 - d * 4 if not z in ice else 0
	var amount = C[k].atk
	if k == 59 and me.hp > 4:
		amount = 4
	if k == 57:
		amount += mark_bonus(u)
	if z == enemy.z and damage_after_defence(u, amount) >= u.hp:
		return 12000
	var dest = push_pos(me.z, z)
	return (
		50 + amount * 7 + (20 if u.k == 12 else 0) + (15 if k == 79 and (dest in ice or dest in traps) else 0)
	)


# Every policy, including the incremental live planner and its rollout boards,
# sees exactly the same information as a human. Unseen heroes are absent from
# occupancy. A public search direction replaces their location in distance
# heuristics, and never becomes a legal attack or a simulated victim.
func observed(viewer, public_hand = false):
	if grass.is_empty() or winner>=0:
		return self
	var result = self
	for z in grass:
		if not hidden_at(z,viewer):
			continue
		if result==self:
			result = preview_copy(public_hand)
			result.last = last
			result.pending_magic = pending_magic.duplicate(true)
		result.units.erase(z)
	if result != self and concealed(heroes[1-viewer]):
		var enemy = result.heroes[1-viewer]
		enemy.unseen = true
		enemy.shadow = -1
		var options = grass.filter(func(n): return n not in result.units and result.unscouted(n,viewer))
		var home = heroes[viewer].z
		options.sort_custom(func(a,b): return [dist(home,a),a] < [dist(home,b),b])
		enemy.z = options[0]
		if public_hand:
			enemy.hp = health_cap
			enemy.plate = 0
			enemy.armor = 0
			enemy.shield = false
	return result


func preview_copy(public_only = false):
	var test = get_script().new()
	test.terrain = terrain
	test.festival = festival.duplicate(true)
	if public_only and side and test.festival.has("v"):
		for key in ["queue","reserve","responses"]:test.festival.v[key]=[]
	test.realm = realm.copy()
	if objective != null:
		test.objective = objective.copy()
	test.blitz = blitz
	test.grass = grass.duplicate()
	test.sprouts = sprouts.duplicate()
	test.forest_seed = forest_seed
	test.forest_message = forest_message
	test.mode = mode
	test.obstacles = obstacles
	test.units = units.duplicate(true)
	for hero in heroes:
		test.heroes.append(hero.duplicate() if hero.get("unseen",false) or hero.z not in test.units else test.units[hero.z])
	if public_only:
		test.players = []
		for s in 2:
			var copy = players[s].duplicate()
			copy.hand = players[s].hand.duplicate() if s==side else []
			copy.pile = []
			if copy.has("tags"):
				copy.tags = players[s].tags.duplicate(true) if s==side else []
				copy.stock = []
			test.players.append(copy)
	else:
		test.players = players.duplicate(true)
	test.first_side = first_side
	test.drafting = drafting
	test.talents = talents
	test.skill_access = skill_access.duplicate()
	test.health_cap = health_cap
	test.pending_fatigue = pending_fatigue
	test.turn = turn
	test.paid = paid
	test.drained = drained
	test.human_moved = human_moved
	test.serial = serial
	test.side = side
	test.fallen = fallen.duplicate()
	test.traps = traps.duplicate(true)
	test.ice = ice.duplicate(true)
	test.steps = steps.duplicate(true)
	return test


func simulate(t, a, z, plus = false, choice = -1, approach = -1):
	var test = observed(side).preview_copy()
	var movement = []
	if approach >= 0:
		if not test.act("walk", a, approach) or test.winner >= 0:
			return []
		movement = test.events
		a = approach
	if t=="hit" and choice != -1 and a in test.units and test.units[a].k==111:
		choice = a
	if not test.act(t, a, z, plus, choice):
		return []
	return movement + test.events


func opening_play(k):
	return C[k].c <= 2 and (k not in DB.SPELLS or k in [13,14,22,53,77])


func expansion_targets(k, s):
	if k>=169:return Frontier.targets(self,k,s)
	var out = []
	var hero = heroes[s].z
	for z in range(81):
		if not inside(z) or (dist(hero,z)>C[k].r and not V.reach(self,k,s,z)):
			continue
		var v = units.get(z)
		match k:
			154,156:
				if v and v.s!=s and not concealed(v): out.append(z)
			144:
				if ready_kind(v,s,"人类"): out.append(z)
			131:
				if v and v.s == s and v.k in DB.ARMY and v.hp>=2:
					out.append(z)
			119:
				if landing_cell(z,s) and z not in traps and (concealed(heroes[1-s]) or dist(z,heroes[1-s].z)>1):
					out.append(z)
			100,101:
				if v and v.s != s and not concealed(v) and (v.k in DB.ARMY or (k == 101 and v.k in DB.BUILDINGS)):
					out.append(z)
			103:
				out.append(z)
	return out


func expansion_spell(k, z, choice):
	if k>=169:
		Frontier.spell(self,k,z,selected_cells(choice))
		return
	match k:
		154:
			var shadows = selected_cells(choice)
			if not shadows.is_empty():
				for a in units.values():
					if a.s==side and a.shadow==shadows[0] and a.shade_end>=turn:
						a.shadow = -1
						a.shade_end = -1
						if festival.has("v") and not side:V.second(self,a)
						a.returning = 0
						break
			hit(z,3 if shadows.is_empty() else 5)
		156:
			hit(z,hunt_damage(z))
		144:
			var group = [z]+selected_cells(choice)
			for n in group:
				next_attack_bonus(units[n],k,2 if group.size()==3 or (group.size()==2 and n==z) else 1)
		131:
			var a = units[z]
			var hp = a.hp
			hit(z,1)
			if a.hp < hp: a.rage += 2
		119:
			for n in [z]+selected_cells(choice):
				summon_phantom(n)
		100,101:
			var damage = bomb_preview(k,z)
			for n in damage:
				hit(n,damage[n])
		103:
			for n in [z] + adj(z):
				if n in units and units[n].k in DB.ARMY:
					hit(n,4)


func selected_cells(choice):
	if choice is Array:
		return choice
	return [] if choice == -1 else [choice]


func pick_hint(k,picks):
	if k in Frontier.HINTS:return Frontier.hint(k,picks)
	match k:
		96,141: return "选择免费移动的终点" if picks else ("选择相邻己方士兵" if k == 96 else "选择己方人类")
		47,105,139: return "选择要恢复生命的目标"
		109: return "选择自身或相邻己方机械"
		136: return "选择获得狂怒的兽人"
		115: return "选择要施加怨咒的敌人"
		117: return "选择幻魂的召唤位置"
		129: return "选择2格内敌方建筑"
		146: return "选择要标记的敌人"
		161: return "选择霜地位置"
		168: return "选择敌方士兵或建筑"
		119: return "再选空格 · 已选 %d / 3" % (1+picks.size())
		120: return "保留幻魂 · 已选 %d / 2" % picks.size()
		127: return "选择要献祭的己方恶魔" if picks.is_empty() else "选择要打击的敌方士兵"
		128: return "可献祭一名恶魔提高伤害"
		144: return "再选人类 · 已选 %d / 3" % (1+picks.size())
		150: return "选择布设捕兽夹的位置"
		152: return "强化野兽 · 已选 %d / 2" % picks.size()
		154: return "选择一个残影，伤害改为 5"
		158,160: return "选择英雄的落点"
	return "点击金框选择目标"


func pick_limit(k):
	if k in Frontier.MULTI:return 2
	return 2 if k in [119,120,127,144,152] else 1


func options_for(k, z, picks):
	var cells = []
	if picks.size() >= pick_limit(k):
		return cells
	if k in Frontier.HINTS:return Frontier.options(self,k,z,picks)
	match k:
		47:
			cells = repairs(z)
		154:
			for n in adj(z):
				if in_shadow(n,side): cells.append(n)
		158,160:
			if heroes[side].id not in realm.halted and (k==158 or heroes[side].used>=2):
				for n in 81:
					if n==z or not landing_cell(n,side) or n in traps or dist(n,heroes[side].z)>(3 if k==158 else 2): continue
					if k==160 or dist(n,z)==1: cells.append(n)
		161:
			for n in adj(z):
				if inside(n) and n not in obstacles and (n not in units or units[n].k not in DB.BUILDINGS):
					cells.append(n)
		168:
			for a in units.values():
				if a.s!=side and a.k!=12 and dist(a.z,z)<=2 and not concealed(a): cells.append(a.z)
		139,141,146,152:
			for a in units.values():
				var d = dist(z,a.z)
				if d==0: continue
				if k==139 and d==1 and a.s==side and a.k not in DB.BUILDINGS and a.hp<maxhp(a): cells.append(a.z)
				if k==141 and a.id not in realm.halted and d<=2 and a.s==side and DB.unit_type(a.k,a.phantom)=="人类":
					if adj(a.z).any(func(pos): return pos!=z and landing_cell(pos,side)): cells.append(a.z)
				if k==146 and d<=3 and a.s!=side and not concealed(a): cells.append(a.z)
				if k==152 and d<=2 and ready_kind(a,side,"野兽"): cells.append(a.z)
		144:
			cells = expansion_targets(k,side).filter(func(n): return n!=z)
		150:
			for n in 81:
				if n!=z and dist(n,z)<=2 and landing_cell(n,side) and n not in traps: cells.append(n)
		127,128:
			var enemies = units.values().filter(func(a): return a.s!=side and a.k in DB.ARMY and dist(a.z,z)<=2 and not concealed(a))
			if picks.is_empty():
				if k==128 or not enemies.is_empty():
					for n in units:
						if dist(n,z)<=(2 if k==128 else 1) and units[n].s==side and DB.unit_type(units[n].k)=="恶魔":
							cells.append(n)
			elif k==127:
				cells = enemies.map(func(a): return a.z)
		129:
			for n in units:
				if dist(n,z)<=2 and not concealed(units[n]) and units[n].s!=side and units[n].k in DB.BUILDINGS:
					cells.append(n)
		136:
			var allies = outpost_orcs()
			if allies.size()>=2: cells = allies.map(func(a): return a.z)
		105:
			for n in adj(z):
				var a = units.get(n)
				if a and a.s == side and (a.k in DB.BUILDINGS or DB.unit_type(a.k)=="矮人") and a.hp < maxhp(a):
					cells.append(n)
		109:
			cells.append(z)
			for n in adj(z):
				if n in units and units[n].s == side and units[n].k in MACHINES:
					cells.append(n)
		115,120:
			for a in units.values():
				if dist(a.z,z)<=2 and ((k==115 and a.s!=side and a.k not in DB.BUILDINGS and not concealed(a)) or (k==120 and due(a))):
					cells.append(a.z)
		117:
			cells = adj(z).filter(func(n): return landing_cell(n,side) and n not in traps)
		119:
			cells = expansion_targets(k,side).filter(func(n): return n!=z)
		96:
			for n in adj(z):
				if n in units and units[n].s == side and units[n].k in DB.ARMY and units[n].id not in realm.halted:
					if adj(n).any(func(cell): return z != cell and landing_cell(cell,side)):
						cells.append(n)
	return cells.filter(func(n): return n not in picks)


# The first spell target is already in z. These bounds describe further picks.
func required_picks(k, z):
	if k in Frontier.EXACT:return 1
	if k in [47,105,109,136,139] and not options_for(k, z, []).is_empty():
		return 1
	return 0


func shift_targets(k, z, source):
	if k not in [96,141] or source not in options_for(k, z, []):
		return []
	# Use the same step rules as a deployed unit, without spending the card.
	var test = preview_copy()
	test.spawn(k, side, z)
	test.steps.clear()
	test.offer_walk(test.units[source], "调位")
	return test.steps.keys()


func choices_valid(k,z,choice):
	var accepted = []
	for n in selected_cells(choice):
		if not n is int or n not in options_for(k,z,accepted):
			return false
		accepted.append(n)
	return accepted.size() >= required_picks(k, z) and ((k!=127 and k not in Frontier.MULTI) or accepted.size()!=1)


func auto_choices(k, z):
	var picks = []
	while picks.size() < pick_limit(k):
		var options = options_for(k,z,picks)
		if k in [127,128] and picks.is_empty():
			if k==128 and not adj(z).any(func(n): return n in units and units[n].s!=side and units[n].k in DB.ARMY and units[n].hp>2):
				return []
			options = options.filter(func(n): return units[n].hp<=2 or units[n].k==125)
			options.sort_custom(func(a,b): return units[a].hp<units[b].hp)
		if options.is_empty():
			break
		if k==188 and picks and units[picks[0]].hp+1<maxhp(units[picks[0]]):picks.append(z)
		else:picks.append(options[0])
	return picks


func expansion_entry(u, choice):
	var picks = selected_cells(choice)
	var z = u.z
	var n = picks[0] if not picks.is_empty() else -1
	match u.k:
		158,160:
			if u.k==160 and heroes[side].used>=2: heal(heroes[side],3)
			if n>=0:
				var event_index = events.size()
				move_to(heroes[side],n,[n])
				events[event_index].blink = true
		161:
			if n>=0: freeze_ground(n,side)
		168:
			var other = units.values().any(func(a): return a.id!=u.id and a.s==side and DB.unit_type(a.k)=="龙裔" and C[a.k].c>=5)
			if n>=0: hit(n,5 if other else 3)
		139:
			if n>=0: heal(units[n],2)
		140:
			u.shield = true
		141:
			if n>=0: offer_walk(units[n],"调位")
		146:
			if n>=0: give_mark(units[n])
		150:
			if n>=0: traps[n] = {"s":side,"k":13}
		152:
			var boosted = traps.keys().any(func(pos): return traps[pos].s==side and dist(pos,z)<=2)
			for pos in picks: next_attack_bonus(units[pos],u.k,2 if boosted else 1)
		127,128:
			if n>=0: hit(n,units[n].hp,true,"献祭")
			if u.k==127 and n>=0 and picks[1] in units:
				var victim = units[picks[1]]
				var old_hp = victim.hp
				hit(picks[1],4)
				if report and victim.hp<old_hp: report.award(self,11,u.s,u.id,victim.id)
			if u.k==128:
				strike_neighbors(u,4 if n>=0 else 2)
		129:
			if n>=0: hit(n,2)
		136:
			var allies = outpost_orcs(u.id)
			for a in allies: heal(a,2)
			if allies.size()==1:allies[0].rage += 1
			if allies.size()>=2:
				var leader = units[n] if n>=0 else allies[0]
				leader.rage += 2
		105:
			if n>=0: heal(units[n],2,u.id)
		109:
			units[n if n>=0 else z].armor += 2
		111,112:
			u.armor += 2 if u.k==111 else 4
			if u.k==112:offer_service(u)
		115:
			if n>=0: apply_curse(units[n],2)
		117:
			if n>=0: summon_phantom(n)
		120:
			for at in picks: extend_phantom(units[at])
		96:
			if n >= 0:
				offer_walk(units[n],"调位")
		98:
			heal(heroes[side],1)


func on_destroyed(v):
	if objective != null:
		objective.destroyed(self, v)
	if v.k==149 and free_cell(v.z) and v.z not in traps:
		traps[v.z] = {"s":v.s,"k":14}
	if v.k==125:
		strike_neighbors(v,2)
	for n in adj(v.z):
		var a = units.get(n)
		if not a or a.s != v.s:
			continue
		if a.k==126 and not a.proc and DB.unit_type(v.k)=="恶魔":
			a.proc = true
			active_structures[a.id] = true
			hit(heroes[1-v.s].z,1,false,"熔岩门廊",126)
		if v.k == 91 and a.k in MACHINES:
			a.armor += 1
		if a.k == 92 and v.k in DB.BUILDINGS:
			a.rage += 2


func expansion_score(k,z):
	var enemy = heroes[1-side]
	var distance = dist(z,enemy.z)
	var value = 38 + C[k].c*3 - distance
	match k:
		172,198:
			value=18*mini(3,maxhp(units[z])-units[z].hp)
			if k==172 and not strikes(units[z]).is_empty():value-=90
		182:
			value=56 if units[z].shield else 100 if units[z].hp<=2 else 32+mini(units[z].armor+units[z].plate,2)*12
		196:
			value=Frontier.allies(self,side,z,true).size()*24-units[z].hp*20+(38 if units[z].k==124 else 0)
		170,176,186,202:
			value=12 if units[z].hp<=2 else -1
		191,204:
			value=56
		100,101,103:
			value = 0
			var damage = bomb_preview(k,z) if k != 103 else {}
			if k == 103:
				for n in [z]+adj(z):
					if n in units and units[n].k in DB.ARMY:
						damage[n] = 4
			for n in damage:
				var v = units[n]
				var loss = damage_after_defence(v,damage[n])
				value += (mini(loss,v.hp)*16 + (50 if loss >= v.hp else 0)) * (-1 if v.s == side else 1)
		154,156:
			var amount = hunt_damage(z) if k==156 else 3 if options_for(154,z,[]).is_empty() else 5
			value = amount*17 + (10000 if z==enemy.z and damage_after_defence(enemy,amount)>=enemy.hp else 0)
		168:
			if not options_for(k,z,[]).is_empty(): value+=40
		144:
			value = 46*mini(3,expansion_targets(k,side).size())
		139,146,152:
			value += 13*mini(2,options_for(k,z,[]).size())
		131:
			value = 86 if not strikes(units[z]).is_empty() and damage_after_defence(units[z],1)>0 else 0
		127,128,129:
			if not auto_choices(k,z).is_empty(): value+=25
		134,135,136:
			if dist(heroes[side].z,z)>=3: value+=12
		91:
			value += 12 if adj(z).any(func(n): return n in units and units[n].k in MACHINES and units[n].s == side) else 0
		92,102:
			value += 15 if beside_at(z,side,true) else 0
		98:
			value += 15 if heroes[side].hp < health_cap else 0
	return value


func attack_options(u):
	if u.k==151:
		return adj(u.z).filter(func(n): return n in traps and traps[n].s==u.s)
	if u.k == 111 and u.armor+u.plate>=2:
		return [u.z]
	return []


func valid_attack_choice(u,choice):
	return choice == -1 or choice in attack_options(u)


func pay_armor(u,amount):
	var temporary = mini(amount,u.plate)
	if research!=null and research.forge and not u.s: research.forge.paid(self,u,amount,temporary)
	u.plate -= temporary
	Festival.spend_armor(u,amount-temporary)
	return temporary


func offer_service(u):
	if u.k==112 and u.proc:return
	var repair = u.k==109
	if u.armor+u.plate < (1 if repair else 2): return
	for a in units.values():
		if a.s!=side or a.id==u.id or a.k not in MACHINES: continue
		if dist(u.z,a.z) > (1 if repair else 2): continue
		if repair and a.hp>=maxhp(a): continue
		steps[a.z] = [u.z, "维修" if repair else "转甲", u.plate]


func summon_phantom(z):
	var ghost = spawn(4,side,z)
	ghost.hp = 2
	ghost.phantom = true
	Festival.phantom(self,ghost)
	events.append({"t":"card","id":ghost.id,"z":z,"k":4})


func due(a):
	return a.phantom and a.s==side and turn>=a.get("expires",a.birth+2)


func extend_phantom(a):
	a.expires = turn+2


# Sort ghosts, not posts. An augmenting path may move an earlier ghost
# to another post, but can never displace it from the retained set.
func assign_post(ghost, chosen, seen):
	for n in adj(ghost.z):
		if n in seen or n not in units or units[n].s!=side or units[n].k!=118: continue
		seen[n] = true
		if n not in chosen or assign_post(chosen[n],chosen,seen):
			chosen[n] = ghost
			return true
	return false


func retain_phantoms():
	var candidates = units.values().filter(func(a): return due(a) and a.acted_turn!=turn)
	candidates.sort_custom(func(a,b): return a.hp<b.hp if a.hp!=b.hp else a.z<b.z)
	var chosen = {}
	for ghost in candidates:
		assign_post(ghost,chosen,{})
	for n in chosen:
		extend_phantom(chosen[n])
		if report: report.award(self,23,side,units[n].id,chosen[n].id)
		active_structures[units[n].id] = true


func end_effects():
	if players[side].energy>=2:
		dragon_effects()
	for u in units.values():
		if u.s!=side or u.hp<=0 or winner>=0: continue
		if u.k==124 and drained:
			strike_neighbors(u,2)
		if u.k==134 and far(u):
			for n in adj(u.z):
				if n in units and units[n].s==side and DB.unit_type(units[n].k)=="兽人":
					units[n].plate += 1
		if u.k==113 and u.soul and heal(heroes[side],2,u.id):
			u.soul = false
			V.soul(self,u)


func blood_price(k):
	return 1 if k in [121,194] else 3 if k in [64,122] else 2


func strike_neighbors(u,damage):
	for n in adj(u.z):
		if n in units and units[n].s!=u.s and units[n].k in DB.ARMY:
			var victim = units[n]
			var old_hp = victim.hp
			hit(n,damage,false,C[u.k].n,u.k)
			if report and u.k==124 and victim.hp<old_hp: report.award(self,10,u.s,u.id,victim.id)


func far(u):
	return dist(u.z,heroes[u.s].z)>=3


func outpost_orcs(exclude = -1):
	return units.values().filter(func(a): return a.s==side and a.id!=exclude and DB.unit_type(a.k)=="兽人" and far(a))


func ready_kind(a,s,kind):
	return a and a.s==s and DB.unit_type(a.k,a.phantom)==kind and a.ap>0 and attack_available(a)


func formed(u):
	if V.fort(self,u):return true
	return adj(u.z).any(func(n): return n in units and units[n].s==u.s and units[n].id!=u.id and units[n].k not in DB.BUILDINGS)


func hard_backstop(a,z):
	if a==z or not can_push(a,z): return false
	var dest = z+int((z-a)/dist(a,z))
	return not inside(dest) or dist(z,dest)!=1 or dest in obstacles


func hunt_damage(z):
	for axis in [1,9]:
		var a=units.get(z-axis)
		var b=units.get(z+axis)
		if a and b and a.k not in DB.BUILDINGS and b.k not in DB.BUILDINGS and a.s==side and b.s==side and dist(z,a.z)==1 and dist(z,b.z)==1:
			return 4 if units[z].k==12 else 6
	return 3


# Each copy resolves in board order. Re-evaluate targets after each strike.
func dragon_effects():
	var sources = units.values().filter(func(u):return u.s==side and u.hp>0 and u.k in [165,166,167])
	sources.sort_custom(func(a,b):return [a.k,a.z]<[b.k,b.z])
	var baby = null
	for u in sources:
		if u.k!=165:break
		if not baby or [u.hp,u.z]<[baby.hp,baby.z]:baby = u
	for u in sources:
		if winner>=0:return
		if u.hp<=0:continue
		match u.k:
			165:
				baby.armor += 1
			166:
				var ward = null
				for n in adj(u.z):
					var ally = units.get(n)
					if not ally or ally.s!=side or DB.unit_type(ally.k)!="龙裔":continue
					if not ward or [-C[ally.k].c,ally.hp,n]<[-C[ward.k].c,ward.hp,ward.z]:
						ward = ally
				if ward:
					if report and baby and not ward.shield: report.award(self,20,side,baby.id,ward.id)
					ward.shield = true
					active_structures[u.id] = true
			167:
				var target = nearest(u.z,1-side,2,"lightning")
				if target:hit(target.z,2,false,"鸣雷翼龙",167)
