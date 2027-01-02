extends RefCounted
## Per-match history of committed actions. Keep only display values: a unit may
## subsequently move, switch equipment, die or disappear from the board.
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
const ROW = 43
const DIVIDER = 29
const HEADER = 52
var entries = []
var offset = 0
var last_offset = 0
var panel = Rect2()
var can_go_back = false
var expanded = false
const RECENT = 3


func toggle():
	expanded = not expanded
	offset = 0


func clear():
	expanded = false
	entries.clear()
	last_offset = 0
	offset = 0
	panel = Rect2()
	can_go_back = false


func unit_label(u):
	if u.k == 12:
		return {"name": H.ALL[u.race].name, "side": u.s, "art": H.PORTRAIT_BASE + u.race}
	return {"name": "幻魂" if u.phantom else D.CARDS[u.k].n, "side": u.s, "art": u.k}


func card_label(k, side):
	return {"name": D.CARDS[k].n, "side": side, "art": k}


func unit_by_id(g, id):
	for u in g.units.values():
		if u.id == id:
			return u
	for e in g.events:
		if e.t == "hit" and e.id == id:
			return e.unit
	return null


func add(g, actor, verb, target, delta = 0, event = {}):
	entries.append({
		"round": event.get("action_round", g.round_number()),
		"side": event.get("action_side", g.side), "actor": actor,
		"verb": verb, "target": target, "delta": delta,
	})
	# Every new event brings the newest action back to the top.
	offset = 0


func ward_snapshot(g):
	var wards = {}
	for u in g.units.values():
		if u.shield and not g.hidden_at(u.z,0):
			wards[u.id] = unit_label(u)
	return wards


# Compare the two public views of the turn boundary. Record only elapsed
# effects on surviving actors. Spending, refreshing or losing sight cancels
# that expiry and must not produce another hit or sound.
func due(g):
	var pending = []
	for u in g.units.values():
		if g.hidden_at(u.z,0):
			continue
		for key in ["mark","curse","shade_end"]:
			if u[key] == g.turn and (key != "shade_end" or u.shadow >= 0):
				pending.append([u.id,key,g.turn])
	return pending


func elapsed(g, pending):
	var names = {"mark":"标记","curse":"怨咒","shade_end":"残影"}
	for row in pending:
		var u: Variant = unit_by_id(g,row[0])
		if not u or u.hp<=0 or g.turn<=row[2] or g.hidden_at(u.z,0):
			continue
		if u.get(row[1],-1) == row[2]:
			add(g,unit_label(u),names[row[1]],{"name":"到期"})


