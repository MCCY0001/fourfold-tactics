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
	g = board.observed(board.side,true)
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
	if energy>=2 and (165 in allies or 166 in allies or 167 in allies):
		# Evaluate only gains that will really resolve (duplicates, shields,
		# armor, victims and tie breaks are handled by the combat rules).
		var probe = g.preview_copy(true)
		probe.dragon_effects()
		for u in friends:
			var v = probe.units.get(u.z)
			if v and v.id==u.id:
				keep_energy += (v.armor-u.armor)*19
				if v.shield and not u.shield: keep_energy+=58
		for u in enemies:
			var v = probe.units.get(u.z)
			keep_energy+=88 if not v else (u.hp-v.hp)*20
	if 118 in allies:
		var posts = {}
		var due = friends.filter(func(a):return g.due(a) and a.acted_turn!=g.turn)
		due.sort_custom(func(a,b):return [a.hp,a.z]<[b.hp,b.z])
		for ghost in due:
			if g.assign_post(ghost,posts,{}): prepared[ghost.id]=true


func offer(cmd, score):
	if g.objective != null:
		score += g.objective.score(g,cmd)
	if keep_energy>0 and cmd[0] in ["card","skill"] and score<200:
		var cost = g.H.COST if cmd[0]=="skill" else g.hand_cost(side,cmd[1])
		if energy-cost<2 and danger(hero.z)<hero.hp:
			score-=keep_energy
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
			var source = g.units[a]
			var target = g.units[n]
			var benefit = mini(g.maxhp(target)-target.hp,2)*12 if item[1]=="维修" else (51 if target.k==111 and target.armor<2 else 14)
			if danger(a)<source.hp+source.armor+source.plate or danger(n)>=target.hp:
				offer(["step",a,n],144+benefit)
			continue
		if n in g.traps and g.traps[n].s != side:
			continue
		var gain = 10 if a<0 else g.dist(foe.z,a)-g.dist(foe.z,n)
		if a>=0:
			gain += (danger(a)-danger(n))*3
			if item[1] in ["调位","鼓舞","移动","突破"]:
				gain += flank_score(a,n)
				if item[1]=="调位" and danger(n)<g.units[a].hp and g.dist(n,foe.z)<g.dist(a,foe.z): gain=maxi(1,gain)
			if item[1] in ["突破","撞城"]:
				if g.dist(a,hero.z)==1 and danger(hero.z)>=hero.hp: continue
				if item[1]=="撞城" and g.units[a].hp<g.maxhp(g.units[a]): gain+=10
			if item[1]=="撤离" and gain<1: continue
		if gain>=0:
			offer(["step",a,n],146+gain)
	for u in friends:
		var dst = g.realm.destination(g,u)
		if dst>=0 and not (dst in g.traps and g.traps[dst].s != side):
			var gain = g.dist(u.z,foe.z)-g.dist(dst,foe.z)
			var safety = danger(u.z)-danger(dst)
			if (gain>0 or safety>0) and (danger(dst)<u.hp or safety>0):
				offer(["travel",u.z,dst],8*gain+6*safety+4)
		if g.can_return(u) and (u.used or u.ap==0 or danger(u.z)>=u.hp) and danger(u.z)>danger(u.shadow):
			offer(["return",u.z,u.shadow],152)


