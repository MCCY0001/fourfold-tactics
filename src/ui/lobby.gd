extends "res://src/ui/hud.gd"


func visible_decks():
	var items = D.ROUTES[m.profile.hero] + [0, 1, 2, 3]
	for j in m.profile.decks.size():
		items.append(D.PRESETS + j)
	return items


var trying = 0
const Wardrobe = preload("res://data/wardrobe.gd")
var outfit = Wardrobe.expand(0)
const HeroView = preload("res://src/ui/hero_view.gd")
var viewer = HeroView.new()
var turntable:
	get:
		return viewer.angle
	set(value):
		viewer.angle = value
var info_open = false
var sample_weapon = true
var hero_from = "home"
var tiles
var tile_key = []
var studio
var statue
var section = "home"
var slot = -1
var page_start = 0
var draft = []
var original = []
var original_name = ""
var notice = ""
var expiry = 0.
var modal = ""
var category = 0
var input = LineEdit.new()
var changed_at = 0.0
var hover = -1
var last_pick = 0
var return_to = "home"
const HOME_ITEMS = [
	["modes", "开始游戏"], ["heroes", "英雄殿堂"], ["decks", "我的牌组"], ["book", "游戏百科"],
	["settings", "游戏设置"], ["exit", "退出游戏"]
]
var menu_focus = -1
const MAPS = ["大局  9 × 9", "标准  7 × 7", "窄阵  7 × 5"]
const FX = ["落叶与树影", "飘雪与寒雾", "沙尘与阵风", "萤光与星辉"]


func _ready():
	super()
	add_child(input)
	input.position = Vector2(1126, 94)
	input.size = Vector2(381, 48)
	input.add_theme_font_override("font", bold)
	input.add_theme_font_size_override("font_size", 23)
	input.add_theme_color_override("font_color", CREAM)
	input.add_theme_color_override("caret_color", GOLD)
	input.add_theme_color_override("selection_color", Color("32719b"))
	for state in ["normal", "focus"]:
		var frame = StyleBoxFlat.new()
		frame.set_border_width_all(2)
		frame.bg_color = Color("0c1821")
		frame.border_color = GOLD if state == "focus" else EDGE
		frame.set_corner_radius_all(8)
		input.add_theme_stylebox_override(state, frame)
	input.max_length = 12
	input.placeholder_text = "输入牌组名称"
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.text_submitted.connect(func(_s): input.release_focus())
	input.hide()


func go(next):
	viewer.reset()
	rules.ready([], m.tick)
	menu_focus = -1
	if section == "editor":
		input.release_focus()
	section = next
	if tiles != null and section != "heroes":
		tiles.queue_free()
		tiles = null
		tile_key.clear()
	if studio != null and section != "heroes":
		studio.queue_free()
		studio = null
		statue = null
	input.visible = section == "editor"
	modal = ""
	buttons.clear()
	changed_at = m.tick
	expiry = 0
	hover = -1
	if next == "setup":
		sync_setup()
	elif next == "decks":
		if m.deck >= 4 and m.deck < D.PRESETS and D.deck_race(m.deck) != m.profile.hero:
			m.deck = D.change_race(m.deck, m.profile.hero)
		page_start = int(maxi(0, visible_decks().find(m.deck)) / 4) * 4


func tip(text):
	notice = text
	expiry = m.tick + 2.4


func menu():
	if section in ["heroes", "editor", "setup", "decks", "opponents", "realms"]:
		playmat()
	elif section != "home":
		draw_rect(Rect2(0, 0, 1600, 900), Color("071325c9"))
		draw_texture_rect(shadow_map, Rect2(40, -220, 1520, 1300), false, Color("09101daa"))
	match section:
		"home":
			home()
		"setup":
			setup()
		"realms":
			realm_picker()
		"heroes":
			hero_room()
		"decks":
			collection()
		"opponents":
			title_bar("选择电脑对手", "随机对战时，80% 使用本族牌组，20% 使用基础预设。点选牌组可固定对手。")
			btn("enemy0", Rect2(572, 201, 456, 49), "随机英雄与牌组", m.opponent < 0)
			for j in D.PRESETS:
				var owner = "基础" if j < 4 else H.ALL[D.deck_race(j)].race
				btn(
					"enemy" + str(j + 1),
					Rect2(118 + j % 4 * 345, 263 + int(j / 4) * 77, 322, 69),
					owner + "   ·   " + DECKS[j].name,
					j == m.opponent,
					true,
					21
				)
		"settings":
			settings()
		"editor":
			editor()
	if expiry > m.tick:
		box(Rect2(446, 20, 708, 54), INK, GOLD)
		mid(notice, 446, 56, 708, 21, GOLD, true)
	if modal != "":
		buttons.clear()
		draw_rect(Rect2(0, 0, 1600, 900), Color("091224c4"))
		box(Rect2(475, 323, 650, 243), INK, GOLD)
		Metal.seal(self, Vector2(800, 323), 34., Color("8f3128"))
		mid("!", 770, 334, 60, 31, GOLD)
		mid(
			"确定删除「" + m.profile.get_deck(m.deck).name + "」？" if modal == "delete" else "放弃尚未保存的改动？",
			475,
			407,
			650,
			27,
			CREAM,
			true
		)
		btn("no", Rect2(533, 455, 245, 68), "取消")
		btn("yes", Rect2(821, 455, 245, 68), "删除牌组" if modal == "delete" else "放弃改动", true)
	if m.animals and m.tick - changed_at < .22:
		draw_rect(Rect2(0, 0, 1600, 900), Color(.03, .07, .12, .36 * (1. - (m.tick - changed_at) / .22)))


# A four-vertex fade keeps the title illustration visible without a solid side panel.
func wash(r: Rect2, start: Color, end: Color, vertical = false):
	var corners = PackedVector2Array([
		r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)
	])
	var colors = [start, start, end, end] if vertical else [start, end, end, start]
	draw_polygon(corners, PackedColorArray(colors))


func wings(p, gap, length, tint):
	for side in [-1, 1]:
		var a = p + Vector2(side * gap, 0)
		var b = a + Vector2(side * length, 0)
		draw_line(a, b, tint, 1.5, true)
		diamond(a, 4., tint)
		draw_line(a + Vector2(side * 9, 5), b - Vector2(side * length * .38, -5), Color(tint, .55), 1.)


func arrow(p, ink, side = 1):
	draw_polyline(PackedVector2Array([p + Vector2(-side * 8, -9), p, p + Vector2(-side * 8, 9)]), ink, 2.5, true)


func menu_action(r, label, hot, large = false):
	var p = r.get_center()
	var ink = Color("302015")
	var bevel = 17 if large else 12
	var rim = Metal.LIGHT if hot else Color("dfa958")
	if hot:
		draw_texture_rect(shadow_map, r.grow(28), false, Color("ffbb5399"))
	Metal.cut(self, Rect2(r.position + Vector2.DOWN * 4, r.size), bevel, Color("040e1bca"))
	Metal.cut(self, r, bevel, rim)
	Metal.cut(self, r.grow(-2), bevel - 1, Color("54321a"))
	Metal.cut(self, r.grow(-5), bevel - 3, Color("d78b35"))
	Metal.cut(self, r.grow_individual(-5, -5, -5, -9), bevel - 3, Color("ffe598") if hot else Color("f9c566"))
	draw_line(Vector2(r.position.x + bevel + 2, r.position.y + 6), Vector2(r.end.x - bevel - 2, r.position.y + 6), Color("fff1bd"), 2.)
	if large:
		home_symbol(p + Vector2(-131, -2), 0, ink)
		arrow(p + Vector2(138, -2), ink)
	mid(label, r.position.x, p.y + (10 if large else 7), r.size.x, 34 if large else 24, ink)


