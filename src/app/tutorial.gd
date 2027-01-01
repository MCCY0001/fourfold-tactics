extends RefCounted
## Each row is one ordinary battle command. Cards use database IDs, not
## shifting hand indices. "end" changes sides in both the script and Battle.
# Blue rows include a hint and optionally a second hint for target selection.
# A final dictionary attaches a single callout to this step. Put feedback
# on the next row so it appears only after the previous action resolves.
const DB = preload("res://data/cards.gd")
const A4 = 37
const B4 = 38
const C4 = 39
const D4 = 40
const E4 = 41
const F4 = 42
const G4 = 43
const C3 = 30
const D3 = 31
const E3 = 32
const F3 = 33
const B5 = 47
const C5 = 48
const D5 = 49
const E5 = 50
const F5 = 51
const G5 = 52
const END = ["end",-1,-1]
const LESSONS = [
	{
		"name":"守住路口","topic":"部署与行动","art":137,
		"goal":"带扈从守住路口，让新来的弓箭手击败敌人。",
		"result":"移动和攻击花行动点，部署援军花能量。",
		"round":1,"heroes":[A4,G4],"hand":[137],"draw":[5,4],
		"units":[[5,1,F4,3]],
		"steps":[
			["card",137,C4,"你是蓝方莱昂。双方英雄各 30 点生命。实战中，敌方英雄生命归零就赢。","这关只需击退弓手。牌左上角是费用，花 1 点能量派扈从。"],
			["walk",A4,B4,"新兵下轮才能动。能量用完了，莱昂还能走。","每移动 1 格消耗 1 点行动点。莱昂现在能走一格。"],
			["end",-1,-1,"双方轮流行动。看看红方弓手能射多远。"],
			["walk",F4,E4],["hit",E4,B4],END,
			["walk",C4,D4,"莱昂中了箭，生命还剩 28。新一轮抽 1 张牌，行动点恢复。","扈从有 2 点行动点。走一格，留 1 点攻击。"],
			["hit",D4,E4,"攻击消耗 1 点行动点。扈从能让敌人失去 1 点生命。"],
			["walk",B4,C4,"援军要部署在英雄附近。让莱昂跟上。"],
			["card",5,D3,"这轮能量上限升到 2，能量已补满。正好能出弓箭手。","走路不耗能量。把新弓手放在扈从旁。"],
			["end",-1,-1,"下轮弓手就能射击。留意敌人射完往哪走。"],
			["hit",E4,D4],["walk",E4,E3],END,
			["hit",D3,E3,"敌人只剩 2 点生命。弓手一箭就能击败他！"]
		]
	},
	{
		"name":"并肩迎敌","topic":"结阵与射程","art":5,
		"goal":"两次调整阵型，让扈从和弓箭手合力击退两名射手。",
		"result":"扈从与友军上下或左右相邻，射程增至 2 格。",
		"round":2,"heroes":[A4,G4],"hand":[137],"draw":[4],
		"units":[[137,0,C4,3],[5,0,B5,3],[5,1,E4,3],[5,1,E3,3]],
		"steps":[
			["card",137,B4,"在扈从身后增援。两人紧挨着，就能结阵。",{"at":C4,"text":"当前射程 1 格"}],
			["hit",C4,E4,"扈从现在能打到 2 格外的弓手了。",{"at":C4,"text":"结阵 · 射程 +1"}],
			["walk",B5,C5,"弓手再往前走一格，就能射到敌人。",{"at":B5,"text":"弓手 · 射程 3 格"}],
			["hit",C5,E4,"敌人剩 2 点生命，补一箭。"],
			["end",-1,-1,"留意另一名弓手瞄准谁。"],
			["hit",E3,C4],END,
			["walk",C4,D4,"让前排往前走，看看离开队友后射程怎么变。"],
			["walk",B4,C4,"斜着站不算结阵。让后排跟上。",{"at":D4,"text":"脱离结阵 · 射程 1 格"}],
			["hit",D4,E3,"两人又站到了一起。攻击远处的射手。",{"at":D4,"text":"重新结阵 · 射程 2 格"}],
			["walk",C5,D5,"弓手跟上，把距离缩到 3 格。"],
			["hit",D5,E3,"补一箭，击败第二名射手。"]
		]
	},
	{
		"name":"救下前线","topic":"技能与法术","art":4,
		"goal":"保住只剩 2 点生命的盾兵，让他亲手击败对面的盾兵。",
		"result":"治疗保住了前排，寒霜弹让敌方盾兵错过一次进攻。",
		"round":4,"heroes":[B4,G4],"hand":[16],"draw":[137],
		"units":[[5,0,C4,3],[4,0,D4,2],[4,1,E4,6],[5,1,F4,3]],
		"steps":[
			["skill",-1,D4,"盾兵只剩 2 点生命。花 2 点能量救他。",{"at":"skill","text":"英雄技能","aim":"治疗 · 生命 +4"}],
			["card",16,E4,"技能和手牌共用能量。用剩下的 2 点施放寒霜弹。",{"at":"energy","text":"法术 · 消耗能量"}],
			["hit",D4,E4,"敌方盾兵下轮动不了。让刚救下的盾兵反击。",{"at":E4,"text":"迟缓 · 行动点 −2"}],
			["hit",C4,F4,"越过前排，射击敌方弓手。"],
			["end",-1,-1,"迟缓耗尽敌方盾兵的行动点。这轮他无法攻击。"],
			["hit",F4,D4],END,
			["hit",C4,F4,"盾兵扛住了！先击败弓手。"],
			["hit",D4,E4,"让救下的盾兵完成反击！"]
		]
	},
	{
		"name":"打开突破口","topic":"顺序与冲锋","art":6,
		"goal":"先清空中路，再派骑士冲过防线，击败后排射手。",
		"result":"射完还能移动。让开中路，骑士就能冲锋。",
		"round":3,"heroes":[A4,G5],"hand":[5,6],"draw":[137],
		"units":[[5,0,C4,3],[4,1,F4,6],[5,1,G4,3]],
		"steps":[
			["walk",C4,D4,"弓手前进一格，腾出部署位置。"],
			["hit",D4,F4,"先射盾兵。他还会剩 4 点生命。"],
			["card",5,C4,"再派一名弓手，下轮一起攻破防线。"],
			["end",-1,-1,"下轮有 4 点能量，够派骑士了。"],
			["hit",G4,D4],END,
			["hit",C4,F4,"后排先射击，留 1 点行动点让路。",{"at":C4,"text":"先射击，后移动"}],
			["walk",C4,B4,"后退一格，给骑士腾出位置。",{"at":C4,"text":"还可以走 1 格"}],
			["walk",D4,D3,"前排向上走，仍能射到盾兵。",{"at":D4,"text":"让出中路"}],
			["hit",D3,F4,"再射一箭，清掉盾兵。"],
			["card",6,C4,"骑士有冲锋，登场就能行动。"],
			["walk",C4,F4,"冲过 3 格，留 1 点行动点攻击。",{"at":C4,"text":"冲锋 · 立即行动"}],
			["hit",F4,G4,"一击打出 3 点伤害，拿下后排！"]
		]
	},
	{
		"name":"初战告捷","topic":"完整对战","art":143,
		"goal":"从换牌开始，带领莱昂的王都军团击败格隆。",
		"result":"弓手射击、重骑进攻、骑士冲锋，刚好打出 8 点伤害。",
		"steps":[
			# Opening and first contact
			["card",137,C4,"双方满血。先派扈从占住中路。"],
			["walk",A4,B4,"莱昂靠近扈从，结阵后射程变为 2 格。"],
			["end",-1,-1,"格隆后手，能用幸运水晶多得 1 点能量。"],
			["walk",G4,F4],["card",DB.CRYSTAL,F4,{"at":F4,"text":"幸运水晶 · 能量 +1"}],["card",5,E4],END,
			["card",5,C3,"派弓手到侧翼，下轮支援。"],
			["hit",C4,E4,"利用结阵，打击 2 格外的弓手。"],
			["end",-1,-1,"留意红方弓手和格隆的站位。"],
			["hit",E4,C4],["card",5,F3],END,
			# Turn 3
			["card",15,E4,"爆裂弹击败弓手，还能溅射格隆。"],
			["walk",C3,D3,"前进一步，让格隆进入射程。",{"at":F4,"text":"溅射 · 生命 −1"}],
			["hit",D3,F4,"瞄准格隆。他的生命归零就赢。"],
			["walk",C4,D4,"扈从跟上，站到弓手下方。"],
			["hit",D4,F4,"和弓手结阵，隔一格攻击格隆。"],
			["walk",B4,C4,"莱昂跟上，方便下轮施法。"],
			["end",-1,-1,"格隆要拔剑了。留意我方弓手的生命。"],
			["card",0,F4],["walk",F4,E4],["hit",E4,D4],["hit",F3,D3],END,
			# Turn 4
			["skill",-1,D3,"弓手只剩 1 点生命。把他治到满血。"],
			["card",16,E4,"让格隆迟缓。他下次行动只剩 1 点行动点。"],
			["hit",D3,E4,"让刚救下的弓手射击格隆。"],
			["walk",C4,D4,"莱昂接替扈从，顶住前排。"],
			["hit",D4,E4,"莱昂空手也能打出 1 点伤害。"],
			["end",-1,-1,"格隆还能挥剑一次，留意莱昂的生命。"],
			["skill",-1,E4],["hit",E4,D4],["hit",F3,D3],["card",4,F5],END,
			# Turn 5
			["hit",D3,E4,"让人类弓手先出手，帮重骑获得圣盾。"],
			["card",143,D5,"派逐日重骑上阵，立即冲锋。"],
			["walk",D5,E5,"移到格隆下方，触发圣盾。"],
			["hit",E5,E4,"从下方攻击格隆。",{"at":E5,"text":"圣盾 · 抵挡一次伤害"}],
			["hit",D4,E4,"莱昂补一击，格隆就剩半血。"],
			["end",-1,-1,"看看圣盾如何挡下盾兵的反击。"],
			["hit",F3,D3],["hit",F5,E5],["hit",E4,D4],["card",15,D4],["card",4,E3],END,
			# Turn 6
			["card",5,B4,"后方部署弓手，下轮正好能射到格隆。"],
			["card",6,F4,"在格隆身后部署骑士，形成夹击。"],
			["hit",D4,E4,"格隆剩 15 点生命。莱昂先攻。"],
			["hit",E5,E4,"重骑从下方再打 3 点。"],
			["hit",F4,E4,"骑士立即攻击，三人合计打出 7 点。"],
			["end",-1,-1,"撑过反击，下轮弓手就能出手。"],
			["hit",E4,F4],["skill",-1,F3],["hit",F3,D4],["card",16,D4],
			["walk",E3,D3],["hit",D3,D4],["hit",F5,E5],END,
			# Turn 7
			["hit",B4,E4,"格隆还剩 8 点生命。先射掉 2 点。",{"at":"foe","text":"这轮能打出 8 点"}],
			["hit",E5,E4,"重骑再打 3 点，格隆还剩 3 点。"],
			["card",6,F4,"在格隆身旁再派一名冲锋骑士。"],
			["hit",F4,E4,"骑士的伤害刚好够击败格隆。",{"at":"foe","text":"最后一击 · 3 点"}]
		]
	}
]
const FINAL = 4
const ALL = (1 << (FINAL+1))-1
const SWAP = 2
const OPPONENT_RATE = .60

