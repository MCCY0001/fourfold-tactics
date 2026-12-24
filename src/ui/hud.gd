extends Control
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
const PORTRAITS = preload("res://assets/heroes.png")
const C = D.CARDS
const DECKS = D.DECKS
const FONT = preload("res://assets/font.ttf")
const ATLAS = preload("res://assets/atlas.png")
const GADGETS = preload("res://assets/gadgets.png")
const MORE = preload("res://assets/more.png")
const COLORS = [Color("f1d592"), Color("ffb364"), Color("cb9aff"), Color("6ce5d5"), Color("81c9ff")]
const INK = Color("101b30")
const INK2 = Color("202f46")
const CREAM = Color("fff2cc")
const GOLD = Color("f9c969")
const EDGE = Color("b28a4a")
const MUTED = Color("b7ccd7")
const BLUE = Color("67dbff")
const RED = Color("ff7e72")
var m
var g
var mouse = Vector2.ZERO
var buttons = {}
var bold = FontVariation.new()


func _ready():
	prepare_art()
	bold.base_font = FONT
	bold.variation_embolden = 0.05
	bold.variation_opentype = {2003265652: 600}
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func button_at(pos):
	for key in buttons:
		if buttons[key].has_point(pos):
			return key
	return ""


func deck_rect(i):
	return Rect2(166 + i * 322, 234, 300, 426)


func card_rect(i):
	var n = g.players[0].hand.size()
	var w = minf(163.0, 910.0 / maxi(n, 1) - 9)
	return Rect2(800 + (i - 0.5 * n) * (w + 9) + 5, 718, w, 161)


func card_at(pos):
	if m.screen != "battle":
		return -1
	for i in m.g.players[0].hand.size():
		if card_rect(i).has_point(pos):
			return i
	return -1


func txt(s, x, y, size = 21, col = CREAM, width = -1, center = false, heavy = false):
	var font = bold
	var a = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font, Vector2(x, y), str(s), a, width, size, col)


func mid(s, x, y, w, size = 21, col = CREAM, heavy = false):
	txt(s, x, y, size, col, w, true, heavy)


func box(r, col, rim = EDGE):
	if fabric:
		if col == INK:
			col = Color("320f1b")
		elif col == INK2 or col == Color("324766"):
			col = Color("672234")
		elif col == Color("101c30fa") or col == Color("09182cdb"):
			col = Color("2b0d18f5")
		if rim == EDGE:
			rim = Color("af7843")
	var bevel = 6.0
	draw_rect(Rect2(r.position + Vector2(1, 5), r.size), Color("081221b5"))
	for l in 3:
		var outer = r.grow(-float(l) * 2)
		var x = outer.position.x
		var y = outer.position.y
		var w = outer.size.x
		var h = outer.size.y
		var fill = [Color("30202a"), rim, col][l]
		draw_rect(Rect2(x + bevel, y, w - 2 * bevel, h), fill)
		draw_rect(Rect2(x, y + bevel, w, h - 2 * bevel), fill)
		draw_rect(Rect2(x + 2, y + 2, w - 4, h - 4), fill)
	draw_line(r.position + Vector2(8, 4), r.position + Vector2(r.size.x - 8, 4), rim.lightened(0.18), 2)


func art(k, r, fade = 1.0):
	if k in D.LIST:
		source_art(k, r, fade)
		return
	var sheet = ATLAS
	var n = 4
	if k >= 200:
		sheet = PORTRAITS
		k -= 200
	elif k >= 100:
		k -= 100
	elif k >= 33:
		sheet = PORTRAITS
		k -= 25
	elif k >= 17:
		sheet = MORE
		k -= 17
	elif k >= 13 and k <= 16:
		sheet = GADGETS
		k -= 13
		n = 2

	var sz = sheet.get_size() / float(n)
	var source = Rect2(Vector2(k % n, int(k / n)) * sz + Vector2(3, 3), sz - Vector2(6, 6))
	# Crop to slot aspect instead of stretching the illustrations.
	var fit = minf(source.size.x / r.size.x, source.size.y / r.size.y)
	source = Rect2(source.get_center() - r.size * fit * .5, r.size * fit)
	draw_texture_rect_region(sheet, r, source, Color(fade, fade, fade))


func btn(id, r, label, primary = false, enabled = true, sz = 21):
	if m.handheld:
		label = (
			label
			. replace("   [E]", "")
			. replace("   [R]", "")
			. replace("   [Esc]", "")
			. replace("   Esc", "")
			. replace("图鉴   C", "图鉴")
		)
	if enabled:
		buttons[id] = r
	var hot = r.has_point(mouse) and enabled
	var color = Color("ffd878" if hot else "f4b740") if primary else (Color("324766") if hot else INK)
	box(r, color if enabled else INK2, GOLD if hot or primary else EDGE)
	if primary and enabled:
		draw_rect(
			Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, r.size.y * 0.35)), Color("fff8be42")
		)
	mid(
		label,
		r.position.x,
		r.get_center().y + sz * 0.34,
		r.size.x,
		sz,
		(Color("3d2618") if primary else CREAM) if enabled else MUTED,
		true
	)


func _draw():
	fabric = false
	buttons.clear()
	mouse = m.touch.position if m.handheld else get_local_mouse_position()
	g = m.g
	if m.book:
		gallery()
		return
	if m.screen == "menu":
		menu()
	else:
		battle()
		if (
			m.handheld
			and m.touch.is_holding()
			and not m.dragging
			and not m.help
			and not m.confirm
			and g.winner < 0
		):
			var held_card = card_at(m.touch.origin)
			if held_card >= 0:
				inspect_hand(g.players[0].hand[held_card])
		var age = m.tick - m.landed
		if m.animals and age < .48:
			draw_rect(Rect2(0, 0, 1600, 900), Color(.026, .038, .067, .8 * (1. - smoothstep(0., .48, age))))
	if m.help:
		rules()
	elif m.confirm:
		prompt()


func inspect_hand(k):
	var d = C[k]
	draw_rect(Rect2(0, 0, 1600, 900), Color("0c081486"))
	box(Rect2(309, 104, 982, 535), Color("290d19"), GOLD)
	full_card(k, Rect2(350, 145, 307, 454), true, 1., true)
	txt(d.n, 705, 217, 40, CREAM)
	txt(
		D.RANKS[d.rank] + " · " + D.CATEGORIES[D.category(k)] + "   " + str(d.c) + " 能量",
		705,
		272,
		26,
		frame_color(k)
	)
	txt(D.info(k), 705, 325, 24, Color.WHITE)
	draw_line(Vector2(705, 352), Vector2(1240, 352), EDGE, 1.5)
	paragraph(d.desc, 705, 401, 527, 25, CREAM, 5)
	txt("松开收起预览", 705, 587, 21, MUTED)


func menu():
	pass


func portrait(s):
	var x = 22 if s == 0 else 1244
	var a = g.heroes[s]
	var color = BLUE if s == 0 else RED
	box(Rect2(x, 21, 334, 122), INK, GOLD if g.side == s else EDGE)
	art(200 + a.race, Rect2(x + 10, 31, 100, 100))
	draw_rect(Rect2(x + 10, 31, 100, 100), GOLD, false, 2)
	txt(H.ALL[a.race].name, x + 122, 61, 23, color, -1, false, true)
	txt(H.ALL[a.race].race, x + 254, 58, 18, MUTED)
	life_bar(a, Rect2(x + 126, 77, 190, 33), true)
	a = m.held.get(a.id, a)
	if a.w >= 0:
		box(Rect2(x + 17, 145, 300, 53), INK)
		art(a.w, Rect2(x + 25, 152, 38, 38))
		txt(C[a.w].n, x + 78, 180, 21, CREAM, -1, false, true)
		txt("耐久 " + str(a.dur) if a.dur >= 0 else "永久", x + 223, 180, 19, GOLD)


