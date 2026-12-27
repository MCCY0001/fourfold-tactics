extends RefCounted
## Owns a single match. No file, scene, UI, RNG or references to live units.
## Count finished actions, not UI frames. Simulations copy their own counters.
const Campaign = preload("res://data/campaign.gd")
const POST = [31,49]
const SIGNALS = [29,51]
const LIGHTS = [29,39,31]
const QUOTA = 4
var rule = ""
var targets = []
var marks = []
var points = [0,0]
var result = ""
var limit = 0


func copy():
	var n = get_script().new()
	n.rule = rule
	n.targets = targets.duplicate()
	n.marks = marks.duplicate()
	n.points = points.duplicate()
	n.result = result
	n.limit = limit
	return n


func prepare(g, mode, index):
	if mode == Campaign.FLAGS:
		rule = "flags"
		marks = POST.duplicate()
	elif mode == Campaign.PUZZLE:
		rule = "riddle"
		fragment(g, Campaign.RIDDLES[index])
	elif mode == Campaign.STORY:
		rule = Campaign.PAGES[index].rule
		match rule:
			"guard":
				var guard = g.spawn(4, 0, 39)
				guard.armor = 2
				targets = [guard.id]
				limit = 4
			"muster":
				marks = SIGNALS.duplicate()
				limit = 6
			"escort":
				var cart = g.spawn(91, 0, 38)
				cart.armor = 6
				targets = [cart.id]
				marks = [42]
				limit = 6
			"breach":
				for z in POST:
					targets.append(g.spawn(126, 1, z).id)
				g.spawn(94,1,32)
				limit = 6
			"beacon":
				marks = [LIGHTS[0]]
				limit = 6
			"mirror":
				marks = POST.duplicate()
				limit = 6
			"return":
				marks = [41]
				limit = 8
		# A direct simulation may already have dealt the first hand.
		if not g.drafting and g.side == 0:
			for u in g.units.values():
				if u.id in targets and u.s == 0:
					u.ap = g.action_cap(u)


func fragment(g, page):
	# Mid-turn reconstruction: no shuffled extra card, no initiative reroll.
	if g.drafting:
		g.begin_play()
	var b = page.board
	for u in g.heroes:
		g.units.erase(u.z)
	for s in 2:
		var hero = g.heroes[s]
		hero.z = b[s]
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
	g.skill_access[0] = page.skill
	for item in page.units:
		var u = g.spawn(item[0], item[1], item[2])
		u.ap = item[3]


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


# Inspect only the board after a complete action (including traps and recoil).
func observe(g):
	if g.winner >= 0 or not g.pending_magic.is_empty() or g.drafting:
		return
	match rule:
		"guard", "escort":
			# Only on_destroyed retires an id. An observer may temporarily
			# have no cell for a living unit concealed in grass.
			if targets.is_empty():
				conclude(g,1,"盾兵倒下" if rule == "guard" else "粮车损毁")
				return
			var u = present(g,targets[0])
			if rule == "escort" and u and u.z == marks[0]:
				conclude(g, 0, "粮车抵达")
		"muster":
			for z in marks.duplicate():
				if holds(g,z,0):
					marks.erase(z)
			if marks.is_empty():
				conclude(g,0,"两哨回鼓")
		"breach":
			if targets.is_empty():
				conclude(g,0,"城门大开")
		"mirror":
			points[0] = int(marks.any(func(z):return holds(g,z,0)))
			points[1] = int(marks.any(func(z):return g.in_shadow(z,0)))
			if points[0]+points[1] == 2:
				conclude(g,0,"双镜同明")
		"return":
			if g.heroes[0].z == marks[0]:
				if marks[0] == 41:
					marks = [37]
				else:
					conclude(g,0,"末船归岸")


