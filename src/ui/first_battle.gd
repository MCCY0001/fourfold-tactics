extends RefCounted
## This observer receives successful commands and the player's public board.
## It never deals a card, reserves a target, runs AI or commits an action.
const Kit = preload("res://src/ui/command_theme.gd")
const D = preload("res://data/cards.gd")
const SIDE = Rect2(1245, 151, 334, 222)
const CLOSED = Vector2(-1,-1)
enum Bubble { NONE, ALLY, RIVAL, ENERGY, MOVE, ATTACK, TOPIC }
const HERO_TIME = 1.5
var bubble = Bubble.NONE
var bubble_started = 0.
var bubble_text = ""
var running = false
var course = null
var notes_open = false
var notes_direct = false
var progress = {}
var totals = {}
var opening = true
var follow_crystal = false
var last_order = ""
var first_hit = []
var first_hit_until = 0.
var finished_turn = -1
var route_key = []
var route_tile = -1
var round_draw = ""
var notice = ""
var until = 0.
var notice_color = Kit.GOLD
var lesson = ""
var lesson_end = 0.
var last_pointer = CLOSED
var showing = false
var supplement = false
var revision = -1
var free_revision = -1
var free_focus = -1
var attacker = -1
var situation = []
var hint_started = -1.
var hint_title = ""


func reset(tutorial = false, next_course = null):
	var continuing = course != null and course == next_course
	course = next_course
	running = tutorial
	if not continuing:
		totals = {"card":0, "walk":0, "hit":0}
	opening = true
	reset_lessons(continuing)


func reset_lessons(continuing = false):
	follow_crystal = false
	last_order = ""
	notes_open = false
	notes_direct = false
	first_hit = []
	first_hit_until = 0.
	finished_turn = -1
	route_key.clear()
	round_draw = ""
	showing = false
	supplement = false
	revision = -1
	free_revision = -1
	free_focus = -1
	attacker = -1
	situation.clear()
	hint_title = ""
	bubble = Bubble.NONE
	bubble_started = 0.
	bubble_text = ""
	if not continuing:
		progress.clear()
	notice = ""
	until = 0.
	lesson = ""
	lesson_end = 0.
	last_pointer = CLOSED


func open_notes(m):
	notes_open = true
	notes_direct = not m.battle_settings
	m.battle_settings = true
	m.hud.buttons.clear()


func close_notes(m):
	notes_open = false
	m.battle_settings = not notes_direct
	notes_direct = false
	m.hud.buttons.clear()


func active(m):
	return running and m.strategy == m.Campaign.TUTORIAL


func toggle(m):
	running = not running
	reset_lessons()
	m.profile.guide_enabled = running
	if m.profile.guide_enabled:
		m.profile.guide_done = false
	if not m.save_options():
		if m.screen == "menu":
			m.hud.tip(m.profile.last_issue)
		else:
			tell(m,m.profile.last_issue,Kit.DANGER)


func tell(m, text, color = Kit.GOLD):
	notice = text
	notice_color = color
	until = m.tick + 1.85


func dismiss():
	notice = ""
	until = 0.


func observe(m, kind, local):
	dismiss()
	# The result counts the entire match, even while the guide is switched off.
	# Spending the crystal is a played card, but leaves the first play lesson open.
	if local:
		opening = false
		var event = "card" if kind=="crystal" else kind
		if event in totals:
			totals[event] += 1
	if not active(m):
		return
	if course != null:
		if local:
			progress[kind] = true
		bubble = Bubble.NONE
		bubble_text = ""
		course.step += 1
		if course.current().is_empty(): course.complete(m)
		return
	# Keep the promised card in view until the next successful command.
	# Cancelling a target does not undo the crystal or its energy.
	last_order = kind if local else ""
	follow_crystal = local and kind == "crystal" and not supplement
	first_hit = []
	if local:
		if kind == "hit" and "hit" not in progress:
			first_hit = hit_feedback(m)
			first_hit_until = m.tick + 6.
		progress[kind] = true
	elif kind == "end":
		var g = m.g
		round_draw = ""
		if g.players[0].round > 1:
			if g.pending_fatigue:
				round_draw = "牌库已空，抽牌会受疲劳伤害。"
			elif g.events.any(func(e): return e.t == "burn"):
				round_draw = "手牌已满，刚抽的牌已烧毁。"
			else:
				round_draw = "从左下牌库抽了 1 张牌。"
	lesson = ""
	situation = []
	# Finish the basic lesson once. Keep first encounters available in this
	# game only; the next match and the next launch both start unobstructed.
	if not supplement and "card" in progress and "walk" in progress and "end" in progress and "hit" in progress:
		supplement = true
		finished_turn = m.g.turn
		m.profile.guide_done = true
		m.profile.guide_enabled = false
		if not m.save_options():
			tell(m,m.profile.last_issue,Kit.DANGER)