func attack(u,v,base,effects,dest):
	var normal = g.damage_after_defence(v,base)
	var pay = -1
	var bonus = 0
	var over = false
	var splash = 0
	if not effects.is_empty():
		if effects.has("splash"):
			for n in g.adj(v.z):
				if n in g.units and g.units[n].s!=side:
					var loss = g.damage_after_defence(g.units[n],effects.splash)
					splash+=46 if loss>=g.units[n].hp else loss*11
		var enhanced = g.damage_after_defence(v,base+effects.get("damage",0))
		over = splash>=20 or (normal<v.hp and (enhanced>=v.hp or effects.has("armor") or effects.has("withdraw") or v.k==12))
		if over:
			bonus = effects.get("damage",0)
	if not v.shield and normal<v.hp and u.k in [111,151]:
		var extra = g.damage_after_defence(v,base+bonus+2)
		var enough = g.damage_after_defence(v,base+bonus)>=v.hp
		var threatened = danger(u.z)>=u.hp and u.k==111 and u.armor>=2
		if not enough and (extra>=v.hp or (v.k==12 and not threatened)):
			for n in g.attack_options(u):
				if u.k==151 and g.dist(hero.z,n)<=1 and danger(hero.z)>=hero.hp and not (v.k==12 and extra>=v.hp): continue
				pay=n
				bonus+=2
				break
	var knock = g.close_throw(u,v) or u.k in [80,82,163] or u.w==164
	knock = knock and v.k not in g.DB.BUILDINGS and dest>=0
	var loss = g.damage_after_defence(v,base+bonus)
	var kill = loss>=v.hp
	var value = 80 + mini(v.hp,loss)*4 + (31 if kill else 0)
	if over: value+=splash
	if u.k in [61,123] or u.steal>0 or g.neighbors(u,62) or g.neighbors(u,63):
		if hero.hp<g.health_cap and loss>0: value+=52 if 124 in allies or hero.hp<6 else 21
	if v.k in g.DB.BUILDINGS and u.k in [66,130]:
		value+=50 if kill else 14
	if u.k==135 and g.far(u): value+=24
	if v.mark>=g.turn and u.k==145: value+=60
	if u.k==151 and pay!=-1 and 152 in hand and energy>=g.C[152].c: value-=17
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
	if u.id in prepared and not kill and v.k!=12: return
	if knock and not kill:
		if hazard(dest):
			value+=52
		elif v.k==12 or friends.any(func(a): return a.id!=u.id and a.ap>0 and g.dist(a.z,dest)>g.weapon(a).r and v.z in g.strikes(a)):
			knock=false
	if u.w==162 and v.z in g.ice and g.ice[v.z].s==side: value+=35
	if v.curse>=g.turn and u.w==116: value+=34
	if u.soul and u.k in [84,87,114] and not v.shield: value+=29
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


func hazard(z):
	return (z in g.ice and g.ice[z].s==side) or (z in g.traps and g.traps[z].s==side)


func frost(z):
	if hazard(z): return 0
	var value = 0
	for v in enemies:
		if v.k in g.DB.BUILDINGS: continue
		if v.z==z and hero.w==162 and hero.ap>0 and g.dist(z,hero.z)<=g.weapon(hero).r:
			value+=135
		if g.dist(v.z,z)!=1: continue
		if v.k not in g.FLY and g.dist(z,hero.z)<g.dist(v.z,hero.z): value+=19
		for a in friends:
			if a.ap and (a.k in [80,82,163] or a.w==164) and g.push_pos(a.z,v.z)==z and v.z in g.strikes(a):
				value+=144
	return value


func choice_value(k,z,n,picks):
	var a = g.units.get(n)
	match k:
		127,128:
			if not picks.is_empty():
				var sacrificed=g.units[picks[0]]
				var left = a.hp
				if sacrificed.k==125 and g.dist(n,sacrificed.z)==1: left-=g.damage_after_defence(a,2)
				if left<=0: return -40
				return mini(left,g.damage_after_defence(a,4))*9+(21 if left<=4 else 0)
			if k==128 and not enemies.any(func(v):return v.k in g.DB.ARMY and g.dist(z,v.z)==1 and v.hp>2): return -1
			if a.k!=125 and (a.hp>2 or g.dist(hero.z,n)==1 and danger(hero.z)>=hero.hp): return -1
			var extra = 0
			if a.k==125:
				for v in enemies:
					if v.k in g.DB.ARMY and g.dist(n,v.z)==1: extra+=23
			if g.neighbors(a,126): extra+=13
			return 11+extra-a.hp*3
		129: return 50 if a.hp<=2 else 106 if near(n,[130,66]) and a.hp<=6 else 15
		136: return (40 if a.rage<2 and not g.strikes(a).is_empty() else 0)+g.weapon(a).atk
		47,105:
			return mini(2,g.maxhp(a)-a.hp)*15+(30 if a.hp<=danger(n) else 0)
		109:
			if z==n: return 5
			if a.k==111 and a.armor+a.plate<2: return 105 if not g.strikes(a).is_empty() else 40
			return 32 if danger(n)>=a.hp else 7
		146,53:
			if a.mark>=g.turn: return -20
			var score = 0
			for ally in friends:
				if ally.ap and n in g.strikes(ally): score=maxi(score,156 if ally.k==145 else 86)
			return score
		150:
			var value=10-g.dist(foe.z,n)
			for v in enemies:
				if v.k not in g.FLY and g.dist(v.z,n)==1 and g.dist(hero.z,n)<g.dist(hero.z,v.z): value+=25
			if near(n,[151]): value+=17
			return value
		152: return 37 if not g.strikes(a).is_empty() else 0
		161: return frost(n)
		115:
			if a.curse>=g.turn: return -10
			return 18+g.weapon(a).atk*3-g.dist(n,hero.z)
		117,119:
			return 15-g.dist(n,foe.z)+(18 if near(n,[118]) else 0)+mini(9,danger(n))
		120:
			return 42 if a.acted_turn==g.turn or not near(n,[118]) else 9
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
	if k not in [158,160,139,96,141,154,144,127,128,129,136,47,105,109,146,150,152,161,115,117,119,120]:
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
		if k in [127,128] and picks.is_empty() and value<0: return []
		if selected<0 or (k==115 and value<0): break
		if k in [158,160] and value<=0: break
		if k==154 and (g.units[z].shield or g.units[z].hp<=g.damage_after_defence(g.units[z],3)): break
		picks.append(selected)
	return picks


