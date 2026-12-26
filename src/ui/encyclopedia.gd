extends RefCounted
## The card browser keeps its own filters, selection and page while reading.
const D = preload("res://data/cards.gd")
const Metal = preload("res://src/ui/ornaments.gd")
enum { CARDS, TERMS, UNITS, BASICS }
const TABS = ["卡牌图鉴", "关键词词典", "单位类别", "新手入门"]
const PAGE_SIZE = 6
const GROUP_TIPS = {
	"基础能力": "常用的行动、站位和战斗能力。",
	"触发时机": "效果在什么时候生效，多久触发一次。",
	"状态效果": "单位或地格受到的影响，何时解除。",
	"职业机制": "各职业特有的选择、资源和战术。"
}
# Source is an aid to discovery, never a deck restriction.
const SOURCES = {
	"结阵": "人族", "圣盾": "人族", "超载": "矮人族", "护甲": "矮人族",
	"标记": "精灵族", "游射": "精灵族", "血契": "恶魔族", "汲取": "恶魔族",
	"狂怒": "兽人族", "残影": "灵狐族", "夹击": "灵狐族", "霜地": "龙裔族",
	"击退": "龙裔族", "余魂": "幽魂族", "怨咒": "幽魂族"
}
const EXAMPLES = {
	"遗志": "灰庭哨卫被消灭时，对四邻敌方士兵各造成 2 点伤害。",
	"调位": "山道信使先选相邻己方士兵，再选该士兵能免费走到的空格。",
	"献祭": "深井刑官献祭灰庭哨卫时，先结算哨卫的遗志。",
	"入场": "岩钉工兵只在部署时修复建筑，走到建筑旁不会再次修复。",
	"主动移动时": "千面剑客自己走开会留下残影，被敌人推开则不会。",
	"攻击时": "雷鸣锤在这次攻击中就会给目标施加迟缓。",
	"攻击后": "用流光双刃攻击两次，可以给英雄恢复两次生命。",
	"击败后": "破阵令只在直接攻击的目标倒下后提供移动机会。",
	"受伤前": "相邻友军将受 2 点伤害，归魂灯可用余魂全部挡下。",
	"受伤后": "圣盾挡下全部伤害时，血斧斗士不会获得狂怒。",
	"被消灭时": "己方士兵被消灭时，附近的守墓人可以收集余魂。",
	"行动时": "行军旗台旁的人类先移动再攻击，只有移动时获得护甲。",
	"己方回合结束时": "留 2 点能量，护巢龙崽和鸣雷翼龙能各触发一次。",
	"己方回合开始时": "刚造好的金矿要等到下个己方回合才提供能量。",
	"瞬移": "闪现可以越过石墙，英雄的行动点不变。",
	"击退": "目标背后已有单位时，龙翼风暴只能造成伤害。",
	"永久": "林地长弓可以一直用，换上长剑后就会被替换。",
	"冲锋": "疾风骑士刚上场就能攻击射程内的敌方英雄。",
	"连攻": "拿着双刃，若只剩 1 点行动点，就只能再打一次。",
	"斜走": "往右上角斜走一格，只花 1 点行动点。",
	"飞行": "狮鹫能飞过石墙，但不能停在墙上。",
	"溅射": "爆裂弹打主目标 3 点，四邻敌人各受 1 点。",
	"陷阱": "敌人踩中捕兽夹后，这一格就安全了。",
	"迟缓": "原有 3 点行动点，受迟缓 2 影响，下回合只剩 1 点。",
	"结阵": "执旗卫身边只有友方建筑时，无法结阵。",
	"圣盾": "受到 5 点伤害，圣盾挡下全部 5 点，护甲和生命都保留。",
	"护甲": "护甲 2 先挡 1 点，还剩 1 点。再受 3 点伤害时掉 2 点生命。",
	"超载": "城垛重弩在蒸汽工坊旁超载一击后，仍可普通射击一次。",
	"标记": "弓箭手原本造成 2 点伤害，命中标记目标时造成 4 点。",
	"游射": "林间斥候射击后可退后 1 格，给友军让路。",
	"血契": "英雄只剩 2 点生命时，无法选择血契 2。",
	"汲取": "有汲取 2 时，若目标只掉 1 点生命，英雄也只回 1 点。",
	"狂怒": "先获得狂怒 1，再获得狂怒 2，下一击伤害 +2。",
	"残影": "回影步可以当回合返回，月镜台要等到下个己方回合。",
	"夹击": "从左侧贴身攻击，右侧有友军或可用的残影即可夹击。",
	"霜地": "地面敌人被推上霜地，下回合少 1 点行动点。",
	"余魂": "归魂灯有了余魂，就能为相邻友军挡下最多 3 点伤害。",
	"怨咒": "怨咒 2 让目标下次攻击后受到 2 点伤害，可被圣盾或护甲抵挡。"
}
# Topic, illustration, question, two rules and a worked example.
const LESSONS = [
	["如何获胜", 4, "先击败敌方英雄", "你指挥蓝方。把红方英雄的生命降到 0 就能赢。击败所有士兵也不能直接取胜。",
	"友军指己方英雄和士兵。建筑另算。卡面说的四邻，是一格的上、下、左、右。",
	"把盾兵放在狭窄的路口，挡住敌方地面单位，给英雄留出进攻路线。"],
	["起手与换牌", 6, "第一回合能出什么牌？", "先手抽 3 张，后手抽 4 张。点选想换掉的牌，再确认。后手在换牌后还会获得一张幸运水晶。",
	"优先留下前几回合能用的牌。花费看卡面左上角，点选目标前可以先查看效果。",
	"手里全是高费牌时，先换掉几张，争取尽早部署士兵。"],
	["能量与技能", 27, "蓝色能量用来出牌", "自己的第 1 回合有 1 点能量，之后每回合比上回合多 1 点，最多 10 点。剩余能量不会带到下回合。",
	"英雄技能消耗 2 点能量，不花行动点。用过后要间隔一个己方回合才能再用。",
	"有 2 点能量时打出幸运水晶，本回合就能打出一张 3 费牌。"],
	["部署与入场", 9, "士兵可以放在哪里？", "在英雄 2 格内选一处无陷阱的空格。兵营四邻也能部署士兵，但不会扩大建造范围。",
	"从手牌部署时触发入场效果。新士兵通常下个己方回合才能行动，冲锋可以让它立刻行动。",
	"兵营离英雄很远时，仍能在兵营旁的空格部署士兵。"],
	["移动与行动点", 7, "金色行动点用来移动和攻击", "每个角色有自己的行动点。走 1 格花 1 点，攻击一次也花 1 点。己方回合开始时重新获得行动点。",
	"先选角色，再点亮起的格子。地面单位要绕开障碍和其他单位，飞行单位能越过它们。",
	"剩 2 点行动点时，先走 1 格还能攻击。走完 2 格就没有行动点攻击了。"],
	["攻击与武器", 2, "一次攻击要满足哪些条件？", "选中己方角色，点射程内的敌人即可攻击。距离不够时，若行动点足够，角色会先走到能攻击的位置。",
	"通常每回合只能攻击一次。给英雄换装武器会替换旧武器。耐久用完，武器就会损坏。",
	"装备双刃后，英雄每回合最多攻击两次。要打满两次，至少要留 2 点行动点。"],
	["抽牌与疲劳", 21, "抽不到牌会怎样？", "从自己的第 2 回合起，每回合开始时抽 1 张。手牌上限为 8 张，手牌已满时抽到的牌会被丢弃。",
	"牌库空了还要抽牌，英雄就会受到疲劳伤害。第一次失去 1 点生命，以后每次增加 1 点。",
	"连续三次从空牌库抽牌，分别失去 1、2、3 点生命，共失去 6 点。"],
	["查牌与操作", 71, "先看清效果，再选目标", "电脑上把鼠标移到牌上，手机上长按卡牌，就能查看详情。稍等片刻，旁边会显示关键词解释。",
	"对战中从设置进入卡牌图鉴，打开关键词词典查规则。返回后仍在对战设置，继续战斗即可回到棋盘。",
	"使用回影步时，先选友军，再选落点。要回去时，点「返回残影」。"],
	["职业徽记", 50, "怎样分辨职业牌和通用牌？"]
]
var page = CARDS
var lesson = 0
var group = "基础能力"
var term = "永久"
const UNITS_PER_PAGE = 8
var unit_start = 0
var tribe = "人类"
var from_search = false
var detail = -1
var offset = 0
var search = preload("res://src/ui/card_filter.gd").new()
var matches = []
var related = {}
var word_groups = {}


