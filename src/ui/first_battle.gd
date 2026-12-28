extends RefCounted
## This observer receives successful commands and the player's public board.
## It never deals a card, reserves a target, runs AI or commits an action.
const Kit = preload("res://src/ui/command_theme.gd")
const D = preload("res://data/cards.gd")
const SIDE = Rect2(1245, 151, 334, 222)
const CLOSED = Vector2(-1,-1)
var notes_open = false
var notes_direct = false
var progress = {}
var totals = {}
var opening = true
var first_hit = []
var first_hit_until = 0.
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
var attacker = -1
var situation = []
var hint_started = -1.
var hint_title = ""


func reset():
	totals = {"card":0, "walk":0, "hit":0}
	opening = true
	reset_lessons()


func reset_lessons():
	notes_open = false
	notes_direct = false
	first_hit = []
	round_draw = ""
	showing = false
	supplement = false
	revision = -1
	attacker = -1
	situation.clear()
	hint_title = ""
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
	return (m.profile.guide_enabled or supplement) and m.strategy == m.Campaign.DUEL


func toggle(m):
	var turning_on = not (m.profile.guide_enabled or supplement)
	reset_lessons()
	m.profile.guide_enabled = turning_on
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
				round_draw = "牌库已空，抽牌会受到疲劳伤害。"
			elif g.events.any(func(e): return e.t == "burn"):
				round_draw = "手牌已满，刚抽的牌已烧毁。"
			else:
				round_draw = "从左下角的牌库抽了 1 张牌。"
	lesson = ""
	situation = []
	# Finish the basic lesson once. Keep first encounters available in this
	# game only; the next match and the next launch both start unobstructed.
	if not supplement and "card" in progress and "walk" in progress and "end" in progress and "hit" in progress:
		supplement = true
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
		return [result,"右下角爱心里的数字是生命。生命耗尽，棋子就会退场。",null]
	if not m.history.entries.is_empty():
		var stop = m.history.entries.back().get("blocked","")
		if stop == "圣盾":
			return ["圣盾破碎","圣盾挡下了这次伤害，目标的生命没变。这层圣盾已经消失。",null]
		if stop.begins_with("挡"):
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


func advance(m):
	if not active(m) or not can_show(m):
		return
	var state = m.hud.turn_hints
	var g = m.g
	state.update(g)
	if m.chosen >= 0 or m.focused >= 0 or m.casting != "" or not g.steps.is_empty():
		return
	if revision == state.revision: return
	revision = state.revision
	attacker = -1
	if "hit" not in progress:
		for z in state.actors:
			var u = g.units[z]
			if not g.strikes(u).is_empty() or not g.attack_approaches(u,g.routes(u),[]).is_empty():
				attacker = z
				break
	if round_draw != "" and "end" in progress and not state.drained:
		var report = round_draw+"能量补到 %d 点，棋子也补充了行动点。" % g.players[0].energy
		if introduce(m,"round","轮到你了",report,m.feedback.DECK_RECT):
			return
	if state.drained or (m.tick < first_hit_until and not first_hit.is_empty()):
		return
	# Forecasts are public for both seats, including a player who went second.
	if not g.sprouts.is_empty() or not g.realm.forecast.is_empty():
		var text = "虚线格第 %d 轮生效。%s。" % [g.round_number()+1,g.Realm.NOTES[g.terrain]]
		if introduce(m,"forecast",g.Realm.FORECAST[g.terrain],text):
			return
	if not g.grass.is_empty() or not g.realm.cells.is_empty():
		var text = "地块已生效。"+g.Realm.NOTES[g.terrain]+"。"
		if g.terrain==g.Realm.GROVE:
			text = "草中的棋子可以隐身。走到草丛旁，侦察里面的敌人。"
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
		if introduce(m,"skill_tip","试试"+skill,"点左下角的技能图标，再点金框目标。花 2 点能量，隔一轮才能再用。",m.feedback.ResourceArt.SKILL_RECT):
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
			return "选择相邻空格调位"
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
	if k in [13,14]: return "选择布设陷阱的位置"
	if k in [71,75]: return "选择要瞬移的友军"
	if k in [22,119]: return "选择无陷阱的空格"
	if k in [21,43]: return "选择受伤的友军"
	if k == 23: return "选择已消耗行动点的友军"
	if k in [41,64,65]: return "选择还能攻击的友军"
	if k in [70,131]: return "选择生命至少为 2 的己方士兵"
	if k == 144: return "选择 1 至 3 名己方人类"
	if k == 24: return "选择敌方建筑"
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
	if k in [96,141]: return "跳过调位"
	if k in [127,128]: return "不献祭"
	if k in [119,144]: return "确认 %d 个目标" % (1+picks.size())
	if k in [120,152] and not picks.is_empty(): return "确认 %d 个目标" % picks.size()
	return "跳过额外效果"