const BRUSH = preload("res://assets/FangjingBrush.ttf")
const ROMAN = preload("res://assets/FangjingRoman.ttf")


func wordmark():
	var crest = Vector2(290, 80)
	wings(crest, 40, 119, EDGE)
	for side in [-1, 1]:
		draw_line(crest + Vector2(0, 28), crest + Vector2(side * 25, 5), EDGE, 2., true)
		diamond(crest + Vector2(side * 169, 0), 2.5, GOLD)
	draw_set_transform(crest + Vector2(0, -5), 0., Vector2.ONE * 2.25)
	home_symbol(Vector2.ZERO, 1)
	draw_set_transform(Vector2.ZERO)
	jewel(crest - Vector2(0, 4), 6, Color("44d9f0"))
	var title = "方境战纪"
	var p = Vector2(48, 220)
	for offset in [6, 3, 0]:
		var ink = Color(["fff3c4","edaa46","542911"][offset / 3])
		draw_string_outline(BRUSH, p + Vector2(0, offset), title, HORIZONTAL_ALIGNMENT_CENTER, 484, 116, 3, ink)
		draw_string(BRUSH, p + Vector2(0, offset), title, HORIZONTAL_ALIGNMENT_CENTER, 484, 116, ink)
	var english = "FANGJING  TACTICS"
	var x = 290. - (ROMAN.get_string_size(english, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + (english.length() - 1) * 4.) * .5
	for letter in english:
		draw_string(ROMAN, Vector2(x, 276), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("ffd584"))
		x += ROMAN.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 4.
	for side in [-1, 1]:
		var point = Vector2(290 + side * 188, 267)
		diamond(point, 4., GOLD)
		draw_line(point, point + Vector2(side * 26, 0), EDGE, 1.5)


func cover_lights():
	var t = m.tick
	for j in 13:
		var fall = fposmod(j * .423 + t * (.067 + .008 * (j % 4)), 1.)
		var phase = j + t * 2.6
		var p = Vector2(545 + (j * 68) % 620 + 469 * fall + 51 * sin(phase), 950 * fall - 30)
		var axis = Vector2.from_angle(.56 + .7 * sin(phase * .85)) * (5 + j % 5)
		var side = axis.orthogonal() * maxf(.035, absf(cos(phase)) * .45)
		draw_colored_polygon(PackedVector2Array([p + axis, p + side, p - axis, p - side]), Color(Color("ffe57b" if j % 3 else "ff992f"), .74 * sin(PI * fall)))


func home():
	if m.animals:
		cover_lights()
	wash(Rect2(0, 0, 440, 900), Color("061225ec"), Color("061225bf"))
	wash(Rect2(440, 0, 335, 900), Color("061225bf"), Color("06122500"))
	wash(Rect2(0, 733, 1600, 167), Color("050e1d00"), Color("050e1d75"), true)
	if m.animals:
		for j in 40:
			var f = fposmod(m.tick * (.031 + j % 4 * .009) + j * .618, 1.)
			var pos = Vector2(61 + fposmod(133 * j + sin(m.tick * .7 + j) * 27., 1430.), 863 - f * 560.)
			draw_circle(pos, 1.7 + j % 3, Color(1., .76, .33, .55 * sin(PI * f)))

	wordmark()
	for i in HOME_ITEMS.size():
		var r = Rect2(92, 328, 396, 86)
		if i in [1, 2, 3]:
			r = Rect2(92, 436 + (i - 1) * 76, 396, 72)
		elif i == 4:
			r = Rect2(163, 686, 254, 66)
		elif i == 5:
			r = Rect2(193, 762, 194, 60)
		var item = HOME_ITEMS[i]
		buttons[item[0]] = r
		var hot = menu_focus == i if menu_focus >= 0 else r.has_point(mouse)
		if i == 0:
			menu_action(r, item[1], hot, true)
			continue
		var p = r.get_center()
		if hot:
			draw_texture_rect(shadow_map, r.grow(14), false, Color("ffcb6354"))
			wings(p, 122 if i <= 3 else 74, 54 if i <= 3 else 15, GOLD)
		if i <= 3:
			home_symbol(p + Vector2(-91, 0), i)
			mid(item[1], r.position.x + 13, p.y + 10, r.size.x, 28, GOLD if hot else CREAM)
		elif i == 4:
			home_symbol(p + Vector2(-56, 0), i)
			mid(item[1], r.position.x + 15, p.y + 8, r.size.x, 22, GOLD if hot else CREAM)
		else:
			mid(item[1], r.position.x, p.y + 7, r.size.x, 20, GOLD if hot else MUTED)
	wings(Vector2(290, 672), 12, 163, EDGE)
	jewel(Vector2(290, 672), 7, GOLD)
	mid("八族争锋    /    v" + str(ProjectSettings.get_setting("application/config/version")), 0, 867, 580, 16, Color("a2b4c5"))
	if m.profile.last_issue != "":
		box(Rect2(576, 814, 965, 58), INK, RED)
		txt(m.profile.last_issue, 600, 850, 19, RED, 919)


func diamond(pt, r, c):
	draw_colored_polygon(
		PackedVector2Array(
			[pt + Vector2(-r, 0), pt + Vector2(0, -r), pt + Vector2(r, 0), pt + Vector2(0, r)]
		),
		c
	)


func title_bar(s, caption):
	btn("prev", Rect2(55, 49, 152, 56), "‹   返回")
	mid(s, 225, 89, 1150, 46, GOLD, true)
	mid(caption, 110, 144, 1380, 21, CREAM)
	Metal.trim_line(self, 174, 85, 1430, EDGE)
	for sign0 in [-1, 1]:
		var p = Vector2(800 + sign0 * (s.length() * 22 + 40), 72)
		jewel(p, 11., Metal.TEAL)
		draw_line(p + Vector2(sign0 * 17, 0), p + Vector2(sign0 * 103, 0), EDGE, 2.)


func ready_decks():
	var picks = visible_decks()
	return picks.filter(func(i): return i < D.PRESETS or D.compatible(m.profile.get_deck(i).counts, m.profile.hero))


func sync_setup():
	var picks = ready_decks()
	if m.deck not in picks:
		m.deck = picks[0]
	page_start = int(picks.find(m.deck) / 6) * 6


func choice_frame(id, r, selected):
	buttons[id] = r
	var hot = r.has_point(mouse)
	var edge = GOLD if selected else (CREAM if hot else Color("816c55"))
	if selected:
		draw_texture_rect(shadow_map, r.grow(36), false, Color("eca9475a"))
	Metal.cut(self, r.grow(3 if selected else 1), 11, edge)
	Metal.cut(self, r, 10, Color("154354") if selected else Color("152b40" if hot else "0c1b2c"))


func realm_picker():
	title_bar("选择方境", "所有种族均可进入    ·    " + MAPS[m.layout] + "    ·    浅色方块为障碍")
	var notes = ["第 3 轮起 · 侧翼长草", "冰拱与悬崖龙巢", "熔谷与断链神坛", "钟楼与渡魂船",
		"王宫与旗楼大道", "高炉与山崖矿轨", "兽骨看台与战鼓", "月河与双镜门"]
	for j in g.THEMES.size() + 1:
		var theme = j - 1
		var r = Rect2(85 + (j % 3) * 484, 210 + int(j / 3) * 211, 460, 182)
		var p = r.position
		var selected = theme == m.realm_choice
		choice_frame("realm_" + str(theme), r, selected)
		if theme < 0:
			mid("随机方境", p.x, p.y+81, r.size.x, 34, GOLD, true)
			mid("八境轮换  ·  每轮不重复", p.x, p.y+124, r.size.x, 21, CREAM)
		else:
			var race = g.THEME_ART[theme]
			var ink = Color(H.ALL[race].hue)
			art(200 + race, Rect2(p.x+12, p.y+15, 108, 150))
			txt(H.ALL[race].race, p.x+138, p.y+47, 20, ink.lightened(.27))
			txt(g.THEMES[theme], p.x+136, p.y+94, 32, GOLD, 176, false, true)
			txt(notes[theme], p.x+137, p.y+139, 18, CREAM)
			var size0 = g.SIZES[m.layout]
			var step = 13. if size0.x == 9 else 16.
			for z in 81:
				var d = Vector2(z%9-4, int(z/9)-4)
				if abs(d.x)*2 >= size0.x or abs(d.y)*2 >= size0.y:
					continue
				var at = p + Vector2(382,91) + d*step
				draw_rect(Rect2(at-Vector2.ONE*(step-2)*.5,Vector2.ONE*(step-2)), ink.lightened(.5) if z in g.FIELDS[theme][m.layout] else Color(ink,.21))
		if selected:
			jewel(r.end-Vector2(19,17),8,GOLD)


func setup():
	buttons["prev"] = Rect2(60, 25, 144, 62)
	var back_color = GOLD if buttons.prev.has_point(mouse) else CREAM
	arrow(Vector2(88, 56), back_color, -1)
	txt("返回", 106, 64, 23, back_color)
	wings(Vector2(800, 54), 120, 130, EDGE)
	mid("出战准备", 0, 70, 1600, 44, GOLD)
	for i in 3:
		var x = 76 + 490 * i
		var selected = m.strategy == i
		choice_frame("game" + str(i), Rect2(x, 106, 468, 120), selected)
		art([0, 6, 56][i], Rect2(x + 8, 114, 138, 104))
		wash(Rect2(x + 90, 114, 56, 104), Color("0c1b2c00"), Color("154354" if selected else "0c1b2c"))
		txt(g.MODES[i], x + 156, 149, 29, GOLD if selected else CREAM)
		txt(["自选方境、尺寸与对手", "随机方境 · 固定 7 × 5", "连战三关，每关回满生命"][i], x + 156, 181, 18, CREAM)
		txt("生命 %d    ·    初始能量 %d" % [C[12].hp, 1], x + 156, 207, 16, MUTED)
		if selected:
			jewel(Vector2(x + 433, 138), 12, GOLD)

	var race = m.profile.hero
	var spec = H.ALL[race]
	txt("出战英雄", 76, 284, 25, GOLD)
	Metal.trim_line(self, 275, 202, 431, EDGE)
	var face = Rect2(76, 309, 318, 424)
	draw_rect(face.grow(3), GOLD)
	hero_portrait({"race": race}, face)
	wash(Rect2(76, 526, 318, 207), Color("07112200"), Color("071122"), true)
	draw_rect(Rect2(76, 654, 318, 79), Color("071122bd"))
	txt(spec.name, 93, 635, 32, CREAM)
	skill_art(race, Vector2(211, 625), 21.)
	txt(spec.skill, 243, 635, 21, GOLD)
	paragraph(spec.desc, 93, 682, 284, 17, CREAM, 2)
	for i in 8:
		var r = Rect2(419 + (i % 2) * 111, 309 + int(i / 2) * 109, 101, 97)
		choice_frame("hero_" + str(i), r, i == race)
		art(200 + i, r.grow(-5), 1. if i == race or r.has_point(mouse) else .82)
		if i == race:
			jewel(Vector2(r.end.x - 9, r.end.y - 9), 10, GOLD)

	var picks = ready_decks()
	txt("出战牌组", 696, 284, 25, GOLD)
	btn("trial_routes", Rect2(853, 243, 246, 55), "新版配方  ·  已开启" if m.profile.trial_routes else "试用新版职业配方", m.profile.trial_routes, true, 21)
	Metal.trim_line(self, 275, 1119, 405 if picks.size() <= 6 else 195, EDGE)
	if picks.size() > 6:
		btn("earlier", Rect2(1331, 247, 56, 46), "‹", false, page_start > 0, 28)
		mid("%d / %d" % [int(page_start / 6) + 1, ceili(picks.size() / 6.)], 1387, 278, 81, 19)
		btn("later", Rect2(1468, 247, 56, 46), "›", false, page_start + 6 < picks.size(), 28)
	for j in mini(6, picks.size() - page_start):
		var i = picks[page_start + j]
		var item = m.profile.get_deck(i)
		var x = 696 + j % 2 * 421
		var y = 309 + int(j / 2) * 106
		var selected = m.deck == i
		choice_frame("pick" + str(i), Rect2(x, y, 407, 91), selected)
		art(item.pics[0], Rect2(x + 8, y + 7, 82, 77))
		txt(item.name, x + 107, y + 40, 20 if item.name.length() > 10 else 23, GOLD if selected else CREAM, 262)
		var kind = "自组" if i >= D.PRESETS else ("基础" if i < 4 else spec.race)
		var plan = item.tag if i>=4 and i<D.PRESETS else kind + "   ·   " + item.kind
		txt(plan, x + 107, y + 70, 19, BLUE if selected else MUTED, 264)
		if selected:
			jewel(Vector2(x + 381, y + 46), 11, GOLD)
	var d = m.profile.get_deck(m.deck)
	if m.deck>=4 and m.deck<D.PRESETS:
		for j in 3:
			var slot = 696 + j*242
			var portrait = Rect2(slot,622,39,39)
			art(d.pics[j],portrait)
			draw_rect(portrait,frame_color(d.pics[j]),false,1.5)
			txt(C[d.pics[j]].n,slot+49,649,21,CREAM,170)
			if j<2: arrow(Vector2(slot+213,642),GOLD)
	else:
		txt(d.name, 696, 652, 20, CREAM, 630)
	mid("%d 张" % D.DECK_SIZE, 1440, 652, 84, 18, MUTED)
	var index = 0
	for k in D.LIST:
		for copy in d.counts[k]:
			var r = Rect2(696 + index * 41.6, 669, 38, 56)
			art(k, r)
			draw_rect(r, frame_color(k), false, 1.5)
			index += 1

	Metal.trim_line(self, 762, 74, 1452, EDGE)
	btn("map", Rect2(76, 789, 205, 70), MAPS[2 if m.strategy == 1 else m.layout] + ("   ›" if m.strategy != 1 else ""), false, m.strategy != 1)
	var foe = "三关固定对手" if m.strategy == 2 else ("对手  " + ("随机" if m.opponent < 0 else DECKS[m.opponent].name) + "  ›")
	btn("foe", Rect2(575, 789, 284, 70), foe, false, m.strategy != 2)
	btn("decks", Rect2(875, 789, 212, 70), "管理牌组")
	var realm = "随机方境" if m.strategy != 0 or m.realm_choice < 0 else g.THEMES[m.realm_choice]
	btn("realms", Rect2(297, 789, 262, 70), realm + ("   ›" if m.strategy == 0 else ""), false, m.strategy == 0)
	buttons["begin"] = Rect2(1117, 784, 407, 80)
	menu_action(buttons.begin, "进入方境", buttons.begin.has_point(mouse), true)


func collection():
	var picks = visible_decks()
	var total = picks.size()
	title_bar("我的牌组", "职业 %d 套 · 基础 4 套 · 自组最多保存 15 套     /     每套 20 张，同名传奇与荣耀限 1 张" % D.ROUTES[m.profile.hero].size())
	var d = m.profile.get_deck(m.deck)
	for col in 4:
		var at = page_start + col
		var i = picks[at] if at < total else -1
		var x = 130 + col * 339
		var r = Rect2(x, 209, 320, 346)
		if i < 0:
			box(r, Color("121d30cd"), Color("655f58"))
			if at == total and m.profile.decks.size() < m.profile.LIMIT:
				btn("plus", Rect2(x + 47, 345, 226, 61), "＋  新建牌组")
			continue
		var item = m.profile.get_deck(i)
		var selected = m.deck == i
		box(r, INK2 if selected else INK, GOLD if selected or r.has_point(mouse) else EDGE)
		if selected:
			draw_rect(r.grow(4), GOLD, false, 2)
		for z in 3:
			draw_line(
				Vector2(x + 18, 206 - z * 3),
				Vector2(x + 302, 206 - z * 3),
				EDGE if z == 0 else Color("754a36"),
				2
			)
		buttons["pick" + str(i)] = r
		art(item.pics[0], Rect2(x + 10, 219, 300, 185))
		Metal.trim_line(self, 404, x + 12, 296, GOLD if selected else EDGE)
		if selected:
			Metal.pennant(self, Vector2(x + 268, 207), Vector2(47, 73), Color("14756a"))
			jewel(Vector2(x + 268, 237), 11., GOLD)
		box(Rect2(x + 17, 227, 83, 37), INK, GOLD)
		mid(item.kind, x + 17, 253, 83, 17, GOLD)
		mid(
			item.name,
			x + 5,
			446,
			310,
			23 if item.name.length() > 9 else 27,
			GOLD if selected else CREAM,
			true
		)
		if 4 <= i and i < D.PRESETS:
			mid(item.tag + "  ·  职业预设", x, 544, 320, 15, BLUE)
		for j in 3:
			art(item.pics[j], Rect2(x + 66 + 67 * j, 466, 55, 55))
			draw_rect(Rect2(x + 66 + 67 * j, 466, 55, 55), EDGE, false, 2)
	btn("earlier", Rect2(43, 345, 63, 75), "‹", false, page_start > 0, 33)
	btn("later", Rect2(1494, 345, 63, 75), "›", false, page_start + 4 < total, 33)
	var race = m.profile.hero
	btn("heroes", Rect2(135, 566, 346, 47), "英雄  ·  " + H.ALL[race].name + "    更换  ›", false, true, 19)
	mid(
		"第 %d / %d 页    ·    已保存 %d / 15 套自组牌" % [int(page_start / 4) + 1, ceili(total / 4.), m.profile.decks.size()],
		490,
		597,
		620,
		18,
		MUTED
	)
	var owner = D.owner(d.counts)
	var ok = D.compatible(d.counts, race)
	var note = (
		"通用牌组 · 全英雄可用"
		if owner < 0
		else (
			H.ALL[owner].race
			+ "   /   "
			+ d.kind
			+ "   ·   职业牌 %d 张" % (D.LIST.reduce(func(n, k): return n + (d.counts[k] if D.crest(k) >= 0 else 0), 0))
		)
	)
	if not ok:
		note = "需换为" + H.ALL[owner].race + "，或移除职业牌"
	mid(note, 1090, 597, 400, 18, GOLD if ok else RED)
	box(Rect2(133, 622, 1334, 81), INK)
	txt(d.name, 167, 670, 23, GOLD, 302, false, true)
	var counts = [0, 0, 0, 0]
	for k in D.LIST:
		counts[D.category(k) - 1] += d.counts[k]
	var amounts = []
	for j in counts.size():
		amounts.append("%s %d" % [D.CATEGORIES[j+1],counts[j]])
	mid("    ".join(amounts), 461, 670, 453, 20)
	var index = 0
	for k in D.LIST:
		for copy in d.counts[k]:
			var r = Rect2(924 + index * 26.4, 641, 25, 42)
			art(k, r)
			draw_rect(r, EDGE, false, 1.5)
			index += 1
	btn("new", Rect2(133, 755, 230, 69), "＋ 新建牌组", false, m.profile.decks.size() < m.profile.LIMIT)
	btn("copy", Rect2(385, 755, 240, 69), "复制并编辑", false, m.profile.decks.size() < m.profile.LIMIT)
	btn("edit", Rect2(647, 755, 234, 69), "编辑", false, m.deck >= D.PRESETS)
	btn("delete", Rect2(903, 755, 222, 69), "删除", false, m.deck >= D.PRESETS)
	btn("modes", Rect2(1147, 755, 320, 69), "带此牌组出战" if ok else "请更换英雄或改牌", ok, ok)
	mid("点击两侧箭头翻页，预设牌组可复制后修改。", 0, 870, 1600, 17, MUTED)


func settings():
	title_bar("游戏设置", "更改会自动保存在此设备上。")
	btn("controls", Rect2(1190, 47, 235, 61), control_label())
	box(Rect2(225, 202, 1150, 588), INK)
	var labels = ["屏幕模式", "声音总开关", "总音量", "战斗动画", "方境格线", "天气和环境特效", "受击红光与低血警告", "重击震屏"]
	var levels = ["关闭", "轻柔", "标准"]
	var values = [
		"全屏" if get_window().mode == Window.MODE_FULLSCREEN else "窗口",
		"关" if m.quiet else "开",
		str(m.profile.volume) + "%",
		"快速  ×2" if m.haste else "标准  ×1",
		["轻柔", "标准", "清晰"][m.grid_level],
		"开" if m.animals else "关",
		levels[m.profile.flash],
		levels[m.profile.shake]
	]
	for i in labels.size():
		var y = 223 + i * 69
		jewel(Vector2(303, y + 26), 8., RED if i == 6 else GOLD)
		txt(labels[i], 331, y + 34, 23, CREAM)
		if i == 0 and m.handheld:
			mid("横屏", 800, y + 34, 452, 23, GOLD)
		elif i == 2:
			btn("minus", Rect2(806, y, 72, 53), "−")
			for n in 10:
				draw_rect(
					Rect2(906 + 17 * n, y + 19, 14, 17),
					Metal.TEAL if n < m.profile.volume / 10. else Color("344152")
				)
			txt(values[i], 1093, y + 33, 20, GOLD)
			btn("louder", Rect2(1177, y, 72, 53), "＋")
		elif i in [4, 6, 7]:
			var options = ["轻柔", "标准", "清晰"] if i == 4 else levels
			for j in 3:
				btn(
					"level_%d_%d" % [i, j],
					Rect2(806 + j * 150, y, 143, 53),
					options[j],
					values[i] == options[j],
					true,
					19
				)
		else:
			var on = [
				get_window().mode == Window.MODE_FULLSCREEN, not m.quiet, false, m.haste, false, m.animals
			][i]
			var r = Rect2(806, y, 442, 53)
			buttons["option" + str(i)] = r
			mid(values[i], 828, y + 34, 175, 22, CREAM)
			Metal.cut(self, Rect2(1049, y + 7, 143, 42), 18, EDGE if not r.has_point(mouse) else GOLD)
			Metal.cut(self, Rect2(1051, y + 9, 139, 38), 17, Color("137275" if on else "242533"))
			Metal.seal(self, Vector2(1167 if on else 1074, y + 28), 21, Metal.TEAL if on else Metal.OXIDE)
		if i < 7:
			draw_line(Vector2(296, y + 61), Vector2(1290, y + 61), Color("4a4542"), 1)
	mid("低血时仍可通过生命条和数字判断伤势。关闭震屏后，武器命中仍有短暂停顿。", 0, 847, 1600, 19, MUTED)


func section_is_editor():
	return section == "editor" and modal == ""


func edit_deck(idx, copy = false):
	slot = idx - D.PRESETS if idx >= D.PRESETS and not copy else -1
	draft = []
	category = 0
	deck_filter.reset()
	if idx >= 0:
		var item = m.profile.get_deck(idx)
		for k in D.LIST:
			for j in item.counts[k]:
				draft.append(k)
		original_name = item.name if slot >= 0 else item.name.left(9) + "·副本"
	else:
		original_name = "新牌组 " + str(m.profile.decks.size() + 1)
	input.text = original_name
	original = draft.duplicate()
	last_pick = draft[0] if draft.size() else 0
	go("editor")


func editor():
	box(Rect2(33, 235, 1054, 483), Color("101625bf"))
	box(Rect2(1104, 31, 442, 830), Color("191c28ee"))
	Metal.trim_line(self, 202, 1130, 389, EDGE)
	btn("prev", Rect2(58, 53, 122, 55), "‹  返回")
	txt(H.ALL[m.profile.hero].race + "构筑", 198, 90, 31, GOLD, -1, false, true)
	for j in 5:
		btn("group" + str(j), Rect2(432 + j * 126, 54, 114, 52), D.CATEGORIES[j], category == j, true, 19)
	txt("牌组名称", 1129, 76, 18, GOLD)
	deck_filter.bar(self)
	var cards = deck_filter.cards(category, m.profile.hero)
	if editor_start >= cards.size():
		editor_start = 0
	var view = cards.slice(editor_start, editor_start + 14)
	btn("clearfilters", Rect2(60, 189, 156, 43), "清空筛选", false, true, 18)
	mid("可选 %d 种" % cards.size(), 223, 217, 150, 18, MUTED)
	btn("leftpage", Rect2(838, 189, 60, 43), "‹", false, editor_start > 0, 24)
	mid("%d / %d" % [int(editor_start / 14) + 1, maxi(1, ceili(cards.size() / 14.))], 908, 217, 84, 18)
	btn("rightpage", Rect2(1005, 189, 60, 43), "›", false, editor_start + 14 < cards.size(), 24)
	var selected = last_pick if view.is_empty() or last_pick in view else view[0]
	var inspected = ""
	if view.is_empty():
		mid("当前筛选没有可选卡牌", 62, 415, 1014, 22, MUTED)
	for i in view.size():
		var k = view[i]
		var x = 63 + i % 7 * 146
		var y = 251 + int(i / 7) * 232
		var r = Rect2(x, y, 130, 181)
		var over = r.has_point(mouse)
		if over:
			selected = k
			inspected = "add" + str(k)
		buttons["add" + str(k)] = r
		var copies = draft.count(k)
		full_card(k, r, over, .49 if copies >= D.cap(k) else 1., true)
		mid(
			D.RANKS[C[k].rank] + "  %d / %d" % [copies, D.cap(k)],
			x,
			y + 207,
			130,
			16,
			frame_color(k)
		)

	txt("已选  %d / %d" % [draft.size(), D.DECK_SIZE], 1128, 182, 22, GOLD)
	btn("fill", Rect2(1311, 151, 110, 42), "补满", false, draft.size() < D.DECK_SIZE, 18)
	btn("empty", Rect2(1430, 151, 90, 42), "清空", false, not draft.is_empty(), 18)
	for i in D.DECK_SIZE:
		var x = 1128 + (i % 4) * 99
		var y = 211 + int(i / 4) * 105
		var r = Rect2(x, y, 92, 96)
		var hot = r.has_point(mouse)
		box(r, INK2, GOLD if hot else Color("5b6677"))
		if i >= draft.size():
			mid("%02d" % (i + 1), x, y + 55, 92, 20, Color("69809b"))
		else:
			var k = draft[i]
			buttons["cut" + str(i)] = r
			art(k, Rect2(x + 6, y + 6, 80, 61))
			draw_rect(Rect2(x + 5, y + 5, 82, 63), frame_color(k), false, 1.6)
			mid(C[k].n, x, y + 86, 92, 15, CREAM if D.allowed(k, m.profile.hero) else RED)
			if hot:
				selected = k
				inspected = "cut" + str(i)
				if not m.touch.is_holding():
					draw_rect(Rect2(x + 6, y + 6, 80, 61), Color("5e171dbb"))
					mid("移除", x, y + 44, 92, 19, CREAM, true)
	var d = C[selected]
	box(Rect2(62, 726, 1014, 116), INK2, EDGE)
	art(selected, Rect2(74, 737, 94, 94))
	txt(
		(
			d.n
			+ "   ·   "
			+ D.type_line(selected)
			+ "   ·   "
			+ D.RANKS[d.rank]
			+ "   ·   "
			+ str(d.c)
			+ " 能量"
		),
		190,
		767,
		19,
		GOLD,
		455,
		false,
		true
	)
	txt(D.info(selected), 650, 765, 19, BLUE)
	var bottom = rules.draw(self, d.desc, Rect2(190, 776, 865, 54), 18)
	if bottom <= 803:
		txt(d.story, 190, 825, 16, MUTED)
	var active_slot = inspected != "" and deck_filter.menu == "" and modal == "" and inspecting_slot()
	if rules.ready(["deck", inspected, selected] if active_slot else [], m.tick):
		rules.notes(self, selected, buttons[inspected], false, 1100 if inspected.begins_with("add") else 1600, Vector2(245, 724))
	var legal = draft.all(func(k): return D.allowed(k, m.profile.hero))
	var warn = (
		draft.size() == D.DECK_SIZE and not draft.any(func(k): return C[k].c <= 1 and k != 53)
	)
	var hint = "首回合只有 1 能量，可带石墙或缚藤符。" if warn else "点击右侧移除。传奇与荣耀同名限 1 张。"
	mid(
		hint if legal else "点击红色牌名，移除其他职业的牌。",
		1105,
		755,
		439,
		17,
		(GOLD if warn else MUTED) if legal else RED
	)
	btn(
		"save",
		Rect2(1127, 776, 394, 60),
		"保存并选用" if draft.size() == D.DECK_SIZE else "还需 %d 张" % (D.DECK_SIZE - draft.size()),
		legal and draft.size() == D.DECK_SIZE,
		legal and draft.size() == D.DECK_SIZE,
		22
	)


func persist():
	var label = input.text.strip_edges()
	if label.is_empty():
		tip("给牌组起个名字")
		return
	for i in D.PRESETS + m.profile.decks.size():
		if (slot < 0 or i != slot + D.PRESETS) and label == m.profile.get_deck(i).name:
			tip("已有同名牌组，请换一个名字")
			return
	var quantities = []
	quantities.resize(D.CARDS.size())
	quantities.fill(0)
	for k in draft:
		quantities[k] += 1
	if not m.profile.valid(quantities) or not D.compatible(quantities, m.profile.hero):
		return
	var old = m.profile.decks.duplicate()
	var before = m.deck
	var item = m.profile.make_deck(label, quantities)
	if slot < 0:
		if m.profile.decks.size() >= m.profile.LIMIT:
			return
		m.profile.decks.append(item)
		m.deck = m.profile.decks.size() + D.PRESETS - 1
	else:
		m.profile.decks[slot] = item
		m.deck = slot + D.PRESETS
	if not m.save_options():
		m.profile.decks = old
		m.deck = before
		tip("保存失败，已保留本次编辑")
		return
	go("decks")
	tip("已保存并选用「" + label + "」")


func back():
	if modal != "":
		modal = ""
		input.visible = section == "editor"
		return
	if section == "editor" and (input.text != original_name or draft != original):
		modal = "discard"
		input.hide()
		return
	match section:
		"heroes":
			go(hero_from)
		"opponents", "realms":
			go("setup")
		"setup":
			go("home")
		"editor":
			go("decks")
		"decks":
			go(return_to)
		_:
			go("home")


func handle(e):
	if e is InputEventMouseMotion:
		menu_focus = -1
	if section == "heroes" and modal == "":
		if viewer.mouse(e):
			return
		if e is InputEventKey and e.pressed:
			viewer.cancel()
	if e is InputEventKey and e.pressed:
		if input.has_focus():
			if e.keycode == KEY_ESCAPE:
				input.release_focus()
			return
		if e.echo:
			return
		if e.keycode == KEY_ESCAPE:
			back()
		elif modal == "":
			if e.keycode == KEY_F11:
				m.fullscreen()
			elif e.keycode == KEY_C and section != "editor":
				m.book = true
			elif section in ["home", "setup"]:
				var home_page = section == "home"
				var index = menu_focus if menu_focus >= 0 else (0 if home_page else m.strategy)
				if e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
					var step = -1 if e.keycode in [KEY_LEFT, KEY_UP] else 1
					menu_focus = clampi(index + step, 0, HOME_ITEMS.size() - 1 if home_page else 2)
					if not home_page:
						activate("game" + str(menu_focus))
				elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
					activate(HOME_ITEMS[index][0] if home_page else "begin")
		return
	if not (e is InputEventMouseButton and e.pressed):
		return
	if e.button_index == MOUSE_BUTTON_RIGHT:
		back()
		return
	if e.button_index != MOUSE_BUTTON_LEFT:
		return
	if input.visible and input.get_rect().has_point(e.position):
		return
	input.release_focus()
	var id = button_at(e.position)
	if section_is_editor() and deck_filter.handle(id):
		return
	if id == "":
		return
	if modal != "" and id not in ["yes", "no"]:
		return
	activate(id)


func activate(id):
	m.sound.fx("tap")
	if id.begins_with("level_"):
		var params = id.split("_")
		var amount = int(params[2])
		match params[1]:
			"4":
				m.grid_level = amount
			"6":
				m.profile.flash = amount
			"7":
				m.profile.shake = amount
		m.save_options()
	elif id.begins_with("realm_"):
		m.realm_choice = int(id.trim_prefix("realm_"))
		go("setup")
	elif id.begins_with("enemy"):
		m.opponent = int(id.substr(5)) - 1
		go("setup")
	elif id.begins_with("race"):
		trying = int(id.substr(4))
		viewer.reset()
		outfit = Wardrobe.expand(m.profile.outfits[trying], trying)
		shelf = 0
		show_model()
	elif id.begins_with("socket_"):
		var previous = socket
		socket = int(id.trim_prefix("socket_"))
		if not viewer.manual and socket == Wardrobe.BACK:
			turntable = 1.08
		elif not viewer.manual and previous == Wardrobe.BACK:
			turntable = -.42
		shelf = 0
		refresh_tiles()
	elif id in ["shelf_prev", "shelf_next"]:
		shelf += 1 if id == "shelf_next" else -1
		refresh_tiles()
	elif id.begins_with("look"):
		shelf = 0
		outfit = Wardrobe.expand(int(id.substr(4)), trying)
		info_open = false
		show_model()
	elif id.begins_with("wear_"):
		var params = id.split("_")
		var pick = int(params[2])
		if int(params[1]) == socket and Wardrobe.items(trying, socket).has(pick):
			outfit[socket] = pick
			show_model()
	elif id == "restore":
		outfit = Wardrobe.expand(m.profile.outfits[trying], trying)
		show_model()
	elif id == "rotate_left" or id == "rotate_right":
		viewer.manual = true
		turntable += PI * .25 if id == "rotate_right" else -PI * .25
	elif id == "sample_weapon":
		sample_weapon = not sample_weapon
		show_model()
	elif id == "hero_info":
		info_open = not info_open
	elif id=="trial_routes":
		m.profile.trial_routes=not m.profile.trial_routes
		tip("双方使用新版职业配方" if m.profile.trial_routes else "双方恢复原版职业配方")
		buttons.clear()
	elif id.begins_with("hero_"):
		var race = int(id.trim_prefix("hero_"))
		if m.deck >= 4 and m.deck < D.PRESETS:
			m.deck = D.change_race(m.deck, race)
		m.profile.hero = race
		sync_setup()
		buttons.clear()
		m.save_options()
	elif id.begins_with("game"):
		m.strategy = int(id.substr(4))
		menu_focus = m.strategy
		m.normal_layout = m.layout
		buttons.clear()
	elif id.begins_with("pick"):
		m.deck = int(id.substr(4))
		m.save_options()
	elif id.begins_with("group"):
		editor_start = 0
		category = int(id.substr(5))
		if category != 0:
			last_pick = D.GROUPS[category - 1][0]
	elif id.begins_with("add"):
		var k = int(id.substr(3))
		if not D.allowed(k, m.profile.hero):
			return
		last_pick = k
		if draft.size() >= D.DECK_SIZE:
			tip("牌组已满，先点击右侧卡牌移除")
		elif draft.count(k) >= D.cap(k):
			tip("这张牌最多带 %d 张" % D.cap(k))
		else:
			draft.append(k)
	elif id.begins_with("cut"):
		var i = int(id.substr(3))
		if i < draft.size():
			draft.remove_at(i)
	else:
		match id:
			"yes":
				if modal == "delete":
					var before = m.deck
					var old = m.profile.decks.duplicate()
					m.profile.decks.remove_at(m.deck - D.PRESETS)
					m.deck = 3
					if not m.save_options():
						m.profile.decks = old
						m.deck = before
				go("decks")
			"prev", "no":
				back()
			"heroes":
				info_open = false
				sample_weapon = true
				turntable = -.42
				shelf = 0
				socket = Wardrobe.SHOULDERS
				hero_from = section
				trying = m.profile.hero
				outfit = Wardrobe.expand(m.profile.outfits[trying], trying)
				go("heroes")
				show_model()
			"choosehero":
				if 4 <= m.deck and m.deck < D.PRESETS:
					m.deck = D.change_race(m.deck, trying)
				m.profile.hero = trying
				m.profile.outfits[trying] = Wardrobe.compact(outfit)
				var saved = m.save_options()
				go(hero_from)
				tip("已选用 " + H.ALL[trying].name + " · 装扮已保存" if saved else "已选用，但本地保存失败")
			"controls":
				controls_open = true
				return
			"exit":
				m.finish()
			"book":
				m.book = true
			"modes":
				m.normal_layout = m.layout
				go("setup")
			"settings":
				go(id)
			"decks":
				return_to = section
				go("decks")
			"earlier":
				page_start = maxi(0, page_start - (6 if section == "setup" else 4))
			"later":
				var step = 6 if section == "setup" else 4
				if page_start + step < (ready_decks().size() if section == "setup" else visible_decks().size()):
					page_start += step
			"new", "plus":
				edit_deck(-1)
			"copy":
				edit_deck(m.deck, true)
			"edit":
				edit_deck(m.deck)
			"delete":
				modal = "delete"
			"clearfilters":
				category = 0
				deck_filter.reset()
			"leftpage":
				editor_start = maxi(0, editor_start - 14)
			"rightpage":
				editor_start += 14
			"empty":
				draft.clear()
			"fill":
				for k in D.FILL_ORDER:
					if draft.size() == D.DECK_SIZE:
						break
					if k not in draft:
						draft.append(k)
			"save":
				persist()
			"option0":
				m.fullscreen()
			"option1":
				m.quiet = not m.quiet
			"minus", "louder":
				m.profile.volume = clampi(m.profile.volume + (-10 if id == "minus" else 10), 0, 100)
				m.quiet = false
			"option3":
				m.haste = not m.haste
			"option5":
				m.animals = not m.animals
			"map":
				m.layout = (m.layout + 1) % 3
				m.save_options()
			"realms":
				go("realms")
			"foe":
				go("opponents")
			"begin":
				m.begin_run()
		if section == "settings":
			m.set_volume()
			m.save_options()


func show_model():
	if studio == null:
		studio = SubViewport.new()
		studio.size = Vector2i(564, 570)
		studio.own_world_3d = true
		studio.transparent_bg = true
		studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(studio)
		var camera = Camera3D.new()
		studio.add_child(camera)
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 2.02
		camera.position = Vector3(0., 1.22, 3.)
		camera.look_at(Vector3(0, .58, 0))
		var env = Environment.new()
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("edf2ff")
		env.ambient_light_energy = .48
		camera.environment = env
		var lamp = DirectionalLight3D.new()
		lamp.rotation_degrees = Vector3(-45, -31, 0)
		lamp.light_energy = .96
		studio.add_child(lamp)
	if is_instance_valid(statue):
		statue.queue_free()
	refresh_tiles()
	var unit = {
		"k": 12, "w": H.BASE + trying if sample_weapon else -1, "s": 0, "race": trying, "look": outfit
	}
	statue = m.model.actor(unit)
	statue.rotation.y = -1.06
	studio.add_child(statue)
	studio.size = Vector2i(HeroView.RECT.size * 1.6)
	viewer.fit(statue)
	viewer.apply(studio.get_camera_3d(), statue)


var socket = Wardrobe.SHOULDERS
var shelf = 0
const SHELF_SIZE = 6


func refresh_tiles():
	var key = [trying, socket, shelf]
	if tile_key == key and tiles != null:
		return
	tile_key = key
	if tiles != null:
		tiles.queue_free()
	tiles = SubViewport.new()
	tiles.size = Vector2i(96 * SHELF_SIZE, 96)
	tiles.own_world_3d = true
	tiles.transparent_bg = true
	tiles.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(tiles)
	var camera = Camera3D.new()
	tiles.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.
	camera.position = Vector3((SHELF_SIZE - 1) * .5, 0., 3.)
	var entries = Wardrobe.items(trying, socket).values()
	var artist = preload("res://src/world/models.gd").new()
	for i in mini(SHELF_SIZE, entries.size() - shelf * SHELF_SIZE):
		var part = artist.miniature(trying, socket, entries[shelf * SHELF_SIZE + i])
		part.position.x = i
		tiles.add_child(part)


func dressing_room():
	var entries = Wardrobe.items(trying, socket)
	var current = entries[outfit[socket]]
	var tint = Color(D.TINT[current.rank])
	for j in Wardrobe.SLOTS.size():
		var item = Wardrobe.items(trying, j)[outfit[j]]
		var r = Rect2(1037 + 82 * j, 286, 76, 82)
		buttons["socket_" + str(j)] = r
		var active = j == socket
		var hot = active or r.has_point(mouse)
		var color = Color(D.TINT[item.rank])
		box(r, Color("24504c") if active else INK, GOLD if hot else color.darkened(.34))
		Metal.icon(
			self, r.get_center() - Vector2(0, 10), j, Color(item.cloth), Color(item.trim), item.id, 3.4
		)
		mid(Wardrobe.SLOTS[j], r.position.x, r.end.y - 10, 76, 17, GOLD if active else CREAM)
		if active:
			jewel(Vector2(r.get_center().x, r.end.y), 6., GOLD)
	var ids = entries.keys()
	var start = shelf * SHELF_SIZE
	var visible_ids = ids.slice(start, start + SHELF_SIZE)
	for i in visible_ids.size():
		var item = entries[visible_ids[i]]
		var r = Rect2(1039 + (i % 3) * 163, 383 + floori(i / 3.) * 108, 153, 100)
		var equipped = item.id == outfit[socket]
		var hover_item = r.has_point(mouse) and not m.handheld
		var color = Color(D.TINT[item.rank])
		buttons["wear_%d_%d" % [socket, item.id]] = r
		var bg = Color("111722").lerp(color, .16 if equipped or hover_item else .05)
		box(r, bg, color if equipped or hover_item else color.darkened(.31))
		if equipped:
			Metal.cut(self, r.grow(-5), 6., Color("e9bf6122"))
			draw_polyline(
				PackedVector2Array(
					[
						r.position + Vector2(118, 21),
						r.position + Vector2(124, 27),
						r.position + Vector2(138, 13)
					]
				),
				GOLD,
				3.5,
				true
			)
		jewel(r.position + Vector2(16, 17), 7., color)
		if item.set_id >= 0:
			draw_line(r.position + Vector2(12, 31), r.position + Vector2(20, 31), color, 2.)
		var tile = Rect2(r.get_center() - Vector2(36, 49), Vector2(72, 72))
		draw_texture_rect(shadow_map, tile.grow(7), false, Color(color, .31))
		if tiles != null:
			draw_texture_rect_region(tiles.get_texture(), tile, Rect2(i * 96, 0, 96, 96))
		mid(item.name, r.position.x, r.end.y - 12, 153, 18, GOLD if equipped else CREAM)
		if hover_item:
			current = item
			tint = color
	var collection = Wardrobe.collection_name(trying, current.set_id)
	if current.set_id >= 0:
		collection += "  %d/6" % outfit.count(current.set_id)
	txt(D.RANKS[current.rank] + "  ·  " + current.name, 1043, 629, 20, tint)
	mid(collection, 1276, 629, 248, 18, GOLD)
	txt(current.story, 1044, 664, 18, CREAM)
	btn("restore", Rect2(1038, 676, 147, 46), "撤销试穿", false, true, 17)
	if ids.size() > SHELF_SIZE:
		btn("shelf_prev", Rect2(1200, 676, 63, 46), "‹", false, shelf > 0)
		mid("%d / %d" % [shelf + 1, ceili(ids.size() / float(SHELF_SIZE))], 1265, 706, 143, 18)
		btn("shelf_next", Rect2(1422, 676, 63, 46), "›", false, start + SHELF_SIZE < ids.size())
	else:
		mid("单品与套装可混搭  ·  仅改变外观", 1189, 706, 335, 17, MUTED)


func hero_room():
	title_bar("英 雄 殿 堂", "选部族  ·  点右侧部位试穿单品，或在英雄脚下选择整套礼装")
	var spec = H.ALL[trying]
	var w = H.ARMS[trying]
	var color = Color(spec.hue)
	for j in 8:
		var x = 61 + (j % 2) * 189
		var y = 203 + int(j / 2) * 156
		var r = Rect2(x, y, 174, 142)
		buttons["race" + str(j)] = r
		var hot = j == trying or r.has_point(mouse)
		box(r, INK2 if hot else INK, GOLD if hot else EDGE)
		if j == trying:
			draw_rect(r.grow(3), GOLD, false, 2)
		art(200 + j, Rect2(x + 6, y + 6, 162, 98))
		mid(H.ALL[j].race, x, y + 130, 174, 19, CREAM, true)
		if j == m.profile.hero:
			box(Rect2(x + 8, y + 5, 59, 31), INK)
			mid("出战", x + 8, y + 27, 59, 15, GOLD)
	box(Rect2(467, 203, 531, 610), Color("0f1925"), EDGE)
	var alcove = Rect2(478, 215, 509, 478)
	draw_texture_rect(m.TEXTURES[[0, 2, 0, 2, 2, 3, 1, 3][trying]], alcove, false, Color(.38, .4, .49, .52))
	draw_texture_rect(gradient, alcove, false)
	for j in 3:
		draw_arc(Vector2(734, 448), 180 + j * 10, 0, TAU, 96, Color(color, .33 if j == 1 else .14), 1.6, true)
	for i in 16:
		var a = i * TAU / 16. + (m.tick * .045 if m.animals else 0.)
		jewel(Vector2(734, 448) + Vector2.from_angle(a) * 190., 5 if i % 4 else 9, Color(color, .7))
	for j in 12:
		draw_circle(Vector2(734, 441), 211 - j * 12, Color(color, .026))
	mid(spec.role, 467, 250, 531, 24, CREAM, true)
	draw_set_transform(Vector2(734, 610), 0, Vector2(1, .25))
	draw_circle(Vector2.ZERO, 151, Color(INK, .94))
	for j in 3:
		draw_circle(Vector2.ZERO, 135 + j * 8, Color(color, .61), false, 2.)
	draw_set_transform(Vector2.ZERO)
	if studio != null and is_instance_valid(statue):
		viewer.apply(studio.get_camera_3d(), statue)
		statue.get_meta("sculpt").idle(m.tick * 2.3, m.animals)
		if not viewer.manual and m.animals:
			statue.rotation.y += sin(m.tick * .87) * .10
		draw_texture_rect(studio.get_texture(), HeroView.RECT, false)
	btn("rotate_left", Rect2(493, 633, 64, 54), "‹", false, true, 28)
	btn("rotate_right", Rect2(905, 633, 64, 54), "›", false, true, 28)
	btn("sample_weapon", Rect2(625, 641, 218, 49), "隐藏试穿武器" if sample_weapon else "展示职业武器", false, true, 18)
	for j in Wardrobe.SETS:
		btn(
			"look" + str(j),
			Rect2(477 + 128 * j, 716, 122, 59),
			Wardrobe.collection_name(trying, j),
			outfit.count(j) == 6,
			true,
			18
		)
	box(Rect2(1022, 203, 517, 610), INK, GOLD)
	txt(spec.race + "  /  " + spec.name, 1043, 261, 27, CREAM)
	btn("hero_info", Rect2(1352, 221, 160, 51), "返回换装" if info_open else "技能与武器", false, true, 18)
	Metal.trim_line(self, 279, 1055, 443, EDGE)
	if not info_open:
		dressing_room()
	else:
		skill_art(trying, Vector2(1092, 361), 40.)
		txt(spec.skill, 1150, 353, 25, color)
		txt("主动技能  ·  2 能量  ·  间隔 1 回合", 1150, 389, 18, MUTED)
		var split = spec.desc.length() if spec.desc.length() <= 24 else 16
		mid(spec.desc.left(split), 1022, 437, 517, 19)
		mid(spec.desc.substr(split), 1022, 462, 517, 19)
		draw_line(Vector2(1061, 480), Vector2(1500, 480), EDGE, 1.5)
		art(33 + trying, Rect2(1052, 506, 80, 80))
		txt(w.n + "    " + str(w.c) + " 能量", 1150, 538, 24, GOLD)
		txt("攻击 %d    射程 %d    耐久 %d" % [w.atk, w.r, w.dur], 1150, 575, 19, MUTED)
		rules.draw(self, C[33 + trying].desc, Rect2(1050, 600, 461, 43), 18)
		mid(C[33 + trying].story, 1022, 659, 517, 16, MUTED)
		mid("本族职业牌  ·  占用牌槽，抽到后消耗能量装备", 1022, 693, 517, 17, MUTED)
	btn("choosehero", Rect2(1042, 738, 476, 59), "选用英雄与装扮", true, true, 24)
	mid(
		(
			"单指拖动旋转和俯仰  ·  双指捏合缩放  ·  双点复位  ·  开局空手"
			if m.handheld
			else "拖动旋转和俯仰  ·  滚轮缩放  ·  双击复位  ·  职业武器需要加入牌组，开局空手"
		),
		0,
		864,
		1600,
		18,
		MUTED
	)


func home_symbol(p, j, ink = Color("ffe4a1")):
	match j:
		0:
			for i in [-1, 1]:
				var d = Vector2(i, -1)
				draw_line(p - d * 9, p + d * 9, ink, 3., true)
				draw_line(p - d * 5 - d.orthogonal() * 3, p - d * 5 + d.orthogonal() * 3, ink, 3., true)
		1:
			draw_colored_polygon(
				PackedVector2Array(
					[
						p + Vector2(-11, -7),
						p + Vector2(-5, -2),
						p + Vector2(0, -11),
						p + Vector2(5, -2),
						p + Vector2(11, -7),
						p + Vector2(8, 6),
						p + Vector2(-8, 6)
					]
				),
				ink
			)
			draw_line(p + Vector2(-8, 9), p + Vector2(8, 9), GOLD, 2.)
		2:
			for i in 3:
				draw_rect(Rect2(p + Vector2(-11 + 4 * i, -6 - i * 2), Vector2(13, 16)), INK)
				draw_rect(Rect2(p + Vector2(-11 + 4 * i, -6 - i * 2), Vector2(13, 16)), ink, false, 1.5)
			jewel(p + Vector2(3, -2), 4., GOLD)
		3:
			for i in [-1, 1]:
				draw_rect(Rect2(p + Vector2(6 * i - 5, -8), Vector2(10, 16)), ink)
				for line in 3:
					draw_line(
						p + Vector2(6 * i - 3, -4 + line * 4),
						p + Vector2(6 * i + 3, -4 + line * 4),
						Metal.OXIDE,
						1.
					)
		4:
			draw_circle(p, 8., ink, false, 4.)
			for i in 8:
				var a = Vector2.from_angle(i * PI * .25)
				draw_line(p + a * 8, p + a * 12, ink, 3.)