func setup(h):
	h.add_child(search)
	search.setup(h.bold, true)
	search.changed.connect(filter_terms)
	for section in D.TERM_GROUPS:
		for word in D.TERM_GROUPS[section]:
			word_groups[word] = section
	for word in D.search_words():
		related[word] = D.LIST.filter(func(k): return D.describes(k, word))
	filter_terms()


func meaning(word):
	return D.KEYWORDS.get(word, D.TIMINGS.get(word, D.ACTIONS.get(word, "")))


func unit_lookup():
	var query = search.text.strip_edges()
	if query == "幻魂":
		return D.PHANTOM_TYPE
	return query if query in D.TRIBES else ""


func filter_terms():
	matches.clear()
	var query = search.text.strip_edges()
	var lookup = D.ALIASES.get(query, query)
	for word in D.NUMBERED:
		if query.begins_with(word):
			var amount = query.trim_prefix(word).strip_edges()
			if amount.is_valid_int() or amount.to_upper() == "X":
				lookup = word
				break
	for word in word_groups:
		if lookup.is_empty() or lookup in word or lookup in SOURCES.get(word, ""):
			matches.append(word)
	if matches.is_empty() and unit_lookup() == "":
		for word in word_groups:
			if lookup in meaning(word):
				matches.append(word)
	term = matches[0] if not matches.is_empty() else ""
	group = word_groups.get(term, "基础能力")
	detail = -1
	offset = 0


