extends RefCounted
## Each lesson starts on its own standard board. Only ordinary, successful
## battle commands advance the exercise, including the opponent's short turn.
const LESSONS = [
	{
		"name":"部署援军", "round":1, "hand":[137], "units":[],
		"steps":[
			["card",0,39,"点一下「执盾扈从」","你指挥蓝方。牌左上角是费用，用 1 点能量把扈从部署在金格。"],
			["end",-1,-1,"点「结束行动」","新兵下轮才能行动。轮到你时会抽一张牌，能量和行动点也会恢复。"]
		],
		"result":"新兵已就绪，能量补到了 2 点"
	},
	{
		"name":"近身攻击", "round":2, "hand":[], "units":[[5,1,39,1]],
		"steps":[
			["walk",37,38,"点蓝方英雄","弓箭手只剩 1 点生命。先走近它，留 1 点行动点攻击。","点蓝格前进","走一格花 1 点行动点。你有 2 点，走完还能攻击。"],
			["hit",38,39,"点蓝方英雄","靠近后就能攻击弓箭手。","点红框里的弓箭手","攻击花 1 点行动点。生命降到 0 的棋子会退场。"]
		],
		"result":"弓箭手已被击败"
	},
	{
		"name":"施放法术", "round":2, "hand":[16], "units":[[5,1,40,2]],
		"steps":[
			["card",0,40,"点一下「寒霜弹」","敌人离你有 3 格。寒霜弹能打到它，消耗 2 点能量，不用走近。"]
		],
		"result":"法术命中，英雄保留了行动点"
	},
	{
		"name":"并肩结阵", "round":2, "hand":[137], "units":[[137,0,39,3],[4,1,41,1]],
		"steps":[
			["card",0,38,"再部署一名扈从","把新兵放在老兵旁边。执盾扈从紧邻友军时，射程从 1 格变成 2 格。"],
			["hit",39,41,"点前排的扈从","新兵还不能动，但前排的扈从已经能打到盾兵了。","隔一格攻击盾兵","两名扈从站在一起，前排不用移动就能击败盾兵。"]
		],
		"result":"结阵生效，守军已被击败"
	},
	{
		"name":"冲锋决胜", "round":4, "hand":[6], "units":[],
		"steps":[
			["card",0,39,"打出「疾风骑士」","红方英雄只剩 3 点生命。骑士有冲锋，部署后马上就能行动。"],
			["walk",39,42,"点疾风骑士","骑士有 4 点行动点。向前走 3 格，留最后 1 点攻击。","冲到红方英雄身边","点蓝格走 3 格。骑士还会剩下 1 点行动点。"],
			["hit",42,43,"点疾风骑士","还剩 1 点行动点，可以攻击了。","击败红方英雄","骑士能造成 3 点伤害。点红框里的英雄，赢下最后一关。"]
		]
	}
]

var level = 0
var step = 0
var cleared_at = -1.


func start(m):
	m.start(20,-1,false,0,self)


func page():
	return LESSONS[level]


func current():
	return page().steps[step] if step < page().steps.size() else []


func actor():
	var action = current()
	return action[1] if not action.is_empty() and action[0] in ["walk","hit"] else -1


func install(g):
	step = 0
	cleared_at = -1.
	var scene = page()
	var p = g.players[0]
	p.pile.append_array(p.hand)
	p.hand = scene.hand.duplicate()
	for k in p.hand:
		p.pile.erase(k)
	p.round = scene.round
	p.energy = scene.round
	p.cap = p.energy
	g.players[1].round = p.round-1
	g.turn = p.round*2-1
	g.last = g.action_label()
	g.heroes[0].ap = g.action_cap(g.heroes[0])
	if level == LESSONS.size()-1:
		g.heroes[1].hp = 3
	for spec in scene.units:
		var u = g.spawn(spec[0],spec[1],spec[2])
		u.hp = spec[3]
		u.birth = g.turn-1
		u.ap = g.action_cap(u) if u.s == 0 else 0


func allows(kind, source, target):
	var action = current()
	return not action.is_empty() and action[0] == kind and action[1] == source and action[2] == target


func focus(m):
	# Keep only legal destinations for the current objective, including drag input.
	for z in m.focus_path.keys():
		if not allows("walk",m.focused,z):
			m.focus_path.erase(z)
	m.approaches.clear()
	m.marks = m.marks.filter(func(z): return allows("hit",m.focused,z))


func cue(m):
	var action = current()
	if action.is_empty():
		return []
	match action[0]:
		"card": return [action[3],action[4],m.hud.card_rect(action[1])]
		"end": return [action[3],action[4],m.hud.NEXT_RECT]
	if m.focused == action[1]:
		return [action[5],action[6],m.board_c[action[2]]]
	return [action[3],action[4],m.board_c[action[1]]]


func opponent(m):
	if m.g.heroes[1].z == 43 and 42 in m.g.routes(m.g.heroes[1]):
		m.command("walk",43,42)
	else:
		m.command("end")


func advance(m):
	if not current().is_empty() or level == LESSONS.size()-1:
		return
	if cleared_at < 0.:
		cleared_at = m.tick
		m.sound.fx("tap")
	elif m.tick-cleared_at >= 1.45:
		level += 1
		start(m)


func draw(h):
	var m = h.m
	if cleared_at >= 0.:
		h.ThemeKit.badge(h,Rect2(470,116,660,64),"第 %d 关通过   ·   "%(level+1)+page().result,h.ThemeKit.TEAL,23)
	else:
		var caption = "第 %d / %d 关    %s" % [level+1,LESSONS.size(),page().name]
		h.ThemeKit.badge(h,Rect2(611,89,378,50),caption,h.GOLD,22)