func hover_cell(z):
	var corners = PackedVector2Array()
	for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		corners.append(
			m.cam.unproject_position(
				Vector3((z % 9 - 4 + d.x * .46) * m.spacing.x, 0, (int(z / 9) - 4 + d.y * .46) * m.spacing.y)
			)
		)
	draw_polyline(corners, Color("fffbe6cc"), 2.0, true)


func ambience():
	var t = m.tick
	if not m.animals:
		return
	weather(t, g.terrain)
	if g.winner < 0:
		var v = m.tick - m.change_time
		if v < 1.65:
			var src = Vector2(154, 320) if g.side == 0 else Vector2(1446, 320)
			var dst = m.board_c[g.heroes[g.side].z]
			for i in 8:
				var q = clampf(v * .95 - i * .037, 0, 1)
				var c = src.lerp(dst, q) - Vector2(0, 60 * sin(PI * q))
				var color = BLUE if g.side == 0 else RED
				draw_circle(c, 10 - i * .7, Color(color, .19 * sin(PI * q)))
				draw_circle(c, 4 - i * .29, Color(color, sin(PI * q)))


func visible_life(u):
	for item in m.cues:
		var e = item.event
		if e.t in ["hit", "heal"] and e.id == u.id:
			return e.before
	return u.hp


func grid():
	for effect in m.debris:
		var t = (m.tick - effect[2]) / effect[3]
		if t > .51:
			continue
		var pos = m.cam.unproject_position(effect[0] + effect[1] * t - Vector3.UP * 3.6 * t * t)
		draw_rect(Rect2(pos, Vector2.ONE * (5. - 6. * t)), Color(effect[4], 1. - 1.9 * t))
	var z = m.cell(mouse)
	if g.side == 0 and g.winner < 0 and m.wait <= 0:
		if z in m.focus_path:
			var a = m.focused
			for dst in m.focus_path[z]:
				draw_dashed_line(m.board_c[a], m.board_c[dst], Color.WHITE, 4, 8)
				a = dst
		for n in m.marks:
			draw_circle(m.board_c[n], 22, Color("ffdfda"), false, 3)
		if z >= 0 and z not in g.units:
			hover_cell(z)
	for n in g.ice:
		var p = m.board_c[n]
		var t = Color("70e4ff") if g.ice[n].s == 0 else Color("ff9987")
		var poly = PackedVector2Array()
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			poly.append(
				m.cam.unproject_position(
					Vector3(
						(n % 9 - 4 + corner.x * .46) * m.spacing.x,
						.02,
						(int(n / 9) - 4 + corner.y * .46) * m.spacing.y
					)
				)
			)
		draw_colored_polygon(poly, Color(t, .13 if n in g.units else .38))
		poly.append(poly[0])
		draw_polyline(poly, Color(t, .9), 2.)
		if n not in g.units:
			mid("霜", p.x - 20, p.y + 7, 40, 18, Color.WHITE)
	for u in g.units.values():
		if u.shade_end >= g.turn and u.shadow not in g.units:
			var c = m.board_c[u.shadow]
			draw_circle(c, 19, Color("191332cc"))
			mid("影", c.x - 18, c.y + 6, 36, 16, BLUE if u.s == 0 else RED)
	for trap in g.traps:
		var tr = g.traps[trap]
		var pt = m.board_c[trap]
		var badge = Rect2(pt - Vector2(19, 19), Vector2(38, 38))
		if trap in g.units:
			var side = -1 if g.units[trap].s == 0 else 1
			badge = Rect2(pt + Vector2(side * (33 if m.layout == 0 else 42) - 10, -23), Vector2(20, 20))
		var tint = BLUE if tr.s == 0 else RED
		if trap not in g.units:
			draw_arc(pt + Vector2(0, 6), 17, 0.45, 2.7, 16, tint, 2.7, true)
		if trap in g.units:
			art(tr.k, badge)
			draw_rect(badge, tint, false, 2)
		if z == trap:
			mid(C[tr.k].n, pt.x - 49, pt.y + 54 if trap in g.units else pt.y + 31, 98, 16, Color.WHITE, true)
	for u in g.units.values():
		unit_bar(u, z == u.z or m.focused == u.z)
		var ls = status_labels(u)
		if not ls.is_empty():
			var pt = m.board_c[u.z] + Vector2(0, -31 if g.units.has(u.z + 9) else 5)
			box(Rect2(pt - Vector2(22, 11), Vector2(44, 22)), INK, BLUE if u.s == 0 else RED)
			mid(ls[0], pt.x - 22, pt.y + 5, 44, 13, CREAM)
	for item in m.cues:
		var ev = item.event
		if ev.t == "hit" and ev.dead:
			unit_bar(ev.unit, false)
	for id in vitals:
		var v = vitals[id]
		if v.after == 0 and v.unit.z not in g.units and (m.tick - v.born) < v.speed * .79:
			unit_bar(v.unit, false)
	var events = []
	if g.side == 0 and m.wait <= 0 and g.winner < 0:
		if m.casting == "skill" and z in m.aim:
			events = g.simulate("skill", -1, z)
		elif m.chosen >= 0 and z in m.aim:
			events = g.simulate(
				"card", m.chosen, m.anchor if m.anchor >= 0 else z, m.enhanced, z if m.anchor >= 0 else -1
			)
		elif z in m.marks and m.focused in g.units:
			events = g.simulate("hit", m.focused, z, m.enhanced)
		elif z in g.steps:
			events = g.simulate("step", m.bonus_origin(z), z)
	var totals = {}
	var origin = {}
	for ev in events:
		if ev.t == "walk":
			var dst = ev.path.back()
			var origin_cell = z
			for actor in g.units.values():
				if actor.id == ev.id:
					origin_cell = actor.z
			if dst != origin_cell:
				draw_dashed_line(m.board_c[origin_cell], m.board_c[dst], GOLD, 3, 6)
			draw_circle(m.board_c[dst], 18, GOLD, false, 3)
			if dst in g.ice:
				mid("霜地", m.board_c[dst].x - 30, m.board_c[dst].y + 31, 60, 15, CREAM)
		if ev.t == "hit" or ev.t == "heal":
			totals[ev.id] = totals.get(ev.id, 0) + (ev.dmg if ev.t == "heal" else -ev.dmg)
			origin[ev.id] = ev.z
	for id in totals:
		var pt = m.board_c[origin[id]]
		var delta = totals[id]
		var msg = ("+" if delta >= 0 else "") + str(delta)
		box(Rect2(pt.x - 27, pt.y - 38, 54, 33), INK, RED if delta < 0 else BLUE)
		mid(msg, pt.x - 27, pt.y - 14, 54, 18, RED if delta < 0 else BLUE)
	for f in m.floats:
		var t = m.tick - f.time
		if t < 0:
			continue
		var target = m.board_c[f.z] - Vector2(0, 21)
		if f.has("from"):
			if t < 0.15 * f.speed:
				var cur = m.board_c[f.from].lerp(target, t / (0.15 * f.speed))
				draw_line(cur, cur + (m.board_c[f.from] - cur) * 0.21, GOLD, 4)
				draw_circle(cur, 7, Color.WHITE)
		else:
			var x = target.x - 100
			var t0 = clampf(t / .84, 0., 1.)
			var y = target.y - 8 - 34 * (1. - pow(1. - t0, 2.)) - (28 if f.get("label", false) else 0)
			var size = roundi((20 if f.get("label", false) else 29) + 9 * sin(clampf(t / .19, 0., 1.) * PI))
			var alpha = 1. - smoothstep(.56, .86, t)
			for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 3)]:
				mid(f.text, x + o.x, y + o.y, 200, size, Color(INK, alpha), true)
			mid(f.text, x, y, 200, size, Color(f.color, alpha), true)