func examples():
	var query = search.text.strip_edges()
	var cards = related.get(query if D.ALIASES.get(query) == term else term, [])
	if term in D.NUMBERED and query.begins_with(term):
		var value = query.trim_prefix(term).strip_edges()
		if value.is_valid_int():
			return cards.filter(func(k): return ("**%s %s**" % [term,value]) in D.CARDS[k].desc)
	return cards


func visible_examples():
	return examples().slice(offset, offset + PAGE_SIZE)


# Return true only when the caller should close the entire overlay.
func back():
	if detail >= 0:
		detail = -1
		return false
	if from_search:
		page = TERMS
		from_search = false
		return false
	page = CARDS
	return true


func select(id):
	if id.begins_with("tab_book_"):
		page = int(id.trim_prefix("tab_book_"))
		from_search = false
		detail = -1
	elif id.begins_with("section_"):
		group = id.trim_prefix("section_")
		term = matches.filter(func(w): return word_groups[w] == group).front()
		offset = 0
		detail = -1
	elif id.begins_with("word_"):
		term = id.trim_prefix("word_")
		group = word_groups[term]
		offset = 0
		detail = -1
	elif id == "next_examples" and offset + PAGE_SIZE < examples().size():
		offset += PAGE_SIZE
	elif id == "prev_examples" and offset > 0:
		offset -= PAGE_SIZE
	elif id == "next_units" and unit_start + UNITS_PER_PAGE < unit_list().size():
		unit_start += UNITS_PER_PAGE
	elif id == "prev_units" and unit_start >= UNITS_PER_PAGE:
		unit_start -= UNITS_PER_PAGE
	elif id == "lookup_unit":
		unit_start = 0
		tribe = unit_lookup()
		from_search = true
		page = UNITS
		detail = -1
	elif id.begins_with("tribe_"):
		unit_start = 0
		tribe = id.trim_prefix("tribe_")
		detail = -1
	elif id.begins_with("example_"):
		detail = int(id.trim_prefix("example_"))
	elif id.begins_with("lesson_"):
		lesson = int(id.trim_prefix("lesson_"))
	elif id == "to_term":
		detail = -1
	elif id == "clear_terms":
		search.reset()
	else:
		return false
	return true


