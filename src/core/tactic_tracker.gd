extends RefCounted
## Attached by Journey only to the live board. Preview copies never inherit
## this observer. Hold a staged cast open until finish_magic resolves it.
const D = preload("res://data/cards.gd")
const T = preload("res://data/hero_tactics.gd")
var forge
var race
var rules = []
var seen = {}
var pending = {}
var learned = []
var totals = {}
# learned also feeds the recap. A separate cursor lets simultaneous
# discoveries play in order without consuming the recap or changing saves.
const NOTICE_TIME = 2.35
var announced = 0
var age = 0.
var clock_turn = -1
var step = {}
var struck = {}
var healed = {}
var last_attacker = {}
var pushed = {}
var thunder = {}
var seals = {}
var with_shadow = {}
var new_wall = -1
var blink_hits = -1
var ice_loss = -1

func _init(hero, previous = {}):
	race = hero
	if hero==1: forge=preload("res://src/core/forge_tactics.gd").new()
	seen = previous.duplicate(true)
	for row in T.BOOK[race]:
		rules.append(row[4].split(" "))

func record(facts, method):
	for i in rules.size():
		var matched = true
		for key in rules[i]:
			if key not in facts:
				matched = false
				break
		if not matched: continue
		if i not in totals:
			totals[i] = {"count":0, "ways":[]}
			if i not in seen:
				learned.append(i)
		totals[i].count += 1
		if method not in totals[i].ways:
			totals[i].ways.append(method)

func skip_notices():
	announced = learned.size()
	age = 0.

func notice_id():
	return learned[announced] if announced < learned.size() else -1

func advance_notice(delta):
	if notice_id() < 0: return
	age += delta
	if age >= NOTICE_TIME:
		announced += 1
		age = 0.

func notice_alpha():
	return smoothstep(0.,.22,age) * smoothstep(0.,.38,NOTICE_TIME-age)

func begin(g,t,a,z,plus,choice):
	ice_loss=-1
	if g.turn != clock_turn:
		clock_turn = g.turn
		for set_data in [step,struck,healed,last_attacker,pushed,thunder,seals,with_shadow]:
			set_data.clear()
		new_wall = -1
		blink_hits = -1
	var src = g.units.get(a) if t in ["walk","step","return","hit","travel"] else g.heroes[g.side]
	var k = g.players[g.side].hand[a] if t=="card" and a>=0 and a<g.players[g.side].hand.size() else -1
	var units = {}
	for u in g.units.values():
		units[u.id] = u.duplicate()
	var v = g.units.get(z)
	pending = {"t":t,"z":z,"k":k,"side":g.side,"units":units,"paid":g.paid,
		"v":v,"u":src,"ice":g.ice.duplicate(),"plus":plus,"choice":choice,
		"pair":t=="hit" and src!=null and v!=null and g.flank(src,v),
		"formed":src!=null and g.formed(src),"by_wall":src!=null and g.beside(src,true),
		"energy":g.players[g.side].energy}
	if forge: forge.begin(g,pending)

