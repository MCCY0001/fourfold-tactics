extends RefCounted
## Match-local objective state. Never capture a unit or a reference to the live
## board: the AI can simulate an action on a partially observed copy.
const Campaign = preload("res://data/campaign.gd")
const POST = [31,49]
const LIGHTS = [29,49,31]
const QUOTA = 4
signal scored(cell,seat)
var rule = ""
var targets = []
var riddle_cards = {} # original target id -> portrait, kept after removal
var marks = []
var guards = {} # cell -> [unit id, absolute turn of first hold]
var points = [0,0]
var result = ""
var limit = 0
var bridge_held = false
var wind_row = -1
var first_mirror = -1
var mirror_turn = -1


func copy():
	var n = get_script().new()
	n.rule = rule
	n.targets = targets.duplicate()
	n.riddle_cards = riddle_cards.duplicate()
	n.marks = marks.duplicate()
	n.guards = guards.duplicate(true)
	n.points = points.duplicate()
	n.result = result
	n.limit = limit
	n.bridge_held = bridge_held
	n.wind_row = wind_row
	n.first_mirror = first_mirror
	n.mirror_turn = mirror_turn
	return n


func prepare(g, mode, index):
	if mode == Campaign.FLAGS:
		rule = "flags"
		marks = POST.duplicate()
	elif mode == Campaign.PUZZLE:
		rule = "riddle"
		fragment(g, Campaign.RIDDLES[index])
	elif mode == Campaign.STORY:
		var page = Campaign.PAGES[index]
		rule = page.rule
		limit = page.limit
		marks = page.get("marks",[]).duplicate()
		if rule == "beacon":
			marks = [LIGHTS[0]]
		g.heroes[0].hp = page.get("health",g.health_cap)
		reserve_opening(g.players[0],page.opening)
		for spec in page.units:
			var u = g.spawn(spec[0],spec[1],spec[2])
			if spec.size()>3:
				u.merge(spec[3],true)
			if u.k == page.get("target",-1):
				targets.append(u.id)
			if not g.drafting and g.side == u.s:
				u.ap = g.action_cap(u)


# Swap within the original twenty cards. The rest of the hand, redraws,
# initiative and the opponent's deck are still handled by the normal deal.
func reserve_opening(p, cards):
	for i in cards.size():
		var at = p.hand.find(cards[i],i)
		if at >= 0:
			p.hand[at] = p.hand[i]
		else:
			at = p.pile.find(cards[i])
			if at < 0:
				continue
			p.pile[at] = p.hand[i]
		p.hand[i] = cards[i]


func fragment(g, page):
	if g.drafting:
		g.begin_play()
	var b = page.board
	for u in g.heroes:
		g.units.erase(u.z)
	for s in 2:
		var hero = g.heroes[s]
		hero.z = b[s]
		hero.merge(page.get("hero" if s==0 else "foe",{}),true)
		g.units[hero.z] = hero
		g.players[s].hand = []
		g.players[s].pile = []
	g.heroes[0].hp = b[5]
	g.heroes[1].hp = b[2]
	g.players[0].hand = page.hand.duplicate()
	g.players[0].cap = b[3]
	g.players[0].energy = b[3]
	g.players[0].round = maxi(1,b[4])
	g.heroes[0].ap = b[4]
	g.skill_access[0] = page.get("skill",true)
	if g.heroes[1].shadow>=0:
		marks = [g.heroes[1].shadow]
	for item in page.units:
		var u = g.spawn(item[0], item[1], item[2])
		u.ap = item[3]
		u.birth = g.turn-1
		if item.size()>4:
			u.merge(item[4],true)
		if u.z in page.get("priority",[]):
			targets.append(u.id)
			riddle_cards[u.id] = u.k
	for z in page.get("frost",[]):
		g.freeze_ground(z,1)


func conclude(g, seat, reason):
	if g.winner < 0:
		g.winner = seat
		result = reason
		g.last = reason
		g.steps.clear()


func present(g, who):
	for u in g.units.values():
		if u.id == who:
			return u
	return null