func hand():
	var p = g.players[0]
	var over = card_at(mouse)
	for i in p.hand.size():
		var k = p.hand[i]
		var d = C[k]
		var r = card_rect(i)
		var hot = (over == i or m.chosen == i) and g.side == 0
		if hot:
			r.position.y -= 13
		var x = r.position.x
		var y = r.position.y
		var w = r.size.x
		var can = p.energy >= d.c
		full_card(k, r, hot, 1. if can else .51, true)
	if p.hand.is_empty():
		mid("手牌用尽  ·  下回合补充", 530, 803, 540, 24, CREAM, true)
	if m.dragging and m.chosen >= 0:
		var r = Rect2(mouse + (Vector2(-36, -118) if m.handheld else Vector2(14, 11)), Vector2(71, 71))
		art(p.hand[m.chosen], r)
		draw_rect(r, GOLD, false, 3)


func details():
	var pos = m.cell(mouse)
	var over = card_at(mouse)
	var index = over if over >= 0 and not m.dragging else m.chosen
	var x = 1248
	if index >= 0:
		var k = g.players[0].hand[index]
		var d = C[k]
		box(Rect2(x, 202, 332, 416), INK, frame_color(k))
		full_card(k, Rect2(x + 94, 217, 144, 185), true)
		mid(D.RANKS[d.rank] + "  ·  " + d.trait + "  ·  " + str(d.c) + " 能量", x, 432, 332, 18, frame_color(k))
		mid(D.info(k), x, 461, 332, 16, Color.WHITE)
		paragraph(d.desc, x + 14, 491, 303, 16, CREAM, 5)
		var status = "点击或拖动至目标格"
		if d.c > g.players[0].energy:
			status = "能量不足"
		elif k in D.WEAPONS:
			status = "装备给英雄  ·  替换旧武器"
		if pos in m.aim:
			status = "出牌后剩余能量 " + str(g.players[0].energy - d.c)
		if m.anchor >= 0:
			status = "选择维修目标" if k == 47 else "再点金框选择落点"
		mid(status, x, 602, 332, 17, BLUE)
		return
	if pos in g.traps and not g.units.has(pos):
		var trap = g.traps[pos]
		box(Rect2(x, 185, 332, 92), INK)
		mid(
			("我方" if trap.s == 0 else "敌方") + " · " + C[trap.k].n,
			x,
			221,
			332,
			22,
			BLUE if trap.s == 0 else RED
		)
		paragraph(C[trap.k].desc, x + 13, 245, 305, 15, CREAM, 2)
		return
	var z = pos if pos in g.units else m.focused
	if z in g.units:
		var u = g.units[z]
		var d = g.weapon(u)
		var t = C[u.k]
		var top = 202 if g.heroes[1].w >= 0 else 149
		box(Rect2(x, top, 332, 232), INK)
		txt(t.n, x + 16, top + 33, 20, BLUE if u.s == 0 else RED, -1, false, true)
		txt("生命 %d/%d   行动 %d/%d" % [u.hp, g.maxhp(u), u.ap, t.ap], x + 118, top + 33, 17)
		mid(
			"攻击 %d     射程 %s     已攻击 %d 次" % [d.atk + u.bonus, "2–4" if u.k == 32 else str(d.r), u.used],
			x,
			top + 66,
			332,
			17,
			CREAM,
			true
		)
		var hint = (
			("临时士兵，下一己方回合结束消散，不会产生余魂。" if u.phantom else t.desc)
			if u.slow == 0
			else "下回合少 " + str(u.slow) + " 行动点"
		)
		if pos in m.marks:
			hint = "攻击消耗 1 行动点，伤害见目标格"
		elif pos in m.focus_path:
			hint = "移动 %d 格   ·   剩余 %d 行动点" % [m.focus_path[pos].size(), u.ap - m.focus_path[pos].size()]
		paragraph(hint, x + 15, top + 101, 303, 16, GOLD, 5)
		var flags = status_labels(u)
		mid(" · ".join(flags.slice(0, 4)), x, top + 217, 332, 16, BLUE)


func battle():
	ambience()
	if m.scenic and g.winner < 0:
		return
	for id in vitals.keys():
		if m.tick - vitals[id].born > 1.1:
			vitals.erase(id)
	while bursts.size() > 0 and m.tick - bursts[0].born > 1.15:
		bursts.pop_front()
	grid()
	var stamp = (
		g.THEMES[g.terrain]
		+ "    ·    "
		+ (g.MODES[m.strategy] if m.strategy != 2 else "远征 %d / 3" % (m.stage + 1))
	)
	box(Rect2(646, 14, 308, 48), INK)
	mid(stamp, 646, 46, 308, 19, GOLD, true)
	portrait(0)
	portrait(1)
	hand()
	var p = g.players[0]
	box(Rect2(19, 624, 312, 69), INK)
	mid(
		"第 %d 回合   ·   " % g.players[g.side].round + ("我方行动" if g.side == 0 else "敌方行动"),
		19,
		668,
		312,
		25,
		BLUE if g.side == 0 else RED,
		true
	)
	box(Rect2(19, 709, 312, 169), INK)
	var u = g.units.get(m.focused, g.heroes[0])
	if u.s != 0:
		u = g.heroes[0]
	for j in 2:
		art(114 + j, Rect2(36, 724 + j * 54, 46, 46))
		txt("能量" if j == 0 else "行动点", 96, 756 + j * 54, 22, CREAM, -1, false, true)
		var spec = "%d / %d" % [p.energy, p.cap] if j == 0 else "%d / %d" % [u.ap, C[u.k].ap]
		txt(spec, 217, 756 + j * 54, 24, BLUE if j == 0 else GOLD, -1, false, true)
	mid("牌库 %d    ·    手牌 %d / 8" % [p.pile.size(), p.hand.size()], 20, 860, 312, 18, MUTED)
	details()
	abilities()
	if g.side == 0 and g.winner < 0 and m.wait <= 0:
		if m.handheld and (m.chosen >= 0 or m.casting != ""):
			btn("abort", Rect2(20, 251, 310, 66), "取消选牌" if m.chosen >= 0 else "取消技能", false, true, 23)
		var option = m.enhancement()
		if option != "":
			btn(
				"enhance",
				Rect2(21, 334, 306, 51),
				("✓ " if m.enhanced else "") + option + "   [E]",
				m.enhanced,
				true,
				18
			)
		if m.focused in g.units and g.units[m.focused].s == 0 and g.can_return(g.units[m.focused]):
			btn("rewind", Rect2(21, 392, 306, 46), "返回残影   [R]", false, true, 18)
		if not g.steps.is_empty() and m.chosen < 0 and m.casting == "":
			btn("skip", Rect2(21, 260, 306, 50), "放弃额外行动   [Esc]", false, true, 18)
			for n in g.steps:
				var pos = m.board_c[n]
				if g.steps[n].size() > 2 and g.steps[n][2] is Dictionary:
					draw_dashed_line(m.board_c[m.bonus_origin(n)], pos, GOLD, 2., 5.)
				draw_circle(pos, 21, Color("122643df"))
				mid(g.steps[n][1], pos.x - 30, pos.y + 6, 60, 16, GOLD)
	btn("help", Rect2(1270, 637, 96, 45), "规则", false, true, 18)
	btn("sound", Rect2(1374, 637, 96, 45), "静音" if m.quiet else "音效", false, true, 18)
	btn("menu", Rect2(1478, 637, 96, 45), "返回", false, true, 18)
	btn("book", Rect2(1270, 698, 144, 48), "图鉴   C", false, true, 18)
	btn("speed", Rect2(1420, 698, 154, 48), "动画   ×2" if m.haste else "动画   ×1", false, true, 18)
	btn(
		"next",
		Rect2(1270, 765, 304, 106),
		"结束回合" if g.side == 0 else "对手行动中",
		true,
		g.side == 0 and m.wait <= 0,
		31
	)
	if m.history.size() > 1 and Input.is_key_pressed(KEY_L):
		box(Rect2(19, 410, 336, 100), INK)
		for j in m.history.size():
			var entry = m.history[j]
			txt(entry, 35, 438 + 27 * j, 16, BLUE if entry.begins_with("我方") else RED, 303)
	if m.tick < m.until or g.last != "":
		var top = 198 if g.heroes[0].w >= 0 else 148
		box(Rect2(23, top, 331, 45), INK)
		mid(m.message if m.tick < m.until else g.last, 23, top + 29, 331, 16, CREAM, true)
	if g.winner >= 0 and m.wait == 0:
		buttons.clear()
		draw_rect(Rect2(0, 0, 1600, 900), Color("060e20b6"))
		box(Rect2(452, 215, 696, 469), INK, GOLD)
		art(200 + g.heroes[g.winner].race, Rect2(730, 249, 140, 140))
		mid(
			("远征通关" if m.strategy == 2 and m.stage == 2 else "战斗胜利") if g.winner == 0 else "战斗失利",
			452,
			467,
			696,
			56,
			GOLD if g.winner == 0 else RED,
			true
		)
		mid("第 %d 回合    ·    " % g.players[g.side].round + g.last, 452, 521, 696, 21, CREAM)
		btn("menu", Rect2(514, 563, 268, 77), "主菜单")
		btn(
			"start",
			Rect2(815, 563, 268, 77),
			"下一关" if m.strategy == 2 and m.stage < 2 and g.winner == 0 else "再来一局",
			true
		)