func hit_feedback(m):
	for event in m.g.events:
		if event.t != "hit" or event.unit.s == 0 or m.g.private_event(event,0):
			continue
		var unit = m.history.unit_label(event.unit)
		var result = "%s  %d → %d" % [unit.name,event.before,event.after]
		var loss = "爱心旁是剩余生命。生命降到 0，棋子就会退场。"
		if event.dead:
			loss = "这枚棋子的生命耗尽，已经退场。击败对方英雄就能赢。"
		elif event.unit.k == 12:
			loss = "上方红球是对方英雄的生命。把它降到 0 就能赢。"
		return [result,loss,null]
	if not m.history.entries.is_empty():
		var stop = m.history.entries.back().get("blocked","")
		if stop == "圣盾":
			return ["圣盾破碎","圣盾挡下了这次伤害，目标的生命没变。这层圣盾已经消失。",null]
		if stop.begins_with("挡"):
			if m.g.protection.any(func(e): return e.get("flag",false) and not m.g.private_event(e,0)):
				return ["王旗挡下伤害","王旗抵消了最后 1 点伤害，目标的生命没变。",null]
			return ["护甲挡住了攻击","这次先扣护甲，生命没变。超出护甲的伤害才会扣生命。",null]
	return ["这次没扣生命","查看左侧记录。圣盾和护甲都能抵挡伤害。",null]


func introduce(m,key,heading,body,target=null):
	if key in progress:
		return false
	progress[key] = true
	lesson = key
	lesson_end = m.tick+4.5
	situation = [heading,body,target]
	return true


# Use the same recommendation during the draw recap and normal guidance.
# A playable crystal alone is not a reason to spend it.
static func reserve_crystal(g,state):
	return (
		state.playable.size() == 1 and g.players[0].hand[state.playable[0]] == D.CRYSTAL
		and state.after_crystal.is_empty()
	)


# An ability can leave the unit at zero AP with a free action still
# available. Point to the actor first and then to its actual HUD control.
func introduce_free_action(m,g,state):
	# Selecting the suggested unit must not replace step two with a
	# different action available on the same unit.
	if lesson in ["rewind","realm_travel"] and m.tick < lesson_end and m.focused in [-1,situation[2]]:
		return false
	for z in state.actors:
		if m.focused >= 0 and m.focused != z:
			continue
		var u = g.units[z]
		if "rewind" not in progress and "return" not in progress and g.can_return(u):
			return introduce(m,"rewind","可以回影","回影",z)
		if "realm_travel" not in progress and "travel" not in progress and g.realm.destination(g,u) >= 0:
			var action = "月镜传送" if g.terrain == g.Realm.MIRROR else "矿轨滑行"
			return introduce(m,"realm_travel","还能免费移动",action,z)
	return false


func landing_warning(m,g,u,dst,label):
	var risk = m.hud.turn_hints.landing_risk(g,u,dst)
	if risk == "":
		return []
	var effect = ""
	match risk:
		"陷阱":
			var k = g.traps[dst].k
			effect = "落地会触发"+D.CARDS[k].n
			if k == 14:
				effect += "，行动点归零"
		"霜地": effect = "落地会失去 1 点行动点" if u.ap > 0 else "落点在敌方霜地上"
		"冰面": effect = "踏冰后本次行动不能再移动"
		"地火": effect = "行动结束时，地火会灼伤格内的棋子"
	# The exit may also be an ordinary walk. A warning must never
	# direct a click onto the hazard or suggest committing the move.
	var target = m.board_c[u.z] if m.focused < 0 else null
	return [label+" · "+risk,effect+"。可以留在原地。",target]


func free_action_hint(m,g):
	var z = situation[2]
	if z not in g.units or g.units[z].s != 0 or (m.focused >= 0 and m.focused != z):
		return []
	var u = g.units[z]
	var dst = u.shadow if lesson == "rewind" else g.realm.destination(g,u)
	if dst < 0 or (lesson == "rewind" and not g.can_return(u)):
		return []
	var label = situation[1]
	var warning = landing_warning(m,g,u,dst,label)
	if not warning.is_empty():
		return warning
	if m.focused < 0:
		var who = m.history.unit_label(u).name
		return [situation[0],"点「%s」，再点「%s」。不花行动点。" % [who,label],m.board_c[z]]
	var effect = "回到原格" if lesson == "rewind" else "沿虚线到另一端"
	return [situation[0],"点「%s」%s，不花行动点。" % [label,effect],m.hud.buttons.get(lesson)]


# Do not spend a one-time cue while a shifted board or a higher-priority
# notice prevents drawing it. Targeted skill details use their own panel.
func can_teach(m):
	return (
		active(m) and can_show(m)
		and m.zoom <= 1.08 and m.pan_offset.is_zero_approx() and m.zoom_center.is_zero_approx()
		and (notice == "" or m.tick >= until)
	)


