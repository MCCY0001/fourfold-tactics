extends LineEdit

## Each collection owns its query, even when both share the same controls.
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
signal changed
var costs = []
var rank = -1
var race = -2
var menu = ""
var terms = PackedStringArray()
var search_index = {}
var cached_key = []
var results = []


func setup(font, dictionary = false):
	hide()
	position = Vector2(55, 133)
	size = Vector2(282, 50)
	placeholder_text = "搜索牌名、机制或效果"
	max_length = 32
	clear_button_enabled = true
	add_theme_font_override("font", font)
	add_theme_font_size_override("font_size", 19)
	add_theme_color_override("font_color", Color("fff2cc"))
	add_theme_color_override("font_placeholder_color", Color("d6bed0"))
	for key in ["normal", "focus"]:
		var frame = StyleBoxFlat.new()
		frame.bg_color = Color("240e1d")
		frame.border_color = Color("f9c969" if key == "focus" else "996339")
		frame.set_border_width_all(2)
		frame.set_corner_radius_all(6)
		frame.content_margin_left = 11
		frame.content_margin_right = 10
		add_theme_stylebox_override(key, frame)
	text_changed.connect(search)
	text_submitted.connect(func(_value): release_focus())
	focus_entered.connect(func(): menu = "")
	if dictionary:
		position = Vector2(65, 151)
		size = Vector2(467, 56)
		placeholder_text = "搜索关键词、旧称或效果"
		return
	for k in D.LIST:
		var d = D.CARDS[k]
		var extra = "陷阱" if k in [13, 14] else ("炸弹" if k in [15, 16] else "")
		search_index[k] = " ".join(
			[
				d.n,
				D.rule_text(k),
				d.trait,
				" ".join(D.CARD_KEYWORDS.get(k, [])),
				H.ALL[d.race].race if d.race >= 0 else "通用",
				D.RANKS[d.rank],
				D.CATEGORIES[D.category(k)],
				extra
			]
		)


func search(query):
	terms = query.replace("　", " ").strip_edges().split(" ", false)
	changed.emit()


func reset():
	costs.clear()
	rank = -1
	race = -2
	menu = ""
	text = ""
	search("")


func matches(k, hero):
	var d = D.CARDS[k]
	if hero >= 0 and not D.allowed(k, hero):
		return false
	if (
		(not costs.is_empty() and d.c not in costs)
		or (race != -2 and d.race != race)
		or (rank >= 0 and d.rank != rank)
	):
		return false
	for term in terms:
		if term in D.KEYWORDS or term in D.REFERENCE or term in D.SHADOW_ALIASES:
			if not D.describes(k, term):
				return false
		elif not search_index[k].contains(term):
			return false
	return true


func cards(category, hero = -1):
	var key = [category, hero, race, rank, costs.duplicate(), terms]
	if key != cached_key:
		cached_key = key
		var source = D.LIST if category == 0 else D.GROUPS[category - 1]
		results = source.filter(func(k): return matches(k, hero))
		if hero >= 0:
			results.sort_custom(
				func(a, b):
					return (
						D.CARDS[a].race > D.CARDS[b].race
						if D.CARDS[a].race != D.CARDS[b].race
						else D.LIST.find(a) < D.LIST.find(b)
					)
			)
	return results


func dismiss():
	if has_focus():
		release_focus()
		if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
			DisplayServer.virtual_keyboard_hide()
	elif menu != "":
		menu = ""
	else:
		return false
	return true


func handle(id):
	if menu != "":
		menu = ""
		if id.begins_with("pick_rank"):
			rank = int(id.trim_prefix("pick_rank"))
		elif id.begins_with("pick_race"):
			race = int(id.trim_prefix("pick_race"))
		else:
			return true
	elif id in ["filter_rank", "filter_race"]:
		menu = id
		return true
	elif id.begins_with("cost_"):
		var value = int(id.trim_prefix("cost_"))
		if value in costs:
			costs.erase(value)
		else:
			costs.append(value)
	else:
		return false
	changed.emit()
	return true


func bar(h):
	var y = position.y - 1
	h.mid("费用", 341, y + 33, 64, 18, h.MUTED)
	for price in range(1, 7):
		var area = Rect2(407 + (price - 1) * 54, y, 49, 51)
		var sel = price in costs
		h.buttons["cost_" + str(price)] = area
		var c = area.get_center()
		if sel:
			h.draw_texture_rect(h.shadow_map, area.grow(13), false, Color("ffbf48c0"))
		h.emblem(c, 22., Color("c57818") if sel else Color("235a96" if area.has_point(h.mouse) else "133566"))
		h.legend_number(price, c, 23)
		if sel:
			h.draw_line(c + Vector2(-12, 24), c + Vector2(12, 24), h.GOLD, 3.)
	h.btn("filter_race", Rect2(748, y, 163, 51), race_label(race) + "  ▾", race != -2, true, 18)
	h.btn(
		"filter_rank",
		Rect2(922, y, 155, 51),
		("全部品质" if rank < 0 else D.RANKS[rank]) + "  ▾",
		rank >= 0,
		true,
		18
	)


func race_label(value):
	return "全部种族" if value == -2 else ("通用牌" if value == -1 else H.ALL[value].race)


func overlay(h, hero = -1):
	if menu == "":
		return
	var races = menu == "filter_race"
	var items = ([-2, -1, hero] if hero >= 0 else range(-2, 8)) if races else range(-1, 5)
	var height = 18 + 55 * ceili(items.size() / 2.)
	var y = position.y + 54
	h.box(Rect2(690, y, 390, height), h.INK, h.GOLD)
	for j in items.size():
		var v = items[j]
		var title = race_label(v) if races else ("全部品质" if v < 0 else D.RANKS[v])
		var id = ("pick_race" if races else "pick_rank") + str(v)
		h.btn(
			id,
			Rect2(701 + (j % 2) * 186, y + 10 + floori(j / 2.) * 55, 180, 49),
			title,
			v == (race if races else rank),
			true,
			19
		)