func draw(h):
	h.playmat()
	h.txt("游 戏 百 科", 56, 76, 37, h.GOLD)
	for i in TABS.size():
		h.btn("tab_book_" + str(i), Rect2(334 + 244 * i, 32, 225, 59), TABS[i], page == i, true, 25)
	var label = "返回   Esc"
	if detail >= 0:
		label = "返回类别" if page == UNITS else "返回词条"
	elif from_search:
		label = "返回搜索"
	h.btn("back", Rect2(1376, 32, 172, 59), label, false, true, 21)
	match page:
		CARDS:
			h.gallery()
			h.gallery_filter.overlay(h)
		TERMS:
			dictionary(h)
		UNITS:
			units(h)
		BASICS:
			guide(h)


func index_button(h, id, rect, label, selected):
	var hot = rect.has_point(h.mouse)
	h.buttons[id] = rect
	Metal.cut(h, rect, 8, h.GOLD if selected or hot else Color("846548"))
	Metal.cut(h, rect.grow(-2), 7, Color("17636c") if selected else Color("29434e") if hot else Color("222c3a"))
	h.mid(label, rect.position.x, rect.get_center().y + 8, rect.size.x, 19 if label.length() > 6 else 23, h.CREAM)
	if selected:
		h.jewel(Vector2(rect.position.x + 15, rect.get_center().y), 6, h.GOLD)


func dictionary(h):
	h.box(Rect2(43, 119, 614, 740), h.INK)
	h.box(Rect2(677, 119, 878, 740), h.INK)
	h.btn("clear_terms", Rect2(545, 151, 89, 56), "清空", false, not search.text.is_empty(), 19)
	var groups = D.TERM_GROUPS.keys()
	for i in groups.size():
		var section = groups[i]
		var enabled = matches.any(func(w): return word_groups[w] == section)
		var area = Rect2(65 + i % 2 * 290, 230 + int(i / 2) * 68, 278, 57)
		h.btn("section_" + section, area, section, group == section and enabled, enabled, 23)
	if unit_lookup() != "" and not term.is_empty():
		h.btn("lookup_unit", Rect2(65, 772, 568, 62), "查看单位类别  ·  " + unit_lookup(), true, true, 22)
	if term.is_empty():
		if unit_lookup() != "":
			h.mid("单位类别  ·  " + unit_lookup(), 677, 374, 878, 38, h.GOLD)
			h.mid("在单位类别中查看成员和相关卡牌。", 677, 447, 878, 24, h.CREAM)
			h.btn("lookup_unit", Rect2(933, 505, 366, 68), "查看" + unit_lookup() + "  ›", true, true, 24)
		else:
			h.mid("没找到词条", 677, 423, 878, 34, h.GOLD)
			h.mid("换个词，或清空搜索查看全部词条", 677, 482, 878, 24, h.MUTED)
		return
	h.txt(GROUP_TIPS[group], 71, 401, 21, h.MUTED)
	Metal.trim_line(h, 425, 69, 562, h.EDGE)
	var words = matches.filter(func(w): return word_groups[w] == group)
	for i in words.size():
		var word = words[i]
		var rect = Rect2(65 + (i % 3) * 193, 452 + int(i / 3) * 65, 182, 56)
		index_button(h, "word_" + word, rect, word, word == term)
	if detail >= 0:
		card_detail(h)
		return
	h.txt(term + (" X" if term in D.NUMBERED else ""), 722, 204, 42, h.GOLD)
	var label = group
	if group == "状态效果":
		label += " · 地格" if term in ["陷阱", "霜地"] else " · 单位"
	if term in SOURCES:
		label += "  /  " + SOURCES[term]
	h.txt(label, 1509 - h.bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x, 201, 21, h.MUTED)
	Metal.trim_line(h, 236, 719, 790, h.EDGE)
	h.paragraph(meaning(term), 722, 285, 785, 28, h.CREAM)
	h.txt(EXAMPLES[term], 722, 391, 22, h.BLUE)
	var total = examples().size()
	h.txt("相关卡牌  ·  %d" % total, 722, 451, 25, h.GOLD)
	if total > PAGE_SIZE:
		h.btn("prev_examples", Rect2(1240, 413, 74, 52), "‹", false, offset > 0, 27)
		h.mid("%d / %d" % [int(offset / PAGE_SIZE) + 1, ceili(float(total) / PAGE_SIZE)], 1314, 447, 123, 21)
		h.btn("next_examples", Rect2(1437, 413, 74, 52), "›", false, offset + PAGE_SIZE < total, 27)
	else:
		h.txt("点选看详情", 1384, 451, 20, h.MUTED)
	var cards = visible_examples()
	for i in cards.size():
		var k = cards[i]
		var hint = D.type_line(k)
		if k >= 89:
			hint = D.PURPOSE[k]
		elif term == "残影":
			hint = D.RETURN_CARDS.get(k, "只留下残影")
		elif term == "己方回合结束时":
			hint = "召唤的幻魂到期消散"
		elif term == "被消灭时":
			hint = "检查士兵阵亡" if k == 88 else "收集阵亡士兵的余魂"
		card_row(h, k, Vector2(719 + i % 2 * 406, 482 + int(i / 2) * 117), hint)