func advance(m):
	if not can_teach(m):
		return
	var state = m.hud.turn_hints
	var g = m.player_view()
	state.update(g)
	if m.chosen >= 0 or m.casting != "" or not g.steps.is_empty():
		return
	if supplement and (free_revision != state.revision or free_focus != m.focused):
		if not first_hit.is_empty() and m.tick < first_hit_until:
			return
		free_revision = state.revision
		free_focus = m.focused
		if introduce_free_action(m,g,state):
			revision = state.revision
			return
	if m.focused >= 0 or revision == state.revision:
		return
	revision = state.revision
	attacker = -1
	if "hit" not in progress:
		for z in state.actors:
			var u = g.units[z]
			if not g.strikes(u).is_empty() or not g.attack_approaches(u,g.routes(u),[]).is_empty():
				attacker = z
				break
	if round_draw != "" and "end" in progress and not state.drained:
		var report = round_draw+"能量补到 %d 点。" % g.players[0].energy
		var point = m.feedback.DECK_RECT
		if state.actors.is_empty() and g.heroes[0].ap == 0:
			report += "英雄行动点为 0。"
		if not state.actors.is_empty():
			report += "行动点已刷新，绿框棋子可以行动。"
			point = m.board_c[attacker if attacker in state.actors else state.actors[0]]
		elif not state.playable.is_empty() and not reserve_crystal(g,state):
			report += "可出的牌已亮起。"
			point = m.hud.card_rect(preferred(g.players[0].hand,state.playable))
		elif state.skill_ready:
			report += "点英雄技能，再选金框目标。"
			point = m.feedback.ResourceArt.SKILL_RECT
		else:
			report += "水晶留着，点右下角结束行动。"
			point = m.hud.end_button()
		if introduce(m,"round","轮到你了",report,point):
			return
	if state.drained or (m.tick < first_hit_until and not first_hit.is_empty()):
		return
	# Forecasts are public for both seats, including a player who went second.
	if not g.sprouts.is_empty() or not g.realm.forecast.is_empty():
		var text = "虚线格第 %d 轮生效。%s。点空地块可查看。" % [g.round_number()+1,g.Realm.NOTES[g.terrain]]
		if introduce(m,"forecast",g.Realm.FORECAST[g.terrain],text):
			return
	if not g.grass.is_empty() or not g.realm.cells.is_empty():
		var text = "地块已生效。"+g.Realm.NOTES[g.terrain]+"。点空地块查看详情。"
		if g.terrain==g.Realm.GROVE:
			text = "草中的英雄和士兵可以隐身。走到草丛的上下左右，侦察敌人。"
		if introduce(m,"terrain",g.Realm.TITLES[g.terrain],text):
			return
	if not supplement:
		return
	for u in g.units.values():
		if u.s != 0:
			continue
		if u.armor+u.plate>0 and introduce(m,"armour","护甲",D.KEYWORDS["护甲"]):
			return
		if u.shield and introduce(m,"ward","圣盾",D.KEYWORDS["圣盾"]):
			return
	if state.skill_ready and "skill" not in progress:
		var skill = g.H.ALL[g.heroes[0].race].skill
		if introduce(m,"skill_tip","试试"+skill,"点能量条左侧的技能，再点金框。花 2 点能量，不花行动点。用后隔一轮才能再用。",m.feedback.ResourceArt.SKILL_RECT):
			return
	for i in state.playable:
		var k = g.players[0].hand[i]
		if k in D.WEAPONS and introduce(m,"weapon","装备武器","选中武器，再点己方英雄。装备新武器会替换旧武器。",m.hud.card_rect(i)):
			return
		if k in [21,43] and introduce(m,"healing","治疗友军","选中治疗牌，再点受伤的己方角色。生命最多恢复到上限。",m.hud.card_rect(i)):
			return
		if k in D.SPELLS and introduce(m,"spell","施放法术","施法距离从英雄算起。选中法术，查看高亮目标。",m.hud.card_rect(i)):
			return


static func prompt(g, k, anchor, picks):
	if anchor >= 0:
		if k in [71,75]:
			return "选择 2 格内的空格"
		if k in [96,141] and not picks.is_empty():
			var unit = g.units.get(picks[0])
			if not unit: return "选择调位的空格"
			return "为%s选相邻空格" % ("幻魂" if unit.phantom else D.CARDS[unit.k].n)
		if k == 47:
			return "选择相邻受损建筑"
		if k == 109:
			return "选择自身或相邻己方机械"
		if k == 127:
			return "选择献祭的恶魔" if picks.is_empty() else "选择要打击的敌方士兵"
		if k == 119:
			return "再选空格或确认   %d/3" % (picks.size()+1)
		if k == 144:
			return "再选人类或确认   %d/3" % (picks.size()+1)
		return g.pick_hint(k,picks)
	if k in D.ARMY: return "选择部署位置"
	if k in D.BUILDINGS: return "选择建造位置"
	if k in D.WEAPONS: return "选择己方英雄装备"
	if k in [13,14,175]: return "选择布设陷阱的位置"
	if k in [71,75]: return "选择要瞬移的友军"
	if k in [22,119]: return "选择无陷阱的空格"
	if k in [21,43]: return "选择受伤的友军"
	if k == 23: return "选择已消耗行动点的友军"
	if k in [41,64,65]: return "选择还能攻击的友军"
	if k in [70,131]: return "选择生命至少为 2 的己方士兵"
	if k == 144: return "选择 1 至 3 名己方人类"
	if k == 24: return "选择敌方建筑，或为己方受损建筑恢复生命值"
	if k in [170,176]: return "选择己方士兵"
	if k in [172,198]: return "选择受伤的己方士兵"
	if k==186:return "选择带圣盾的己方角色"
	if k==189:return "选择休整中的机械或建筑"
	if k==191:return "选择已标记的敌人"
	if k==196:return "选择献祭的己方恶魔"
	if k==202:return "选择接应英雄的灵狐"
	if k==208:return "选择无盾幻魂，或在英雄四邻召唤"
	if k in [182,204,207]:return "选择敌方士兵"
	if k == 48: return "选择己方建筑"
	if k == 52: return "选择能攻击的己方机械或建筑"
	if k == 77: return "选择霜地中心"
	if k == 103: return "选择山崩中心"
	if k == 79: return "选择同行或同列的敌方角色"
	if k in [85,88]: return "选择敌方英雄或士兵"
	if k == 100: return "选择敌方士兵"
	if k == 101: return "选择敌方士兵或建筑"
	return "选择敌方目标"


