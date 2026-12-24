extends Control
const Metal = preload("res://src/ui/ornaments.gd")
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
const INK = Color("102131")
const INK2 = Color("1e404c")
const CREAM = Color("fff2cc")
const GOLD = Color("f9c969")
const EDGE = Color("c59458")
const MUTED = Color("b7ccd7")
const BLUE = Color("67dbff")
const RED = Color("ff7e72")
var m
var g
var mouse = Vector2.ZERO
var buttons = {}
var bold = FontVariation.new()


func _ready():
	g = m.g
	prepare_art()
	bold.base_font = FONT
	bold.variation_embolden = 0.05
	bold.variation_opentype = {2003265652: 600}
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	for bar in [gallery_filter, deck_filter]:
		add_child(bar)
		bar.setup(bold)
	gallery_filter.changed.connect(reset_gallery)
	deck_filter.changed.connect(func(): editor_start = 0)


func reset_gallery():
	gallery_start = 0
	gallery_terms = -1
	m.entry = -1


func active_filter():
	if m.book:
		return gallery_filter if artwork < 0 else null
	if m.screen == "menu" and section_is_editor() and not m.help:
		return deck_filter
	return null


func section_is_editor():
	return false


func button_at(pos):
	var ids = buttons.keys()
	ids.reverse()
	for key in ids:
		if buttons[key].has_point(pos):
			return key
	return ""


func deck_rect(i):
	return Rect2(166 + i * 322, 234, 300, 426)


func card_rect(i):
	var n = g.players[0].hand.size()
	var w = minf(138.0, 910.0 / maxi(n, 1) - 9)
	return Rect2(800 + (i - 0.5 * n) * (w + 9) + 5, 699, w, 184)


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
			col = Color("191f2b")
		elif col == INK2:
			col = Color("25434b")
		elif col == Color("101c30fa") or col == Color("09182cdb"):
			col = Color("18222cfa")
	Metal.frame(self, r, col, rim)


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
		)
	if enabled:
		buttons[id] = r
	var hot = r.has_point(mouse) and enabled
	var tab = id.begins_with("tab") or id.begins_with("group") or id.begins_with("look")
	var wood = id in ["modes", "heroes", "decks", "book", "settings", "help", "exit"] and r.size.x >= 200
	if id == "next":
		Metal.plaque(self, r, primary, hot, enabled, true, true)
		var p = r.get_center() - Vector2(97, 0)
		Metal.seal(self, p, 31., Color("16757c") if enabled else Color("394759"))
		if not m.handheld and g.side == 0:
			mid("C", p.x - 24, p.y + 9, 48, 27, CREAM if enabled else MUTED)
		else:
			next_arrows(p, enabled)
		r = r.grow_individual(-60, 0, 0, 0)
	elif tab:
		var c = Color("14616b") if primary else Color("34252c")
		Metal.cut(self, r, 10, GOLD if primary or hot else EDGE.darkened(.28))
		Metal.cut(self, r.grow(-2), 9, c.lightened(.11) if hot else c)
		draw_line(
			Vector2(r.position.x + 9, r.end.y - 5),
			r.end - Vector2(9, 5),
			Metal.TEAL if primary else EDGE.darkened(.36),
			2.
		)
		if primary:
			jewel(Vector2(r.get_center().x, r.end.y - 3), 6., Metal.TEAL)
	else:
		Metal.plaque(self, r, primary, hot, enabled, wood)
	var cx = r.position.x
	var cy = r.get_center().y + sz * .33 - 1
	if r.size.x >= 170 and sz * label.length() > r.size.x - 18:
		sz = mini(sz, maxi(15, floori((r.size.x - 18) / float(label.length()))))
	mid(label, cx + 1, cy + 2, r.size.x, sz, Color("1c101ad9"), true)
	mid(
		label,
		cx,
		cy,
		r.size.x,
		sz,
		(Color("fff4c7") if primary or hot else CREAM) if enabled else MUTED,
		true
	)


func next_arrows(p, enabled):
	for i in [-1, 1]:
		var a = p + Vector2(i * 6, 0)
		draw_polyline(
			PackedVector2Array([a + Vector2(-4, -8), a + Vector2(4, 0), a + Vector2(-4, 8)]),
			CREAM if enabled else MUTED, 3.5, true
		)