func card_row(h, k, pos, hint):
	var r = Rect2(pos, Vector2(389, 103))
	h.buttons["example_" + str(k)] = r
	var hot = r.has_point(h.mouse)
	Metal.cut(h, r, 9, h.GOLD if hot else h.EDGE.darkened(.35))
	Metal.cut(h, r.grow(-2), 8, Color("254750") if hot else Color("182231"))
	h.source_art(k, Rect2(pos + Vector2(6, 6), Vector2(82, 91)), 1.)
	h.txt(D.CARDS[k].n, pos.x + 109, pos.y + 44, 24, h.CREAM)
	h.txt(hint, pos.x + 109, pos.y + 78, 19, h.BLUE)
	if D.crest(k) >= 0:
		h.profession_crest(D.crest(k), pos + Vector2(337, 12), 32)
	h.jewel(r.end - Vector2(25, 26), 5, h.GOLD if hot else h.EDGE)


func unit_list():
	return D.TRIBES[tribe] + D.UNIT_LINKS.get(tribe, [])


func visible_units():
	return unit_list().slice(unit_start, unit_start + UNITS_PER_PAGE)


func units(h):
	h.box(Rect2(43, 119, 614, 740), h.INK)
	h.box(Rect2(677, 119, 878, 740), h.INK)
	h.txt("选择单位类别", 78, 186, 30, h.GOLD)
	h.txt("士兵与召唤物", 480, 184, 21, h.MUTED)
	Metal.trim_line(h, 217, 75, 545, h.EDGE)
	var names = D.TRIBES.keys()
	for i in names.size():
		var name = names[i]
		var r = Rect2(69 + i % 2 * 289, 244 + int(i / 2) * 97, 272, 84)
		index_button(h, "tribe_" + name, r, name, name == tribe)
		h.source_art(D.TRIBES[name][0], Rect2(r.position + Vector2(25, 10), Vector2(59, 64)), 1.)
		var count = D.TRIBES[name].size() + int(name == D.PHANTOM_TYPE)
		h.txt("%d 种" % count, r.position.x + 205, r.position.y + 49, 18, h.MUTED)
	h.txt("类别看单位本身，职业看卡牌右上角的徽记。", 75, 782, 21, h.CREAM)
	h.txt("例如投石车和赤铜机甲都属于机械。", 75, 819, 20, h.MUTED)
	if detail >= 0:
		card_detail(h)
		return
	var troops = D.TRIBES[tribe]
	var links = D.UNIT_LINKS.get(tribe, [])
	var total = troops.size() + links.size()
	h.txt(tribe, 722, 202, 42, h.GOLD)
	var count_text = "士兵 %d 种" % troops.size()
	if not links.is_empty():
		count_text += "   ·   联动卡 %d 张" % links.size()
	h.txt(count_text, 869, 197, 21, h.MUTED)
	if total > UNITS_PER_PAGE:
		h.btn("prev_units", Rect2(1240, 156, 74, 52), "‹", false, unit_start > 0, 27)
		h.mid("%d / %d" % [int(unit_start / UNITS_PER_PAGE) + 1, ceili(float(total) / UNITS_PER_PAGE)], 1314, 191, 123, 21)
		h.btn("next_units", Rect2(1437, 156, 74, 52), "›", false, unit_start + UNITS_PER_PAGE < total, 27)
	Metal.trim_line(h, 234, 719, 790, h.EDGE)
	var cards = visible_units()
	for i in cards.size():
		var k = cards[i]
		var hint = ("士兵" if k in troops else "联动卡") + "  ·  " + D.PURPOSE[k]
		card_row(h, k, Vector2(719 + i % 2 * 406, 258 + int(i / 2) * 118), hint)
	Metal.trim_line(h, 743, 719, 790, h.EDGE)
	if tribe == D.PHANTOM_TYPE:
		h.txt("幻魂  ·  召唤物", 721, 789, 22, h.GOLD)
		h.paragraph(D.PHANTOM_RULE.replace("**", ""), 920, 786, 583, 19, h.CREAM, 5)
	else:
		h.txt("点选查看详情。只有士兵和召唤物拥有单位类别。", 722, 796, 21, h.MUTED)