static func accept_label(k, picks):
	if k in [96,141,9,185]: return "跳过调位"
	if k in [92,110,188]:return "跳过恢复"
	if k==41:return "强化攻击"
	if k==194:return "不付血契"
	if k==193:return "不搬陷阱"
	if k in [127,128]: return "不献祭"
	if k in [119,144]: return "确认 %d 个目标" % (1+picks.size())
	if k in [120,152] and not picks.is_empty(): return "确认 %d 个目标" % picks.size()
	return "跳过额外效果"


func can_show(m):
	return m.can_inspect() and m.g.side == 0 and m.wait <= 0. and not m.dragging and not m.touch.pinching and m.hud.pinned.is_empty() and not m.touch.is_holding()


func first_card(m):
	return active(m) and ("card" not in progress or follow_crystal)


func card_lesson(m,k):
	if (course == null and not first_card(m)) or m.dragging or k==D.CRYSTAL:
		return ""
	if m.anchor >= 0:
		return "点「上一步」重选，点「取消」收回这张牌。"
	var cost = m.g.C[k].c
	var energy = m.g.players[0].energy
	var choice = "点金框目标"
	if k in D.ARMY or k in D.BUILDINGS or k in [13, 14, 22, 119]:
		choice = "点金色空格"
	elif k in [77, 103]:
		choice = "点金色格子"
	return "%s。出牌后能量 %d → %d" % [choice,energy,energy-cost]


static func preferred(hand, slots):
	var slot = slots[0]
	for i in slots:
		if hand[slot] == D.CRYSTAL:
			slot = i
		if hand[i] in D.ARMY:
			return i
	return slot


func first_choice(m,g,state):
	var hand = g.players[0].hand
	var slot = preferred(hand, state.playable)
	var k = hand[slot]
	if k == D.CRYSTAL:
		if state.after_crystal.is_empty():
			return []
		var next_card = hand[preferred(hand, state.after_crystal)]
		var reason = "用水晶补上 1 点能量，就能打出「%s」。" % D.CARDS[next_card].n
		return ["点一下幸运水晶", reason, m.hud.card_rect(slot)]
	var text = "下方是你的手牌。蓝晶是能量，你有 %d 点。牌左上角是费用。" % g.players[0].energy
	if "card" in progress:
		text = "还剩 %d 点能量，这张牌要 %d 点。剩余能量不会留到下轮。" % [g.players[0].energy,D.CARDS[k].c]
	return ["点一下「%s」" % D.CARDS[k].n,text,m.hud.card_rect(slot)]


func resting_unit(m, g, state, u):
	var title = "这枚棋子暂时不能动"
	var reason = "这枚棋子没有行动点。"
	if state.is_waiting_recruit(g, u):
		title = "新兵刚到战场"
		reason = "这名士兵下次才能行动。"
	elif u.k in D.BUILDINGS:
		title = "建筑不能移动"
		reason = ""
	elif u.ap > 0:
		return []
	if not state.actors.is_empty():
		return [title, reason + "点带绿框的棋子继续。", m.board_c[state.actors[0]]]
	if not state.playable.is_empty():
		var play = first_choice(m, g, state)
		if not play.is_empty():
			var text = play[0] + "。"
			if not state.after_crystal.is_empty():
				text = play[1]
			return [title, reason + text, play[2]]
	if state.skill_ready:
		return [title, reason + "点左下角的技能图标。", m.feedback.ResourceArt.SKILL_RECT]
	var keep = "水晶留到以后用。" if D.CRYSTAL in g.players[0].hand else ""
	return [title, reason + keep + "点右下角结束行动。", m.hud.end_button()]


# Pick only among the same public, legal paths highlighted on the board.
# Teach a single clear step, avoiding visible traps and hazards when possible.
func next_square(m,g,state):
	var key = [state.revision,m.focused]
	if key == route_key and route_tile in m.focus_path:
		return route_tile
	route_key = key
	route_tile = -1
	var foe = g.heroes[1]
	var target = 40 if foe.get("unseen",false) or g.hidden_at(foe.z,0) else foe.z
	var best = INF
	for z in m.focus_path:
		var score = g.dist(z,target) + 20*m.focus_path[z].size()
		for n in m.focus_path[z]:
			if n in g.traps and g.traps[n].s==1:
				score += 400
			if (n in g.ice and g.ice[n].s==1) or (n in g.realm.cells and g.terrain in [g.Realm.ICE,g.Realm.FIRE]):
				score += 200
		if score < best:
			route_tile = z
			best = score
	return route_tile


