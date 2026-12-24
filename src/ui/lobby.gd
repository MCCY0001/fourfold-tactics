extends "res://src/ui/hud.gd"


func visible_decks():
	var a = 4 + 2 * m.profile.hero
	var items = [a, a + 1, 0, 1, 2, 3]
	for j in m.profile.decks.size():
		items.append(D.PRESETS + j)
	return items


var trying = 0
var suit = 0
var hero_from = "home"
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
const ICON = preload("res://assets/icon.png")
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
	input.max_length = 12
	input.placeholder_text = "输入牌组名称"
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.text_submitted.connect(func(_s): input.release_focus())
	input.hide()


func go(next):
	if section == "editor":
		input.release_focus()
	section = next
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
	if next in ["decks", "setup"]:
		if m.deck >= 4 and m.deck < D.PRESETS and int((m.deck - 4) / 2) != m.profile.hero:
			m.deck = 4 + 2 * m.profile.hero
		page_start = int(maxi(0, visible_decks().find(m.deck)) / 4) * 4


func tip(text):
	notice = text
	expiry = m.tick + 2.4


func menu():
	if section in ["heroes", "editor", "setup", "decks"]:
		playmat()
	elif section != "home":
		draw_rect(Rect2(0, 0, 1600, 900), Color("071325ba"))
	match section:
		"home":
			home()
		"modes":
			modes()
		"heroes":
			hero_room()
		"setup", "decks":
			collection()
		"opponents":
			title_bar("选择电脑对手", "随机对战时，80% 使用本族牌组，20% 使用基础预设。点选牌组可固定对手。")
			btn("enemy0", Rect2(572, 201, 456, 49), "随机英雄与牌组", m.opponent < 0)
			for j in 20:
				var owner = "基础" if j < 4 else H.ALL[int((j - 4) / 2)].race
				btn(
					"enemy" + str(j + 1),
					Rect2(118 + j % 4 * 345, 280 + int(j / 4) * 104, 322, 84),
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


func home():
	for i in 176:
		draw_rect(Rect2(i * 4, 0, 4, 900), Color(.016, .045, .093, .49 * clampf(1. - i / 176., 0., 1.)))
	if m.animals:
		for j in 40:
			var f = fposmod(m.tick * (.031 + j % 4 * .009) + j * .618, 1.)
			var pos = Vector2(61 + fposmod(133 * j + sin(m.tick * .7 + j) * 27., 1430.), 863 - f * 560.)
			draw_circle(pos, 1.7 + j % 3, Color(1., .76, .33, .55 * sin(PI * f)))
	draw_line(Vector2(90, 113), Vector2(257, 113), EDGE, 2)
	draw_line(Vector2(339, 113), Vector2(509, 113), EDGE, 2)
	draw_texture_rect(ICON, Rect2(266, 79, 64, 64), false)
	mid("方 境 战 纪", 34, 249, 527, 91, Color("241729"), true)
	mid("方 境 战 纪", 34, 242, 527, 91, Color("ffdb8a"), true)
	mid("F   A   N   G   J   I   N   G", 58, 284, 480, 18, Color("dfbc7c"))
	var data = [
		["modes", "开始游戏"],
		["heroes", "英雄殿堂"],
		["decks", "我的牌组"],
		["book", "卡牌图鉴"],
		["settings", "游戏设置"],
		["help", "玩法说明"]
	]
	for j in data.size():
		var r = Rect2(115, 320 + j * 74, 362, 62)
		var hot = r.has_point(mouse)
		if hot:
			r = r.grow_individual(7, 2, 7, 2)
		btn(data[j][0], r, data[j][1], j == 0, true, 26)
		if j == 0 or hot:
			for pos in [r.position.x + 29., r.end.x - 29.]:
				diamond(Vector2(pos, r.get_center().y), 7, Color("67401d") if j == 0 else GOLD)
	btn("exit", Rect2(183, 785, 226, 52), "退出游戏", false, true, 19)
	txt(
		"v " + str(ProjectSettings.get_setting("application/config/version")) + "    /    八族争锋",
		35,
		870,
		16,
		MUTED
	)
	if m.profile.last_issue != "":
		txt(m.profile.last_issue, 600, 859, 19, RED)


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
	draw_line(Vector2(85, 174), Vector2(1515, 174), EDGE, 1.5)
	diamond(Vector2(800, 174), 7, GOLD)


func modes():
	title_bar("选择模式", "每场随机进入一处战场，地形会改变你的推进路线。")
	for i in 3:
		var x = 133 + i * 451
		var r = Rect2(x, 230, 430, 522)
		var hot = r.has_point(mouse)
		box(r, INK2 if hot else INK, GOLD if hot else EDGE)
		buttons["game" + str(i)] = r
		art([0, 6, 10][i], Rect2(x + 9, 239, 412, 265))
		draw_line(Vector2(x + 10, 504), Vector2(x + 420, 504), GOLD, 2)
		mid(m.g.MODES[i], x, 560, 430, 34, GOLD, true)
		mid(["25 生命   ·   3 初始能量", "15 生命   ·   4 初始能量", "连续闯过三处不同战场"][i], x, 604, 430, 22, Color.WHITE)
		mid(["自选棋盘与对手，按自己的节奏推进。", "固定七列五行，从第一回合抢攻。", "一套牌组迎战均衡、快攻和防御。"][i], x, 643, 430, 19, MUTED)
		btn("game" + str(i) + "go", Rect2(x + 75, 674, 280, 56), ["经典对决", "快速出击", "开启远征"][i], hot or i == 0)
	mid("森林遗迹      /      霜雪要塞      /      赤砂神殿      /      星辉秘境", 0, 827, 1600, 20, CREAM)


func collection():
	var manage = section == "decks"
	var picks = visible_decks()
	var total = picks.size()
	var heading = "我的牌组" if manage else m.g.MODES[m.strategy] + "   ·   出战准备"
	title_bar(
		heading,
		(
			"本族 2 套 · 基础 4 套 · 自组最多保存 15 套     /     每套 15 张，同名传奇与荣耀限 1 张"
			if manage
			else "选择出战牌组    ·    每局随机场景    ·    " + ("每关恢复生命，失败后重新挑战" if m.strategy == 2 else "击败敌方英雄即可获胜")
		)
	)
	var d = m.profile.get_deck(m.deck)
	for col in 4:
		var at = page_start + col
		var i = picks[at] if at < total else -1
		var x = 130 + col * 339
		var r = Rect2(x, 209, 320, 346)
		if i < 0:
			box(r, Color("121d30cd"), Color("655f58"))
			if at == total and total < 21 and manage:
				btn("plus", Rect2(x + 47, 345, 226, 61), "＋  新建牌组")
			continue
		var item = m.profile.get_deck(i)
		var selected = m.deck == i
		box(r, INK2 if selected else INK, GOLD if selected or r.has_point(mouse) else EDGE)
		if selected:
			draw_rect(r.grow(4), GOLD, false, 3)
		buttons["pick" + str(i)] = r
		art(item.pics[0], Rect2(x + 10, 219, 300, 185))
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
			mid(item.tag + "  ·  专属预设", x, 544, 320, 15, BLUE)
		for j in 3:
			art(item.pics[j], Rect2(x + 66 + 67 * j, 466, 55, 55))
			draw_rect(Rect2(x + 66 + 67 * j, 466, 55, 55), EDGE, false, 2)
	btn("earlier", Rect2(43, 345, 63, 75), "‹", false, page_start > 0, 33)
	btn("later", Rect2(1494, 345, 63, 75), "›", false, page_start + 4 < total, 33)
	var race = m.profile.hero
	btn("heroes", Rect2(135, 566, 346, 47), "英雄  ·  " + H.ALL[race].name + "    更换  ›", false, true, 19)
	mid(
		"第 %d / %d 页    ·    已保存 %d / 15 套自组牌" % [int(page_start / 4) + 1, ceili(total / 4.), total - 6],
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
			+ "   ·   职业牌 %d 张" % (d.counts.slice(33).reduce(func(a, b): return a + b, 0))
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
	mid("武器 %d    法术 %d    建筑 %d    军队 %d" % counts, 461, 670, 453, 20)
	var index = 0
	for k in D.LIST:
		for copy in d.counts[k]:
			var r = Rect2(924 + index * 35, 641, 40, 42)
			art(k, r)
			draw_rect(r, EDGE, false, 1.5)
			index += 1
	if manage:
		btn("new", Rect2(133, 755, 230, 69), "＋ 新建牌组", false, total < 21)
		btn("copy", Rect2(385, 755, 240, 69), "复制并编辑", false, total < 21)
		btn("edit", Rect2(647, 755, 234, 69), "编辑", false, m.deck >= D.PRESETS)
		btn("delete", Rect2(903, 755, 222, 69), "删除", false, m.deck >= D.PRESETS)
		btn("modes", Rect2(1147, 755, 320, 69), "带此牌组出战" if ok else "请更换英雄或改牌", ok, ok)
	else:
		btn(
			"map",
			Rect2(133, 755, 277, 69),
			MAPS[2 if m.strategy == 1 else m.layout] + ("   ›" if m.strategy != 1 else ""),
			false,
			m.strategy != 1
		)
		btn(
			"foe",
			Rect2(428, 755, 298, 69),
			(
				"三关固定对手"
				if m.strategy == 2
				else ("对手  " + ("随机" if m.opponent < 0 else DECKS[m.opponent].name) + "  ›")
			),
			false,
			m.strategy != 2
		)
		btn("decks", Rect2(745, 755, 247, 69), "管理牌组")
		btn("begin", Rect2(1011, 755, 456, 69), "进入战场    ▶" if ok else "请更换英雄或改牌", ok, ok, 25)
	mid(
		(
			"点击两侧箭头翻页，预设牌组可复制后修改。"
			if manage
			else ("点击棋盘或对手按钮切换选项" if m.handheld else "按 C 打开图鉴  ·  点击棋盘或对手按钮切换选项")
		),
		0,
		870,
		1600,
		17,
		MUTED
	)


func settings():
	title_bar("游戏设置", "更改会自动保存在此设备上。")
	box(Rect2(325, 207, 950, 586), INK)
	var labels = ["屏幕模式", "音效开关", "音效音量", "战斗动画", "棋盘格线", "天气和环境特效"]
	var values = [
		"全屏" if get_window().mode == Window.MODE_FULLSCREEN else "窗口",
		"关" if m.quiet else "开",
		str(m.profile.volume) + "%",
		"快速  ×2" if m.haste else "标准  ×1",
		["轻柔", "标准", "清晰"][m.grid_level],
		"开" if m.animals else "关"
	]
	for i in labels.size():
		var y = 242 + i * 88
		txt(labels[i], 395, y + 37, 24, CREAM)
		if i == 0 and m.handheld:
			mid("横屏", 810, y + 37, 382, 23, GOLD)
		elif i == 2:
			btn("minus", Rect2(810, y, 75, 57), "−")
			mid(values[i], 885, y + 38, 232, 24, GOLD)
			btn("louder", Rect2(1117, y, 75, 57), "＋")
		else:
			btn("option" + str(i), Rect2(810, y, 382, 57), values[i] + "    ›")
		if i < 5:
			draw_line(Vector2(390, y + 72), Vector2(1195, y + 72), Color("455366"), 1)
	mid("横屏游玩。若战场不够流畅，可关闭天气和环境特效。" if m.handheld else "对战中也可以用 G 切换格线，F11 切换全屏。", 0, 846, 1600, 19, MUTED)


func edit_deck(idx, copy = false):
	slot = idx - D.PRESETS if idx >= D.PRESETS and not copy else -1
	draft = []
	category = 0
	grade = -1
	editor_start = 0
	only_class = false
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
	draw_rect(Rect2(28, 25, 1544, 850), Color("21091742"))
	btn("prev", Rect2(58, 53, 122, 55), "‹  返回")
	txt(H.ALL[m.profile.hero].race + "构筑", 198, 90, 31, GOLD, -1, false, true)
	for j in 5:
		btn("group" + str(j), Rect2(432 + j * 126, 54, 114, 52), D.CATEGORIES[j], category == j, true, 19)
	txt("牌组名称", 1129, 76, 18, GOLD)
	var source = D.LIST if category == 0 else D.GROUPS[category - 1]
	var cards = source.filter(
		func(k):
			return (
				D.allowed(k, m.profile.hero)
				and (not only_class or C[k].race >= 0)
				and (grade < 0 or C[k].rank == grade)
			)
	)
	cards.sort_custom(
		func(a, b):
			return C[a].race > C[b].race if C[a].race != C[b].race else D.LIST.find(a) < D.LIST.find(b)
	)
	if editor_start >= cards.size():
		editor_start = 0
	var view = cards.slice(editor_start, editor_start + 14)
	btn("rolecards", Rect2(62, 126, 205, 43), "仅本族职业牌" if only_class else "职业牌 ＋ 通用牌", only_class, true, 17)
	btn(
		"grade",
		Rect2(285, 126, 195, 43),
		("全部稀有度" if grade < 0 else D.RANKS[grade]) + "   ›",
		false,
		true,
		17
	)
	mid("可选 %d 种" % cards.size(), 525, 156, 185, 18, MUTED)
	btn("leftpage", Rect2(838, 126, 60, 43), "‹", false, editor_start > 0, 24)
	mid("%d / %d" % [int(editor_start / 14) + 1, maxi(1, ceili(cards.size() / 14.))], 908, 155, 84, 18)
	btn("rightpage", Rect2(1005, 126, 60, 43), "›", false, editor_start + 14 < cards.size(), 24)
	var selected = last_pick
	if view.is_empty():
		mid("当前筛选没有可选卡牌", 62, 415, 1014, 22, MUTED)
	for i in view.size():
		var k = view[i]
		var x = 63 + i % 7 * 146
		var y = 194 + int(i / 7) * 254
		var r = Rect2(x, y, 130, 204)
		var over = r.has_point(mouse)
		if over:
			selected = k
		buttons["add" + str(k)] = r
		var copies = draft.count(k)
		full_card(k, r, over, .49 if copies >= D.cap(k) else 1., true)
		mid(
			("职业" if C[k].race >= 0 else D.RANKS[C[k].rank]) + "  %d / %d" % [copies, D.cap(k)],
			x,
			y + 228,
			130,
			16,
			frame_color(k)
		)
	draw_line(Vector2(1096, 60), Vector2(1096, 839), EDGE, 1)
	txt("已选  %d / 15" % draft.size(), 1128, 182, 22, GOLD)
	btn("fill", Rect2(1311, 151, 110, 42), "补满", false, draft.size() < 15, 18)
	btn("empty", Rect2(1430, 151, 90, 42), "清空", false, not draft.is_empty(), 18)
	for i in 15:
		var x = 1128 + (i % 3) * 132
		var y = 211 + int(i / 3) * 105
		var r = Rect2(x, y, 122, 96)
		var hot = r.has_point(mouse)
		box(r, INK2, GOLD if hot else Color("5b6677"))
		if i >= draft.size():
			mid("%02d" % (i + 1), x, y + 55, 122, 20, Color("69809b"))
		else:
			var k = draft[i]
			buttons["cut" + str(i)] = r
			art(k, Rect2(x + 6, y + 6, 110, 61))
			draw_rect(Rect2(x + 5, y + 5, 112, 63), frame_color(k), false, 1.6)
			mid(C[k].n, x, y + 86, 122, 16, CREAM if D.allowed(k, m.profile.hero) else RED)
			if hot:
				selected = k
				draw_rect(Rect2(x + 6, y + 6, 110, 61), Color("5e171dbb"))
				mid("移除", x, y + 44, 122, 19, CREAM, true)
	var d = C[selected]
	box(Rect2(62, 726, 1014, 116), INK2, EDGE)
	art(selected, Rect2(74, 737, 94, 94))
	txt(
		(
			d.n
			+ "   ·   "
			+ D.CATEGORIES[D.category(selected)]
			+ "   ·   "
			+ D.RANKS[d.rank]
			+ "   ·   "
			+ str(d.c)
			+ " 能量"
		),
		190,
		767,
		22,
		GOLD,
		455,
		false,
		true
	)
	txt(D.info(selected), 650, 765, 19, BLUE)
	paragraph(d.desc, 190, 800, 868, 18, CREAM, 2)
	var legal = draft.all(func(k): return D.allowed(k, m.profile.hero))
	var warn = (
		draft.size() == 15 and not draft.any(func(k): return C[k].c <= 3 and k not in [15, 16, 21, 23, 24])
	)
	var hint = "缺少起手可用牌，建议加入低费牌。" if warn else "点击右侧移除。传奇与荣耀同名限 1 张。"
	mid(
		hint if legal else "请点击红色牌名，移除其他种族的职业牌。",
		1105,
		755,
		439,
		17,
		(GOLD if warn else MUTED) if legal else RED
	)
	btn(
		"save",
		Rect2(1127, 776, 394, 60),
		"保存并选用" if draft.size() == 15 else "还需 %d 张" % (15 - draft.size()),
		legal and draft.size() == 15,
		legal and draft.size() == 15,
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
		if m.profile.decks.size() >= 15:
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
		"opponents":
			go("setup")
		"setup":
			go("modes")
		"editor":
			go("decks")
		"decks":
			go(return_to)
		_:
			go("home")


func handle(e):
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
			elif e.keycode == KEY_H and section != "editor":
				m.help = true
			elif e.keycode == KEY_ENTER and section == "home":
				go("modes")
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
	if id == "":
		return
	if modal != "" and id not in ["yes", "no"]:
		return
	m.tone(0)
	if id.begins_with("enemy"):
		m.opponent = int(id.substr(5)) - 1
		go("setup")
	elif id.begins_with("race"):
		trying = int(id.substr(4))
		suit = m.profile.outfits[trying]
		show_model()
	elif id.begins_with("look"):
		suit = int(id.substr(4))
		show_model()
	elif id.begins_with("game"):
		m.strategy = int(id.substr(4, 1))
		m.normal_layout = m.layout
		go("setup")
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
		if draft.size() >= 15:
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
				hero_from = section
				trying = m.profile.hero
				suit = m.profile.outfits[trying]
				go("heroes")
				show_model()
			"choosehero":
				if 4 <= m.deck and m.deck < D.PRESETS:
					m.deck = 4 + 2 * trying + m.deck % 2
				m.profile.hero = trying
				m.profile.outfits[trying] = suit
				var saved = m.save_options()
				go(hero_from)
				tip("已选用 " + H.ALL[trying].name + " · " + H.LOOKS[suit] if saved else "已选用，但本地保存失败")
			"help":
				m.help = true
			"exit":
				m.finish()
			"book":
				m.book = true
			"modes", "settings":
				go(id)
			"decks":
				return_to = section
				go("decks")
			"earlier":
				page_start = maxi(0, page_start - 4)
			"later":
				if page_start + 4 < visible_decks().size():
					page_start += 4
			"new", "plus":
				edit_deck(-1)
			"copy":
				edit_deck(m.deck, true)
			"edit":
				edit_deck(m.deck)
			"delete":
				modal = "delete"
			"rolecards":
				only_class = not only_class
				editor_start = 0
			"grade":
				grade = (grade + 2) % 6 - 1
				editor_start = 0
			"leftpage":
				editor_start = maxi(0, editor_start - 14)
			"rightpage":
				editor_start += 14
			"empty":
				draft.clear()
			"fill":
				for k in [4, 5, 0, 9, 6, 15, 1, 21, 14, 31, 10, 8, 7, 18, 2, 17, 24, 13, 16, 32]:
					if draft.size() == 15:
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
			"option4":
				m.grid_level = (m.grid_level + 1) % 3
			"option5":
				m.animals = not m.animals
			"map":
				m.layout = (m.layout + 1) % 3
				m.save_options()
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
		camera.size = 1.85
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
	statue = m.model.actor({"k": 12, "w": 33 + trying, "s": 0, "race": trying, "look": suit})
	studio.add_child(statue)


func hero_room():
	title_bar("英 雄 殿 堂", "选择英雄，试穿礼装。英雄自带技能，职业牌需加入牌组。装扮只改变外观。")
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
	box(Rect2(467, 203, 531, 610), Color("09182cdb"), EDGE)
	for j in 12:
		draw_circle(Vector2(734, 441), 211 - j * 12, Color(color, .026))
	mid(spec.role, 467, 257, 531, 26, color, true)
	draw_set_transform(Vector2(734, 610), 0, Vector2(1, .25))
	draw_circle(Vector2.ZERO, 151, Color(INK, .94))
	for j in 3:
		draw_circle(Vector2.ZERO, 135 + j * 8, Color(color, .61), false, 2.)
	draw_set_transform(Vector2.ZERO)
	if studio != null and is_instance_valid(statue):
		statue.rotation.y = -.36 + sin(m.tick * .87) * .19 if m.animals else -.36
		draw_texture_rect(studio.get_texture(), Rect2(478, 198, 510, 514), false)
	for j in 3:
		btn("look" + str(j), Rect2(489 + 161 * j, 715, 149, 59), H.LOOKS[j], j == suit, true, 19)
	box(Rect2(1022, 203, 517, 610), INK, GOLD)
	mid(spec.race + "    /    " + spec.name, 1022, 267, 517, 36, CREAM, true)
	draw_line(Vector2(1061, 297), Vector2(1500, 297), EDGE, 1.5)
	art(200 + trying, Rect2(1052, 321, 80, 80))
	txt(spec.skill, 1150, 353, 25, color)
	txt("主动技能  ·  2 能量  ·  间隔 1 回合", 1150, 389, 18, MUTED)
	var split = spec.desc.length() if spec.desc.length() <= 24 else 16
	mid(spec.desc.left(split), 1022, 437, 517, 19)
	mid(spec.desc.substr(split), 1022, 462, 517, 19)
	draw_line(Vector2(1061, 480), Vector2(1500, 480), EDGE, 1.5)
	art(33 + trying, Rect2(1052, 506, 80, 80))
	txt(w.n + "    " + str(w.c) + " 能量", 1150, 538, 24, GOLD)
	txt("攻击 %d    射程 %d    耐久 %d" % [w.atk, w.r, w.dur], 1150, 575, 19, MUTED)
	mid(w.desc, 1022, 629, 517, 19, CREAM)
	mid("本族职业牌  ·  占用牌槽，抽到后消耗能量装备", 1022, 679, 517, 17, MUTED)
	btn("choosehero", Rect2(1061, 712, 441, 67), "选用英雄与装扮", true, true, 24)
	mid(
		"开局空手，轻触左侧技能施放。可在「我的牌组」中添加职业武器。" if m.handheld else "这里展示装备后的造型。开局空手，按 Q 使用技能。可在「我的牌组」中添加职业武器。",
		0,
		864,
		1600,
		18,
		MUTED
	)