var level = 0
var step = 0
var cleared_at = -1.
var graduated = false
var battle


static func recommended(mask):
	for i in LESSONS.size():
		if (mask & (1 << i)) == 0:
			return i
	return -1


static func count(mask):
	var total = 0
	for i in LESSONS.size():
		total += (mask >> i) & 1
	return total


func start(m, index):
	level = index
	m.start(13,-1,level == FINAL,0,self)


func page():
	return LESSONS[level]


# Keep all 20 cards. The engine draws from the back, replaces the marked
# opening card, and inserts it back into the undrawn part of the deck.
static func arrange(player, opening, draws):
	player.pile.append_array(player.hand)
	player.hand.clear()
	for k in opening + draws:
		assert(k in player.pile)
		player.pile.erase(k)
	player.hand.assign(opening)
	for i in range(draws.size()-1,-1,-1):
		player.pile.append(draws[i])


func install(g):
	battle = g
	step = 0
	cleared_at = -1.
	graduated = false
	if level == FINAL:
		arrange(g.players[0],[137,5,144],[16,15,143,5,6,6,4])
		arrange(g.players[1],[5,5,0,4],[15,4,16,0,8])
		g.rng.seed = 0 # Reinsert the expensive card at the bottom.
		return
	var scene = page()
	for side in 2:
		var hero = g.heroes[side]
		g.units.erase(hero.z)
		hero.z = scene.heroes[side]
		g.units[hero.z] = hero
		var p = g.players[side]
		p.round = scene.round-side
		p.energy = p.round
		p.cap = p.round
		p.hand = scene.hand.duplicate() if side==0 else []
		p.pile = scene.draw.duplicate() if side==0 else [4,5,4]
		p.pile.reverse()
		hero.ap = g.action_cap(hero)
	g.turn = scene.round*2-1
	g.last = g.action_label()
	for spec in scene.units:
		var u = g.spawn(spec[0],spec[1],spec[2])
		u.hp = spec[3]
		u.birth = g.turn-1
		u.ap = g.action_cap(u)