func _draw():
	fabric = false
	buttons.clear()
	mouse = m.touch.position if m.handheld else get_local_mouse_position()
	if m.dragging:
		mouse = m.drag_position
	g = m.g
	var filters = active_filter()
	for bar in [gallery_filter, deck_filter]:
		bar.visible = bar == filters
		if not bar.visible:
			bar.menu = ""
	if m.book:
		if artwork >= 0:
			playmat()
			draw_rect(Rect2(0, 0, 1600, 900), Color("080811b8"))
			var panel = Rect2(500, 28, 600, 800)
			box(panel.grow(6), INK, frame_color(artwork))
			source_art(artwork, panel, 1.)
			mid(C[artwork].n + "    ·    点击收起", 450, 875, 700, 22, CREAM)
		else:
			gallery()
			gallery_filter.overlay(self)
		return
	if m.screen == "menu":
		menu()
		if filters == deck_filter:
			deck_filter.overlay(self, m.profile.hero)
	else:
		if m.intro.active:
			m.intro.draw(self)
			return
		battle()
		m.impact.edges(self)
		if m.can_inspect():
			m.feedback.draw_deal(self)
			m.feedback.draw_banner(self)
			m.feedback.draw_empty_deck(self)
			draw_preview()
		var age = m.tick - m.landed
		if m.animals and age < .48:
			draw_rect(Rect2(0, 0, 1600, 900), Color(.026, .038, .067, .8 * (1. - smoothstep(0., .48, age))))
	if m.help:
		rules()
	elif m.confirm:
		prompt()
	elif m.battle_settings:
		battle_options()


const HOVER_DELAY = .5
var pinned = {}
var hovering = {}
var hover_since = 0.
var preview_since = 0.
var showing = {}
var dismissed = {}


func weapon_rect(side):
	return Rect2(22 if side == 0 else 1244, 149, 334, 57)


func equipped(side):
	var hero = g.heroes[side]
	return m.held.get(hero.id, hero)


func weapon_at(pos):
	for side in 2:
		if weapon_rect(side).has_point(pos) and equipped(side).w >= 0:
			return side
	return -1


func durability(a):
	return "永久" if a.dur < 0 else "%d/%d" % [a.dur, C[a.w].dur]


func over_panel(pos):
	if m.feedback.STRIP.has_point(pos) or weapon_at(pos) >= 0:
		return true
	for s in 2:
		if Rect2(22 if s == 0 else 1244, 21, 334, 122).has_point(pos):
			return true
	if m.chosen >= 0:
		return Rect2(1248, 211, 332, 96 if m.dragging else (116 if m.handheld else 416)).has_point(pos)
	if m.focused in g.units:
		return Rect2(1248, 211 if equipped(1).w >= 0 else 149, 332, 232).has_point(pos)
	return false


func subject_at(pos):
	if button_at(pos) != "" or m.feedback.STRIP.has_point(pos):
		return {}
	for s in 2:
		if Rect2(22 if s == 0 else 1244, 21, 334, 122).has_point(pos):
			var hero = g.heroes[s]
			return {"z": hero.z, "k": hero.k, "id": hero.id}
	var side = weapon_at(pos)
	if side >= 0:
		return {"weapon": side, "k": equipped(side).w}
	var i = card_at(pos)
	if i >= 0:
		return {"i": i, "k": g.players[0].hand[i]}
	if over_panel(pos):
		return {}
	var z = m.cell(pos)
	if z not in g.units and z in g.traps:
		return {"z": z, "k": g.traps[z].k}
	# The top of a model projects above its tile. Keep actual movement on the ground grid.
	if z not in g.units:
		for unit in g.units.values():
			var offset = pos - m.board_c[unit.z]
			var height = 1.02 if unit.k == 12 or unit.k in D.BUILDINGS else .82
			if absf(offset.x) <= m.tile.x * .31 and offset.y < 0 and offset.y >= -m.tile.y * height:
				z = unit.z
				break
	if z in g.units:
		var u = g.units[z]
		return {"z": z, "k": u.k, "id": u.id}
	return {}


func dismiss_preview():
	preview_terms = false
	buttons.erase("preview_terms")
	dismissed = pinned
	pinned = {}
	hovering = {}
	showing = {}


func pin_preview(subject):
	var close = pinned == subject
	dismiss_preview()
	if not close:
		pinned = subject


func preview_at(pos):
	if not m.can_inspect() or m.dragging or m.pressed >= 0:
		return {}
	if not pinned.is_empty():
		return pinned
	if m.touch.active >= 0 or m.handheld:
		if m.touch.is_holding() and m.touch.subject == subject_at(m.touch.origin):
			return m.touch.subject
		return {}
	# A stationary cursor must not hide the handover when turns change.
	if not m.feedback.banner_title(m).is_empty() and m.wait > 0:
		return {}
	var target = subject_at(pos)
	if target == dismissed and not dismissed.is_empty():
		return {}
	dismissed = {}
	if target.has("i") and g.side == 0 and m.feedback.progress(m.tick, target.i) < 1.:
		return {}
	if target != hovering:
		hovering = target
		hover_since = m.tick
	if target.has("i") or target.has("weapon") or m.tick - hover_since >= HOVER_DELAY:
		return target
	return {}