func card(slot,k,z,value,plus,dest):
	var picks = -1
	if k>=89 or k in [9,47]:
		picks = [] if k==194 and not plus else choices(k,z)
	elif k in [71,75]:
		picks = dest
	match k:
		59:
			var v=g.units[z]
			var base=g.damage_after_defence(v,2)
			var enhanced=g.damage_after_defence(v,3 if v.k==12 else 4)
			var lethal = z==foe.z and enhanced>=v.hp
			plus = base<v.hp and enhanced>base and hero.hp>g.blood_price(k) and (lethal or hero.hp>g.blood_price(k)+danger(hero.z))
			var loss=enhanced if plus else base
			value=48+loss*9
			if loss>=v.hp: value+=12000 if z==foe.z else 55
		60,121,122,64:
			plus=plus and hero.hp-g.blood_price(k)>danger(hero.z)
			if k==64:
				var a=g.units[z]
				plus=plus and g.strikes(a).any(func(n):return not g.units[n].shield and g.units[n].hp>g.power(a,g.units[n])+2)
			if k==122 and hero.ap>0 and hero.used==0 and not hero.exhaust and hero.hp>3 and not g.concealed(foe) and g.dist(foe.z,hero.z)<=g.C[122].r and g.damage_after_defence(foe,5)>=foe.hp:
				plus=true
				value=12000
		62,63:
			for a in friends:
				if a.k not in g.DB.BUILDINGS and g.dist(z,a.z)==1:
					value+=96 if hero.hp<g.health_cap and not g.strikes(a).is_empty() else 14
		124,125:
			for v in enemies:
				if v.k in g.DB.ARMY and g.dist(z,v.z)==1: value+=43
			if k==125 and near(z,[126]): value+=24
		126:
			for a in friends:
				if g.DB.unit_type(a.k)=="恶魔" and g.dist(z,a.z)==1: value+=33
		127,128,129,136:
			for n in picks:
				value+=choice_value(k,z,n,[] if n==picks[0] else [picks[0]])
			if k==136:
				for a in g.outpost_orcs(): value+=12*mini(2,g.maxhp(a)-a.hp)
		131,70:
			var a=g.units[z]
			if k==131 and (g.damage_after_defence(a,1)==0 or a.rage>=2 and not (a.hp==5 and a.k==132)): return
			if not g.strikes(a).is_empty(): value+=105 if a.k==132 and a.hp==5 else 59
		68,69:
			for a in friends:
				if a.k in g.DB.ARMY and g.dist(a.z,z)<=(1 if k==68 else 2): value+=21
		47,105,109,146,150:
			if not picks.is_empty(): value+=choice_value(k,z,picks[0],[])
			if k==105 and near(z,[106]): value+=19
		11,106,51,110:
			for a in friends:
				if g.dist(z,a.z)!=1: continue
				if (k==106 and a.k in g.DB.BUILDINGS) or (k==11 and a.k==106): value+=33
				if k==51 and (a.k in g.MACHINES or a.k in [49,102,107,108]): value+=28
				if k==110 and a.k in g.MACHINES: value+=12+mini(3,g.maxhp(a)-a.hp)*10
		48:
			for a in friends:
				if a.k in g.DB.ARMY and g.dist(z,a.z)==1: value+=18
		52:
			var cannon=g.units[z]
			if cannon.overloaded==g.turn or cannon.salvo: return
			if not g.overload_effects(cannon).is_empty() and not g.beside(cannon,true): value-=100
		53: value+=choice_value(k,z,z,[])
		56:
			for a in friends:
				if g.dist(z,a.z)==1 and not g.strikes(a).is_empty(): value+=56
		152:
			var enhanced = g.traps.keys().any(func(n):return g.traps[n].s==side and g.dist(z,n)<=2)
			for n in picks:
				value+=choice_value(k,z,n,[])*(3 if enhanced else 1)
		77:
			for n in [z]+g.adj(z):
				value+=frost(n)
		161,115,117,119,120:
			for n in picks:
				value+=choice_value(k,z,n,[])
		166:
			if near(z,g.DB.TRIBES["龙裔"]): value+=36
		165,167,78,168:
			if near(z,[166]): value+=30
			if k==167:
				for v in enemies:
					if v.k in g.DB.ARMY and g.dist(v.z,z)<=2: value+=21
		83,84,87,113,114:
			for a in friends:
				if a.k in g.DB.ARMY and not a.phantom and g.dist(z,a.z)<=2:
					value+=21 if a.hp<=danger(a.z) else 6
			if k==83 and g.dist(z,hero.z)==1: value+=25
		85,88:
			var victim=g.units[z]
			if victim.curse>=g.turn: value-=32
			elif victim.k not in g.DB.BUILDINGS: value+=g.weapon(victim).atk*4
		118:
			for a in friends:
				if a.phantom and a.acted_turn!=g.turn and g.dist(z,a.z)==1: value+=35
		71,75:
			var gain = -INF
			for n in g.blink_cells(g.units[z]):
				var p = blink_score(g.units[z],n)
				if not side and g.objective and g.objective.rule=="mirror" and z in g.objective.marks and n in g.objective.marks:
					var target=g.objective.first_mirror
					if target<0 or n!=g.objective.marks[target]:p+=900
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
	if k in g.DB.BUILDINGS and g.dist(z,hero.z)==1 and g.adj(hero.z).filter(func(n):return g.free_cell(n)).size()==1 and danger(hero.z)<hero.hp:
		value-=95
	var cmd = ["card",slot,z]
	if plus or picks is Array or picks!=-1:
		cmd.append(plus)
		cmd.append(picks)
	offer(cmd,value)


