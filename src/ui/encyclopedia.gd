extends RefCounted
## The card browser keeps its own filters, selection and page while reading.
const D = preload("res://data/cards.gd")
const Metal = preload("res://src/ui/ornaments.gd")
enum { CARDS, TERMS, BASICS }
const TABS = ["卡牌图鉴", "关键词词典", "新手入门"]
const SECTIONS = {
	"常用能力": ["永久", "冲锋", "连攻", "斜走", "飞行", "溅射", "陷阱", "迟缓", "结阵"],
	"职业机制": ["圣盾", "超载", "标记", "游射", "血契", "汲取", "狂怒", "残影", "夹击", "霜地", "余魂", "怨咒"],
	"规则与类别": ["入场", "机械", "瞬移", "击退", "突破", "幻魂"]
}
const EXAMPLES = {
	"永久": "林地长弓可以一直用，换上长剑后就会被替换。",
	"冲锋": "疾风骑士刚上场就能攻击射程内的敌方英雄。",
	"连攻": "拿着双刃，若只剩 1 点行动点，就只能再打一次。",
	"斜走": "往右上角斜走一格，只花 1 点行动点。",
	"飞行": "狮鹫能飞过石墙，但不能停在墙上。",
	"溅射": "爆裂弹打主目标 3 点，四邻敌人各受 1 点。",
	"陷阱": "敌人踩中捕兽夹后，这一格就安全了。",
	"迟缓": "原有 3 点行动点，受迟缓 2 影响，下回合只剩 1 点。",
	"结阵": "执旗卫身边只有友方建筑时，无法结阵。",
	"圣盾": "受到 5 点伤害，圣盾挡下 2 点，实际失去 3 点生命。",
	"超载": "拆塔只差 2 点伤害时，可以选择超载。",
	"标记": "弓箭手原本造成 2 点伤害，命中标记目标时造成 4 点。",
	"游射": "林间斥候射击后可退后 1 格，给友军让路。",
	"血契": "英雄只剩 2 点生命时，无法选择血契 2。",
	"汲取": "有汲取 2 时，若目标只掉 1 点生命，英雄也只回 1 点。",
	"狂怒": "先获得狂怒 1，再获得狂怒 2，下一击伤害 +2。",
	"残影": "回影步可以当回合返回，月镜台要等到下个己方回合。",
	"夹击": "从左侧贴身攻击，右侧有友军或可用的残影即可夹击。",
	"霜地": "地面敌人被推上霜地，下回合少 1 点行动点。",
	"余魂": "归魂灯有了余魂，就能为相邻友军挡下最多 3 点伤害。",
	"怨咒": "敌人若一直没有攻击，怨咒到期后就会消失。"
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
	"使用回影步时，先选友军，再选落点。要回去时，点「返回残影」。"]
]
var page = CARDS
var lesson = 0
var term = "永久"
var detail = -1
var search = preload("res://src/ui/card_filter.gd").new()
var matches = []
var related = {}


func setup(h):
	h.add_child(search)
	search.setup(h.bold, true)
	search.changed.connect(filter_terms)
	for word in D.KEYWORDS.keys() + D.REFERENCE.keys() + D.SHADOW_ALIASES:
		related[word] = D.LIST.filter(func(k): return D.describes(k, word))
	filter_terms()


func meaning(word):
	return D.KEYWORDS.get(word, D.REFERENCE.get(word, ""))


func filter_terms():
	matches.clear()
	var query = search.text.strip_edges()
	for word in D.KEYWORDS.keys() + D.REFERENCE.keys():
		var names = word + (" 留影 回影" if word == "残影" else "")
		if query.is_empty() or query in names:
			matches.append(word)
	if matches.is_empty() and query != "":
		for word in D.KEYWORDS.keys() + D.REFERENCE.keys():
			if query in meaning(word):
				matches.append(word)
	term = matches[0] if not matches.is_empty() else ""
	detail = -1


func examples():
	var query = search.text.strip_edges()
	return related.get(query if term == "残影" and query in D.SHADOW_ALIASES else term, [])


func back():
	if detail >= 0:
		detail = -1
		return
	page = CARDS


func select(id):
	if id.begins_with("tab_book_"):
		page = int(id.trim_prefix("tab_book_"))
		detail = -1
	elif id.begins_with("word_"):
		term = id.trim_prefix("word_")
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
		h.btn("tab_book_" + str(i), Rect2(426 + 252 * i, 32, 232, 59), TABS[i], page == i, true, 25)
	h.btn("back", Rect2(1376, 32, 172, 59), "返回词条" if detail >= 0 else "返回   Esc", false, true, 21)
	if page == CARDS:
		h.gallery()
		h.gallery_filter.overlay(h)
	elif page == TERMS:
		dictionary(h)
	else:
		guide(h)