const HERO_ART = preload("res://assets/hero_cards.png")


func hero_region(race):
	var size = HERO_ART.get_size() / Vector2(4, 2)
	return Rect2(Vector2(race % 4, int(race / 4)) * size, size).grow(-3)


func hero_portrait(unit, rect):
	draw_texture_rect_region(HERO_ART, rect, hero_region(unit.race))


func draw_preview():
	var target = preview_at(mouse)
	if target != showing:
		showing = target
		preview_since = m.tick
	if target.is_empty():
		return
	var hand_card = target.has("i")
	var k = target.k
	var u = g.units.get(target.z) if target.has("id") else null
	if target.has("id") and (u == null or u.id != target.id):
		dismiss_preview()
		return
	var owner = equipped(target.weapon) if target.has("weapon") else null
	if owner and owner.w != k:
		dismiss_preview()
		return
	var hero = u != null and k == 12
	var d = C[k]
	var tint = (BLUE if u.s == 0 else RED) if u else frame_color(k)
	var brief = H.ALL[u.race].desc if hero else d.brief
	var story = H.STORIES[u.race] if hero else d.story
	var caption = H.ALL[u.race].skill if hero else ""
	if u and u.phantom:
		brief = "临时士兵，下一己方回合结束时消散。阵亡时不留下余魂。"
	if owner:
		caption = "剩余耐久  " + durability(owner)
	var center = Vector2(800, 310)
	if hand_card:
		if not m.handheld:
			center.x = card_rect(target.i).get_center().x
	elif owner:
		center.x = 596 if target.weapon == 0 else 1004
	else:
		var point = m.board_c[target.z]
		center.x = clampf(point.x + (298 if point.x < 800 else -298), 244, 1356)
	var zoom = 1. if m.touch.active >= 0 or not pinned.is_empty() else lerpf(.91, 1., smoothstep(0., .105, m.tick - preview_since))
	transform_card(center, 0, Vector2.ONE * zoom)
	draw_texture_rect(shadow_map, Rect2(-316, -395, 632, 806), false, Color("030816ec"))
	box(Rect2(-210, -298, 420, 596), Color("0b192f"), tint)
	var face = Rect2(-138, -282, 276, 368)
	if hero:
		hero_portrait(u, face)
		draw_texture_rect(gradient, face, false)
		draw_rect(face, tint, false, 2)
		badges(k, face, 1., u)
	else:
		full_card(k, face, true, 1., true, u)
	if preview_terms:
		keyword_text(k, -192, 117, 384, 16)
	else:
		if caption != "":
			mid(caption, -209, 114, 418, 18, tint)
		card_text({"brief": brief, "story": story}, -192, 143 if caption != "" else 129, 384, 18)
	var footer = ""
	if m.touch.active >= 0:
		footer = "松开收起"
	elif not pinned.is_empty():
		footer = "点击或按 Esc 收起"
	elif hand_card:
		footer = "点击选牌  ·  拖到目标出牌" if g.side == 0 else "对手行动中"
		if g.side == 0 and d.c > g.players[0].energy:
			footer = "还差 %d 点能量" % (d.c - g.players[0].energy)
	else:
		footer = "右键固定后查看机制" if k in D.CARD_KEYWORDS else "右键固定"
	if hero and u.w >= 0:
		footer = C[u.w].n + "  ·  " + footer
	if k in D.CARD_KEYWORDS and not pinned.is_empty() and not (u and u.phantom):
		transform_card()
		btn("preview_terms", Rect2(center.x - 99, center.y + 240, 198, 45), "返回卡面" if preview_terms else "机制")
	else:
		mid(footer, -201, 275, 402, 16, GOLD)
		transform_card()


func menu():
	pass


