extends RefCounted
## Candidate generation sees public positions, counters and the acting hand.
## Each command is revalidated by Battle.act. No fixed deck IDs are consulted.
var g
var side
var hero
var foe
var hand
var energy
var friends = []
var enemies = []
var best_score = 0.
var best = ["end",-1,-1]
var by_kind = {}
var should_search = false
var keep_energy = 0.
var deep = false


func setup(board, extra):
	g = board
	side = g.side
	hero = g.heroes[side]
	foe = g.heroes[1-side]
	hand = g.players[side].hand
	energy = g.players[side].energy
	deep = extra
	for u in g.units.values():
		if u.s == side:
			friends.append(u)
		else:
			enemies.append(u)


func offer(cmd, score):
	if score <= 0:
		return
	if score > best_score:
		best = cmd
		best_score = score
	var label = cmd[0]
	if label not in by_kind or score > by_kind[label][0]:
		by_kind[label] = [score,cmd]


func danger(z):
	var risk = 0
	for v in enemies:
		var w = g.weapon(v)
		var reach = w.r if v.k in g.DB.BUILDINGS else w.r + maxi(0, g.C[v.k].ap-1-v.slow)
		if not v.rest and g.dist(v.z,z)<=reach:
			risk += w.atk
	return risk


func free_actions():
	for n in g.steps:
		var item = g.steps[n]
		var a = item[0]
		if item[1] in ["维修","转甲"]:
			offer(["step",a,n],161)
			continue
		if n in g.traps and g.traps[n].s != side:
			continue
		var gain = 10 if a<0 else g.dist(foe.z,a)-g.dist(foe.z,n)
		if gain>=0:
			offer(["step",a,n],146+gain)
	for u in friends:
		if g.can_return(u) and u.used and danger(u.z)>danger(u.shadow):
			offer(["return",u.z,u.shadow],152)


func attack(u,v,base,effects,dest):
	var normal = g.damage_after_defence(v,base)
	var pay = -1
	var bonus = 0
	var over = not effects.is_empty() and not v.shield and normal<v.hp
	if over:
		bonus = effects.get("damage",0)
	var knock = u.k in [80,82,163] or u.w==164
	knock = knock and v.k not in g.DB.BUILDINGS and dest>=0
	var loss = g.damage_after_defence(v,base+bonus)
	var kill = loss>=v.hp
	var value = 80 + mini(v.hp,loss)*4 + (31 if kill else 0)
	if v.k==12:
		value += 12000 if kill else 43
	elif kill and g.weapon(v).atk >= hero.hp and g.dist(v.z,hero.z) <= g.weapon(v).r+g.C[v.k].ap-1:
		value += 240
	if kill and g.neighbors(v,126) and g.DB.unit_type(v.k)=="恶魔" and hero.hp <= 2:
		should_search = true
		value -= 100
	var cmd = ["hit",u.z,v.z]
	if pay!=-1 or over or knock:
		cmd.append(over or knock)
		if pay!=-1:
			cmd.append(pay)
	offer(cmd,value)


func skill(z,rank,threats):
	var target = g.units.get(z)
	if hero.race in [2,3,6,7]:
		var hits = g.skill_preview(side,z)
		rank = 0
		for n in hits:
			var v = g.units[n]
			var damage = hits[n]+(2 if n==z and v.mark>=g.turn else 0)
			var loss = g.damage_after_defence(v,damage)
			rank += mini(v.hp,loss)*13
			if loss>=v.hp:
				rank += 12000 if v.k==12 else 48
			if v.k==12 and loss>0:
				rank += 19
	match hero.race:
		0:
			if not target.shield and g.neighbors(target,44):
				rank += 34
			if target.k==12 and target.hp<8: rank += 65
		1:
			if not threats.is_empty() and g.dist(hero.z,z)==1:
				for v in threats:
					if g.dist(v.z,z)<g.dist(v.z,hero.z):
						rank += 165
			elif g.beside_at(z,side,true):
				rank += 24
		3:
			if rank<10000 and hero.hp<=2+danger(hero.z): rank=0
		5:
			var d = g.dist(z,foe.z)
			if hero.ap>0 and hero.used==0 and d<=g.weapon(hero).r and not hero.exhaust:
				rank = 90 if g.dist(hero.z,foe.z)>g.weapon(hero).r else 0
				if rank>0: should_search = true
			if hero.hp<=danger(hero.z) and danger(z)<hero.hp:
				rank=maxf(rank,196-danger(z)*3)
			elif rank>0:
				rank+=g.dist(hero.z,foe.z)-d-mini(43,danger(z)*4)
		7:
			if target.k not in g.DB.BUILDINGS and target.slow<2:
				rank+=20
				if target in threats and g.C[target.k].ap<=2: rank+=230
	offer(["skill",-1,z],rank)


func choices(k,z):
	return g.auto_choices(k,z)


func card(slot,k,z,value,plus,dest):
	var picks = -1
	if k>=89:
		picks = choices(k,z)
	elif k in [71,75]:
		picks = dest
	var cmd = ["card",slot,z]
	if plus or picks is Array or picks!=-1:
		cmd.append(plus)
		cmd.append(picks)
	offer(cmd,value)


func reposition(u):
	return u.used<2 and (u.k in [102,123] or u.w in [2,38,159])


func hold(_u):
	return false


func walk(u,z,length,value):
	if z in g.traps and g.traps[z].s!=side:
		return
	if u.used and value<30:
		return
	if length<u.ap and g.dist(z,foe.z)<=g.weapon(u).r and foe.hp<=g.weapon(u).atk:
		should_search = true
	offer(["walk",u.z,z],value)