func holds(g, z, seat):
	var u = g.units.get(z)
	return u != null and u.s == seat and not u.phantom and u.k not in g.DB.BUILDINGS


# Direct lethal ends a duel, but it cannot replace a historical mission.
func hero_fell(g, seat):
	if seat == 0 or rule == "flags":
		return
	if rule == "riddle":
		if targets:
			conclude(g,1,"仍有金圈守军在场")
		elif marks and not holds(g,marks[0],0):
			conclude(g,1,"铃沿未封住的残影脱身")
	else:
		conclude(g,1,"对方英雄先倒下，战约中断")


func destroyed(g, unit):
	if unit.id not in targets:
		return
	targets.erase(unit.id)
	if rule == "breach" and (g.side != 0 or not g.paid):
		conclude(g,1,"未付血契，门上封印破裂")


func spend_mark(g):
	if rule == "escort" and g.side == 0:
		points[0] = mini(2,points[0]+1)


func guard_ready(g):
	var u = g.units.get(marks[0])
	return u and u.id in targets and g.formed(u)


func runner(g,z):
	var u = g.units.get(z)
	return u and u.s==0 and g.DB.unit_type(u.k)=="兽人" and g.far(u)


func can_light(g):
	var z = marks[0]
	var u = g.units.get(z)
	if not u or u.s!=0 or g.DB.unit_type(u.k)!="龙裔":
		return false
	for n in g.adj(z):
		var foe = g.units.get(n)
		if foe and foe.s==1 and foe.k in g.MACHINES:
			return false
	return true


func phantoms(g,z):
	var count = 0
	for n in g.adj(z):
		var u = g.units.get(n)
		if u and u.s==0 and u.phantom:
			count += 1
	return count


# Resolve after contact, never from a targeting preview or while a spell flies.
func observe(g):
	if g.winner >= 0 or not g.pending_magic.is_empty() or g.drafting:
		return
	match rule:
		"riddle":
			for id in targets:
				var guard = present(g,id)
				if guard and guard.k==132 and guard.rage>0:
					conclude(g,1,"血痕卫士受伤未倒，触发狂怒")
		"guard", "escort":
			# Concealment removes the cell on simulated boards, not the id.
			if targets.is_empty():
				conclude(g,1,"盾兵倒下" if rule == "guard" else "粮车损毁")
				return
			var u = present(g,targets[0])
			if rule == "escort" and u and u.z == marks[0]:
				if marks[0] == 31:
					marks = [42]
				elif points[0]>=2:
					conclude(g,0,"粮车抵达")
		"breach":
			if targets.is_empty():
				conclude(g,0,"城门大开")
		"gale":
			if targets.is_empty() and points[0]>=2:
				conclude(g,0,"山口重开")
		"mirror":
			if g.side != 0:
				return
			for i in 2:
				if holds(g,marks[i],0) and g.in_shadow(marks[1-i],0):
					if first_mirror < 0:
						first_mirror = i
						mirror_turn = g.turn
					elif g.turn > mirror_turn and i != first_mirror:
						conclude(g,0,"双镜同明")
		"return":
			if g.side == 0 and g.heroes[0].z == marks[0]:
				var count = phantoms(g,marks[0])
				if marks[0] == 41 and count >= 1:
					marks = [37]
				elif marks[0] == 37 and count >= 2:
					conclude(g,0,"末船归岸")


# Search outwards from both armies. Don't strand a flag behind rocks or walls.
func next_post(g):
	var fighters = []
	for u in g.units.values():
		if not u.phantom and u.k not in g.DB.BUILDINGS:
			fighters.append(u.z)
	var frontier = fighters.duplicate()
	var reachable = {}
	while frontier:
		for z in g.adj(frontier.pop_back()):
			if g.free_cell(z) and z not in reachable:
				reachable[z] = true
				frontier.append(z)
	var best = []
	var cell = -1
	for z in reachable:
		if z in marks or z in g.traps or z in g.grass or z in g.realm.cells:
			continue
		var nearest = 81
		for a in fighters:
			nearest = mini(nearest,g.dist(a,z))
		# Spread tied sites apart without consuming the deck's random stream.
		var rank = [nearest, g.dist(z,marks[0]) if marks else 0, hash([g.turn,z])]
		if rank > best:
			best = rank
			cell = z
	return cell


