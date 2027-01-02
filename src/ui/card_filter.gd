extends LineEdit

## Each collection owns its query, even when both share the same controls.
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
const Kit = preload("res://src/ui/command_theme.gd")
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
	position = Vector2(49, 100)
	size = Vector2(200, 55)
	placeholder_text = "牌名、类别或效果"
	max_length = 32
	clear_button_enabled = true
	Kit.input_style(self,font,19)
	text_changed.connect(search)
	text_submitted.connect(func(_value): release_focus())
	focus_entered.connect(func(): menu = "")
	if dictionary:
		position = Vector2(65, 151)
		size = Vector2(467, 56)
		placeholder_text = "搜索关键词、单位或效果"
		return
	for k in D.LIST:
		var d = D.CARDS[k]
		var extra = "陷阱" if k in [13, 14, 175] else ("炸弹" if k in [15, 16] else "")
		search_index[k] = " ".join(
			[
				d.n,
				D.PURPOSE[k],
				D.rule_text(k),
				D.mechanic(k).replace("**", ""),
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
	var words = D.normalize_term(query).replace("　", " ").strip_edges().split(" ", false)
	terms = PackedStringArray()
	for word in words:
		if not terms.is_empty() and terms[-1] in D.NUMBERED and (word.is_valid_int() or word.to_upper()=="X"):
			if word.is_valid_int():terms[-1] += " " + word
			continue
		for key in D.NUMBERED:
			if word.to_upper()==key+"X":
				word=key
				break
			if word.begins_with(key) and word.trim_prefix(key).is_valid_int():
				word = key + " " + word.trim_prefix(key)
				break
		terms.append(word)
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
		if " " in term:
			if ("**"+term+"**") not in D.normalize_term(d.desc):
				return false
		elif term in lookup_words:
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


func empty_state(h, area):
	Kit.label(h,"没有符合条件的卡牌",area.position.x,area.get_center().y+10,area.size.x,28,Kit.CREAM,true,true)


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
	var y = position.y
	h.mid("费用",251,y+35,46,18,h.MUTED)
	var pitch = minf(51.,392./D.MAX_COST)
	for price in range(1,D.MAX_COST+1):
		var area = Rect2(300+(price-1)*pitch,y,pitch-1,55)
		var sel = price in costs
		h.buttons["cost_"+str(price)] = area
		var c = area.get_center()
		if sel:
			Kit.field(h,area,true,false)
		h.cost_badge(price,c,minf(21.,pitch*.407),sel,area.has_point(h.mouse))
		if sel:
			Kit.tick(h,c+Vector2(11,18),6.)
	dropdown(h,"filter_race",698,y,race_label(race),race != -2)
	dropdown(h,"filter_unit",828,y,"单位类别" if tribe == "" else tribe,tribe != "")
	dropdown(h,"filter_rank",958,y,"稀有度" if rank < 0 else D.RANKS[rank],rank >= 0)


func dropdown(h,id,x,y,label,active):
	var r = Rect2(x,y,125,55)
	h.buttons[id] = r
	Kit.field(h,r,active or menu==id,r.has_point(h.mouse),h.pressing(id))
	Kit.label(h,label,x+5,y+35,92,19,Kit.TEAL if active else Kit.CREAM,true)
	var c = Vector2(x+106,y+28)
	var sign0 = -1 if menu == id else 1
	h.draw_polyline(PackedVector2Array([c+Vector2(-6,-3*sign0),c+Vector2(0,3*sign0),c+Vector2(6,-3*sign0)]),Kit.GOLD,2.,true)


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
	var height = 21 + 62*ceili(items.size()/2.)
	var y = position.y+60
	var x = 618 if races else 656
	h.buttons.clear()
	Kit.panel(h,Rect2(x,y,425,height))
	for j in items.size():
		var v = items[j]
		var title = "不限类别" if units and v == "" else str(v)
		if not units:
			title = race_label(v) if races else ("全部稀有度" if v < 0 else D.RANKS[v])
		var id = ("pick_unit_" if units else "pick_race" if races else "pick_rank") + str(v)
		var r = Rect2(x+13+(j%2)*203,y+12+floori(j/2.)*62,194,54)
		var active = v == (tribe if units else race if races else rank)
		Kit.tabs(h,id,r,title,active,20)
		if races and v >= 0:
			h.profession_crest(v,r.position+Vector2(12,10),30.)