func record(g, command, attacker, defender, wards = {}):
	var hero = unit_label(g.heroes[g.side])
	var source = hero
	var fatigue = g.fatigue_loss()
	var stopped = -1
	if command == "hit":
		source = unit_label(attacker)
		var connects = g.events.any(func(e): return e.t == "hit" and e.id == defender.id)
		if not connects and not g.hidden_at(defender.z,0):
			stopped = defender.id
			add(g, source, "攻击", unit_label(defender), 0)
			if stopped in wards and not defender.shield:
				entries.back().blocked = "圣盾"
			else:
				for e in g.protection:
					if e.id == stopped and (e.amount>0 or e.flag) and not g.private_event(e,0):
						entries.back().blocked = "挡%d" % (e.amount+int(e.flag))
						break
	# Some deployment effects (repairs, healing) precede their card event.
	for e in g.events:
		if g.private_event(e,0): continue
		match e.t:
			"crystal":
				add(g, hero, "使用", {"name": D.IN_PLAY[e.k].n})
			"card":
				var card = card_label(e.k, g.side)
				var verb = "建造" if e.k in D.BUILDINGS else "部署"
				if e.k in D.WEAPONS:
					verb = "装备"
				elif command == "step" or (e.k == 4 and e.has("id") and e.z in g.units and g.units[e.z].phantom):
					card.name = "幻魂"
				add(g, hero, verb, card)
				source = card
			"effect":
				if g.side == 1 and (g.hidden_at(e.z,0) or (e.k == 119 and g.unscouted(e.z,0))):
					continue
				source = card_label(e.k, g.side)
				add(g, hero, "布设" if e.k in [13, 14, 175] else "施放", source)
			"skill":
				if g.side == 1 and g.hidden_at(e.z,0):
					continue
				source = hero.merged({"skill": e.race})
				add(g, source, "施放", {"name": H.ALL[e.race].skill})
			"walk":
				if command in ["walk", "step", "return", "travel"]:
					var mover = unit_by_id(g, e.id)
					if mover:
						var verb = "回影" if command == "return" else "移动"
						if command == "travel": verb = g.last
						add(g, unit_label(mover), verb, {"name": "%d 格" % e.path.size()})
	for e in g.events:
		if e.t not in ["hit", "heal"] or g.private_event(e,0):
			continue
		var target = unit_label(e.unit)
		var origin = unit_label(g.heroes[e.action_side]) if e.has("action_side") else source
		if e.t == "heal":
			if e.has("source"):
				origin = {"name": e.source, "side": -1, "art": target.art}
			if e.has("provider_id"):
				var provider = unit_by_id(g, e.provider_id)
				if provider and not g.hidden_at(provider.z,0):
					origin = unit_label(provider)
			add(g, origin, "治疗", target, e.dmg, e)
		elif e.source == "疲劳":
			continue
		elif e.source == "消散":
			add(g,target,"到期",{"name":"消散"},0,e)
		elif e.source == "献祭":
			add(g,source,"献祭",target,0,e)
		else:
			if e.has("source_card"):
				origin = card_label(e.source_card, 1 - e.unit.s)
			elif not e.source.is_empty():
				origin = {"name": e.source, "side": -1, "art": target.art}
			add(g, origin, "击败" if e.dead else "攻击", target, -g.displayed_amount(e), e)
	for event in g.protection:
		if event.id == stopped or g.private_event(event,0):
			continue
		var unit = unit_by_id(g,event.id)
		if unit and not g.hidden_at(unit.z,0):
			if event.amount > 0:
				add(g,unit_label(unit),"护甲抵挡",{"name":str(event.amount)})
			if event.get("flag",false):
				add(g,unit_label(unit),"王旗减伤",{"name":"1"})
	for id in wards:
		var unit = unit_by_id(g,id)
		if id != stopped and unit and not unit.shield and not g.hidden_at(unit.z,0):
			add(g,wards[id],"圣盾",{"name":"破碎"})
	if fatigue > 0:
		add(g, hero, "受到", {"name": "疲劳伤害"}, -fatigue)


func scroll(older):
	if older and can_go_back:
		expanded = true
		offset += 1
	elif not older:
		offset = maxi(0, offset - 1)


func tint(h, who):
	return [h.BLUE, h.RED][who.side] if who.get("side", -1) >= 0 else h.CREAM


func fatigue_text(item):
	return "受到 %d 点疲劳伤害" % absi(item.delta)


func story_card(item):
	# Follow a public log entry, never a concealed actor or its current tile.
	for subject in [item.actor,item.target]:
		if subject.get("art",-1) in D.LIST and subject.name == D.CARDS[subject.art].n:
			return subject.art
	return -1