func prompt():
	buttons.clear()
	draw_rect(Rect2(0, 0, 1600, 900), Color("091123bb"))
	box(Rect2(515, 326, 570, 248), INK, GOLD)
	mid("退出当前对战？本局进度将丢失", 515, 411, 570, 29, CREAM, true)
	btn("leave", Rect2(561, 466, 209, 66), "主菜单")
	btn("stay", Rect2(825, 466, 209, 66), "继续战斗", true)


func rules():
	buttons.clear()
	draw_rect(Rect2(0, 0, 1600, 900), Color("061021cd"))
	box(Rect2(262, 81, 1076, 738), INK, GOLD)
	mid("战 场 手 册", 262, 161, 1076, 42, GOLD, true)
	var lines = [
		["目标", "蓝方在左，击败右侧红方英雄获胜。点击英雄或士兵查看可用行动。"],
		["走位", "蓝格移动，红框攻击。每步或攻击花 1 行动点，通常每回合限攻击一次。"],
		["兵种", "步兵走四向，骑兵可斜走，狮鹫能越障。射程按横纵格数之和计算。"],
		["出牌", "点击手牌后点金框格，或直接拖放。英雄两格内可部署，兵营四邻可召兵。"],
		["武器", "职业武器需先入组，抽到后和通用武器一样，花能量装备给英雄。"],
		["行动", "新兵下回合行动，冲锋例外。点箭塔可手动射击。能量每回合回满并成长。"],
		["补牌", "每回合抽两张，最多八张，超出的弃置。空牌库继续抽牌会受到递增伤害。"],
		(
			["触摸", "长按手牌看大图。点牌再点目标，或拖动出牌。再点同一张牌取消。"]
			if m.handheld
			else ["快捷键", "E 强化 / 击退   R 回影   右键取消   空格结束回合   F11 全屏"]
		)
	]
	for j in lines.size():
		var y = 235 + j * 62
		txt(lines[j][0], 317, y, 22, BLUE, -1, false, true)
		txt(lines[j][1], 428, y, 21)
	mid(
		(
			"系统返回键可取消选择或关闭当前页面   ·   点击任意位置继续"
			if m.handheld
			else "Q 技能   ·   1–8 选牌   ·   G 格线   ·   Tab 环视   ·   金色文字可额外行动   ·   点击继续"
		),
		262,
		771,
		1076,
		20,
		GOLD,
		true
	)


const FOLIOS = [
	preload("res://assets/folio0.png"),
	preload("res://assets/folio1.png"),
	preload("res://assets/folio2.png"),
	preload("res://assets/folio3.png"),
	preload("res://assets/folio4.png"),
	preload("res://assets/folio5.png")
]
var explain = false
var rank_pick = -1
var race_pick = -2
var gallery_start = 0
var grade = -1
var editor_start = 0
var only_class = false
var gradient
var gleam
var shadow_map


func prepare_art():
	var f = Gradient.new()
	f.offsets = PackedFloat32Array([0., .43, .67, .86, 1.])
	f.colors = PackedColorArray(
		[Color("0714270b"), Color("08142500"), Color("08112669"), Color("081321e6"), Color("060e1afa")]
	)
	gradient = GradientTexture2D.new()
	gradient.gradient = f
	gradient.fill_to = Vector2.DOWN
	var l = Gradient.new()
	l.colors = PackedColorArray([Color("ffffff00"), Color("fff3d2c0"), Color("ffffff00")])
	l.offsets = PackedFloat32Array([0., .5, 1.])
	gleam = GradientTexture2D.new()
	gleam.gradient = l
	gleam.fill_from = Vector2(.09, .12)
	gleam.fill_to = Vector2(.91, .88)
	var h = Gradient.new()
	h.colors = PackedColorArray([Color.WHITE, Color("ffffff00")])
	shadow_map = GradientTexture2D.new()
	shadow_map.gradient = h
	shadow_map.fill = GradientTexture2D.FILL_RADIAL
	shadow_map.fill_from = Vector2(.5, .5)
	shadow_map.fill_to = Vector2(.99, .5)


func frame_color(k):
	return Color(D.TINT[C[k].rank])


func source_art(k, r, fade):
	var i = D.FOLIO.find(k)
	var first = i < 8
	var tex = FOLIOS[0] if first else FOLIOS[1 + int((i - 8) / 16)]
	var j = i if first else (i - 8) % 16
	var size = tex.get_size() / Vector2(4, 2 if first else 4)
	var cell = Rect2(Vector2(j % 4, int(j / 4)) * size, size).grow(-5)
	var ratio = minf(cell.size.x / r.size.x, cell.size.y / r.size.y)
	var src = Rect2(cell.position + (cell.size - r.size * ratio) * Vector2(.50, .27), r.size * ratio)
	draw_texture_rect_region(tex, r, src, Color(fade, fade, fade))


