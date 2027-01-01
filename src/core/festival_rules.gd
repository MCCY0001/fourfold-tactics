extends RefCounted
const F = preload("res://data/festival.gd")
const DB = F.DB
const Relics=preload("res://src/core/festival_relics.gd")
const Prayers=F.Prayers

static func valid(cards):
	if not cards is Array or cards.is_empty(): return false
	var ids = {}
	for c in cards:
		if not c is Dictionary or not c.get("id") is int or c.id in ids: return false
		if not c.get("k") is int or c.k not in DB.LIST or c.get("mod") not in range(F.BRANCH.size()): return false
		if c.has("rite"):
			if c.rite not in range(8) or c.k!=F.Hex.CARDS[c.rite][0] or c.mod!=0:return false
		if c.mod>4 and c.mod<18 and c.mod not in F.Enchant.pool(c.k):return false
		if (c.mod==21 and c.k not in DB.ARMY) or (c.mod==23 and c.k not in DB.SPELLS):return false
		if c.mod == 4 and c.k!=23: return false
		if c.mod == 3 and c.k not in DB.ARMY: return false
		ids[c.id] = true
	return true

static func enemy_hp(rank):
	return mini(30,12+rank*2)

static func enemy_armor(rank):
	return maxi(0,rank-9)

static func install(g, cfg):
	g.festival = {"signs":cfg.signs.duplicate(),"foe":cfg.foe_signs.duplicate(),"curses":cfg.curses.duplicate(),
		"limit":cfg.limit,"triggers":{},"log":[],"plays":{},"kills":0,"cap":[cfg.cap,cfg.enemy_hp],"difficulty":cfg.difficulty}
	if cfg.get("rules",1)>=2 and not cfg.get("legacy",false):g.V.install(g,cfg)
	if cfg.has("deals"):g.festival.deals=cfg.deals.duplicate(true)
	if cfg.has("treasures"):
		g.festival.treasures=cfg.treasures.duplicate()
		g.festival.used_treasures={}
		g.festival.counters={}
	Relics.install(g.festival,[] if cfg.has("treasures") else cfg.get("slots",[]))
	g.festival.potions=cfg.get("potions",0)
	var boosted=cfg.get("boosted","")
	if boosted in g.festival.uses:g.festival.uses[boosted]+=1
	g.festival.legacy=cfg.get("legacy",false)
	g.heroes[0].hp = cfg.hp
	g.heroes[0].armor = maxi(0,cfg.armor-(3 if "rust" in cfg.curses else 0))
	if "snare" in cfg.curses:g.heroes[0].ready=2 if "snare" in cfg.get("terms",{}) else 3
	g.heroes[1].hp = cfg.enemy_hp
	g.heroes[1].armor = enemy_armor(cfg.difficulty)
	g.skill_access = ["ban" not in cfg.curses,true]
	g.festival.final = cfg.get("final",false)
	if cfg.get("rules",1)>=3 and g.festival.has("v"):g.Hex.install(g,cfg)
	if cfg.get("tower",false):
		for z in g.adj(g.heroes[1].z):
			if g.free_cell(z):
				g.spawn(10,1,z)
				note(g,1,"联防箭塔")
				break

static func home_ground(g,u):
	if not g.festival.get("final",false) or u.s!=1 or u.hp<=0 or u.shield: return
	if g.round_number()<4 or (u.z not in g.realm.cells and u.z not in g.grass): return
	var cycle = (g.round_number()-4)/2
	if g.festival.get("home",-1)!=cycle:
		g.festival.home=cycle
		u.shield=true
		note(g,1,"主场守护")

# Record a trigger before applying its effect. No recursive event dispatch.
static func fire(g, s, tag, once = false):
	var f = g.festival
	if s==0 and f.has("v"):return false
	if f.is_empty() or tag not in (f.signs if s == 0 else f.foe): return false
	var key = str(s)+tag
	var stamp = -1 if once else g.turn
	if f.triggers.get(key,-2) == stamp: return false
	f.triggers[key] = stamp
	note(g,s,F.OLD.get(tag,F.SIGNS[tag])[0],tag)
	return true

static func note(g,s,text,id=""):
	if s==0 and id!="":g.festival_triggered.emit(id)
	var line = str(g.round_number())+" · "+("我方 " if s==0 else "对方 ")+text
	g.festival.log.append(line)

static func begin(g,s):
	var p = g.players[s]
	if fire(g,s,"oath"): p.energy = mini(10,p.energy+1)
	if s==0:
		if p.round==1 and "dusk" in g.festival.curses:p.energy=maxi(0,p.energy-1)
		if g.festival.erase("winter"):g.heroes[0].ap+=2
		Prayers.pulse(g,"begin")
		F.Auto.begin(g)
	if s==0 and g.festival.erase("wake"): p.energy = mini(10,p.energy+1)
	if s == 0 and p.round == 1 and "weight" in g.festival.curses:
		g.heroes[0].ap = maxi(0,g.heroes[0].ap-1)
		note(g,s,"负重行军")

