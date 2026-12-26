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
var has_rider = false
var commander = false
var retreat = {}
var matchups = {}
var positions = {}
var allies = {}
var prepared = {}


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
			allies[u.k] = true
			if u.k==143 and u.ap>0 and u.acted_turn!=g.turn:
				has_rider = true
			if u.k==142 and not u.proc: commander = true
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
	if z in retreat: return retreat[z]
	var risk = 0
	for v in enemies:
		var w = g.weapon(v)
		var reach = w.r if v.k in g.DB.BUILDINGS else w.r + maxi(0, g.C[v.k].ap-1-v.slow)
		if not v.rest and g.dist(v.z,z)<=reach:
			risk += w.atk
	retreat[z]=risk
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
		if a>=0:
			gain += (danger(a)-danger(n))*3
			if item[1] in ["调位","鼓舞","移动","突破"]:
				gain += flank_score(a,n)
			if item[1]=="撤离" and gain<1: continue
		if gain>=0:
			offer(["step",a,n],146+gain)
	for u in friends:
		if g.can_return(u) and (u.used or u.ap==0 or danger(u.z)>=u.hp) and danger(u.z)>danger(u.shadow):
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
	if u.k==157 and hero.used<2 and hero.w in [2,38,159] and hero.ap+hero.used>=2 and not g.strikes(hero).is_empty() and v.k!=12:
		value -= 46
	if u.k==12 and hero.w in [2,38,159]:
		if 157 in allies or 160 in hand: value += 37
		if hero.w==159 and hero.used==0 and near(v.z,[73,76,96,153,155,157,158,160]): value-=10
	if has_rider and not g.human_moved and u.acted_turn!=g.turn and u.k!=12:
		if u.k==143: value-=38
		elif g.DB.unit_type(u.k,u.phantom)=="人类": value+=65
	if u.k in [73,76,155] and g.flank(u,v):
		value += 36
	if u.k==140 and u.shield: value+=24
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


func near(z, types, distance=1):
	for friend in friends:
		if friend.k in types and g.dist(z,friend.z)<=distance:
			return true
	return false


func flank_score(old,z):
	var score = 0
	for v in enemies:
		if g.dist(z,v.z)!=1: continue
		var from = 2*v.z-z
		if from==old or g.dist(from,v.z)!=1: continue
		var ally = g.units.get(from)
		if ally and ally.s==side and ally.k not in g.DB.BUILDINGS:
			if ally.k in [73,76,155] or 156 in hand or 74 in allies:
				score = 48
	return score


func blink_score(u,z):
	var dist = g.dist(z,foe.z)
	var value = (g.dist(u.z,foe.z)-dist)*7 + flank_score(u.z,z)
	if u.ap>0 and dist<=g.weapon(u).r:
		value += 64
		if foe.hp<=g.weapon(u).atk and not foe.shield:
			value += 200
	if danger(u.z)>=u.hp and danger(z)<u.hp: value+=96
	return value-danger(z)*3


func choice_value(k,z,n,picks):
	var a = g.units.get(n)
	match k:
		158,160:
			return blink_score(hero,n)
		154:
			for u in friends:
				if u.shadow==n and g.can_return(u) and danger(u.z)>danger(n): return -20
		139:
			return (45 if g.neighbors(a,44) and not a.shield else 0)+mini(2,g.maxhp(a)-a.hp)*7
		96,141:
			var best_gain = -8
			for p in g.adj(n):
				if p==z or not g.free_cell(p) or p in g.traps: continue
				best_gain=maxi(best_gain,flank_score(n,p)+g.dist(n,foe.z)-g.dist(p,foe.z)+danger(n)-danger(p))
			return best_gain
		144:
			return 34 if not g.strikes(a).is_empty() else 0
	return 0


func choices(k,z):
	if k not in [158,160,139,96,141,154,144]:
		return g.auto_choices(k,z)
	var picks = []
	for i in g.pick_limit(k):
		var selected = -1
		var value = -INF
		for n in g.options_for(k,z,picks):
			var current = choice_value(k,z,n,picks)
			if current>value:
				selected=n
				value=current
		if selected<0: break
		if k in [158,160] and value<=0: break
		if k==154 and (g.units[z].shield or g.units[z].hp<=g.damage_after_defence(g.units[z],3)): break
		picks.append(selected)
	return picks


func card(slot,k,z,value,plus,dest):
	var picks = -1
	if k>=89:
		picks = choices(k,z)
	elif k in [71,75]:
		picks = dest
	match k:
		71,75:
			var gain = -INF
			for n in g.blink_cells(g.units[z]):
				var p = blink_score(g.units[z],n)
				if p>gain:
					dest=n
					gain=p
			if gain<=0: return
			picks=dest
			value = 55+gain
			should_search = true
		31,42,137,138:
			if g.beside_at(z,side,false): value+=21
		141,96:
			if not picks.is_empty():
				value+=choice_value(k,z,picks[0],[])*.5
		142:
			for ally in friends:
				if g.DB.unit_type(ally.k,ally.phantom)=="人类" and g.dist(ally.z,z)<=2:
					value+=32 if ally.ap>0 else 9
		144:
			if picks.size()==2: value+=42
		139:
			if not picks.is_empty(): value+=choice_value(k,z,picks[0],[])
		43:
			if not g.units[z].shield: value+=46
		44,45,46,25,74,72:
			for u in friends:
				if g.dist(z,u.z)==1 and u.k not in g.DB.BUILDINGS:
					value+=16+(9 if u.hp<g.maxhp(u) else 0)
		153,155,73,76:
			value+=flank_score(-1,z)
		158,160:
			if not picks.is_empty(): value+=maxi(0,blink_score(hero,picks[0]))
			if k==160:
				if hero.used>=2: value+=100
				elif hero.ap+hero.used>=2 and hero.w in [2,38,159] and not g.strikes(hero).is_empty(): return
		154,156:
			var damage = g.hunt_damage(z) if k==156 else (5 if not picks.is_empty() else 3)
			var loss = g.damage_after_defence(g.units[z],damage)
			value = loss*20+10
			if loss>=g.units[z].hp: value += 12000 if z==foe.z else 33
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
	if has_rider and not g.human_moved and u.k!=143 and u.acted_turn!=g.turn and g.DB.unit_type(u.k,u.phantom)=="人类":
		value+=130
	if u.k in [31,137,138,42] or u.w==33:
		var forms = false
		for ally in friends:
			if ally.id!=u.id and ally.k not in g.DB.BUILDINGS and g.dist(ally.z,z)==1:
				forms = true
				break
		if forms:
			value+=5
			if u.k==137 and length<u.ap and g.dist(z,foe.z)==2: value+=91
	if 155 in allies or 73 in allies or 76 in allies or 156 in hand:
		value+=flank_score(u.z,z)
	if u.k in [73,76,155] and length<u.ap:
		for v in enemies:
			if g.dist(z,v.z)==1:
				var opposite = 2*v.z-z
				var ally = g.units.get(opposite)
				if g.dist(opposite,v.z)==1 and ((ally and ally.id!=u.id and ally.s==side and ally.k not in g.DB.BUILDINGS) or g.in_shadow(opposite,side)):
					value+=113
	if u.k==12 and u.hp<=danger(u.z) and danger(z)<u.hp and not u.shield:
		value=maxf(value,163-danger(z)*3)
	offer(["walk",u.z,z],value)
