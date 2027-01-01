extends RefCounted
## Each row is one ordinary battle command. Cards use database IDs, not
## shifting hand indices. "end" changes sides in both the script and Battle.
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
			["card",137,C4,"你指挥蓝方。牌左上角是费用。花 1 点能量部署扈从，挡住敌人。"],
			["walk",A4,B4,"新兵下轮才能动。能量用完了，莱昂还有 1 点行动点，够走一格。"],
			["end",-1,-1,"轮到对方行动了。留意红方弓箭手能射多远。"],
			["walk",F4,E4],["hit",E4,B4],END,
			["walk",C4,D4,"敌箭越过了扈从！新一轮抽到弓箭手，能量也补到了 2 点。先让扈从走一格，留 1 点行动点。"],
			["hit",D4,E4,"用最后 1 点行动点攻击。敌人的生命会从 3 降到 2。"],
			["walk",B4,C4,"士兵只能部署在英雄附近。让莱昂跟上，给援军腾出合适的落点。"],
			["card",5,D3,"移动不花能量。用剩下的 2 点能量部署弓箭手。"],
			["end",-1,-1,"等弓箭手准备好。注意敌人射击后还会移动。"],
			["hit",E4,D4],["walk",E4,E3],END,
			["hit",D3,E3,"扈从守住了路口。弓箭手现在能出手了，一箭打掉最后 2 点生命。"]
		]
	},
	{
		"name":"并肩迎敌","topic":"结阵与射程","art":5,
		"goal":"两次调整阵型，让扈从和弓箭手合力击退两名射手。",
		"result":"友军紧贴扈从的上下左右，扈从就能攻击两格外的敌人。",
		"round":2,"heroes":[A4,G4],"hand":[137],"draw":[4],
		"units":[[137,0,C4,3],[5,0,B5,3],[5,1,E4,3],[5,1,E3,3]],
		"steps":[
			["card",137,B4,"前排扈从只能打一格，够不到射手。在它身后部署另一名扈从。"],
			["hit",C4,E4,"结阵生效！射程从 1 格变成了 2 格。站在原地就能击中红弓。"],
			["walk",B5,C5,"弓箭手能射 3 格。向右走一步，把受伤的射手纳入射程。"],
			["hit",C5,E4,"扈从打了 1 点，再补一箭就能解决第一个敌人。"],
			["end",-1,-1,"留意第二名射手。下一轮要让前排往前压。"],
			["hit",E3,C4],END,
			["walk",C4,D4,"前排只剩 1 点生命。向前走一格，看看离开队友后射程有什么变化。"],
			["walk",B4,C4,"阵型散了，射程变回 1 格。斜着站不算结阵，带后排跟上。"],
			["hit",D4,E3,"重新结阵后，现在正好能打到右上方的射手。"],
			["walk",C5,D5,"让弓箭手也跟上，把距离缩短到 3 格。"],
			["hit",D5,E3,"配合前排，射出最后一箭。"]
		]
	},
	{
		"name":"救下前线","topic":"技能与法术","art":4,
		"goal":"保住只剩 2 点生命的盾兵，让他亲手击败对面的盾兵。",
		"result":"治疗保住了前排，寒霜弹让敌方盾兵错过一次进攻。",
		"round":4,"heroes":[B4,G4],"hand":[16],"draw":[137],
		"units":[[5,0,C4,3],[4,0,D4,2],[4,1,E4,6],[5,1,F4,3]],
		"steps":[
			["skill",-1,D4,"敌人一箭就能击败盾兵。花 2 点能量，用王旗赐福恢复 4 点生命。"],
			["card",16,E4,"技能和手牌共用能量。用最后 2 点攻击红盾，让它下轮少 2 点行动。"],
			["hit",D4,E4,"能量用完了，士兵仍能行动。让盾兵攻击面前的敌人。"],
			["hit",C4,F4,"弓箭手能越过前排。射击敌方弓箭手，削弱它的生命。"],
			["end",-1,-1,"红盾只有 2 点行动，迟缓会让它无法出手。观察我方盾兵的生命。"],
			["hit",F4,D4],END,
			["hit",C4,F4,"盾兵扛住了这一箭，还剩 4 点生命。先解决红方射手。"],
			["hit",D4,E4,"让刚刚救下的盾兵完成反击！"]
		]
	},
	{
		"name":"打开突破口","topic":"顺序与冲锋","art":6,
		"goal":"先清空中路，再派骑士冲过防线，击败后排射手。",
		"result":"射击前后都能移动。为骑士让出道路，留一点行动点攻击。",
		"round":3,"heroes":[A4,G5],"hand":[5,6],"draw":[137],
		"units":[[5,0,C4,3],[4,1,F4,6],[5,1,G4,3]],
		"steps":[
			["walk",C4,D4,"中路被盾兵挡住了。让弓箭手前进一步，腾出部署格。"],
			["hit",D4,F4,"先削弱盾兵。它剩下的 4 点生命，需要两箭才能打掉。"],
			["card",5,C4,"在腾出的格子上部署第二名弓箭手，准备下一轮集火。"],
			["end",-1,-1,"骑士需要 4 点能量。下一轮，先让两名射手打通道路。"],
			["hit",G4,D4],END,
			["hit",C4,F4,"后排先射一箭。它还会剩下 1 点行动点，可以用来让路。"],
			["walk",C4,B4,"射击之后还能移动。后退一格，把最前面的部署格留给骑士。"],
			["walk",D4,D3,"前排先移到上方，离开骑士的路线。它仍能射到盾兵。"],
			["hit",D3,F4,"射出第二箭，清掉最后的阻挡。"],
			["card",6,C4,"中路畅通了。疾风骑士拥有冲锋，部署后立刻可以行动。"],
			["walk",C4,F4,"骑士有 4 点行动点。直冲三格，留下最后 1 点攻击。"],
			["hit",F4,G4,"骑士能造成 3 点伤害。击败后排射手！"]
		]
	},
	{
		"name":"初战告捷","topic":"完整对战","art":143,
		"goal":"从换牌开始，带领莱昂的王都军团击败格隆。",
		"result":"弓手射击、重骑进攻、骑士冲锋，刚好打出 8 点伤害。",
		"steps":[
			# Opening and first contact
			["card",137,C4,"双方各有 30 点生命。先用 1 费扈从占住中路。"],
			["walk",A4,B4,"让莱昂站到扈从身旁。结阵后，扈从下轮能攻击两格外的敌人。"],
			["end",-1,-1,"格隆是后手。他能用幸运水晶在本轮多获得 1 点能量。"],
			["walk",G4,F4],["card",DB.CRYSTAL,F4],["card",5,E4],END,
			["card",5,C3,"在扈从身侧部署弓箭手，下一轮它可以从侧翼支援。"],
			["hit",C4,E4,"扈从已结阵，原地攻击两格外的红弓，把它打到 2 点生命。"],
			["end",-1,-1,"我方射手还需要准备。注意格隆和敌人射手的位置。"],
			["hit",E4,C4],["card",5,F3],END,
			# Turn 3
			["card",15,E4,"格隆紧挨着受伤的弓箭手。爆裂弹击败射手，还能溅射格隆。"],
			["walk",C3,D3,"让蓝弓靠近格隆，缩短到 3 格射程。"],
			["hit",D3,F4,"集中攻击红方英雄。让他的生命降到 0 就赢了。"],
			["walk",C4,D4,"扈从向前跟上，站到弓箭手的下方。"],
			["hit",D4,F4,"扈从和弓箭手也能结阵。隔一格攻击格隆。"],
			["walk",B4,C4,"莱昂跟上前排，方便下一轮施法和增援。"],
			["end",-1,-1,"格隆即将拔剑反击。观察敌方武器和我方弓手的生命。"],
			["card",0,F4],["walk",F4,E4],["hit",E4,D4],["hit",F3,D3],END,
			# Turn 4
			["skill",-1,D3,"弓箭手只剩 1 点生命。用王旗赐福救他，最多恢复到 3 点。"],
			["card",16,E4,"用剩下的 2 点能量让格隆迟缓。他本轮只剩 1 点行动。"],
			["hit",D3,E4,"刚救下的弓手还能射击。继续压低格隆的生命。"],
			["walk",C4,D4,"让莱昂接替阵亡的扈从，站到格隆面前。"],
			["hit",D4,E4,"英雄也可以普攻。莱昂没有装备武器，能打 1 点。"],
			["end",-1,-1,"迟缓没能完全阻止他。格隆还可以用最后 1 点行动挥剑。"],
			["skill",-1,E4],["hit",E4,D4],["hit",F3,D3],["card",4,F5],END,
			# Turn 5
			["hit",D3,E4,"弓手活下来了！先让他射击，人类先行动可以帮重骑获得圣盾。"],
			["card",143,D5,"在莱昂下方部署逐日重骑。它能冲锋，登场后立刻可以行动。"],
			["walk",D5,E5,"移动到格隆下方。因为弓箭手先行动，重骑会获得一次圣盾。"],
			["hit",E5,E4,"从侧面攻击格隆。圣盾会挡住下一次伤害。"],
			["hit",D4,E4,"莱昂再补一击，格隆就只剩一半生命了。"],
			["end",-1,-1,"留意盾兵的反击。重骑的圣盾会先破裂，生命不会减少。"],
			["hit",F3,D3],["hit",F5,E5],["hit",E4,D4],["card",15,D4],["card",4,E3],END,
			# Turn 6
			["card",5,B4,"先在后方留下一名弓箭手。下一轮，它刚好能射到格隆。"],
			["card",6,F4,"格隆身后有个空格。派疾风骑士绕到他的另一侧。"],
			["hit",D4,E4,"格隆剩 15 点生命。让莱昂率先攻击。"],
			["hit",E5,E4,"重骑从下方进攻，打掉 3 点生命。"],
			["hit",F4,E4,"骑士凭借冲锋立即攻击。三人合力打掉 7 点生命。"],
			["end",-1,-1,"下一轮弓箭手就能出手了。先挺过格隆最后一轮反攻。"],
			["hit",E4,F4],["skill",-1,F3],["hit",F3,D4],["card",16,D4],
			["walk",E3,D3],["hit",D3,D4],["hit",F5,E5],END,
			# Turn 7
			["hit",B4,E4,"我们还有 7 点生命，格隆有 8 点。后方弓手先打 2 点。"],
			["hit",E5,E4,"重骑再打 3 点。看看格隆还剩多少生命。"],
			["card",6,F4,"还差 3 点！把第二名骑士放在格隆身旁，立刻就能出手。"],
			["hit",F4,E4,"最后一击！用骑士的 3 点伤害击败格隆。"]
		]
	}
]
const FINAL = 4
const ALL = (1 << (FINAL+1))-1
const SWAP = 2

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
	var tip = page().steps[step][3]
	var target = m.board_c[action[2]] if action[2]>=0 else Vector2.ZERO
	match action[0]:
		"card":
			if m.chosen >= 0:
				var army = page().steps[step][1] in DB.ARMY
				return ["点金格部署" if army else "点目标施法",tip,target]
			return ["点「%s」"%DB.CARDS[page().steps[step][1]].n,tip,m.hud.card_rect(action[1])]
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
	if action == "learn_list":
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