func unit_choice(m,g,state):
	var u = g.units[m.focused]
	if not m.marks.is_empty() and "hit" not in progress:
		var z = m.marks[0]
		var text = "攻击消耗 1 点行动点。每枚棋子通常一轮能攻击一次。留意敌人脚下的生命。"
		if z in m.approaches:
			text = "点红框敌人，棋子会先走进射程再攻击。每移动 1 格消耗 1 点行动点，攻击再消耗 1 点。"
		return ["点红框敌人攻击",text,m.board_c[z]]
	if not m.focus_path.is_empty() and "walk" not in progress:
		var text = "每枚棋子有自己的行动点。这枚还剩 %d 点。通常走 1 格花 1 点，攻击也要留 1 点。" % u.ap
		var next = next_square(m,g,state)
		if next in g.traps and g.traps[next].s==1:
			text = "蓝格有敌方陷阱，踏入就会触发。可以改选其他棋子，或结束行动。"
			return ["先看清陷阱",text,null]
		return ["点蓝格移动",text,m.board_c[next]]
	if u.z not in state.actors:
		return resting_unit(m,g,state,u)
	if m.focus_path.is_empty() and m.marks.is_empty():
		var dst = g.realm.destination(g,u)
		if dst >= 0:
			var action = "月镜传送" if g.terrain==g.Realm.MIRROR else "矿轨滑行"
			var warning = landing_warning(m,g,u,dst,action)
			if not warning.is_empty():
				return warning
			return ["还能免费移动","点能量槽上方的「"+action+"」，沿虚线到达另一端。",m.hud.buttons.get("realm_travel")]
		if g.can_return(u):
			var warning = landing_warning(m,g,u,u.shadow,"回影")
			if not warning.is_empty():
				return warning
			return ["可以回影","点能量槽上方的「回影」。消耗残影，回到原格。",m.hud.buttons.get("rewind")]
	if not m.focus_path.is_empty() and "hit" not in progress and u.used == 0:
		return ["向对方靠近","点蓝格靠近敌人。出现红框后，点敌人攻击。",null]
	if u.used>0 and not m.focus_path.is_empty() and m.marks.is_empty():
		return ["还能移动","这枚棋子已攻击过，还能走到蓝格。也可以改选其他棋子。",null]
	return []


func guidance(m, g):
	if course != null:
		return course.cue(m) if can_show(m) else []
	if not can_teach(m) or m.chosen >= 0 or m.casting != "" or not g.steps.is_empty():
		return []
	var state = m.hud.turn_hints
	if not first_hit.is_empty() and m.tick < first_hit_until:
		return first_hit
	if state.drained:
		if supplement and finished_turn!=g.turn:
			return []
		if m.focused in g.units and g.units[m.focused].s == 0 and state.is_waiting_recruit(g,g.units[m.focused]):
			return resting_unit(m,g,state,g.units[m.focused])
		var text = "双方各行动一次算一轮。每轮基础能量加 1，最多 10 点。"
		if "end" in progress:
			var energy = g.players[0].energy
			text = "还剩 %d 点能量，结束后不会保留。" % energy if energy > 0 else "没有其他可用操作。"
		elif state.waiting_recruit and last_order == "card":
			text = "新兵下次才能行动。双方各行动一次算一轮，下一轮基础能量加 1。"
		return ["点右下角结束行动",text,m.hud.end_button()]
	if m.focused in g.units and g.units[m.focused].s == 0 and not supplement:
		var cue = unit_choice(m,g,state)
		if not cue.is_empty() or m.focused in state.actors:
			return cue
	if lesson in ["round","forecast","terrain"] and m.tick<lesson_end and m.focused<0:
		return situation
	if supplement:
		if m.tick < lesson_end and lesson in ["rewind","realm_travel"]:
			return free_action_hint(m,g)
		return situation if m.tick < lesson_end and m.focused<0 else []
	var save_crystal = reserve_crystal(g,state)
	var offer_crystal = state.actors.is_empty() and not state.after_crystal.is_empty()
	if (first_card(m) or offer_crystal) and not state.playable.is_empty() and not save_crystal:
		return first_choice(m, g, state)
	if "walk" not in progress and not state.movable.is_empty():
		var target = state.movable[0]
		var text = "绿框表示还能操作。点带绿框的棋子，再点蓝格移动。"
		if save_crystal:
			text = "水晶可以留着。先点绿框棋子，移动花行动点，不花能量。"
		elif "card" not in progress:
			text = "现在没有牌可出。点绿框棋子移动，花行动点，不花能量。"
		elif state.waiting_recruit:
			text = "新兵通常要等下次才能动。点绿框棋子移动，不花能量。"
		return ["选择能移动的棋子", text, m.board_c[target]]
	if save_crystal and state.actors.is_empty() and not state.skill_ready:
		return ["可以结束行动", "多 1 点能量也没有牌可打。水晶可以留到以后。", m.hud.end_button()]
	if "hit" not in progress and attacker in g.units and attacker in state.actors:
		return ["先选一枚棋子","这枚棋子能进攻。先点它，再点红框里的敌人。",m.board_c[attacker]]
	if "end" not in progress:
		return ["准备好就结束行动","还可以继续。点右下角交给对方。剩余能量不留到下轮。",m.hud.end_button()]
	if "hit" not in progress and not state.movable.is_empty():
		return ["靠近对方英雄","点绿框棋子，朝红方移动。敌人能被攻击时会出现红框。",m.board_c[state.movable[0]]]
	if state.skill_ready and "skill" not in progress:
		return ["可以使用英雄技能","点亮起的技能，再选金框目标。花 2 点能量，不花行动点。",m.feedback.ResourceArt.SKILL_RECT]
	if not state.playable.is_empty() and not save_crystal:
		return first_choice(m,g,state)
	if not state.actors.is_empty():
		return ["选择绿框棋子","选中后查看可用的移动、攻击和特殊行动。",m.board_c[state.actors[0]]]
	return ["可以结束行动","下次轮到你时会补充能量和行动点。",m.hud.end_button()]