func portrait(s):
	var x = 22 if s == 0 else 1244
	var a = g.heroes[s]
	var color = BLUE if s == 0 else RED
	box(Rect2(x, 21, 334, 122), INK, GOLD if g.side == s else EDGE)
	art(200 + a.race, Rect2(x + 10, 31, 100, 100))
	draw_rect(Rect2(x + 10, 31, 100, 100), GOLD, false, 2)
	var badge = Vector2(x + 109, 113)
	Metal.seal(self, badge, 15., Color("155d99") if s == 0 else Color("9c2834"))
	jewel(badge, 9., color)
	draw_line(Vector2(x + 123, 121), Vector2(x + 313, 121), Color(color, .54 if g.side == s else .17), 2.)
	if g.side == s:
		jewel(Vector2(x + 218, 121), 5., color)
	txt(H.ALL[a.race].name, x + 122, 61, 23, color, -1, false, true)
	txt(H.ALL[a.race].race, x + 254, 58, 18, MUTED)
	life_bar(a, Rect2(x + 126, 77, 190, 33), true)
	a = equipped(s)
	if a.w >= 0:
		var r = weapon_rect(s)
		var hot = r.has_point(mouse) and m.can_inspect()
		var tint = RED if a.dur == 1 else GOLD
		box(r, INK2 if hot else INK, GOLD if hot else EDGE)
		art(a.w, Rect2(x + 9, 156, 43, 43))
		txt(C[a.w].n, x + 64, 185, 21, CREAM, 139)
		mid("耐久 " + durability(a), x + 201, 182, 123, 18, tint)
		if a.dur > 0:
			var width = 99. / C[a.w].dur
			for i in C[a.w].dur:
				draw_rect(Rect2(x + 214 + i * width, 190, width - 3, 4), tint if i < a.dur else Color("465364"))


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
	m.impact.sparks(self)
	for effect in m.debris:
		var t = (m.tick - effect[2]) / effect[3]
		if t > .51:
			continue
		var pos = m.cam.unproject_position(effect[0] + effect[1] * t - Vector3.UP * 3.6 * t * t)
		draw_rect(Rect2(pos, Vector2.ONE * (5. - 6. * t)), Color(effect[4], 1. - 1.9 * t))
	var z = -1 if m.dragging_view else m.action_cell(mouse)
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
			events = g.simulate("hit", m.focused, z, m.enhanced, -1, m.approaches.get(z, -1))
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
				for step in ev.path:
					draw_dashed_line(m.board_c[origin_cell], m.board_c[step], GOLD, 3, 6)
					origin_cell = step
				if z in m.approaches and dst == m.approaches[z]:
					draw_dashed_line(m.board_c[dst], m.board_c[z], RED, 3, 6)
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
	var over = -1 if m.handheld else card_at(mouse)
	for i in p.hand.size():
		if g.side == 0 and m.can_inspect() and m.feedback.progress(m.tick, i) < 1.:
			continue
		var k = p.hand[i]
		var d = C[k]
		var r = card_rect(i)
		var hot = (over == i or m.chosen == i) and g.side == 0
		if hot:
			r.position.y -= 13
		var can = p.energy >= d.c
		full_card(k, r, hot, 1. if can else .51, true)
	if p.hand.is_empty() and not p.pile.is_empty():
		mid("手牌用尽  ·  下回合补充", 530, 803, 540, 24, CREAM, true)
	if m.dragging and m.chosen >= 0 and m.deployment.cell < 0:
		var r = Rect2(mouse + (Vector2(-36, -118) if m.handheld else Vector2(14, 11)), Vector2(71, 71))
		art(p.hand[m.chosen], r)
		draw_rect(r, GOLD, false, 3)