func finish_flags(g):
	var s = g.side
	for z in marks.duplicate():
		if not holds(g,z,s):
			continue
		var id = g.units[z].id
		if guards.get(z) != [id,g.turn-2]:
			guards[z] = [id,g.turn]
			continue
		guards.erase(z)
		marks.erase(z)
		points[s] += 1
		scored.emit(z,s)
		if points[s] >= QUOTA:
			conclude(g,s,"夺得四枚旗印")
			return
	# Retry after later turns if the entire board was occupied.
	while marks.size() < POST.size():
		var z = next_post(g)
		if z < 0:
			break
		marks.append(z)


# A round closes only when both players have finished, regardless of initiative.
func finish(g):
	if g.winner >= 0:
		return
	var s = g.side
	var n = g.round_number()
	match rule:
		"flags":
			finish_flags(g)
		"riddle":
			conclude(g,1,"本次行动已结束")
		"guard":
			if s == 0:
				bridge_held = guard_ready(g)
			elif bridge_held and guard_ready(g):
				points[0] += 1
				if points[0]>=3:
					conclude(g,0,"全员过桥")
		"muster":
			if s == 0 and marks.all(func(z):return runner(g,z)):
				conclude(g,0,"两哨回鼓")
		"gale":
			if s == 0 and n%2 == 0:
				var hero = g.heroes[0]
				var wall = g.units.get(hero.z-1)
				g.hit(hero.z,1,false,"山风")
				if g.winner < 0 and wall and wall.s == 0 and wall.k == 11:
					if wind_row != int(hero.z/9):
						points[0] = mini(2,points[0]+1)
						wind_row = int(hero.z/9)
					g.hit(wall.z,8,false,"山风")
					g.hit(g.heroes[1].z,2,false,"回风")
				elif g.winner < 0:
					g.push(hero, hero.z + 1)
		"beacon":
			if s == 0 and g.players[0].energy >= 2 and can_light(g):
				points[0] += 1
				if points[0] == LIGHTS.size():
					conclude(g,0,"航灯齐明")
				else:
					marks = [LIGHTS[points[0]]]
	observe(g)
	if limit > 0 and n >= limit and s != g.first_side:
		conclude(g,1,"错过期限")


func label(g):
	match rule:
		"guard": return "盾兵结阵 %d/3" % points[0]
		"muster": return "远哨鼓印 %d/2" % marks.filter(func(z):return runner(g,z)).size()
		"escort": return ("粮车到北哨" if marks[0]==31 else "粮车到东岸")+" 消印%d/2" % points[0]
		"breach": return ("已付血契" if g.side==0 and g.paid else "先付血契")+" · 门廊 %d/2" % (2-targets.size())
		"gale":
			if points[0]==1 and wind_row==int(g.heroes[0].z/9):
				return "换行回风 · 塔%d/2" % (2-targets.size())
			return "回风%d/2 塔%d/2" % [points[0],2-targets.size()]
		"beacon": return "留2能量 · 灯%d/3" % points[0]
		"mirror":
			if first_mirror < 0: return "一人一影 0/2"
			if g.turn == mirror_turn: return "下次行动换镜"
			return "实身到下镜" if first_mirror==0 else "实身到上镜"
		"return": return "一魂取麦壳" if marks[0] == 41 else "两魂回渡口"
		"flags": return "旗印   我方 %d   对方 %d" % points
		"riddle":
			if targets: return "先破金圈守军 · 余 %d" % targets.size()
			if marks and not holds(g,marks[0],0): return "封住残影再击败铃"
			return "本次行动内制胜   ·   提示"
	return ""