# Guard is part of existing armor. Spend ordinary points first, then the seal.
static func spend_armor(u,n):
	u.armor-=n
	if u.has("seal_armor"):u.seal_armor=mini(u.seal_armor,u.armor)

static func deployed(g, s, card, z, plus):
	var f = g.festival
	var u = g.units.get(z)
	var h = g.heroes[s]
	if s==0:
		Prayers.pulse(g,"play",null,card.k)
		F.Auto.apply(g,"play")
		if card.k in DB.SPELLS:
			F.Auto.apply(g,"spell")
			if f.get("v",{}).get("skill",false):F.Auto.apply(g,"combo")
		if card.k in [13,14,175]:F.Auto.apply(g,"trap")
		if card.k in DB.WEAPONS:F.Auto.apply(g,"weapon")
		f.plays[card.id] = f.plays.get(card.id,0)+1
		if "burden" in f.curses and not f.has("burden"):
			f.burden = true
			note(g,s,"沉重行囊")
			if g.Hex.active(g):g.Hex.trigger(g,"burden",true)
		elif card.mod and not (card.has("recalled") and card.mod in [1,2,3]):
			if card.mod in [3,4,5,13,14,16,17]:note(g,s,F.title(card))
			match card.mod:
				1:
					h.armor+=2
					h.seal_armor=h.get("seal_armor",0)+2
					note(g,s,"守印 · 护甲 +2")
				2:
					if g.players[s].energy<10:
						g.players[s].energy+=1
						if h.get("spark_turn",-1)!=g.turn:h.spark_gain=0
						h.spark_turn=g.turn
						h.spark_gain+=1
						note(g,s,"借势 · 能量 +1")
				6:F.Enchant.echo(g,g.players[s],card)
				7,8,9,10,11,12,21:F.Enchant.deploy(g,u,card)
				4: u.shield = true
				3:
					if u and u.hp>0:
						if g.formed(u): u.shield = true
						else: u.armor += 2
						legacy(g,u,plus)
	if plus and (s!=0 or not f.has("v")) and "blood" in (f.signs if s==0 else f.foe):
		h.armor += 2
		note(g,s,F.SIGNS.blood[0],"blood")
	if s==0 and u and u.s==0 and u.hp>0 and card.k in DB.ARMY:F.Auto.deploy(g,u)
	if card.k not in DB.ARMY or not u or u.hp<=0 or u.s!=s: return
	if s==0:
		Prayers.pulse(g,"deploy",u)
		if "chill" in f.curses and not f.has("chill"):
			u.slow+=1
			f.chill=true
			g.Hex.trigger(g,"chill",true)
	if g.formed(u) and fire(g,s,"wall"): u.shield = true
	if g.far(u) and fire(g,s,"clan"): u.ap+=2
	if s==0 and "fang" in f.signs and DB.unit_type(u.k)=="野兽" and g.traps.values().any(func(t):return t.s==s):
		u.shield=true
		note(g,s,F.SIGNS.fang[0],"fang")
	if g.dist(z,h.z)==1 and fire(g,s,"torch"): u.ap += 1
	if fire(g,s,"banner" if s==0 or f.legacy else "vanguard",true):
		u.shield = true
		u.ap = maxi(1,u.ap)

static func legacy(g,u,plus):
	match u.k:
		137,47:
			if u.k==137 and not g.formed(u):return
			for pos in g.adj(u.z):
				var ally=g.units.get(pos)
				if not ally or ally.s!=u.s:continue
				if u.k==137:ally.armor+=1
				elif ally.k in DB.BUILDINGS or ally.k in g.MACHINES:g.heal(ally,1,u.id)
		149:
			if g.traps.values().any(func(t):return t.s==u.s):u.ap+=1
		121:
			if plus:g.heal(g.heroes[u.s],1,u.id)
		129:
			if g.heroes[u.s].hp<g.maxhp(g.heroes[u.s]):u.ap+=1
		153:g.offer_walk(u,"星渡")
		161:g.freeze_ground(u.z,u.s)
		113:u.soul=true

static func phantom(g,u):
	if g.festival.is_empty() or u.s!=0:return
	Prayers.pulse(g,"ghost",u)
	if g.festival.erase("soul"):u.shield=true
	if fire(g,0,"ghost"):u.ap+=2

static func strike(g,u,flanking):
	var s = u.s
	if s==0:
		Prayers.pulse(g,"strike",u)
		if flanking:Prayers.pulse(g,"flank",u)
	if flanking and fire(g,s,"glass"):
		g.players[s].energy = mini(10,g.players[s].energy+1)
	if g.events.any(func(e):return e.t=="hit" and e.unit.s!=s and e.after<=0):
		if s==0:
			g.festival.kills+=1
			Prayers.pulse(g,"kill",u)
		if u.hp>0 and fire(g,s,"drum"):g.offer_walk(u)
		if fire(g,s,"anchor" if s==0 or g.festival.legacy else "counterguard"): g.heroes[s].armor += 2
		if fire(g,s,"coal"): g.heal(g.heroes[s],3)