func avoiding_fire(u):
	return g.terrain == g.Realm.FIRE and u.z in g.realm.cells and g.damage_after_defence(u,1)>0


func reposition(u):
	return avoiding_fire(u) or u.used<2 and (u.k in [102,123] or u.w in [2,38,159])


func hold(u):
	return u.id in prepared


func walk(u,z,length,value):
	if z in g.traps and g.traps[z].s!=side:
		return
	if avoiding_fire(u) and z not in g.realm.cells:
		if u.hp == 1:
			value = maxf(value,(460 if u.k==12 else 78)-danger(z)*3-length)
	elif u.used and value<30:
		return
	if length<u.ap and g.dist(z,foe.z)<=g.weapon(u).r and foe.hp<=g.weapon(u).atk:
		should_search = true
	if u.k==124 and g.drained:
		for v in enemies:
			if v.k in g.DB.ARMY: value+=50*(int(g.dist(z,v.z)==1)-int(g.dist(u.z,v.z)==1))
	if u.k==125 and (127 in hand or 128 in hand or 126 in allies):
		for v in enemies:
			if v.k in g.DB.ARMY and g.dist(z,v.z)==1: value+=17
	if u.k in [133,134,135] and g.dist(z,hero.z)>=3 and danger(z)<u.hp:
		if not g.far(u): value+=23
		if u.k==134 and near(z,g.DB.TRIBES["兽人"].filter(func(k):return k!=134)): value+=29
	if u.k==12 and g.dist(z,foe.z)>g.weapon(hero).r:
		for a in friends:
			if a.k in [133,134,135] and g.far(a) and g.dist(a.z,z)<3: value-=38
	if 166 in allies and energy>=2 and g.DB.unit_type(u.k)=="龙裔" and not u.shield:
		value+=24*(int(near(z,[166]))-int(near(u.z,[166])))
	if u.k==78 and hazard(z) and z in g.ice: value+=5
	if u.k==167 and energy>=2:
		for v in enemies:
			if v.k in g.DB.ARMY: value+=13*(int(g.dist(v.z,z)<=2)-int(g.dist(v.z,u.z)<=2))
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
	value += g.realm.position_value(g,u,z)-g.realm.position_value(g,u,u.z)
	offer(["walk",u.z,z],value)