func card_detail(h):
	var d = D.CARDS[detail]
	var origin = tribe if page == UNITS else term
	h.txt(origin + "   /   " + d.n, 725, 204, 32, h.GOLD)
	Metal.trim_line(h, 237, 719, 790, h.EDGE)
	h.full_card(detail, Rect2(730, 263, 258, 365), true, 1., true)
	h.txt(D.type_line(detail), 1030, 302, 23, h.GOLD)
	h.rules.draw(h, d.desc, Rect2(1030, 337, 466, 207), 25)
	h.btn("to_term", Rect2(1030, 558, 339, 62), "返回「%s」" % origin, false, true, 21)
	if h.rules.ready(["dictionary", detail], h.m.tick):
		var y = 655
		for word in D.CARD_KEYWORDS.get(detail, []):
			h.rules.draw(h, "**%s**　%s" % [D.note_label(detail, word), meaning(word)], Rect2(727, y, 774, 84), 21)
			y += 89


func guide(h):
	h.box(Rect2(43, 119, 364, 740), h.INK)
	h.box(Rect2(425, 119, 1130, 740), h.INK)
	for i in LESSONS.size():
		index_button(h, "lesson_" + str(i), Rect2(68, 148 + i * 77, 314, 65), LESSONS[i][0], i == lesson)
	var item = LESSONS[lesson]
	h.txt(item[2], 480, 215, 37, h.GOLD)
	Metal.trim_line(h, 253, 478, 1018, h.EDGE)
	h.full_card(item[1], Rect2(1196, 301, 289, 410), true, 1., true)
	h.mid(D.CARDS[item[1]].n, 1196, 758, 289, 25, h.GOLD)
	if item[0] == "职业徽记":
		h.paragraph("牌面右上角有盾徽的是职业牌。通用牌没有盾徽。卡框颜色和顶部宝石表示稀有度。", 485, 319, 660, 25, h.CREAM)
		for race in h.H.ALL.size():
			var p = Vector2(483 + (race % 4) * 166, 420 + int(race / 4) * 96)
			h.profession_crest(race, p, 49)
			h.txt(h.H.ALL[race].race, p.x + 60, p.y + 38, 22, h.CREAM)
		Metal.trim_line(h, 622, 482, 665, h.EDGE)
		h.paragraph("赤铜机甲右上角是矮人的战锤。它是机械，投石车也是机械，但投石车能放进任何职业的牌组。", 485, 683, 660, 24, h.MUTED)
		return
	h.paragraph(item[3], 485, 322, 660, 26, h.CREAM)
	h.paragraph(item[4], 485, 480, 660, 26, h.CREAM)
	Metal.trim_line(h, 618, 482, 665, h.EDGE)
	h.txt("试一试", 485, 673, 25, h.GOLD)
	h.paragraph(item[5], 485, 723, 660, 24, h.MUTED)