func resolved(g):
	if pending.is_empty() or not g.pending_magic.is_empty(): return
	var p = pending
	pending = {}
	if forge:
		forge.resolved(self,g,p)
		return
	var f = {}
	if ice_loss in p.units and p.units[ice_loss].s==1: f.ice_guard=true
	var ours = p.side==0
	var hero = g.heroes[0]
	var method = D.IN_PLAY[p.k].n if p.k>=0 else {"skill":g.H.ALL[race].skill,"end":"余能","return":"回影","travel":"方境移动","step":"调位"}.get(p.t,"步行")
	var target = p.v
	var u = p.u
	var damage = 0
	var victims = {}
	var reserve = {}
	if ours and p.t=="hit" and u:
		method = D.CARDS[u.k].n if u.k!=12 else ("英雄攻击" if p.units[u.id].w<0 else D.CARDS[p.units[u.id].w].n)
	if ours:
		if p.paid: f.paid_before=true
		if hero.id in step and step[hero.id]=="walk": f.hero_walked=true
		if hero.hp<=7: f.low=true
		if p.t=="skill":
			f.skill=true
			if race==4: f.shout=true
			if race==5:
				f.blink=true
				blink_hits=0
			if race==7 and target.hp>0 and target.slow==2:
				f.seal=true
				seals[target.id]=true
		if p.k==154 and not g.selected_cells(p.choice).is_empty():
			var cell=g.selected_cells(p.choice)[0]
			if not g.in_shadow(cell,0) and p.units.values().any(func(a):return a.s==0 and a.shadow==cell and a.shade_end>=clock_turn): f.shard=true
		if target or p.t=="skill":
			var d = g.dist(p.units[hero.id].z,p.z)
			if d>=3: f.far3=true
			if d>=4: f.far4=true
			if target and target.id in last_attacker: f.follow_hit=true
	for e in g.events:
		if e.t=="heal" and e.unit.s==0 and e.dmg>0:
			f.heal=true
			healed[e.id]=true
			if e.id==hero.id: f.hero_heal=true
			if e.unit.k in D.ARMY:
				f.soldier_heal=true
				if g.formed(e.unit): f.healed_formation=true
			if e.dmg>=4: f.full_heal=true
			if e.unit.k in D.BUILDINGS or e.unit.k in g.MACHINES: f.repair=true
			if not ours: method="友军恢复"
		if e.t=="hit" and e.dmg>0:
			if e.id==hero.id and e.source=="血契": f.price=true
			if e.unit.s!=1: continue
			if e.source=="怨咒":
				f.curse_hit=true
				method="怨咒反噬"
			if e.get("source_card") in [13,14,175]:
				f.trap_hit=true
				method=D.CARDS[e.source_card].n
			if not ours: continue
			if e.get("source_card")==167 and p.t=="end" and p.energy>=2:
				reserve.bolt=true
				if e.id in thunder and thunder[e.id].cell==e.z:
					var pushed_by = thunder[e.id]
					if g.units.values().any(func(w):return w.id in pushed_by.wings and g.dist(w.z,e.z)<=2):
						f.thunder_push=true
						method=pushed_by.method+" → 鸣雷翼龙"
			if p.t=="skill" and e.id in pushed: f.breath_push=true
			victims[e.id]=true
			if target and e.id==target.id:
				f.damage=true
				damage+=e.dmg
				if e.dead: f.slain=true
				if p.units[e.id].mark>=clock_turn and e.unit.mark<clock_turn: f.spend_mark=true
		if e.t=="walk" and ours and e.id in p.units:
			var old = p.units[e.id]
			var dest = e.path.back()
			if old.s==0:
				step[e.id]=p.t
				if e.id in struck: f.after_strike_move=true
				if p.t=="return":
					f.returned=true
					if with_shadow.get(e.id,-1)==dest: f.shadow_attack_return=true
				if p.t=="walk":
					f.walk=true
					if g.units.has(dest) and g.formed(g.units[dest]): f.formed=true
					if dest in g.ice and g.ice[dest].s==0: f.on_ice=true
				if g.units.has(dest) and g.units[dest].shadow==old.z and g.units[dest].shade_end>=clock_turn: f.shadow=true
			elif p.t=="hit" or p.k==79:
				f.push=true
				pushed[e.id]=true
				if dest in g.ice and g.ice[dest].s==0: f.icy_push=true
				var wings=[]
				for w in p.units.values():
					if w.s==0 and w.k==167 and g.dist(w.z,old.z)>2 and g.dist(w.z,dest)<=2:
						wings.append(w.id)
				thunder[e.id]={"wings":wings,"cell":dest,"method":method}
	if victims.size()>=2: f.area=true
	if ours and p.t=="hit" and damage>0:
		var attacker = p.units[u.id]
		var v = p.units[target.id]
		if u.k not in D.BUILDINGS:
			f.strike=true
			if p.formed: f.formed=true
			if p.by_wall: f.near_building=true
			if attacker.z in p.ice and p.ice[attacker.z].s==0: f.on_ice=true
		if u.k==12:
			f.hero_strike=true
			if blink_hits>=0:
				blink_hits+=1
				f.blink_before=true
				if blink_hits>=2: f.blink_twice=true
		if u.k in D.ARMY:
			f.soldier_strike=true
			if g.dist(attacker.z,p.units[hero.id].z)>=3: f.outpost=true
			if attacker.rage>0: f.raging=true
			if u.phantom and f.has("slain"): f.phantom_kill=true
			var kind = D.unit_type(u.k,u.phantom)
			if kind=="幽魂": f.spirit=true
			if kind=="野兽": f.beast=true
		if u.overloaded==clock_turn and p.plus: f.overload=true
		if p.pair: f.pincer=true
		if attacker.bonus>=3: f.shouted=true
		if attacker.z!=v.z and g.dist(attacker.z,v.z)>=2: f.ranged=true
		if u.id in healed: f.healed_before=true
		if u.id in step: f.shifted=true
		if step.get(u.id)=="walk": f.moved=true
		if damage>=3: f.heavy=true
		if damage>=5: f.five=true
		if v.k==12: f.hero_target=true
		if v.id in seals: f.seal_follow=true
		if v.id in last_attacker and last_attacker[v.id]!=u.id: f.relay=true
		last_attacker[v.id]=u.id
		struck[u.id]=true
		if attacker.shadow>=0 and attacker.shade_end>=clock_turn: with_shadow[u.id]=attacker.shadow
	for a in g.units.values():
		if a.s!=0: continue
		var old = p.units.get(a.id)
		if not old:
			if a.phantom: f.phantom=true
			if not ours: continue
			if a.k in D.BUILDINGS:
				f.build=true
				if p.t=="skill": new_wall=a.id
			elif not a.phantom:
				f.deploy=true
				if g.formed(a): f.formed=true
				if g.fallen[0]>=clock_turn-1: f.fallen=true
				var kind = D.unit_type(a.k)
				if kind=="恶魔": f.demon=true
				if kind=="幽魂": f.spirit=true
			for n in g.adj(a.z):
				var ally=g.units.get(n)
				if not ally or ally.s!=0: continue
				if ally.k in D.BUILDINGS:
					f.near_building=true
					if ally.id==new_wall:f.new_wall=true
					if a.k in g.MACHINES: f.machine_post=true
				if a.k in D.BUILDINGS and ally.k in g.MACHINES: f.machine_post=true
			continue
		if a.soul and not old.soul: f.soul=true
		if a.k==78 and not old.guard and a.guard: f.ice_guard=true
		if a.hp==old.hp and ((old.shield and not a.shield) or old.plate+old.armor>a.plate+a.armor) and not ours and p.t!="end":
			f.block=true
			if a.k not in D.BUILDINGS and g.beside(a,true): f.behind_wall=true
		if ours and p.t=="end" and p.energy>=2:
			if a.k==165 and a.armor>old.armor: reserve.plate=true
			if a.shield and not old.shield and g.neighbors(a,166): reserve.shield=true
	if not reserve.is_empty(): f.reserve=true
	if reserve.size()>=2: f.double_reserve=true
	for z in g.ice:
		if g.ice[z].s==0 and p.ice.get(z,{}).get("s")!=0: f.ice=true
	if f.has("ice_guard"): method="霜地截停" if ice_loss>=0 else "冰川守卫"
	elif not ours and not f.has("trap_hit") and not f.has("curse_hit") and not f.has("heal"): method="阵地防御"
	record(f,method)