# Start the introductions on the first visible hint, after the camera settles.
# Selecting the card early advances to its cost, even if it is later put back.
func lesson_bubble(m):
	match course.current()[0]:
		"card":
			if course.step == 0 and m.chosen < 0:
				if bubble == Bubble.NONE: return Bubble.ALLY
				if bubble in [Bubble.ALLY, Bubble.RIVAL]:
					if m.tick - bubble_started < HERO_TIME: return bubble
					if bubble == Bubble.ALLY: return Bubble.RIVAL
			return Bubble.ENERGY
		"walk": return Bubble.MOVE
		"hit": return Bubble.ATTACK
	return Bubble.NONE


func draw_bubble(h, anchor, title, tint, below, shift = 0):
	var age = h.m.tick - bubble_started
	var alpha = 1.
	if course != null and h.m.animals:
		alpha = smoothstep(0., .21, age)
		if bubble in [Bubble.ALLY, Bubble.RIVAL]:
			alpha *= 1. - smoothstep(HERO_TIME - .17, HERO_TIME, age)
	var scale = lerpf(.76, 1., alpha)
	var dir = 1. if below else -1.
	var text_width = h.bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	var width = maxf(142. if below else 164.,ceilf(text_width)+28.)
	# Keep the tail on the unit even when a neighbour needs the space.
	var offset = shift * maxf(0.,width*.5-h.m.tile.x*.38)
	var area = Rect2(offset-width*.5, 8. if below else -48., width, 40.)
	var ink = Color("051323", .94 * alpha)
	h.draw_set_transform(anchor, 0., Vector2.ONE * scale)
	h.Metal.cut(h, area, 9., ink)
	h.draw_colored_polygon(PackedVector2Array([Vector2(-7,8*dir),Vector2.ZERO,Vector2(7,8*dir)]),ink)
	Kit.label(h,title,area.position.x,area.position.y+27,width,20,Color(tint,alpha),true,true)
	h.draw_set_transform(Vector2.ZERO)


func piece_bubble(h, at, text):
	if not h.g.units.has(at): return
	var unit = h.g.units[at]
	var layout = h.badge_layout(unit,h.m.board_c[at])
	var shift = int(h.g.units.has(at+8))-int(h.g.units.has(at+10))
	var anchor = layout.dots+Vector2.DOWN*(layout.gem+6.)
	draw_bubble(h,anchor,text,Kit.GOLD if unit.s==0 else h.RED,true,shift)


func set_topic(h, text):
	if bubble_text != text:
		bubble = Bubble.TOPIC if text != "" else Bubble.NONE
		bubble_text = text
		bubble_started = h.m.tick


func redraw_hint(h, focus, picking):
	set_topic(h,"首轮 1 点能量，换掉高费牌" if picking else "")
	if picking:
		draw_bubble(h,Vector2(focus.get_center().x,focus.position.y-16),bubble_text,Kit.GOLD,false)
	draw_pointer(h,focus)


func topic_hint(h):
	var m = h.m
	var hint = course.callout()
	if hint.is_empty():
		set_topic(h,"")
		return
	var at = hint.at
	var text = hint.text
	if m.casting == "skill" and hint.has("aim"):
		at = course.current()[2]
		text = hint.aim
	set_topic(h,text)
	match at:
		"skill":
			var skill = m.feedback.ResourceArt.SKILL_RECT
			draw_bubble(h,Vector2(skill.get_center().x,skill.position.y-12),text,h.BLUE,false)
		"energy":
			draw_bubble(h,Vector2(557,656),text,h.BLUE,false)
		"foe":
			# The last attacks surround the enemy. Point to the health total
			# instead of covering a unit or the guided attack arrow.
			var y = h.tactic_center().y+54. if h.showing_tactic() else h.goal_rect.end.y+10.
			draw_bubble(h,Vector2(m.feedback.FOE.x,y),text,h.RED,true)
		_:
			piece_bubble(h,at,text)


func lineup(h):
	var m=h.m
	if not opening or m.focused>=0 or not m.g.grass.is_empty():
		return
	for side in 2:
		if course != null and bubble != (Bubble.ALLY if side==0 else Bubble.RIVAL):
			continue
		var hero=h.g.heroes[side]
		if hero.get("unseen",false) or hero.z not in h.g.units:
			continue
		var p=m.board_c[hero.z]
		# A second player may meet an opponent who has already moved.
		if p.y>502 or hero.z+9 in h.g.units:
			continue
		var tint=h.BLUE if side==0 else h.RED
		var label = "你的英雄" if side==0 else "对方英雄"
		if course != null:
			label = "我方 · 莱昂" if side==0 else "敌方 · 格隆"
		draw_bubble(h,p+Vector2(0,43),label,tint,true)