func details():
	var pos = m.action_cell(mouse) if not m.handheld or m.dragging else -1
	var index = m.chosen
	var x = 1248
	if index >= 0:
		var k = g.players[0].hand[index]
		var d = C[k]
		var status = "点击或拖动至目标格"
		if d.c > g.players[0].energy:
			status = "能量不足"
		elif k in D.WEAPONS:
			status = "装备给英雄  ·  替换旧武器"
		if pos in m.aim:
			status = "出牌后剩余能量 " + str(g.players[0].energy - d.c)
		if m.anchor >= 0:
			status = "选择维修目标" if k == 47 else "再点金框选择落点"
		if m.dragging and pos >= 0:
			box(Rect2(x, 215, 332, 92), INK, GOLD if pos in m.aim else RED)
			mid(d.n, x, 252, 332, 22, CREAM)
			mid(status if pos in m.aim else "无效目标，松开取消", x, 284, 332, 18, BLUE if pos in m.aim else RED)
		elif m.handheld:
			box(Rect2(x, 211, 332, 116), INK, frame_color(k))
			mid(d.n + "  ·  已选中", x, 237, 332, 20, CREAM)
			mid(status, x, 270, 332, 18, BLUE)
			mid("长按手牌查看详情", x, 300, 332, 16, MUTED)
		else:
			box(Rect2(x, 211, 332, 416), INK, frame_color(k))
			full_card(k, Rect2(x + 96, 227, 140, 187), true)
			card_text(d, x + 14, 438, 304, 15)
			mid(status, x, 604, 332, 17, BLUE)
		if not m.dragging and k in D.CARD_KEYWORDS and pinned.is_empty():
			btn("selected_terms", Rect2(x + 69, 348 if m.handheld else 542, 194, 43), "机制", false, true, 18)
		return
	if pos in g.traps and not g.units.has(pos):
		var trap = g.traps[pos]
		box(Rect2(x, 211, 332, 92), INK)
		mid(
			("我方" if trap.s == 0 else "敌方") + " · " + C[trap.k].n,
			x,
			247,
			332,
			22,
			BLUE if trap.s == 0 else RED
		)
		paragraph(C[trap.k].brief, x + 13, 271, 305, 15, CREAM, 2)
		return
	var z = m.focused
	if z in g.units:
		var u = g.units[z]
		var d = g.weapon(u)
		var t = C[u.k]
		var top = 211 if equipped(1).w >= 0 else 149
		box(Rect2(x, top, 332, 232), INK)
		txt(
			H.ALL[u.race].name if u.k == 12 else t.n,
			x + 16,
			top + 33,
			18,
			BLUE if u.s == 0 else RED,
			-1,
			false,
			true
		)
		txt("生命 %d/%d   行动 %d/%d" % [visible_life(u), g.maxhp(u), u.ap, t.ap], x + 126, top + 33, 16)
		mid(
			"攻击 %d     射程 %s     已攻击 %d 次" % [d.atk + u.bonus, "2–4" if u.k == 32 else str(d.r), u.used],
			x,
			top + 66,
			332,
			17,
			CREAM,
			true
		)
		var hint = "长按棋子查看卡牌" if m.handheld else "右键或悬停棋子查看卡牌"
		if u.phantom:
			hint = "临时士兵，下一己方回合结束消散。"
		elif u.slow:
			hint = "下回合少 " + str(u.slow) + " 行动点"
		elif u.k == 12:
			hint = H.ALL[u.race].skill + "  ·  " + H.ALL[u.race].desc
		elif u.k in D.BUILDINGS and not t.ap:
			hint = "固定建筑  ·  " + hint
		if pos in m.approaches:
			hint = "点击目标，英雄将沿虚线移动后攻击"
		elif pos in m.marks:
			hint = "攻击消耗 1 行动点，伤害见目标格"
		paragraph(hint, x + 15, top + 101, 303, 16, GOLD, 3)
		if u.k == 12:
			mid("长按棋子查看卡牌" if m.handheld else "右键或悬停棋子查看卡牌", x, top + 173, 332, 16, MUTED)
		if u.k in D.CARD_KEYWORDS and not u.phantom and pinned.is_empty():
			btn("selected_terms", Rect2(x + 69, top + 143, 194, 48), "机制", false, true, 18)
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
	m.deployment.draw(self)
	var stamp = "第 %d 回合   ·   " % g.players[g.side].round + ("我方行动" if g.side == 0 else "敌方行动")
	Metal.plaque(self, Rect2(636, 12, 328, 56), false, false, true, false, true)
	mid(stamp, 636, 48, 328, 24, BLUE if g.side == 0 else RED, true)
	portrait(0)
	portrait(1)
	hand()
	var u = g.units.get(m.focused, g.heroes[0])
	m.feedback.resources(self, u if u.s == 0 else g.heroes[0])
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
	btn("battle_settings", Rect2(1270, 682, 304, 63), "设置", false, true, 24)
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
	var notice = m.message if m.tick < m.until else g.last
	if notice not in ["", "我方回合", "敌方回合"] and not notice.contains(" · 移动 "):
		var top = 211 if equipped(0).w >= 0 else 148
		box(Rect2(23, top, 331, 45), INK)
		mid(notice, 23, top + 29, 331, 16, CREAM, true)
	if g.winner >= 0 and m.wait == 0:
		buttons.clear()
		draw_rect(Rect2(0, 0, 1600, 900), Color("060e20b6"))
		box(Rect2(452, 215, 696, 469), INK, GOLD)
		var side_color = Color("0c676a" if g.winner == 0 else "882a30")
		for sign0 in [-1, 1]:
			Metal.pennant(self, Vector2(800 + sign0 * 231, 211), Vector2(84, 167), side_color)
			jewel(Vector2(800 + sign0 * 231, 289), 18., GOLD)
		Metal.seal(self, Vector2(800, 311), 99, side_color)
		art(200 + g.heroes[g.winner].race, Rect2(734, 245, 132, 132))
		draw_rect(Rect2(734, 245, 132, 132), GOLD, false, 2.)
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