func can_show(m):
	return m.can_inspect() and m.g.side == 0 and m.wait <= 0. and not m.dragging and not m.touch.pinching and m.hud.pinned.is_empty() and not m.touch.is_holding()


func first_card(m):
	return active(m) and "card" not in progress


func card_lesson(m,k):
	if not first_card(m) or m.dragging or k==D.CRYSTAL:
		return ""
	if m.anchor >= 0:
		return "点上一步可重选，取消选牌会收回这张牌。"
	var cost = m.g.C[k].c
	var energy = m.g.players[0].energy
	var choice = "点金框目标" if k in D.SPELLS or k in D.WEAPONS else "点金色空格"
	return "%s。出牌后能量 %d → %d" % [choice,energy,energy-cost]


func first_choice(m,g,state):
	var hand = g.players[0].hand
	var slot = state.playable[0]
	for i in state.playable:
		if hand[slot] == D.CRYSTAL:
			slot = i
		if hand[i] in D.ARMY:
			slot = i
			break
	var k = hand[slot]
	if k == D.CRYSTAL:
		return ["点一下幸运水晶","使用后，这次行动多 1 点能量。也可以把水晶留到以后。",m.hud.card_rect(slot)]
	var text = "下方是手牌，左上角是费用。你有 %d 点能量，可以出亮起的牌。" % g.players[0].energy
	return ["点一下「%s」" % D.CARDS[k].n,text,m.hud.card_rect(slot)]


func unit_choice(m,g,state):
	var u = g.units[m.focused]
	if not m.marks.is_empty() and "hit" not in progress:
		var z = m.marks[0]
		var text = "攻击花 1 点行动点。每枚棋子通常一轮能攻击一次。留意敌人脚下的生命。"
		if z in m.approaches:
			text = "点红框敌人，棋子会先走进射程再攻击。每走一格花 1 点行动点，攻击再花 1 点。"
		return ["点红框敌人攻击",text,m.board_c[z]]
	if not m.focus_path.is_empty() and "walk" not in progress:
		var text = "每枚棋子有自己的行动点。这枚还剩 %d 点。每走一格要花 1 点。" % u.ap
		return ["点蓝格移动",text,m.board_c[m.focus_path.keys()[0]]]
	if u.z not in state.actors:
		if u.ap == 0:
			return ["这枚棋子暂时不能动","它已用完行动点。点其他绿框棋子，或选亮起的手牌。",null]
		return []
	if not m.focus_path.is_empty() and "hit" not in progress and u.used == 0:
		return ["向对方靠近","点蓝格移动。敌人进入射程后，点红框就能攻击。记得留 1 点行动点。",null]
	return []


func guidance(m, g):
	if not active(m) or not can_show(m) or m.chosen >= 0 or m.casting != "" or not g.steps.is_empty():
		return []
	var state = m.hud.turn_hints
	if not first_hit.is_empty() and m.tick < first_hit_until:
		return first_hit
	if state.drained:
		return [] if supplement else ["点右下角结束行动","本次已无可用操作。下一轮会补充能量和行动点。",m.hud.NEXT_RECT]
	if m.focused in g.units and g.units[m.focused].s == 0 and not supplement:
		var cue = unit_choice(m,g,state)
		if not cue.is_empty() or m.focused in state.actors:
			return cue
	if lesson in ["round","forecast","terrain"] and m.tick<lesson_end and m.focused<0:
		return situation
	if supplement:
		return situation if m.tick < lesson_end and m.focused<0 else []
	if "card" not in progress and not state.playable.is_empty():
		return first_choice(m,g,state)
	if "walk" not in progress and not state.movable.is_empty():
		var target=state.movable[0]
		var text="新兵通常下次才能行动。绿框表示还能操作。点一枚带绿框的棋子。"
		if "card" not in progress:
			text="现在没有能用的手牌。移动花行动点，不花能量。先点带绿框的棋子。"
		return ["选择能移动的棋子",text,m.board_c[target]]
	if "hit" not in progress and attacker in g.units and attacker in state.actors:
		return ["先选一枚棋子","这枚棋子能进攻。先点它，再点红框里的敌人。击败对方英雄就能获胜。",m.board_c[attacker]]
	if "end" not in progress:
		return ["准备好就结束行动","还可以继续操作。点右下角交给对方，剩余能量不会留到下一轮。",m.hud.NEXT_RECT]
	if "hit" not in progress and not state.movable.is_empty():
		return ["靠近对方英雄","点绿框棋子，朝红方移动。敌人能被攻击时会出现红框。",m.board_c[state.movable[0]]]
	return []