func first_lesson(h,content):
	var next = lesson_bubble(h.m)
	if next != bubble:
		bubble = next
		bubble_started = h.m.tick
	match bubble:
		Bubble.ALLY, Bubble.RIVAL:
			lineup(h)
			return ["认识双方英雄",content[1],null]
		Bubble.ENERGY:
			draw_bubble(h,Vector2(557,656),"能量 · 出牌",h.BLUE,false)
			if course.step == 0 and h.m.chosen < 0:
				return [content[0],"花 1 点能量派出扈从，挡住敌方弓手。",content[2]]
		Bubble.MOVE, Bubble.ATTACK:
			var label = "行动点 · 移动" if bubble == Bubble.MOVE else "行动点 · 攻击"
			var actor = course.actor()
			if actor == h.g.heroes[0].z:
				draw_bubble(h,Vector2(1043,656),label,Kit.GOLD,false)
			else:
				# Before selection the meter still belongs to the hero. Once
				# selected the soldier's name occupies the space above it.
				piece_bubble(h,actor,label)
	return content


func draw(h):
	showing = false
	var m = h.m
	if course != null:
		if course.current().is_empty(): return
		# The opponent's crystal is public only during the card reveal.
		if m.g.side == 1 and not m.pending_ai.is_empty() and m.pending_ai[0] == "card":
			topic_hint(h)
	if m.tick < until and notice != "" and m.can_inspect() and m.g.side == 0 and not m.dragging:
		var r = Rect2(1238,591,342,91)
		Kit.panel(h,r,notice_color)
		var rows = h.card_lines(notice,306,21)
		for i in rows.size():
			Kit.label(h,rows[i],r.position.x+10,r.get_center().y+7+(i-(rows.size()-1)*.5)*28,r.size.x-20,21,notice_color,true,true)
		if course == null: return
	if not can_show(m):
		return
	if course == null and m.casting == "skill":
		var spec = h.H.ALL[h.g.heroes[0].race]
		var r = Rect2(SIDE.position,Vector2(334,145))
		Kit.panel(h,r,Kit.TEAL)
		Kit.label(h,spec.skill,1266,192,289,24,Kit.GOLD,false,true)
		h.rules.draw(h,spec.desc,Rect2(1266,209,290,70),20)
		return
	# A visitor rises into the side panel. Let it be seen until the next
	# board action. Skills, rejection notices and combat lessons take priority.
	if course == null and m.rim.gate.visitor.visible and m.focused < 0 and m.tick >= maxf(first_hit_until, lesson_end):
		return
	var content = guidance(m,h.g)
	if content.is_empty():
		return
	showing = true
	if course == null:
		lineup(h)
	elif course.level == 0:
		content = first_lesson(h,content)
	else:
		topic_hint(h)
	if hint_title != content[0]:
		hint_title = content[0]
		hint_started = m.tick
	var enter = smoothstep(0.,.16,m.tick-hint_started) if m.animals else 1.
	var is_opening = opening and m.focused < 0 and course == null
	if h.panels.is_empty() or enter < 1.:
		paint_hint(h, content[0], content[1], is_opening, enter)
	else:
		h.panel_copy("guide", [content[0], content[1], is_opening])
	Kit.button(h,"guide_notes",Rect2(1404,159,79,50),"要点",Kit.Role.SECONDARY,false,true,18)
	Kit.button(h,"guide_skip",Rect2(1486,159,81,50),"退出" if course != null else "关闭",Kit.Role.SECONDARY,false,true,18)
	if course != null:
		var cost = course.spending(m)
		if cost != "": Kit.badge(h,Rect2(1245,382,334,50),cost,Kit.TEAL,22)
	var target = content[2]
	if target == null:
		return
	draw_pointer(h,target)