func battle_options():
	buttons.clear()
	draw_rect(Rect2(0, 0, 1600, 900), Color("061021ba"))
	box(Rect2(492, 205, 616, 490), INK, GOLD)
	mid("对战设置", 492, 282, 616, 36, GOLD)
	Metal.trim_line(self, 310, 556, 488, EDGE)
	btn("sound", Rect2(550, 347, 240, 70), "音效    " + ("关" if m.quiet else "开"))
	btn("speed", Rect2(810, 347, 240, 70), "动画速度    " + ("×2" if m.haste else "×1"))
	btn("book", Rect2(550, 439, 240, 70), "卡牌图鉴")
	btn("menu", Rect2(810, 439, 240, 70), "返回主菜单")
	btn("resume", Rect2(550, 558, 500, 78), "继续战斗", true, true, 26)


func prompt():
	buttons.clear()
	draw_rect(Rect2(0, 0, 1600, 900), Color("091123bb"))
	box(Rect2(515, 326, 570, 248), INK, GOLD)
	Metal.seal(self, Vector2(800, 326), 34, Color("8f3128"))
	mid("!", 769, 337, 62, 32, GOLD)
	mid("退出当前对战？本局进度将丢失", 515, 411, 570, 29, CREAM, true)
	btn("leave", Rect2(561, 466, 209, 66), "主菜单")
	btn("stay", Rect2(825, 466, 209, 66), "继续战斗", true)


func rules():
	buttons.clear()
	draw_rect(Rect2(0, 0, 1600, 900), Color("061021cd"))
	box(Rect2(262, 81, 1076, 738), INK, GOLD)
	for x in [264, 1336]:
		draw_rect(Rect2(x - 11, 74, 22, 747), Color("683b27"))
		draw_rect(Rect2(x - 6, 75, 6, 747), Color("a6693c"))
		for y in [81, 816]:
			Metal.cut(self, Rect2(x - 20, y - 18, 40, 35), 8, GOLD)
			Metal.cut(self, Rect2(x - 17, y - 15, 34, 30), 6, Metal.OXIDE)
			jewel(Vector2(x, y), 10., GOLD)
	Metal.trim_line(self, 185, 336, 928, EDGE)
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
			["触摸", "长按手牌或棋子看详情，松开收起。轻点选牌，再点目标或直接拖放。"]
			if m.handheld
			else ["快捷键", "悬停看牌，右键棋子固定详情。Esc 取消，E 强化，R 回影，C 结束回合。"]
		)
	]
	for j in lines.size():
		var y = 235 + j * 62
		Metal.cut(self, Rect2(298, y - 32, 108, 44), 9, Color("195059"))
		mid(lines[j][0], 298, y, 108, 21, CREAM)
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
	preload("res://assets/folio5.png"),
	preload("res://assets/folio6.png"),
	preload("res://assets/folio7.png"),
	preload("res://assets/folio8.png"),
	preload("res://assets/folio9.png"),
	preload("res://assets/folio10.png")
]
var gallery_terms = -1
var preview_terms = false
const FilterBar = preload("res://src/ui/card_filter.gd")
var artwork = -1
var gallery_filter = FilterBar.new()
var deck_filter = FilterBar.new()
var gallery_start = 0
var editor_start = 0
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
	var tex = FOLIOS[int(i / 8)]
	var j = i % 8
	var size = tex.get_size() / Vector2(4, 2)
	var cell = Rect2(Vector2(j % 4, int(j / 4)) * size, size).grow(-5)
	var ratio = minf(cell.size.x / r.size.x, cell.size.y / r.size.y)
	var src = Rect2(cell.position + (cell.size - r.size * ratio) * Vector2(.50, .05 if m.screen == "battle" and not m.book else .27), r.size * ratio)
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


# Keep the second line readable when a sentence would wrap by only a few characters.
func card_lines(s, width, font_size):
	if bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
		return [s]
	var limit = floori((width - 1.) / font_size)
	var split = clampi(ceili(s.length() * .5), 1, limit)
	for i in range(maxi(s.length() - limit, 1), mini(s.length(), limit + 1)):
		if s[i - 1] in "。，、！？" and abs(i - s.length() * .5) <= 5:
			split = i
			break
	if s[split] in "。，、！？":
		split += 1 if split < limit else -1
	return [s.left(split), s.substr(split)]