func index_button(h, id, rect, label, selected):
	var hot = rect.has_point(h.mouse)
	h.buttons[id] = rect
	Metal.cut(h, rect, 8, h.GOLD if selected or hot else Color("846548"))
	Metal.cut(h, rect.grow(-2), 7, Color("17636c") if selected else Color("29434e") if hot else Color("222c3a"))
	h.mid(label, rect.position.x, rect.get_center().y + 8, rect.size.x, 23, h.CREAM)
	if selected:
		h.jewel(Vector2(rect.position.x + 15, rect.get_center().y), 6, h.GOLD)


func dictionary(h):
	h.box(Rect2(43, 119, 614, 740), h.INK)
	h.box(Rect2(677, 119, 878, 740), h.INK)
	h.btn("clear_terms", Rect2(545, 151, 89, 56), "清空", false, not search.text.is_empty(), 19)
	var y = 214
	for section in SECTIONS:
		var words = SECTIONS[section].filter(func(word): return word in matches)
		if words.is_empty():
			continue
		h.txt(section, 67, y + 25, 19, h.GOLD)
		Metal.trim_line(h, y + 18, 180, 449, h.EDGE)
		y += 35
		for i in words.size():
			var word = words[i]
			var rect = Rect2(65 + (i % 3) * 193, y + int(i / 3) * 58, 182, 50)
			index_button(h, "word_" + word, rect, word, word == term)
		y += ceili(words.size() / 3.) * 58
	if term.is_empty():
		h.mid("没找到词条", 677, 423, 878, 34, h.GOLD)
		h.mid("换个词，或清空搜索查看全部词条", 677, 482, 878, 24, h.MUTED)
		return
	if detail >= 0:
		card_detail(h)
		return
	h.txt(term, 722, 207, 48, h.GOLD)
	h.txt("机制" if term in D.KEYWORDS else "规则与类别", 856, 203, 22, h.MUTED)
	Metal.trim_line(h, 236, 719, 790, h.EDGE)
	h.paragraph(meaning(term), 722, 285, 785, 28, h.CREAM)
	if term in EXAMPLES:
		h.txt(EXAMPLES[term], 722, 393, 22, h.BLUE)
	var cards = examples()
	h.txt("相关卡牌  ·  %d" % cards.size(), 722, 454, 25, h.GOLD)
	h.txt("点选看详情", 1384, 453, 20, h.MUTED)
	for i in cards.size():
		var k = cards[i]
		var r = Rect2(719 + i % 2 * 406, 482 + int(i / 2) * 117, 389, 103)
		h.buttons["example_" + str(k)] = r
		var hot = r.has_point(h.mouse)
		Metal.cut(h, r, 9, h.GOLD if hot else h.EDGE.darkened(.35))
		Metal.cut(h, r.grow(-2), 8, Color("254750") if hot else Color("182231"))
		h.source_art(k, Rect2(r.position + Vector2(6, 6), Vector2(82, 91)), 1.)
		h.txt(D.CARDS[k].n, r.position.x + 109, r.position.y + 44, 24, h.CREAM)
		var hint = D.type_line(k)
		if term == "残影":
			hint = D.RETURN_CARDS.get(k, "只留下残影")
		h.txt(hint, r.position.x + 109, r.position.y + 78, 19, h.BLUE)
		h.jewel(r.end - Vector2(22, 51), 6, h.GOLD if hot else h.EDGE)


func card_detail(h):
	var d = D.CARDS[detail]
	h.txt(term + "   /   " + d.n, 725, 204, 32, h.GOLD)
	Metal.trim_line(h, 237, 719, 790, h.EDGE)
	h.full_card(detail, Rect2(730, 263, 258, 365), true, 1., true)
	h.txt(D.type_line(detail), 1030, 302, 23, h.GOLD)
	h.rules.draw(h, d.desc, Rect2(1030, 337, 466, 207), 25)
	h.btn("to_term", Rect2(1030, 558, 265, 62), "返回「%s」" % term, false, true, 21)
	if h.rules.ready(["dictionary", detail], h.m.tick):
		var y = 655
		for word in D.CARD_KEYWORDS.get(detail, []):
			h.rules.draw(h, "**%s**　%s" % [word, meaning(word)], Rect2(727, y, 774, 84), 21)
			y += 89


func guide(h):
	h.box(Rect2(43, 119, 364, 740), h.INK)
	h.box(Rect2(425, 119, 1130, 740), h.INK)
	for i in LESSONS.size():
		index_button(h, "lesson_" + str(i), Rect2(68, 148 + i * 87, 314, 74), LESSONS[i][0], i == lesson)
	var item = LESSONS[lesson]
	h.txt(item[2], 480, 215, 37, h.GOLD)
	Metal.trim_line(h, 253, 478, 1018, h.EDGE)
	h.full_card(item[1], Rect2(1196, 301, 289, 410), true, 1., true)
	h.mid(D.CARDS[item[1]].n, 1196, 758, 289, 25, h.GOLD)
	h.paragraph(item[3], 485, 322, 660, 26, h.CREAM)
	h.paragraph(item[4], 485, 480, 660, 26, h.CREAM)
	Metal.trim_line(h, 618, 482, 665, h.EDGE)
	h.txt("试一试", 485, 673, 25, h.GOLD)
	h.paragraph(item[5], 485, 723, 660, 24, h.MUTED)