func paragraph(s, x, y, w, sz, col, lines = 4):
	var start = 0
	var n = 0
	while start < s.length() and n < lines:
		var count = mini(int(w / sz), s.length() - start)
		while (
			count > 1
			and bold.get_string_size(s.substr(start, count), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w
		):
			count -= 1
		while (
			start + count < s.length()
			and bold.get_string_size(s.substr(start, count + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= w
		):
			count += 1
		if n + 1 < lines and count > 1 and start + count < s.length() and s[start + count] in "。，、；：！？）】」":
			count -= 1
		txt(s.substr(start, count), x, y + n * (sz + 6), sz, col, w)
		start += count
		n += 1


func jewel(p, sz, col):
	draw_colored_polygon(
		PackedVector2Array(
			[
				p + Vector2.UP * sz,
				p + Vector2.RIGHT * sz * .77,
				p + Vector2.DOWN * sz,
				p + Vector2.LEFT * sz * .77
			]
		),
		col.darkened(.27)
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				p + Vector2.UP * sz,
				p + Vector2.RIGHT * sz * .77,
				p + Vector2(0, sz * .24),
				p + Vector2.LEFT * sz * .77
			]
		),
		col.lightened(.22)
	)
	draw_line(p + Vector2.UP * sz, p + Vector2.LEFT * sz * .77, Color("fff4c9"), 1.3, true)


func full_card(k, r, focus = false, fade = 1.0, stats = false):
	var d = C[k]
	var rank = d.rank
	var tint = frame_color(k)
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	var h = r.size.y
	var large = w >= 192
	var center = r.get_center()
	var end = r.end
	var corner = [2., 7., 10., 7., 13.][rank] if large else [1., 4., 6., 4., 7.][rank]
	if rank >= 2 or focus:
		draw_texture_rect(shadow_map, r.grow(21 if large else 10), false, Color(tint, .35 if focus else .14))
	draw_rect(r.grow(2), Color("060b15"))
	art(k, r.grow(-2), fade)
	draw_texture_rect(gradient, r.grow(-2), false)
	var rim = PackedVector2Array(
		[
			Vector2(x + corner, y),
			Vector2(end.x - corner, y),
			Vector2(end.x, y + corner),
			Vector2(end.x, end.y - corner),
			Vector2(end.x - corner, end.y),
			Vector2(x + corner, end.y),
			Vector2(x, end.y - corner),
			Vector2(x, y + corner),
			Vector2(x + corner, y)
		]
	)
	draw_polyline(rim, tint, 3 if large else 2, true)
	if rank >= 1:
		var metal = GOLD if rank > 2 else tint.lightened(.42)
		for sign0 in [-1, 1]:
			var sx = center.x + sign0 * (w * .5 - 4.)
			for side0 in [-1, 1]:
				var sy = center.y + side0 * (h * .5 - 4.)
				var p = Vector2(sx, sy)
				var vx = Vector2(-sign0, 0)
				var vy = Vector2(0, -side0)
				var l = corner * 1.8
				draw_polyline(
					PackedVector2Array(
						[p + vy * l, p + vy * (corner * .6), p + vx * (corner * .6), p + vx * l]
					),
					metal,
					1.25,
					true
				)
				if rank == 3:
					for j in 3:
						draw_line(
							p + vy * (corner + j * 3.),
							p + vy * (corner + 5 + j * 3.) + vx * 3.,
							GOLD,
							1.25,
							true
						)
				if rank == 4:
					jewel(p + (vx + vy) * corner * .66, corner * .33, metal)
	if rank >= 2:
		var pos = Vector2(center.x, y + 3)
		var sz = 13 if large else 7
		if rank == 4:
			draw_circle(pos, sz + 5, INK)
			draw_circle(pos, sz + 5, GOLD, false, 1.2, true)
			for q in 2:
				var sign1 = 1 if q == 0 else -1
				var v = Vector2(sign1, 0)
				draw_polyline(
					PackedVector2Array(
						[
							pos + Vector2.DOWN * sz,
							pos + v * sz * 1.6 + Vector2.DOWN * sz * .34,
							pos + v * sz * 3.8 - Vector2.DOWN * 3
						]
					),
					GOLD,
					1.1,
					true
				)
		if rank == 3:
			jewel(pos, sz * 1.5, GOLD)
		draw_circle(pos, sz + 2, GOLD if rank >= 3 else tint)
		draw_circle(pos, sz, INK)
		jewel(pos, sz * .85, tint)
	if m.animals and (rank >= 2 or focus):
		var age = m.tick + k * 1.7
		if large and focus:
			var wave = fposmod(age, 6.) / 2.6
			if wave < 1.:
				var band = Rect2(x + 3, y + 4 + wave * h * .52, w - 6, h * .27)
				draw_texture_rect(gleam, band, false, Color(tint.lightened(.6), .19 * sin(PI * wave)))
		var amount = (4 + rank * 6) if large else (2 + rank)
		for j in amount:
			var f = fposmod(age * (.105 + j % 3 * .035) + j * .618, 1.)
			var sign0 = -1 if j % 2 == 0 else 1
			var pt = Vector2(
				center.x + sign0 * (w * .5 + sin(f * 7 + age * .41 + j) * (16 if large else 3)), end.y - h * f
			)
			var a = sin(f * PI) * (.57 + .43 * sin(age * 2 + j))
			var size = (3 + rank * 1.7 if large else 3) * a
			draw_texture_rect(
				shadow_map,
				Rect2(pt - Vector2.ONE * size * 1.6, Vector2.ONE * size * 3.2),
				false,
				Color(tint, a * .64)
			)
			if j % 4 == 0 and large:
				draw_line(pt - Vector2.UP * size, pt + Vector2.UP * size, Color(CREAM, a), 1.4, true)
				draw_line(
					pt - Vector2.LEFT * size * .65, pt + Vector2.LEFT * size * .65, Color(CREAM, a), 1.4, true
				)
			draw_circle(pt, maxf(0.3, size * .27), Color(Color.WHITE, a))
		if large and rank >= 3:
			for j in rank - 2:
				for n in 26:
					var f = fposmod(age * .145 + .5 * j - .0026 * n, 1.) * 2.
					var pt = Vector2(
						center.x + (w * .5 + 17) * sin(PI * f), center.y + (h * .5 + 14) * cos(PI * f)
					)
					if absf(pt.x - center.x) < w * .5 - 6 and absf(pt.y - center.y) < h * .5 - 6:
						continue
					draw_circle(pt, 2.8 - n * .09, Color(tint.lightened(.5), .9 - .034 * n))
	badges(k, r, fade)
	if focus:
		draw_line(Vector2(x + 12, end.y + 4), Vector2(end.x - 12, end.y + 4), GOLD, 2.5)


func short_stats(k):
	var d = C[k]
	if k in D.SPELLS:
		return "范围 " + str(d.r) + " 格"
	if k in D.WEAPONS:
		return "攻%d 距%d 耐%s" % [d.atk, d.r, str(d.dur) if d.dur > 0 else "∞"]
	return "攻%d 血%d 距%d" % [d.atk, d.hp, d.r] if d.atk > 0 else "生命 " + str(d.hp)


func book_click(pos):
	var id = button_at(pos)
	if id == "back":
		m.book = false
	elif id == "explain":
		explain = not explain
	elif id.begins_with("item"):
		m.entry = int(id.substr(4))
		explain = false
	elif id == "pgprev":
		gallery_start = maxi(0, gallery_start - 18)
	elif id == "pgnext":
		gallery_start += 18
	else:
		if id == "rank":
			rank_pick = (rank_pick + 2) % 6 - 1
		elif id == "racefilter":
			race_pick = (race_pick + 3) % 10 - 2
		elif id == "resetbook":
			rank_pick = -1
			race_pick = -2
			m.group = 0
		elif id.begins_with("tab"):
			m.group = int(id.substr(3))
		else:
			return
		gallery_start = 0
		explain = false
		m.entry = -1
	m.tone(0)


func gallery():
	playmat()
	txt("卡 牌 图 鉴", 55, 83, 38, GOLD)
	txt("88 种卡牌     /     八族职业牌 56 种", 56, 123, 18, MUTED)
	btn("back", Rect2(1398, 47, 152, 55), "返回   Esc", false, true, 19)
	for j in 5:
		btn(
			"tab" + str(j),
			Rect2(377 + j * 151, 52, 137, 55),
			D.CATEGORIES[j] + " " + str(88 if j == 0 else D.GROUPS[j - 1].size()),
			j == m.group,
			true,
			20
		)
	btn(
		"racefilter",
		Rect2(53, 143, 205, 45),
		("全部种族" if race_pick == -2 else ("通用牌" if race_pick == -1 else H.ALL[race_pick].race)) + "    ›",
		false,
		true,
		18
	)
	btn(
		"rank",
		Rect2(269, 143, 187, 45),
		("全部稀有度" if rank_pick < 0 else D.RANKS[rank_pick]) + "    ›",
		false,
		true,
		18
	)
	btn("resetbook", Rect2(468, 143, 112, 45), "重置", false, true, 17)
	var src = D.LIST if m.group == 0 else D.GROUPS[m.group - 1]
	var cards = src.filter(
		func(k):
			return (race_pick == -2 or C[k].race == race_pick) and (rank_pick < 0 or C[k].rank == rank_pick)
	)
	if gallery_start >= cards.size():
		gallery_start = 0
	var view = cards.slice(gallery_start, gallery_start + 18)
	if view.is_empty():
		mid("当前筛选没有卡牌，点击重置查看全部", 0, 430, 1600, 24, MUTED)
		return
	if m.entry not in view:
		m.entry = view[0]
	var active = m.entry
	for j in view.size():
		var k = view[j]
		var r = Rect2(54 + j % 6 * 176, 213 + int(j / 6) * 215, 151, 194)
		buttons["item" + str(k)] = r
		if r.has_point(mouse):
			active = k
		full_card(k, r, k == m.entry or r.has_point(mouse), 1., true)
	btn("pgprev", Rect2(855, 143, 65, 45), "‹", false, gallery_start > 0, 26)
	mid("%d / %d" % [int(gallery_start / 18) + 1, ceili(cards.size() / 18.)], 923, 174, 94, 20, CREAM)
	btn("pgnext", Rect2(1021, 143, 65, 45), "›", false, gallery_start + 18 < cards.size(), 26)
	mid(
		("共 %d 种    ·    点卡牌查看详情" if m.handheld else "共 %d 种    ·    悬停预览，点击固定") % cards.size(),
		46,
		875,
		1032,
		18,
		MUTED
	)
	var d = C[active]
	var col = frame_color(active)
	box(Rect2(1114, 134, 436, 737), Color("101c30fa"), col.darkened(.24))
	full_card(active, Rect2(1200, 171, 264, 377), true, 1., true)
	var race = H.ALL[d.race].race + " · " + d.trait if d.race >= 0 else "通用"
	mid(
		(
			D.RANKS[d.rank]
			+ " · "
			+ D.CATEGORIES[D.category(active)]
			+ "    "
			+ race
			+ "    限 "
			+ str(D.cap(active))
			+ " 张"
		),
		1115,
		589,
		434,
		18,
		col
	)
	mid(D.info(active), 1115, 625, 434, 18, Color.WHITE)
	if d.race >= 0:
		btn("explain", Rect2(1148, 779, 368, 37), "查看卡牌效果" if explain else "查看本族机制   ›", false, true, 16)
	paragraph(D.SYNERGY[d.race] if explain and d.race >= 0 else d.desc, 1143, 663, 378, 17, CREAM, 5)
	var decks = []
	for j in D.PRESETS:
		if j >= 4 and d.race >= 0 and int((j - 4) / 2) != d.race:
			continue
		if D.preset(j, maxi(0, d.race)).counts[active]:
			decks.append(DECKS[j].name)
	mid(("收录于 " + "、".join(decks.slice(0, 3))) if decks.size() else "可加入自组牌", 1115, 835, 434, 17, MUTED)


func weather(t, biome):
	var amounts = [46, 212, 158, 91]
	for i in amounts[biome]:
		var layer = fposmod(i * 0.61803, 1.)
		var f = fposmod(t * (.053 + .108 * layer) + .414213 * i, 1.)
		var alpha = sin(f * PI) * (.35 + .55 * layer)
		var x = fposmod(i * 769.7, 1710.) - 55
		var y = fposmod(i * 293.7, 800.)
		match biome:
			0:
				var pos = Vector2(
					fposmod(x + 310 * f + 42 * sin(t * 1.65 + i), 1660.) - 30,
					y * .53 + f * 369 + 8 * cos(i + t * 1.9)
				)
				var v = Vector2.from_angle(.9 * sin(i + t * 2.7) + .39) * (3.5 + layer * 5.)
				draw_line(
					pos + Vector2(6, 15) - v, pos + Vector2(6, 15) + v, Color(.07, .12, .04, alpha * .46), 3
				)
				draw_line(
					pos - v,
					pos + v,
					Color(Color(["ffb823", "eb641c", "b0de38"][i % 3]), alpha),
					3.3 + layer * 1.9
				)
				draw_line(pos - v * .7, pos + v * .45, Color(1, .95, .62, alpha), 1.)
			1:
				var pos = Vector2(x + sin(t + i) * 20. + 55. * f + sin(i * .41 + t * .22) * 66., 970 * f - 45)
				var size = 1. + layer * 2.7
				if i % 6 == 0:
					draw_circle(pos, size * 2., Color(.74, .91, 1., alpha * .28))
				draw_circle(pos, size, Color(.99, 1., 1., alpha))
				if i % 12 == 0:
					for a in 3:
						var v = Vector2.from_angle(a * PI / 3. + t * .55 + i) * 5.3
						draw_line(pos - v, pos + v, Color(1, 1, 1, alpha), 1.5)
			2:
				var gust = fposmod(f * 2.1 + .05 * sin(t * 1.1), 1.)
				var pos = Vector2(1750. * gust - 75., y + 15. * sin(t + i) - gust * 102.)
				var span = (6. + 24. * layer) * (1.2 + .3 * cos(t * 2.))
				var trail = Vector2(span, -span * .065)
				draw_line(pos, pos - trail, Color(.98, .73, .31, alpha * .61), 1.6)
				draw_rect(Rect2(pos, Vector2(3, 2)), Color(1., .93, .74, alpha))
			3:
				var pos = Vector2(x + sin(t * .8 + i) * 24., y + 100. - 230. * f)
				var c = Color("76eeff" if i % 2 else "f8a3ff")
				alpha *= .72 + .28 * sin(t * 3 + i)
				draw_circle(pos, 10. * layer + 3., Color(c, alpha * .15))
				draw_circle(pos, 1. + layer * 2., Color(c, alpha))
				if i % 3 == 0:
					draw_line(pos - Vector2(0, 7), pos + Vector2(0, 7), Color(c, alpha), 1.8)
					draw_line(pos - Vector2(5, 0), pos + Vector2(5, 0), Color(c, alpha), 1.5)


# Combat state settles once. Both the floating and portrait bars use the same timeline.
var vitals = {}
var bursts = []


func life_change(e, delay):
	var rate = .54 if m.haste else 1.
	var healing = e.t == "heal"
	var initial = float(e.before)
	var from_tail = initial
	if e.id in vitals:
		var old = vitals[e.id]
		var live = life_sample(old, m.tick + delay)
		initial = live.x
		if not healing and not old.healing:
			from_tail = maxf(e.before, live.y)
	var fx = {
		"unit": e.unit,
		"before": e.before,
		"after": e.after,
		"born": m.tick + delay,
		"healing": healing,
		"speed": rate,
		"start": initial,
		"tail": from_tail,
		"seed": e.id * 131 + int(m.tick * 379)
	}
	vitals[e.id] = fx
	bursts.append(fx)


func life_sample(fx, now):
	var time = (now - fx.born) / fx.speed
	var end = float(fx.after)
	var t = smoothstep(.02, .44, time) if fx.healing else smoothstep(0., .09, time)
	var trail = smoothstep(.34, .73, time) if fx.healing else smoothstep(.24, .68, time)
	return Vector2(lerpf(fx.start, end, t), lerpf(fx.tail, end, trail))


func unit_bar(u, selected):
	var p = m.board_c[u.z]
	if m.bodies.has(u.id):
		p = m.cam.unproject_position(m.bodies[u.id].position - Vector3(0, .02, .19))
	var h = u.k == 12
	var w = (79. if h else 61.) * (.91 if m.layout == 0 else 1.)
	var r = Rect2(roundf(p.x - w * .5), roundf(p.y + (16 if m.layout == 0 else 20)), w, 12. if h else 9.)
	# In a column, place the back bar above its own piece, not across the next face.
	if g.units.has(u.z + 9):
		var rise = (
			(96 if m.layout == 0 else 116) if h or u.k in D.BUILDINGS else (78 if m.layout == 0 else 96)
		)
		if not g.units.has(u.z - 9) and p.y - rise > 87:
			r.position.y = roundf(p.y - rise)
		else:
			r.position.y = roundf(p.y - 7.)
			r.size.y = 8. if h else 6.
	if u.slow > 0:
		draw_circle(p + Vector2(w * .46, 0), 6, BLUE)
	life_bar(u, r, false)
	if u.s == g.side and u.hp > 0:
		for i in u.ap:
			var px = r.position.x + 6 + 10 * i
			var py = r.end.y + 5
			draw_rect(Rect2(px - 4, py - 2, 9, 6), INK)
			draw_rect(Rect2(px - 3, py - 1, 7, 4), GOLD)
	if visible_life(u) > 0 and (h or selected or u.id in vitals):
		var pos = Vector2(r.end.x, r.get_center().y)
		draw_circle(pos, 12.4, INK)
		draw_circle(pos, 11, GOLD if h else (BLUE if u.s == 0 else RED))
		draw_circle(pos, 9.5, INK)
		mid(visible_life(u), pos.x - 14, pos.y + 5.3, 28, 14, Color.WHITE, true)


func life_bar(u, r, large):
	var cap = g.maxhp(u)
	var values = Vector2(visible_life(u), visible_life(u))
	var fx = vitals.get(u.id)
	var dt = 9.
	var healing = false
	if fx != null:
		dt = (m.tick - fx.born) / fx.speed
		values = life_sample(fx, m.tick)
		healing = fx.healing
	var flash = 1. - smoothstep(.01, .32, dt) if dt >= 0 else 0.
	var good = Color("66ffab")
	var hot = Color("ffb047")
	var pulse = good if healing else hot
	var dark = Color("150f24")
	var c = Color("1391ef") if u.s == 0 else Color("e63845")
	if large:
		c = Color("cf283f")
	var gold = u.k == 12
	var edge = Color("edbc61") if gold else c.lightened(.24)
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	var h = r.size.y
	var amount = w * clampf(values.x / cap, 0., 1.)
	var pending = w * clampf(values.y / cap, 0., 1.)
	if flash > 0.0:
		for k in 3:
			draw_rect(r.grow(4 + 3 * k), Color(pulse, flash * .094))
	draw_rect(r.grow(3. if gold else 2.), dark)
	draw_rect(r.grow(2. if gold else 1.), edge.lerp(Color.WHITE, flash))
	draw_rect(r, Color("271a2c"))
	if pending > amount:
		draw_rect(Rect2(x, y, pending, h), Color("ffbd4e").lerp(Color("fff9cf"), flash))
	if amount > 0.:
		draw_rect(Rect2(x, y, amount, h), c.darkened(.33))
		draw_rect(Rect2(x, y, amount, h * .76), c.lerp(pulse, .53 * flash))
		draw_rect(Rect2(x, y, amount, h * .3), c.lightened(.43))
		if amount > pending:
			draw_rect(Rect2(x + pending, y, amount - pending, h), good)
		if dt > 0. and dt < .69:
			var px = x + (amount if healing else pending)
			draw_line(Vector2(px, y - 2), Vector2(px, y + h + 2), Color(Color.WHITE, 1. - dt), 3.)
		if u.hp > 0 and u.hp <= cap * .25:
			draw_rect(r.grow(1.), Color(RED, .56 + .32 * sin(6. * m.tick)), false, 2.)
	var divs = ceili(cap / 5.) if gold else mini(cap, 8)
	for j in range(1, divs):
		draw_line(
			Vector2(x + roundf(w * j / divs), y),
			Vector2(x + roundf(w * j / divs), y + h),
			Color("17192473"),
			1.5 if large else 1.
		)
	if large:
		var label = str(visible_life(u)) + " / " + str(cap)
		mid(label, x + 1, y + 26, w, 22, INK, true)
		mid(label, x, y + 24, w, 22, Color.WHITE, true)
	elif gold:
		var p = Vector2(x - 3, y + h * .5)
		draw_colored_polygon(
			PackedVector2Array(
				[p + Vector2(-6, 0), p + Vector2(0, -7), p + Vector2(6, 0), p + Vector2(0, 7)]
			),
			GOLD
		)
		draw_circle(p, 2.95, c)
	for burst in bursts:
		if burst.unit.id == u.id:
			draw_chips(burst, r, large, cap)


func draw_chips(fx, r, big, cap):
	var elapsed = (m.tick - fx.born) / fx.speed
	if elapsed < 0. or elapsed > 1.0:
		return
	var count = clampi(7 + absi(fx.after - fx.before) * 2, 10, 19) + (9 if big else 0)
	var scale = 1.32 if big else 1.
	for i in count:
		var seed0 = fx.seed + i * 1.0
		var a = fposmod(seed0 * .618034, 1.)
		var b = fposmod(seed0 * .414213, 1.)
		var life = clampf((elapsed - .13 * b) / (.54 + a * .26), 0., 1.)
		if life <= 0. or life >= 1.:
			continue
		var base = r.position + Vector2(r.size.x * lerpf(fx.before, fx.after, a) / cap, r.size.y * .5)
		var alpha = 1. - smoothstep(.50, .995, life)
		var p = base
		var size = scale * (3.4 + 3.6 * b) * (1. - .35 * life)
		if fx.healing:
			p.x += sin(i * 9.86 + life * 3.) * (1. - life) * 19. * scale
			p.y += scale * (18. * (1. - life) - life * (20. + 22. * b))
			var glow = Color("49ff97").lerp(Color("dffffb"), a)
			draw_circle(p, size * 1.77, Color(glow, .17 * alpha))
			draw_rect(Rect2(p - Vector2.ONE * size * .5, Vector2.ONE * size), Color(glow, alpha))
			if i % 3 == 0:
				draw_line(p - Vector2(0, size), p + Vector2(0, size), Color(glow, alpha), 2.)
				draw_line(p - Vector2(size, 0), p + Vector2(size, 0), Color(glow, alpha), 2.)
		else:
			p.x += (b - .48) * life * 67. * scale
			p.y += scale * (life * life * 112. - life * (27. + 45. * a))
			var tint = Color("ff4f29").lerp(Color("ffeaa4"), b)
			var v = Vector2.from_angle(life * 7. + i) * size * .68
			var u = v.orthogonal() * .83
			draw_colored_polygon(PackedVector2Array([p + u, p + v, p - u, p - v]), Color(tint, alpha))
			draw_line(p, p + v, Color(1., .99, .81, alpha), 1.5)


func abilities():
	var who = g.heroes[0]
	var race = who.race
	var spec = H.ALL[race]
	var n = maxi(0, who.ready - g.players[0].round)
	var r = Rect2(20, 500, 310, 74)
	var enabled = g.side == 0 and n == 0 and g.players[0].energy >= H.COST
	var hovered = r.has_point(mouse)
	if g.side == 0:
		buttons["skill"] = r
	box(r, INK2 if hovered else INK, GOLD if hovered or m.casting == "skill" else EDGE)
	art(200 + race, Rect2(28, r.position.y + 8, 57, 57), 1. if enabled else .64)
	txt(spec.skill, 96, r.position.y + 33, 20, CREAM if enabled else MUTED)
	txt("轻触施放" if m.handheld else "Q  ·  英雄技能", 96, r.position.y + 57, 15, BLUE)
	mid(
		"冷却 " + str(n) if n > 0 else str(H.COST) + " 能量",
		225,
		r.position.y + 44,
		96,
		18,
		BLUE if enabled else MUTED
	)
	if (hovered or m.casting == "skill") and not Input.is_key_pressed(KEY_L):
		box(Rect2(20, 319, 335, 153), INK, GOLD)
		mid(spec.skill, 20, 355, 335, 22, GOLD)
		mid(spec.desc.left(16), 20, 388, 335, 17, CREAM)
		mid(spec.desc.substr(16), 20, 412, 335, 17, CREAM)
		mid("施放后间隔一个己方回合", 20, 449, 335, 16, BLUE)


func status_labels(u):
	var ls = []
	if u.phantom:
		ls.append("幻魂")
	if u.shield:
		ls.append("圣盾")
	if u.curse >= g.turn:
		ls.append("怨咒")
	if u.mark >= g.turn:
		ls.append("标记")
	if u.rest or u.exhaust:
		ls.append("休整")
	if u.soul:
		ls.append("余魂")
	if u.plate or u.armor:
		ls.append("护甲")
	if u.rage:
		ls.append("狂怒")
	if u.boost or u.brand or u.bonus or u.salvo:
		ls.append("强化")
	if u.slow:
		ls.append("迟缓")
	if g.can_return(u):
		ls.append("回影")
	return ls


# A recessed enamel badge, drawn at card size to keep the numerals crisp.
func emblem(p, r, color):
	draw_circle(p + Vector2.DOWN * 2., r + 1.6, Color("110818bd"), true, -1, true)
	draw_circle(p, r + 1.25, Color("653712"), true, -1, true)
	draw_circle(p, r + .1, Color("f5d28c"), true, -1, true)
	draw_circle(p, r - 1.35, color.darkened(.4), true, -1, true)
	draw_circle(p + Vector2(0, -.65), r - 2.1, color, true, -1, true)
	draw_arc(p, r - 3, 3.7, 5.18, 10, Color("ffffff75"), 1., true)
	draw_arc(p, r - .8, .28, 1.83, 10, Color("b67336"), 1., true)


func legend_number(s, p, sz):
	var size = bold.get_string_size(str(s), HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
	var pt = (p + Vector2(-size.x * .5, sz * .355)).round()
	draw_string_outline(bold, pt, str(s), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 3, Color("200c20eb"))
	draw_string(bold, pt, str(s), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color("fff8e1"))


func medallion(kind, value, p, r):
	if kind == "":
		return
	var scale0 = r / 16.
	draw_set_transform(p, 0, Vector2.ONE * scale0)
	var body = []
	match kind:
		"buff":
			body = [-16, 0, 0, -16, 16, 0, 10, 0, 10, 12, -10, 12, -10, 0]
		"action":
			body = [-4, -16, 12, -16, 8, -7, 16, -7, -5, 17, -5, 7, -15, 7]
		"step":
			body = [-15, -11, 2, -11, 2, -16, 17, 0, 2, 16, 2, 11, -15, 11, -11, 0]
		"heart":
			body = [
				-15,
				-8,
				-10,
				-14,
				-4,
				-14,
				0,
				-10,
				4,
				-14,
				10,
				-14,
				15,
				-8,
				15,
				-2,
				11,
				6,
				0,
				15,
				-11,
				6,
				-15,
				-2
			]
		"shield":
			body = [-14, -11, 0, -16, 14, -11, 13, 4, 9, 10, 0, 16, -9, 10, -13, 4]
		"fire":
			body = [
				-12,
				-6,
				-8,
				-3,
				-6,
				-11,
				2,
				-18,
				3,
				-10,
				8,
				-6,
				10,
				-11,
				15,
				0,
				13,
				9,
				6,
				14,
				-5,
				14,
				-13,
				9,
				-15,
				1
			]
		"heal":
			body = [
				-6, -15, 6, -15, 6, -7, 15, -7, 15, 7, 6, 7, 6, 15, -6, 15, -6, 7, -15, 7, -15, -7, -6, -7
			]
	if not body.is_empty():
		var pts = PackedVector2Array()
		var col = Color(
			{
				"buff": "b949a3",
				"step": "2872be",
				"action": "ec9712",
				"heart": "d32649",
				"shield": "507398",
				"fire": "ef5820",
				"heal": "149967"
			}[kind]
		)
		for j in range(0, body.size(), 2):
			pts.append(Vector2(body[j], body[j + 1]))
		draw_colored_polygon(pts, col.darkened(.28))
		pts.append(pts[0])
		draw_polyline(pts, Color("4b1a14"), 4., true)
		draw_polyline(pts, Color("ffdc8e"), 1.55, true)
		for j in pts.size() - 1:
			draw_colored_polygon(
				PackedVector2Array([pts[j] * .9, pts[j + 1] * .9, Vector2.ZERO]),
				col.lightened(.32) if pts[j].y < -6 else col.darkened(.11 + j % 3 * .15)
			)
	elif kind == "atk":
		for f in [-1, 1]:
			var tip = Vector2(f * 15, -16)
			var base = Vector2(-f * 13, 14)
			draw_line(base, tip, Color("271624"), 7, true)
			draw_line(base, tip, Color("eef3ff"), 4.5, true)
			draw_line(base, base.lerp(tip, .21), Color("ec9e37"), 4.5, true)
			var cross = base.lerp(tip, .19)
			draw_line(cross - Vector2(5 * f, 4), cross + Vector2(5 * f, 4), GOLD, 3, true)
		emblem(Vector2.ZERO, 10.9, Color("703423"))
	elif kind == "range":
		var longer = str(value).length() > 1
		var dx = 6 if longer else 0
		if longer:
			draw_rect(Rect2(-19, -12, 38, 24), Color("54331f"))
			draw_rect(Rect2(-19, -12, 38, 24), GOLD, false, 1.6)
		else:
			emblem(Vector2.ZERO, 12.5, Color("88552a"))
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var a = abs(d.x) * dx
			draw_line(d * (10 + a), d * (15 + a), Color("46200a"), 4, true)
			draw_line(d * (10 + a), d * (15 + a), GOLD, 2, true)
	else:
		emblem(Vector2.ZERO, 14, Color("19489b"))
	draw_set_transform(Vector2.ZERO)
	var sz = roundi((18 if str(value).length() == 1 else 14) * scale0)
	legend_number(value, p, maxi(12, sz))


func badges(k, r, fade):
	var d = C[k]
	var big = r.size.x >= 192
	var rad = clampf(minf(r.size.x * .119, r.size.y * .079), 11.5, 22.)
	var x = r.position.x
	var w = r.size.x
	var y = r.end.y - rad - 6.
	var spec = D.insignia(k)
	var fs = mini(27 if big else 18, int((w - 8) / maxi(4, d.n.length())))
	var name_y = y - rad - (11 if big else 6)
	var pos = Vector2(x + rad + 5, r.position.y + rad + 5)
	emblem(pos, rad + .6, Color("13459c"))
	legend_number(d.c, pos, int(rad * 1.28))
	mid(d.n, x + 1, name_y + 2, w, fs, Color("110817"))
	mid(d.n, x, name_y, w, fs, CREAM)
	medallion(spec[0], spec[1], Vector2(x + rad + 7, y), rad)
	if spec[2] != "":
		medallion("range", spec[2], Vector2(x + w * .5, y), rad * .94)
	medallion(spec[3], spec[4], Vector2(r.end.x - rad - 7, y), rad)
	if fade < .85:
		draw_rect(r.grow(-2), Color("15111c39"))


const TABLE = preload("res://assets/damask.png")
var fabric = false


func playmat():
	fabric = true
	draw_texture_rect(TABLE, Rect2(0, 0, 1600, 900), false)
	draw_rect(Rect2(0, 0, 1600, 900), Color("26081959"))
	for n in [9, 14]:
		draw_rect(
			Rect2(n, n, 1600 - 2 * n, 900 - 2 * n),
			Color("bc8751" if n == 9 else "9f6038"),
			false,
			1.6 if n == 9 else 1.
		)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var p = Vector2(800 + sx * 786, 450 + sy * 436)
			var h = Vector2(-sx, 0)
			var v = Vector2(0, -sy)
			draw_polyline(
				PackedVector2Array(
					[
						p + h * 75,
						p + h * 49 + v * 4,
						p + h * 28 + v * 4,
						p + h * 4 + v * 28,
						p + h * 4 + v * 49,
						p + v * 75
					]
				),
				GOLD,
				1.65,
				true
			)
			jewel(p + (h + v) * 10, 6, GOLD)