func card_text(d, x, y, width, font_size):
	var lines = card_lines(d.brief, width, font_size)
	for i in lines.size():
		txt(lines[i], x, y + (font_size + 6) * (i + 1 - lines.size() * .5), font_size, CREAM)
	var line = y + 2 * font_size + 8
	draw_line(Vector2(x + 8, line), Vector2(x + width - 8, line), EDGE)
	jewel(Vector2(x + width * .5, line), 5, GOLD)
	lines = card_lines(d.story, width, font_size - 1)
	for i in lines.size():
		txt(lines[i], x, line + (font_size + 5) * (i + 2 - lines.size() * .5) + 4, font_size - 1, MUTED)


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
	draw_line(p + Vector2.UP * sz, p + Vector2.LEFT * sz * .77, Color(Color("fff4c9"), col.a), 1.3, true)


func full_card(k, r, focus = false, fade = 1.0, stats = false, unit = null):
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
	badges(k, r, fade, unit)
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
	if gallery_filter.handle(id):
		return
	if id == "back":
		m.book = false
	elif id == "artwork":
		artwork = m.entry
	elif id == "mechanics":
		gallery_terms = -1 if gallery_terms == m.entry else m.entry
	elif id.begins_with("item"):
		m.entry = int(id.substr(4))
		gallery_terms = -1
	elif id == "pgprev":
		gallery_start = maxi(0, gallery_start - 18)
	elif id == "pgnext":
		gallery_start += 18
	elif id == "resetbook":
		m.group = 0
		gallery_filter.reset()
	elif id.begins_with("tab"):
		m.group = int(id.substr(3))
		reset_gallery()
	else:
		return
	m.tone(0)


func gallery():
	playmat()
	# Recess the folio leaves to keep the art clear of the binding.
	box(Rect2(34, 195, 1061, 635), Color("131721cc"), EDGE)
	for i in 6:
		var p = Vector2(1104, 243 + i * 104)
		draw_line(p - Vector2(19, 0), p + Vector2(18, 0), Metal.INSET, 10)
		draw_line(p - Vector2(19, 2), p + Vector2(18, -2), EDGE, 5)
		draw_line(p - Vector2(19, 4), p + Vector2(18, -4), GOLD, 1)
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
	btn("resetbook", Rect2(1152, 47, 158, 55), "清空筛选", false, true, 19)
	gallery_filter.bar(self)
	var cards = gallery_filter.cards(m.group)
	if gallery_start >= cards.size():
		gallery_start = 0
	var view = cards.slice(gallery_start, gallery_start + 18)
	if view.is_empty():
		mid("没有匹配的卡牌，取消某一项条件或清空筛选", 0, 430, 1600, 24, MUTED)
		return
	if m.entry not in view:
		m.entry = view[0]
		gallery_terms = -1
	var active = m.entry
	for j in view.size():
		var k = view[j]
		var r = Rect2(54 + j % 6 * 176, 207 + int(j / 6) * 211, 151, 188)
		buttons["item" + str(k)] = r
		if r.has_point(mouse):
			active = k
		full_card(k, r, k == m.entry or r.has_point(mouse), 1., true)
	btn("pgprev", Rect2(842, 836, 65, 45), "‹", false, gallery_start > 0, 26)
	mid("%d / %d" % [int(gallery_start / 18) + 1, ceili(cards.size() / 18.)], 916, 865, 94, 20, CREAM)
	btn("pgnext", Rect2(1015, 836, 65, 45), "›", false, gallery_start + 18 < cards.size(), 26)
	mid(
		("共 %d 种    ·    点卡牌看详情，点右侧大图看原画" if m.handheld else "共 %d 种    ·    点击固定，点右侧大图看原画") % cards.size(),
		46,
		866,
		728,
		18,
		MUTED
	)
	var d = C[active]
	var col = frame_color(active)
	box(Rect2(1114, 134, 436, 737), Color("101c30fa"), col.darkened(.24))
	buttons["artwork"] = Rect2(1200, 171, 264, 377) if active in D.CARD_KEYWORDS else Rect2(1180, 174, 304, 434)
	full_card(active, buttons.artwork, true, 1., true)
	var expanded = gallery_terms == active
	if expanded:
		keyword_text(active, 1143, 594, 378, 17)
	else:
		card_text(d, 1143, 622 if active in D.CARD_KEYWORDS else 683, 378, 18)
	if active in D.CARD_KEYWORDS:
		btn("mechanics", Rect2(1222, 783, 220, 56), "返回卡面" if expanded else "机制")


func keyword_text(k, x, y, width, size):
	for term in D.CARD_KEYWORDS[k]:
		txt(term, x, y, size + 1, GOLD)
		var definition = D.KEYWORDS[term]
		var lines = card_lines(definition, width - 52, size)
		for line in lines:
			txt(line, x + 52, y, size, CREAM)
			y += size + 4
		y += 8