# A round closes only when both players have finished, regardless of initiative.
func finish(g):
	if g.winner >= 0:
		return
	var s = g.side
	var n = g.round_number()
	match rule:
		"flags":
			for z in marks:
				if holds(g,z,s):
					points[s] += 1
			if points[s] >= QUOTA:
				conclude(g,s,"夺得四枚旗印")
		"riddle":
			conclude(g,1,"本次行动已结束")
		"gale":
			if s == 0 and n%2 == 0:
				var hero = g.heroes[0]
				var wall = g.units.get(hero.z-1)
				g.hit(hero.z,1,false,"山风")
				if g.winner < 0 and wall and wall.s == 0 and wall.k == 11:
					g.hit(g.heroes[1].z,2,false,"回风")
				g.push(hero, hero.z + 1)
		"beacon":
			if s == 0 and g.players[0].energy >= 2 and holds(g,marks[0],0):
				points[0] += 1
				if points[0] == LIGHTS.size():
					conclude(g,0,"航灯齐明")
				else:
					marks = [LIGHTS[points[0]]]
	observe(g)
	if limit > 0 and n >= limit and s != g.first_side:
		if rule == "guard":
			conclude(g,0,"全员过桥")
		else:
			conclude(g,1,"错过期限")


func label(g):
	match rule:
		"guard": return "守住盾兵   %d / 4 轮" % (4 if result == "全员过桥" else g.round_number() - 1)
		"muster": return "找回哨兵   %d / 2" % (2 - marks.size())
		"escort": return "粮车抵达金格"
		"breach": return "拆毁门廊   %d / 2" % (2 - targets.size())
		"gale": return "本轮风向左  ·  贴墙回风" if g.round_number()%2==0 else "下轮起风  ·  身后筑墙"
		"beacon": return "占灯留 2 能量  %d/3" % points[0]
		"mirror": return "一人一影  %d / 2" % (points[0]+points[1])
		"return": return "夜纱取麦穗" if marks[0] == 41 else "夜纱回左岸"
		"flags": return "旗印   我方 %d   对方 %d" % points
		"riddle": return "本次行动内制胜   ·   提示"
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
		if victim.id in targets:
			return 72
		if rule == "flags" and cmd[2] in marks:
			return 55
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
		return -135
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
	if g.side == 1:
		# Guard the route, but never target an unseen escort.
		if rule in ["guard","escort"] and mover and targets:
			var target = present(g,targets[0])
			if target:
				return 9*(g.dist(mover.z,target.z)-g.dist(z,target.z))
		return 0
	if rule=="beacon" and kind in ["card","skill"] and points[0]<3:
		var energy = g.players[0].energy
		var cost = g.H.COST if kind=="skill" else g.C[card].c
		if energy>=2 and energy-cost<2 and card != g.DB.CRYSTAL:
			return -260
	if rule=="gale" and g.round_number()%2==0 and g.heroes[0].z%9>1:
		if z==g.heroes[0].z-1 and (kind=="skill" or card==11):
			return 96
	if rule=="mirror":
		if kind=="skill" and z in marks and g.heroes[0].z in marks:
			return 1200
		if card in g.DB.ARMY and z in marks: return -40
	if rule in ["muster","mirror","beacon"]:
		if z in marks and card in g.DB.ARMY:
			return 195
		if z in marks and card in g.DB.BUILDINGS:
			return -145
		if mover and not mover.phantom:
			if rule in ["mirror","beacon"] and mover.z in marks:
				return -190
			if z in marks:
				return 195
			var seek = 0
			for n in marks:
				if n not in g.units:
					seek = maxi(seek,g.dist(mover.z,n)-g.dist(z,n))
			return 21*seek
	if rule in ["escort","return"]:
		var transport = g.heroes[0] if rule=="return" else present(g,targets[0])
		if transport == null: return 0
		var goal = marks[0]
		if mover == transport or (card==22 and transport.k==12):
			var gain = g.dist(transport.z,goal)-g.dist(z,goal)
			return 410 if z==goal else 108*gain
		if kind in ["skill","hit"] and z==goal:
			return 140
		if z == goal and (mover or card in g.DB.BUILDINGS or card in g.DB.ARMY):
			return -140
		if z%9>transport.z%9 and z>=37 and z<=43 and transport.z<goal:
			if card in g.DB.ARMY or card in g.DB.BUILDINGS or mover:
				return -65
	return 0