func current():
	if step >= page().steps.size(): return []
	var cmd = page().steps[step]
	if cmd[0] != "card": return cmd
	var slot = battle.players[battle.side].hand.find(cmd[1])
	return ["card",slot,cmd[2]]


func actor():
	var action = current()
	return action[1] if not action.is_empty() and action[0] in ["walk","hit"] else -1


func callout():
	if step >= page().steps.size(): return {}
	var item = page().steps[step].back()
	return item if item is Dictionary else {}


func allows(kind, source, target):
	var action = current()
	return not action.is_empty() and action[0] == kind and action[1] == source and action[2] == target


func focus(m):
	for z in m.focus_path.keys():
		if not allows("walk",m.focused,z):
			m.focus_path.erase(z)
	m.approaches.clear()
	m.marks = m.marks.filter(func(z): return allows("hit",m.focused,z))


func cue(m):
	var action = current()
	if action.is_empty() or battle.side != 0: return []
	var row = page().steps[step]
	var selected = m.chosen >= 0 or (m.focused >= 0 and m.focused == actor())
	var tip = row[4] if selected and row.size()>4 and row[4] is String else row[3]
	var target = m.board_c[action[2]] if action[2]>=0 else Vector2.ZERO
	match action[0]:
		"card":
			if m.chosen >= 0:
				var army = row[1] in DB.ARMY
				return ["点金格部署" if army else "点目标施法",tip,target]
			return ["点「%s」"%DB.CARDS[row[1]].n,tip,m.hud.card_rect(action[1])]
		"skill":
			if m.casting == "skill": return ["点受伤的友军",tip,target]
			return ["点「王旗赐福」",tip,m.feedback.ResourceArt.SKILL_RECT]
		"end": return ["点「结束行动」",tip,m.hud.NEXT_RECT]
	if m.focused == action[1]:
		return ["点蓝格移动" if action[0]=="walk" else "点红框攻击",tip,target]
	var u = battle.units[action[1]]
	return ["点莱昂" if u.k==12 else "点"+DB.CARDS[u.k].n,tip,m.board_c[action[1]]]