func draw_pointer(h,target):
	var m = h.m
	var p
	var angle = 0.
	if target is Rect2:
		Kit.edge(h,target.grow(6),Kit.NAVY,24.,8.)
		Kit.edge(h,target.grow(6),Color("ffda43"),24.,4.)
		p = Vector2(target.get_center().x,target.position.y-6)
		if m.opening_hand.active and m.opening_hand.marked.is_empty():
			# Point from outside the hand, leaving the cost and instruction free.
			p = Vector2(target.end.x+10,target.get_center().y)
			angle = PI*.5
		elif bubble == Bubble.TOPIC and target == m.feedback.ResourceArt.SKILL_RECT:
			p = Vector2(target.position.x-10,target.get_center().y)
			angle = -PI*.5
		elif target == m.feedback.DECK_RECT:
			p.y -= 14.
		elif not m.opening_hand.active and course != null and course.current()[0] == "card":
			# Keep the arrow clear of life, energy and action counters.
			var slot = course.current()[1]
			if slot == 0 or slot == m.g.players[0].hand.size()-1:
				var left = slot == 0
				p = Vector2(target.position.x-8 if left else target.end.x+8,target.get_center().y)
				angle = -PI*.5 if left else PI*.5
			else:
				p.y = target.position.y+57.
	else:
		if not Rect2(24,98,1552,510).has_point(target): return
		var tile = m.cell(target)
		p = target if tile not in h.g.units else target - Vector2(0,m.tile.y*1.14)
		if tile not in h.g.units and tile+9 in h.g.units:
			p.x += m.tile.x*.31
		if (p.y<200 and absf(p.x-800)<220) or p.y<124:
			p = target+Vector2(m.tile.x*.38,-22)
			angle = PI*.5
	var bob = 5.*sin(m.tick*4.8) if m.animals else 0.
	p -= Vector2.DOWN.rotated(angle)*(7.+bob)
	h.draw_set_transform(p,angle)
	var shape = PackedVector2Array([Vector2(0,0),Vector2(-21,-23),Vector2(-9,-23),
		Vector2(-9,-38),Vector2(9,-38),Vector2(9,-23),Vector2(21,-23)])
	h.draw_colored_polygon(shape,Color("ffce21"))
	shape.append(shape[0])
	h.draw_polyline(shape,Kit.NAVY,8.,true)
	h.draw_polyline(shape,Color("fff6be"),3.,true)
	h.draw_set_transform(Vector2.ZERO)


func paint_hint(h, title, description, is_opening, enter):
	h.draw_set_transform(Vector2(0,5.*(1.-enter)))
	Kit.panel(h,SIDE,Kit.BRASS)
	h.Metal.seal(h,Vector2(1280,184),17.,Kit.CHOSEN)
	h.jewel(Vector2(1280,184),9.,Kit.TEAL)
	Kit.label(h,"新人引导",1309,191,93,18,Kit.GOLD)
	h.draw_set_transform(Vector2.ZERO)
	Kit.label(h,title,1266,233,293,25,Kit.CREAM,false,true)
	h.rules.draw(h,description,Rect2(1266,250,290,76 if is_opening else 110),20)
	if is_opening:
		h.draw_line(Vector2(1266,331),Vector2(1557,331),Kit.LINE)
		Kit.label(h,"你是蓝方。对方英雄生命归零就赢。",1266,358,292,18,Kit.GOLD)


# Paused reference, available throughout the duel even if the live guide is off.
func draw_notes(h):
	var m = h.m
	h.buttons.clear()
	h.draw_rect(Kit.SHEET,Color("030d1dca"))
	Kit.panel(h,Rect2(192,68,1216,764))
	Kit.label(h,"战斗要点",257,145,362,38,Kit.GOLD,false,true)
	Kit.label(h,"你指挥蓝方。让对方英雄的生命降到 0，赢得这场战斗。",529,143,834,24,Kit.CREAM)
	h.Metal.trim_line(h,181,249,1103,Kit.BRASS)
	var steps = [
		["card", "出一张牌", "牌左上角是费用。点亮起的手牌，再点金格或金框目标。出牌消耗能量。"],
		["walk", "移动棋子", "点绿框棋子，再点蓝格。每移动 1 格消耗 1 点行动点。每枚棋子各算各的，新兵通常下次才能动。"],
		["hit", "攻击敌人", "选棋子，点红框敌人。攻击消耗 1 点行动点，通常每轮一次。距离较远时会先移动，移动另算。"],
		["end", "结束行动", "双方各行动一次算一轮。下次抽 1 张牌，恢复行动点。基础能量每轮加 1，最多 10 点，余量不保留。"]
	]
	var icons = [h.g.players[0].hand[0] if not h.g.players[0].hand.is_empty() and h.g.players[0].hand[0]!=D.CRYSTAL else 137,4,15,9]
	for i in 4:
		var x = 247 + (i%2)*570
		var y = 223 + int(i/2)*213
		var done = steps[i][0] in progress
		var icon = Rect2(x,y,80,88)
		h.Metal.cut(h,icon.grow(3.),9.,Kit.TEAL if done else Kit.BRASS)
		h.art(icons[i],icon)
		if done:
			Kit.check_seal(h,icon.end-Vector2(3,6))
		Kit.label(h,steps[i][1],x+110,y+30,378,26,Kit.TEAL if done else Kit.GOLD,false,true)
		h.rules.draw(h,steps[i][2],Rect2(x+110,y+50,399,122),21)
	h.Metal.trim_line(h,643,250,1100,Kit.LINE)
	var detail = "长按手牌或棋子看详情，松手收起。" if m.handheld else "悬停查看手牌或棋子，右键固定，Esc 收起。"
	Kit.label(h,detail,255,707,670,22,Kit.CREAM)
	Kit.label(h,"英雄技能在能量条左侧，花 2 点能量，不花行动点。",255,749,710,21,Kit.SUB)
	var g = m.g
	if not g.grass.is_empty() or not g.realm.cells.is_empty() or not g.sprouts.is_empty() or not g.realm.forecast.is_empty():
		Kit.label(h,"%s    %s" % [g.Realm.TITLES[g.terrain],g.Realm.NOTES[g.terrain]],255,791,710,20,Kit.GOLD)
	Kit.button(h,"notes_close",Rect2(975,688,364,82),"继续战斗" if notes_direct else "返回设置",Kit.Role.PRIMARY,false,true,26)