func markers(g):
	var out = marks.duplicate()
	for u in g.units.values():
		if u.id in targets:
			out.append(u.z)
	return out


# The acting side uses its observed board. No hidden occupant or deck is queried.
func score(g, cmd):
	var kind = cmd[0]
	if kind == "hit" and cmd[2] in g.units:
		var victim = g.units[cmd[2]]
		if victim.id in targets and rule != "breach":
			return 72
		if rule == "flags" and cmd[2] in marks:
			return 95 if cmd[2] in guards else 55
	if rule != "flags":
		return expedition_score(g,cmd)
	if kind not in ["walk","card","travel","step"]:
		return 0
	var z = cmd[2]
	if kind == "card":
		var k = g.players[g.side].hand[cmd[1]]
		if k not in g.DB.ARMY:
			return 0
		return 104 if z in marks else 0
	if cmd[1] not in g.units or g.units[cmd[1]].phantom:
		return 0
	var a = cmd[1]
	if a in marks:
		return -220 if a in guards else -135
	if z in marks:
		return 120
	var gain = 0
	for point in marks:
		if point not in g.units:
			gain = maxi(gain, g.dist(a,point)-g.dist(z,point))
	return gain * 14


func expedition_score(g, cmd):
	var kind = cmd[0]
	var z = cmd[2]
	var mover = g.units.get(cmd[1]) if kind in ["walk","travel","step"] else null
	var card = g.players[g.side].hand[cmd[1]] if kind=="card" else -1
	var victim = g.units.get(z) if kind in ["hit","skill","card"] else null
	if g.side == 1:
		if rule in ["guard","escort"] and targets:
			var target = present(g,targets[0])
			if target and mover:
				return 12*(g.dist(mover.z,target.z)-g.dist(z,target.z))
			if target and z==target.z:
				return 65
		if victim and victim.s == 0:
			if rule=="return" and victim.phantom: return 48
			if rule=="gale" and victim.k in [11,32,51]: return 36
			if rule=="breach" and victim.k in [61,63,123]: return 30
			if z in marks: return 54
		if mover and rule in ["muster","mirror"]:
			if mover.z in marks: return -105
			if z in marks: return 60
		if rule=="beacon" and mover and mover.k in g.MACHINES:
			return 22*(g.dist(mover.z,marks[0])-g.dist(z,marks[0]))
		return 0

	# Automated runs have the same deadlines, movement costs and failure rules.
	if rule=="guard" and targets:
		if kind=="hit" and z==marks[0] and g.units[cmd[1]].id!=targets[0]: return 170
		if mover and mover.id==targets[0]:
			return 240 if z==marks[0] else -170
		if z==marks[0] and (mover or card in g.DB.ARMY or card in g.DB.BUILDINGS): return -200
		if kind=="skill" and victim and victim.id in targets: return 120
		if mover and g.dist(mover.z,marks[0])==1: return -60
	if rule=="breach":
		if (kind=="skill" or (kind=="card" and cmd.size()>3 and cmd[3])) and not g.paid:
			return 200
		if victim and victim.id in targets:
			return 135 if g.paid else -190
	if rule=="beacon" and kind in ["card","skill"]:
		var energy = g.players[0].energy
		var cost = g.H.COST if kind=="skill" else g.C[card].c
		if energy>=2 and energy-cost<2 and card != g.DB.CRYSTAL:
			return -260
	if rule=="muster":
		# Use damage boosts before the only available strike on a drum.
		if kind=="hit" and z in marks:return 180
		if (kind=="skill" or card==65) and victim and marks.any(func(n):return n in g.strikes(victim)):
			return 290
		if mover and mover.k==12 and marks.all(func(n):return g.dist(z,n)>=3):
			var gain=0
			for n in marks:
				if g.dist(mover.z,n)<3:gain+=125
				elif not runner(g,n):gain+=20*(g.dist(mover.z,n)-g.dist(z,n))
			return gain
		if mover and mover.k in g.DB.TRIBES["兽人"] and mover.z not in marks:
			if z in marks:return 300
			for n in marks:
				if n in g.units and g.units[n].s==1 and g.dist(z,n)<=g.weapon(mover).r and g.dist(mover.z,n)>g.weapon(mover).r:
					return 125 if g.dist(mover.z,z)<mover.ap else 50
		if card in g.DB.TRIBES["兽人"] and z not in marks:
			var distance=9
			for n in marks:
				if not runner(g,n):distance=mini(distance,g.dist(n,z))
			return maxi(0,5-distance)*15
	if rule=="gale" and mover:
		if mover.k==32 and targets.any(func(id):
			var tower=present(g,id)
			return tower and g.dist(mover.z,tower.z)>=2 and g.dist(mover.z,tower.z)<=4):
			return -140
		if mover.k==12 and points[0]==1 and wind_row==int(mover.z/9):
			if int(z/9)!=wind_row and g.free_cell(z-1): return 190
		if mover.k==12 and mover.z%9==1 and z%9>1:
			return 95
	if rule=="gale" and g.round_number()%2==0:
		if z==g.heroes[0].z-1 and (kind=="skill" or card==11):
			return 180
		if mover and mover.k==12: return -175
	if rule=="mirror":
		var desired=marks[1-first_mirror] if first_mirror>=0 else -1
		if kind=="hit" and z in marks:return 260
		if kind=="skill" and z in marks and g.heroes[0].z in marks:
			return 1200 if desired<0 or z==desired else -350
		if mover and mover.z in marks and z in marks and mover.k in [76,153]:
			return 980 if desired<0 or z==desired else -190
		if first_mirror>=0 and g.turn==mirror_turn and kind in ["return","skill"]:return -350
		if card in g.DB.ARMY and z in marks:return -190 if card not in [76,153] else 220
		if mover and mover.k==12 and z in marks and mover.z not in marks:return 410
		if kind=="skill" and z in marks and g.heroes[0].z not in marks:return 302
	if rule in ["muster","mirror","beacon"]:
		var tribe = "兽人" if rule=="muster" else "龙裔"
		if z in marks and card in g.DB.ARMY:
			return 195 if card in g.DB.TRIBES[tribe] else -120
		if z in marks and card in g.DB.BUILDINGS:
			return -145
		if mover and not mover.phantom:
			if rule=="mirror" and mover.k!=12: return -70 if z in marks else 0
			if rule!="mirror" and mover.k not in g.DB.TRIBES[tribe]:
				if rule=="muster" and mover.k==12:
					return -120 if marks.any(func(a):return g.dist(a,z)<3) else 0
				return -95 if z in marks else 0
			if mover.z in marks: return -190
			if z in marks: return 195
			var seek = 0
			for n in marks:
				if n not in g.units or g.units[n].s==1:
					seek = maxi(seek,g.dist(mover.z,n)-g.dist(z,n))
			return 38*seek
	if rule in ["escort","return"] and (rule=="return" or targets):
		var transport = g.heroes[0] if rule=="return" else present(g,targets[0])
		if transport == null: return 0
		var goal = marks[0]
		if rule=="return":
			if card in [117,119]:
				var near = int(card==119 and g.dist(z,goal)==1)
				for n in cmd[4]:
					if g.dist(n,goal)==1: near+=1
				if z==goal or goal in cmd[4] or near==0: return -320
				return 260*near if g.dist(transport.z,goal)<=1 else -260
			if mover and mover.phantom:
				if g.dist(mover.z,goal)==1: return -220
				if g.dist(z,goal)==1: return 160
		if mover == transport or (card==22 and transport.k==12):
			var gain = g.dist(transport.z,goal)-g.dist(z,goal)
			return 410 if z==goal else 108*gain
		if kind in ["skill","hit"] and z==goal:
			return 140
		if z == goal and (mover or card in g.DB.BUILDINGS or card in g.DB.ARMY):
			return -140
		if z>transport.z and z>=37 and z<=43 and transport.z<goal:
			if card in g.DB.ARMY or card in g.DB.BUILDINGS or mover:
				return -65
	return 0