func lineup(h):
	var m=h.m
	if not opening or m.focused>=0 or not m.g.grass.is_empty():
		return
	for side in 2:
		var hero=h.g.heroes[side]
		if hero.get("unseen",false) or hero.z not in h.g.units:
			continue
		var p=m.board_c[hero.z]
		# A second player may meet an opponent who has already moved.
		if p.y>502 or hero.z+9 in h.g.units:
			continue
		var tint=h.BLUE if side==0 else h.RED
		var area=Rect2(p.x-71,p.y+51,142,40)
		h.Metal.cut(h,area,9.,Color("051323ea"))
		Kit.label(h,"你的英雄" if side==0 else "对方英雄",area.position.x,area.position.y+27,142,20,tint,true,true)
		h.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,51),p+Vector2(0,43),p+Vector2(7,51)]),Color("051323ea"))


func draw(h):
	showing = false
	var m = h.m
	if m.tick < until and notice != "" and m.can_inspect() and m.g.side == 0 and not m.dragging:
		var r = Rect2(1238,591,342,91)
		Kit.panel(h,r,notice_color)
		var rows = h.card_lines(notice,306,21)
		for i in rows.size():
			Kit.label(h,rows[i],r.position.x+10,r.get_center().y+7+(i-(rows.size()-1)*.5)*28,r.size.x-20,21,notice_color,true,true)
		return
	if not can_show(m):
		return
	if m.casting == "skill":
		var spec = h.H.ALL[h.g.heroes[0].race]
		var r = Rect2(SIDE.position,Vector2(334,145))
		Kit.panel(h,r,Kit.TEAL)
		Kit.label(h,spec.skill,1266,192,289,24,Kit.GOLD,false,true)
		h.rules.draw(h,spec.desc,Rect2(1266,209,290,70),20)
		return
	var content = guidance(m,h.g)
	if content.is_empty():
		return
	# Leave every legal target accessible even with an enlarged or panned board.
	if m.zoom > 1.08 or not m.pan_offset.is_zero_approx() or not m.zoom_center.is_zero_approx():
		return
	showing = true
	lineup(h)
	if hint_title != content[0]:
		hint_title = content[0]
		hint_started = m.tick
	var enter = smoothstep(0.,.16,m.tick-hint_started) if m.animals else 1.
	h.draw_set_transform(Vector2(0,5.*(1.-enter)))
	Kit.panel(h,SIDE,Kit.BRASS)
	h.Metal.seal(h,Vector2(1280,184),17.,Kit.CHOSEN)
	h.jewel(Vector2(1280,184),9.,Kit.TEAL)
	Kit.label(h,"首战指引",1309,191,93,18,Kit.GOLD)
	h.draw_set_transform(Vector2.ZERO)
	Kit.button(h,"guide_notes",Rect2(1404,159,79,50),"要点",Kit.Role.LINK,false,true,18)
	Kit.button(h,"guide_skip",Rect2(1486,159,81,50),"关闭",Kit.Role.LINK,false,true,18)
	Kit.label(h,content[0],1266,233,293,25,Kit.CREAM,false,true)
	var is_opening = opening and m.focused < 0
	h.rules.draw(h,content[1],Rect2(1266,250,290,76 if is_opening else 110),20)
	if is_opening:
		h.draw_line(Vector2(1266,331),Vector2(1557,331),Kit.LINE)
		Kit.label(h,"对方英雄生命降到 0，你就赢了。",1266,358,292,18,Kit.GOLD)
	var target = content[2]
	if target == null:
		return
	var pulse = sin(m.tick*3.8) if m.animals else 0.
	var p
	if target is Rect2:
		Kit.edge(h,target.grow(6),Kit.GOLD,22.,3.)
		p = Vector2(target.get_center().x,target.position.y-3)
		if target == m.feedback.DECK_RECT: p.y-=14.
	else:
		if not Rect2(24,98,1552,510).has_point(target): return
		if h.mouse.distance_to(target) < m.tile.x*.45:
			return
		var tile = m.cell(target)
		p = target if tile not in h.g.units else target - Vector2(0,m.tile.y*1.14)
		# A move up the board can project the selected model over its destination.
		if tile not in h.g.units and tile+9 in h.g.units:
			p.x += m.tile.x*.31
		if p.y<92: p = target+Vector2(m.tile.x*.31,-12)
	p.y -= 5.+pulse*3.
	for j in [0,1]:
		var at = p+Vector2.UP*j*9
		var pts = PackedVector2Array([at+Vector2(-11,-8),at,at+Vector2(11,-8)])
		h.draw_polyline(pts,Kit.NAVY,7.,true)
		h.draw_polyline(pts,Kit.GOLD,3.6,true)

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
		["walk", "移动棋子", "点绿框棋子，再点蓝格。每走一格花 1 点行动点。每枚棋子各算各的，新兵通常下次才能动。"],
		["hit", "攻击敌人", "选棋子，点红框敌人。攻击花 1 点行动点，通常每轮一次。距离较远时会先移动，移动另算。"],
		["end", "结束行动", "双方轮流行动。下次轮到你时抽 1 张牌，补充能量和行动点。多余的能量不会留到下一轮。"]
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