# Preview the same hand price and route that the battle will charge.
func spending(m):
	var action = current()
	var energy = battle.players[0].energy
	if m.chosen >= 0:
		return "能量    %d → %d" % [energy,energy-battle.hand_cost(0,m.chosen)]
	if m.casting == "skill":
		return "能量    %d → %d" % [energy,energy-battle.H.COST]
	if m.focused >= 0 and m.focused == actor():
		var ap = battle.units[m.focused].ap
		var cost = m.focus_path[action[2]].size() if action[0]=="walk" else 1
		return "行动点    %d → %d" % [ap,ap-cost]
	return ""


func teaching(kind, source = -1):
	var action = current()
	return not action.is_empty() and action[0] == kind and action[1] == source


func complete(m):
	var p = m.profile
	graduated = p.lesson_mask != ALL and (p.lesson_mask | (1 << level)) == ALL
	p.lesson_mask |= 1 << level
	if p.lesson_mask == ALL:
		p.guide_done = true
		p.guide_enabled = false
	save_progress(m)
	m.hud.buttons.clear()
	m.touch.reset()


func save_progress(m):
	if battle.winner >= 0:
		m.journey.settle(m)
	else:
		m.journey.save_failed = not m.save_options()
		m.journey.settled = not m.journey.save_failed


func advance(m):
	if cleared_at < 0. and current().is_empty() and m.floats.is_empty():
		cleared_at = m.tick
		if level != FINAL: m.sound.fx("clasp")


func following(mask):
	if level < FINAL and (mask & (1 << (level+1))) == 0:
		return level+1
	return recommended(mask)


func result_input(m,e):
	if cleared_at < 0. or not m.hud.buttons.has("learn_more"): return
	var action = ""
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE: action = "learn_list"
		if e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: action = "learn_more"
	elif (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed and e.index==0):
		action = m.hud.button_at(e.position)
	if action == "menu" and not m.journey.save_failed:
		m.lobby()
	elif action == "learn_list":
		m.journey.select_again(m)
	elif action == "learn_more":
		if m.journey.save_failed:
			save_progress(m)
			return
		var next = following(m.profile.lesson_mask)
		if next < 0:
			m.lobby()
			m.hud.go("setup")
		else:
			m.journey.lesson = next
			m.begin_run()