func row(h, item, x, y, hit):
	var icon = Rect2(x + 14, y + 5, 33, 33)
	if hit.has_point(h.mouse):
		h.draw_rect(hit,Color(h.GOLD,.11))
	var color = tint(h, item.actor)
	if item.actor.has("skill"):
		h.skill_art(item.actor.skill, icon.get_center(), 15.)
	else:
		h.art(item.actor.art, icon)
		h.draw_rect(icon, Color(color, .84), false, 1.5)
	if hit.has_area():
		var tip = icon.end - Vector2(2, 2)
		h.draw_colored_polygon(PackedVector2Array([
			tip + Vector2(-4, 0), tip + Vector2(0, -4), tip + Vector2(4, 0), tip + Vector2(0, 4)
		]), h.GOLD)
	var change = item.delta
	var subject = item.actor.name
	var target = item.target.name
	if target == "疲劳伤害":
		h.txt(subject,x+57,y+28,16,color,108)
		h.txt(fatigue_text(item),x+164,y+28,16,h.RED,164)
		return
	var size = 20 if h.m.handheld else 17
	var room = 214 if change or item.verb == "攻击" else 259
	var phrase = subject + "   " + item.verb + "   " + target
	while size > 12 and h.bold.get_string_size(phrase, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	var start = x + 57
	h.txt(subject, start, y + 28, size, color)
	start += h.bold.get_string_size(subject + "   ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	h.txt(item.verb, start, y + 28, size, h.GOLD if item.verb == "击败" else h.MUTED)
	start += h.bold.get_string_size(item.verb + "   ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	h.txt(target, start, y + 28, size, tint(h, item.target))
	if change:
		h.mid("%+d" % change, x + 274, y + 28, 51, 19, h.RED if change < 0 else Color("75efb0"))
	elif item.verb == "攻击":
		h.mid(item.get("blocked","抵挡"), x + 274, y + 28, 51, 16, h.GOLD)


func toggle_rect():
	return Rect2(panel.position + Vector2(5,1),Vector2(145 if expanded else 324,50))


# Count from the oldest end. A page with more turn dividers holds fewer
# events, so the newest page cannot tell us where a swipe must stop.
func oldest_offset(room):
	var turn = -1
	for i in entries.size():
		var key = entries[i].round * 2 + entries[i].side
		room -= ROW + (DIVIDER if turn != key else 0)
		if room < 0:return entries.size()-i
		turn = key
	return 0


func draw(h, top, bottom):
	panel = Rect2()
	if entries.is_empty():
		return
	var x = maxf(22., h.battle_safe.position.x+10.)
	if h.m.handheld and not expanded:
		panel = Rect2(x,top,362,62)
		h.buttons.log_toggle = panel
		can_go_back = entries.size()>1
		h.box(panel,Color("0d1d30ef"),h.EDGE)
		row(h,entries.back(),x,top+9,Rect2())
		h.mid("+",x+321,top+40,34,25,h.GOLD)
		return
	if expanded:
		last_offset = oldest_offset(bottom-top-HEADER-11)
		offset = mini(offset,last_offset)
	var height = HEADER
	var visible = []
	var turn = -1
	var can_read = h.m.can_inspect() and h.g.side == 0 and h.m.wait <= 0.
	for i in range(entries.size() - offset - 1, -1, -1):
		if not expanded and visible.size() >= RECENT:
			break
		var item = entries[i]
		var key = item.round * 2 + item.side
		var gap = DIVIDER if turn != key else 0
		if top + height + gap + ROW + 11 > bottom:
			break
		var hit = Rect2()
		var card = story_card(item) if can_read else -1
		if card >= 0:
			hit = Rect2(x+9, top+height+gap, 316, ROW)
			h.buttons["tale_%d_%d" % [card, hit.position.y]] = hit
		visible.append([item, gap, hit])
		height += gap + ROW
		turn = key
	can_go_back = offset + visible.size() < entries.size()
	panel = Rect2(x, top, 334, height + 11)
	if expanded or can_go_back:
		h.buttons["log_toggle"] = toggle_rect()
	# Keep the public links and hit regions live. The small, collapsed list
	# only changes on an event, a change in available height, or player input.
	if not expanded and not h.m.handheld and not h.panels.is_empty() and not panel.has_point(h.mouse):
		h.panel_copy("log", [panel, visible, entries.size(), can_go_back])
	else:
		paint(h, visible)


func paint(h, visible):
	var x = panel.position.x
	var top = panel.position.y
	h.box(panel, Color("0d1d30ef"), h.EDGE)
	h.txt("战斗记录", x + 17, top + 34, 21, h.GOLD)
	if expanded or can_go_back:
		var bar = toggle_rect()
		h.mid("−" if expanded else "+",x+106,top+35,39,25,h.GOLD if bar.has_point(h.mouse) else h.MUTED)
	if expanded and (can_go_back or offset):
		h.btn("log_older", Rect2(x + 195, top + 3, 60, 46), "‹", false, can_go_back, 23)
		h.btn("log_newer", Rect2(x + 262, top + 3, 60, 46), "›", false, offset > 0, 23)
	var y = top + HEADER
	for pair in visible:
		var item = pair[0]
		if pair[1]:
			var color = h.BLUE if item.side == 0 else h.RED
			h.draw_rect(Rect2(x + 10, y, 314, DIVIDER - 2), Color(color, .11))
			h.jewel(Vector2(x + 24, y + 13), 4, color)
			var caption = h.g.round_label(item.round,item.side)
			h.txt(caption, x + 37, y + 19, 15, color)
			y += DIVIDER
		row(h, item, x, y, pair[2])
		y += ROW