func open_selected_terms():
	var target = {}
	if m.chosen >= 0:
		target = {"i": m.chosen, "k": g.players[0].hand[m.chosen]}
	elif m.focused in g.units:
		var u = g.units[m.focused]
		target = {"z": u.z, "k": u.k, "id": u.id}
	if target.get("k", -1) in D.CARD_KEYWORDS:
		pin_preview(target)
		preview_terms = true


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
		rise *= m.zoom
		if not g.units.has(u.z - 9) and p.y - rise > 87:
			r.position.y = roundf(p.y - rise)
		else:
			r.position.y = roundf(p.y - 7.)
			r.size.y = 8. if h else 6.
	if u.slow > 0:
		draw_circle(p + Vector2(w * .46, 0), 6, BLUE)
	life_bar(u, r, false)
	if u.s == g.side and visible_life(u) > 0:
		for i in C[u.k].ap:
			var px = r.position.x + 6 + 10 * i
			var py = r.end.y + 5
			var light = m.feedback.brightness(u.id, i, u.ap, m.tick)
			draw_rect(Rect2(px - 4, py - 2, 9, 6), INK)
			draw_rect(Rect2(px - 3, py - 1, 7, 4), INK2.lerp(GOLD, light))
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
		if visible_life(u) > 0 and visible_life(u) <= cap * .25:
			draw_rect(r.grow(1.), Color(RED, .56 + .16 * m.profile.flash * sin(5. * m.tick)), false, 2.)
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
		for d in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
			mid(label, x + d.x, y + 24 + d.y, w, 22, INK, true)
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
	if not fx.healing and fx.unit.k == 12:
		var severity = pow(1. - clampf(fx.after / float(cap), 0., 1.), 2.)
		count += roundi(18 * severity)
		scale *= 1. + .37 * severity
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
	var r = Rect2(20, 784, 310, 74)
	var enabled = g.side == 0 and n == 0 and g.players[0].energy >= H.COST
	var hovered = r.has_point(mouse)
	if g.side == 0:
		buttons["skill"] = r
	box(r, INK2 if hovered else INK, GOLD if hovered or m.casting == "skill" else EDGE)
	Metal.seal(self, Vector2(60, r.position.y + 37), 42, Color(spec.hue))
	art(200 + race, Rect2(34, r.position.y + 11, 52, 52), 1. if enabled else .64)
	txt(spec.skill, 109, r.position.y + 33, 20, CREAM if enabled else MUTED)
	txt("轻触施放" if m.handheld else "Q  ·  英雄技能", 109, r.position.y + 57, 15, BLUE)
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


# Medallions use their own coordinates inside both the flying and enlarged card.
var card_transform = Transform2D.IDENTITY


func transform_card(pos = Vector2.ZERO, angle = 0., factor = Vector2.ONE):
	card_transform = Transform2D(angle, factor, 0., pos)
	draw_set_transform_matrix(card_transform)


func medallion(kind, value, p, r):
	if kind == "":
		return
	var scale0 = r / 16.
	draw_set_transform_matrix(card_transform * Transform2D(0., Vector2.ONE * scale0, 0., p))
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
	draw_set_transform_matrix(card_transform)
	var sz = roundi((18 if str(value).length() == 1 else 14) * scale0)
	legend_number(value, p, maxi(12, sz))


func badges(k, r, fade, unit = null):
	var d = C[k]
	var big = r.size.x >= 192
	var rad = clampf(minf(r.size.x * .119, r.size.y * .079), 11.5, 22.)
	var x = r.position.x
	var w = r.size.x
	var y = r.end.y - rad - 6.
	var spec = D.insignia(k)
	var title = d.n
	# The face always carries the printed stats. Damage and buffs live on the board.
	if unit and k == 12:
		title = H.ALL[unit.race].name
	elif unit and unit.phantom:
		title = "幻魂"
	var fs = mini(27 if big else 18, int((w - 8) / maxi(4, title.length())))
	var name_y = y - rad - (11 if big else 6)
	var pos = Vector2(x + rad + 5, r.position.y + rad + 5)
	if k != 12 and not (unit and unit.phantom):
		emblem(pos, rad + .6, Color("13459c"))
		legend_number(d.c, pos, int(rad * 1.28))
	mid(title, x + 1, name_y + 2, w, fs, Color("110817"))
	mid(title, x, name_y, w, fs, CREAM)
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
	draw_rect(Rect2(0, 0, 1600, 900), Color("09162197"))
	draw_texture_rect(shadow_map, Rect2(-90, -320, 1780, 1110), false, Color("4865883a"))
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
