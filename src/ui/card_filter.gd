extends LineEdit

## Each collection owns its query, even when both share the same controls.
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
signal changed
var costs = []
var rank = -1
var race = -2
var tribe = ""
var menu = ""
var terms = PackedStringArray()
var search_index = {}
var lookup_words = D.search_words()
var cached_key = []
var results = []


func setup(font, dictionary = false):
	hide()
	position = Vector2(55, 133)
	size = Vector2(225, 50)
	placeholder_text = "牌名、类别或效果"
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
		placeholder_text = "搜索关键词、职业、单位或效果"
		return
	for k in D.LIST:
		var d = D.CARDS[k]
		var extra = "陷阱" if k in [13, 14] else ("炸弹" if k in [15, 16] else "")
		search_index[k] = " ".join(
			[
				d.n,
				D.PURPOSE[k],
				D.rule_text(k),
				d.trait,
				D.unit_type(k),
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
	tribe = ""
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
		or (tribe != "" and k not in D.TRIBES[tribe])
		or (rank >= 0 and d.rank != rank)
	):
		return false
	for term in terms:
		if term in lookup_words:
			if not D.describes(k, term):
				return false
		elif not search_index[k].contains(term):
			return false
	return true


func cards(category, hero = -1):
	var key = [category, hero, race, tribe, rank, costs.duplicate(), terms]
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
		elif id.begins_with("pick_unit_"):
			tribe = id.trim_prefix("pick_unit_")
		else:
			return true
	elif id in ["filter_rank", "filter_race", "filter_unit"]:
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
	h.mid("费用", 284, y + 33, 48, 18, h.MUTED)
	var pitch = mini(49, int(296 / D.MAX_COST))
	for price in range(1, D.MAX_COST + 1):
		var area = Rect2(336 + (price - 1) * pitch, y, pitch - 2, 51)
		var sel = price in costs
		h.buttons["cost_" + str(price)] = area
		var c = area.get_center()
		if sel:
			h.draw_texture_rect(h.shadow_map, area.grow(13), false, Color("ffbf48c0"))
		h.emblem(c, minf(22., pitch * .45), Color("c57818") if sel else Color("235a96" if area.has_point(h.mouse) else "133566"))
		h.legend_number(price, c, mini(23, int(pitch * .54)))
		if sel:
			h.draw_line(c + Vector2(-12, 24), c + Vector2(12, 24), h.GOLD, 3.)
	dropdown(h, "filter_race", 637, y, race_label(race), race != -2)
	dropdown(h, "filter_unit", 786, y, "单位类别" if tribe == "" else "单位·" + tribe, tribe != "")
	dropdown(h, "filter_rank", 935, y, "全部稀有度" if rank < 0 else D.RANKS[rank], rank >= 0)


func dropdown(h, id, x, y, label, active):
	h.btn(id, Rect2(x, y, 141, 51), label + "  ", active, true, 18)
	var c = Vector2(x + 116, y + 26)
	h.draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -3), c + Vector2(5, -3), c + Vector2(0, 3)]), h.GOLD)


func race_label(value):
	return "全部职业" if value == -2 else ("通用牌" if value == -1 else H.ALL[value].race)


func overlay(h, hero = -1):
	if menu == "":
		return
	var races = menu == "filter_race"
	var items = ([-2, -1, hero] if hero >= 0 else range(-2, 8)) if races else range(-1, 5)
	var units = menu == "filter_unit"
	if units:
		items = [""] + D.TRIBES.keys()
	var height = 18 + 55 * ceili(items.size() / 2.)
	var y = position.y + 54
	h.box(Rect2(690, y, 390, height), h.INK, h.GOLD)
	for j in items.size():
		var v = items[j]
		var title = "不限类别" if units and v == "" else str(v)
		if not units:
			title = race_label(v) if races else ("全部稀有度" if v < 0 else D.RANKS[v])
		var id = ("pick_unit_" if units else "pick_race" if races else "pick_rank") + str(v)
		h.btn(
			id,
			Rect2(701 + (j % 2) * 186, y + 10 + floori(j / 2.) * 55, 180, 49),
			title,
			v == (tribe if units else race if races else rank),
			true,
			19
		)
		if races and v >= 0:
			h.profession_crest(v, Vector2(712 + (j % 2) * 186, y + 17 + floori(j / 2.) * 55), 27.)
