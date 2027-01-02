extends RefCounted
## The card browser keeps its own filters, selection and page while reading.
const D = preload("res://data/cards.gd")
const Kit = preload("res://src/ui/command_theme.gd")
const Metal = preload("res://src/ui/ornaments.gd")
const F = preload("res://data/festival.gd")
enum { CARDS, TERMS, UNITS, BASICS, WORLD, TREASURES, HOME }
var reader = preload("res://src/ui/chronicle_reader.gd").new()
var from_battle = false
const TABS = ["卡牌图鉴", "关键词词典", "单位类别", "新手入门", "八方盟约", "方境大典图鉴"]
var atlas = preload("res://src/ui/book_atlas.gd").new()
var festival=preload("res://src/ui/festival_atlas.gd").new()
var treasure_groups = []
var treasure_filter = 0
var treasure_index = 0
const PAGE_SIZE = 6
const EXAMPLES = {
	"攻击": "英雄用武器击中敌人算攻击，用法术造成伤害不算。",
	"同一次行动": "如果先移动再攻击，两个动作之间不能结束行动。",
	"步行": "沿路走两格算步行，直接瞬移两格不算。",
	"移动": "瞬移 2 格算移动，但不算步行。",
	"部署": "从手牌打出一名士兵算部署，召唤幻魂不算。",
	"回影": "友军站上残影后，须先让出原格才能回影。",
	"远袭": "与己方英雄横向相隔 2 格、纵向相隔 1 格，恰好满足远袭。",
	"攻城": "攻城 5 对建筑多造成 5 点伤害，对士兵没有加成。",
	"坚守": "坚守 1 面对 3 点伤害，护甲先挡下 1 点，最终只失去 1 点生命。",
	"追猎": "目标只损失了护甲，生命仍满，无法触发追猎。",
	"接应": "英雄攻击一次再施放法术，仍差一次攻击才能接应。",
	"背水": "背水 2 在剩 2 点生命时生效，恢复到 3 点就失效。",
	"四邻": "在棋子右侧一格属于四邻，右上角一格不算。",
	"治疗": "石墙只损失了 2 点生命值，「治疗 3」也只会恢复 2 点。",
	"消耗护甲": "只有 1 点护甲时，不能发动需要消耗 2 点护甲的效果。",
	"击败": "溅射消灭了旁边的士兵，并不算击败主目标。",
	"阵亡": "己方士兵阵亡后，附近的收集者有机会获得余魂。",
	"能量": "剩 2 点能量时，可以打出两张费用为 1 的牌。",
	"士兵": "士兵可以替英雄守旗，建筑不能守旗。",
	"建筑": "建筑能挡路，但不能帮四邻的士兵结阵。",
	"野兽": "选择一名己方士兵时，也可以选择己方野兽。",
	"恶魔": "要献祭一名己方恶魔时，不能用其他类别的士兵代替。",
	"幽魂": "幽魂是士兵的类别，余魂是可被收集的资源。",
	"幻魂": "幻魂到期消散时，不触发阵亡效果。",
	"余能": "结束行动时还剩 2 点能量，两张带「余能 2」的同名牌都能触发。",
	"代价": "选择宝物前，留意收益下方的红字。",
	"长期代价": "有两项长期代价，净化其中一项后还剩一项。",
	"净化": "在营地选择需要去除的代价。",
	"附魔": "同名卡牌可以有不同的附魔，点开卡牌查看效果。",
	"调位": "行动点已用完的士兵仍可被调位。",
	"献祭": "献祭一名友军后，它所在的格子会空出来。",
	"入场": "已经上场的士兵再次移动，不会重复触发入场效果。",
	"主动移动时": "自行走开会触发，被敌人推开不会触发。",
	"攻击时": "若攻击时伤害 +1，本次攻击就能获得加成。",
	"攻击后": "击败目标也能触发攻击后的恢复效果。",
	"击败后": "若只击败溅射范围内的敌人，击败后效果不会触发。",
	"受伤前": "即将失去 2 点生命时，若抵消 1 点，就只失去 1 点。",
	"受伤后": "圣盾挡下全部伤害时，不会触发受伤后的效果。",
	"被消灭时": "只剩 1 点生命的士兵受到 3 点伤害，仍会触发。",
	"首次行动时": "先步行再攻击，只有步行算首次行动。",
	"己方回合结束时": "结束行动时，保留的能量可触发余能。",
	"己方回合开始时": "刚部署的建筑要等到下次己方行动开始才会触发。",
	"瞬移": "可以越过障碍，但不能落在陷阱上。",
	"击退": "从左侧击退目标，目标向右移动 1 格。",
	"永久": "连续攻击两次，武器的耐久不变。",
	"冲锋": "刚部署就能攻击射程内的敌方英雄。",
	"连攻": "即使还可攻击两次，只有 1 点行动点也只能攻击一次。",
	"斜走": "往右上角斜走 1 格，只消耗 1 点行动点。",
	"飞行": "能飞过另一名士兵，但不能落在它所在的格子上。",
	"溅射": "溅射 1 会伤到目标左侧的敌人，左上角的敌人不受影响。",
	"陷阱": "敌人触发陷阱后，另一个敌人再走过同一格不会重复触发。",
	"迟缓": "原有 3 点行动点，受迟缓 2 影响，下次行动只剩 1 点。",
	"结阵": "身边只有己方建筑时，无法结阵。",
	"圣盾": "受到 5 点伤害，圣盾挡下全部 5 点，护甲和生命都保留。",
	"护甲": "护甲 2 抵挡 1 点伤害后，再受 3 点伤害会失去 2 点生命。",
	"超载": "有连攻的单位先超载攻击，仍可在本次行动中再攻击一次。",
	"标记": "两次标记 2 叠成标记 4。下一次攻击消耗全部标记，伤害 +4。",
	"游射": "连攻时，每次攻击后都可游射。",
	"血契": "英雄只剩 2 点生命时，无法选择血契 2。",
	"汲取": "汲取 3 命中只剩 1 点生命的目标，己方英雄最多恢复 1 点生命值。",
	"狂怒": "狂怒 1 加上狂怒 2，下一次攻击伤害 +3。",
	"残影": "新残影出现后，旧残影就会消失。",
	"夹击": "从左侧贴身攻击时，目标右侧紧邻己方士兵，即可触发夹击。",
	"霜地": "脚下刚结霜时不会扣行动点。",
	"余魂": "最近的收集者已有余魂时，由范围内下一位空闲的收集者获得。",
	"怨咒": "怨咒 2 让目标下次攻击后受到 2 点伤害，可被圣盾或护甲抵挡。"
}
# Topic, illustration, question, two rules and a worked example.
const LESSONS = [
	["如何获胜", 4, "先看这场的目标", "自由切磋击败红方英雄即胜。双旗闪击中，同一名英雄或士兵连续两次在同一旗点结束己方行动得 1 印，先得 4 印也能赢。远征须保全双方英雄并完成本章目标。",
	"英雄和士兵都是角色。友军指己方角色。单位还包括建筑。四邻指上、下、左、右四格。",
	"把盾兵放在狭窄的路口，挡住敌方地面单位，给英雄留出进攻路线。"],
	["起手与换牌", 6, "开局能出什么牌？", "先手抽 3 张，后手抽 4 张。点选想换掉的牌，再确认。后手在换牌后还会获得一张幸运水晶。",
	"优先留下前几轮能用的牌。费用看卡面左上角，点选目标前可以先查看效果。",
	"手里全是高费牌时，先换掉几张，争取尽早部署士兵。"],
	["能量与技能", 27, "蓝色能量用来出牌", "首轮 1 点能量，每轮多 1 点，最多 10 点。剩余能量不保留。",
	"英雄技能消耗 2 点能量，不花行动点。使用后须间隔一次己方行动。",
	"有 2 点能量时打出幸运水晶，就能打出一张 3 费牌。"],
	["部署与入场", 9, "士兵可以放在哪里？", "在英雄 2 格内选一处无陷阱的空格。兵营四邻也能部署士兵，但不会扩大建造范围。",
	"从手牌部署时触发入场效果。新士兵通常要等下次己方行动，冲锋可以让它立刻行动。",
	"兵营离英雄很远时，仍能在兵营旁的空格部署士兵。"],
	["移动与行动点", 7, "金色行动点用来移动和攻击", "每个角色有自己的行动点。移动 1 格或攻击一次，各消耗 1 点行动点。己方行动开始时重置行动点。",
	"先选角色，再点亮起的格子。地面单位要绕开障碍和其他单位，飞行单位能越过它们。",
	"剩 2 点行动点时，先走 1 格还能攻击。走完 2 格就没有行动点攻击了。"],
	["攻击与武器", 2, "一次攻击要满足哪些条件？", "选中能攻击的己方单位，再点射程内的敌人。距离不够时，行动点足够的角色会先走到能攻击的位置。",
	"通常每个行动阶段只能攻击一次。给英雄换装武器会替换旧武器。耐久用完，武器就会损坏。",
	"装备双刃后，英雄每个行动阶段最多攻击两次。要打满两次，至少要留 2 点行动点。"],
	["抽牌与疲劳", 21, "抽不到牌会怎样？", "从第 2 轮起，己方行动开始时抽 1 张。手牌上限为 8 张，手牌已满时抽到的牌会被丢弃。",
	"牌库空了还要抽牌，英雄就会受到疲劳伤害。第一次失去 1 点生命，以后每次增加 1 点。",
	"连续三次从空牌库抽牌，分别失去 1、2、3 点生命，共失去 6 点。"],
	["查牌与操作", 71, "先看清效果，再选目标", "电脑上把鼠标移到牌上，手机上长按卡牌，就能查看详情。稍等片刻，旁边会显示关键词解释。",
	"暂停战斗，打开游戏百科。点开卡牌，再点金色关键词查规则。点「返回暂停」后，选择「继续战斗」回到棋盘。",
	"使用回影步时，先选友军，再选落点。要回去时，点「回影」。"],
	["职业徽记", 50, "怎样分辨职业牌和通用牌？"]
]
var page = HOME
var lesson = 0
var group = "基础能力"
var term = "永久"
const UNITS_PER_PAGE = 10
var unit_start = 0
var tribe = "人类"
var from_search = false
var detail = -1
var offset = 0
var search = preload("res://src/ui/card_filter.gd").new()
var matches = []
var related = {}
var word_groups = {}
var history = []
var direct_volume = false
var tale_page = CARDS


func setup(h):
	# Use the live reward pools, not retired save IDs or enemy-only effects.
	var all = F.UNIVERSAL.duplicate()
	all.append_array(F.CONTRACT)
	for race in F.ROSTER:
		all.append_array(F.EXCLUSIVE[race])
	treasure_groups = [all, F.UNIVERSAL, F.CONTRACT] + F.EXCLUSIVE
	festival.setup(self)
	h.add_child(search)
	search.setup(h.bold, true)
	search.changed.connect(filter_terms)
	for section in D.TERM_GROUPS:
		for word in D.TERM_GROUPS[section]:
			word_groups[word] = section
	# Glossary-only terms should not replace the card gallery's text searches.
	for word in word_groups.keys() + D.ALIASES.keys():
		related[word] = D.LIST.filter(func(k): return D.describes(k, word))
	filter_terms()


func meaning(word):
	return D.meaning(word)


func unit_lookup():
	var query = D.normalize_term(search.text).strip_edges()
	if query == "幻魂":
		return D.PHANTOM_TYPE
	return query if query in D.TRIBES else ""


func filter_terms():
	matches.clear()
	var query = D.normalize_term(search.text).strip_edges()
	var lookup = D.ALIASES.get(query, query)
	for word in D.NUMBERED:
		if query.begins_with(word):
			var amount = query.trim_prefix(word).strip_edges()
			if amount.is_valid_int() or amount.to_upper() == "X":
				lookup = word
				break
	for word in word_groups:
		if word==lookup:
			matches.push_front(word)
		elif lookup.is_empty() or (lookup not in D.NUMBERED and (lookup in word or lookup in D.action_text(word))):
			matches.append(word)
	if matches.is_empty() and unit_lookup() == "":
		for word in word_groups:
			if lookup in meaning(word):
				matches.append(word)
	term = matches[0] if not matches.is_empty() else ""
	group = word_groups.get(term, "基础能力")
	detail = -1
	offset = 0


func term_value():
	var query = D.normalize_term(search.text).strip_edges()
	if term in D.NUMBERED and query.begins_with(term):
		var value = query.trim_prefix(term).strip_edges()
		if value.is_valid_int(): return value
	return ""


func term_label():
	var value = term_value()
	if not value.is_empty() and not examples().is_empty():return D.numbered_label(term,value)
	return D.term_title(term)


func examples():
	var query = D.normalize_term(search.text).strip_edges()
	var cards = related.get(query if D.ALIASES.get(query) == term else term, [])
	var value = term_value()
	if not value.is_empty():
		return cards.filter(func(k): return ("**"+D.numbered_label(term,value)+"**") in D.CARDS[k].desc)
	return cards


func visible_examples():
	return examples().slice(offset, offset + PAGE_SIZE)


# Only navigation pushes a snapshot. Filtering, scrolling and changing the
# selected word in the same index never add extra steps to the way back.
func remember():
	history.append({"page":page,"detail":detail,"query":search.text,"group":group,
		"term":term,"offset":offset,"tribe":tribe,"unit_start":unit_start,"linked":from_search})


func close():
	if festival.related:festival.return_to_list(self)
	page = HOME
	history.clear()
	detail = -1
	from_battle = false
	from_search = false
	direct_volume = false
	reader.return_card = -1
	reader.card = -1
	atlas.dismiss()


func back():
	if atlas.dismiss():
		return false
	if reader.return_card >= 0:
		reader.card = reader.return_card
		reader.return_card = -1
		page = tale_page
	elif reader.card >= 0 and not from_battle:
		reader.card = -1
	elif detail >= 0:
		detail = -1
	elif page==TREASURES and festival.related:
		festival.return_to_list(self)
	elif not history.is_empty():
		var state = history.pop_back()
		search.text = state.query
		search.search(search.text)
		group = state.group
		term = state.term
		offset = state.offset
		tribe = state.tribe
		unit_start = state.unit_start
		page = state.page
		detail = state.detail
		from_search = state.linked
	elif page == HOME or direct_volume or from_battle:
		close()
		return true
	else:
		close()
	return false


func open_tale(k):
	close()
	from_battle = true
	page = CARDS
	reader.card = k


func open_volume(index,topic=""):
	close()
	direct_volume = true
	page = WORLD
	reader.go(index,topic)


func select(id):
	if page == TREASURES:
		if festival.pick(self,id):return true
		if id.begins_with("treasure_pick_"):
			treasure_index = int(id.trim_prefix("treasure_pick_"))
			detail = treasure_index
			return true
	var lookup = id.trim_prefix("lookup_").get_slice("#",0) if id.begins_with("lookup_") else ""
	var word = D.term_key(lookup)
	if word in word_groups:
		remember()
		search.reset()
		if word in D.NUMBERED and lookup != word:
			search.text = lookup
			search.search(lookup)
		term = word
		group = word_groups[term]
		from_search = false
		page = TERMS
	elif id.begins_with("tab_book_"):
		close()
		page = int(id.trim_prefix("tab_book_"))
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
		remember()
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


func grid():
	return page in [CARDS,TREASURES] and detail < 0 and reader.card < 0 and reader.return_card < 0


func destination(h):
	if h.m.story_view.return_to_goal: return "战斗目标"
	if h.m.screen == "battle":
		if h.m.battle_options_open: return "设置"
		return "暂停" if h.m.battle_settings else "战斗"
	if h.section=="setup" and h.festival_view.playing: return "大典"
	if h.road.page=="versions": return "版本战绩"
	if h.section=="heroes" and h.road.full(): return h.road.PAGES[h.road.page]
	return {"heroes":"英雄殿堂","setup":"出战准备","settings":"设置","decks":"我的牌组"}.get(h.section,"主菜单")


func header(h, title):
	var source = destination(h)
	var label = "百科首页"
	if reader.return_card >= 0: label = "牌中往事"
	elif reader.card >= 0: label = source if from_battle else "卡牌详情"
	elif page == HOME or direct_volume: label = source
	elif page==TREASURES and festival.related:label="适用卡牌" if detail>=0 else "附魔图鉴"
	elif detail >= 0: label = TABS[page]
	elif not history.is_empty():
		var last = history.back()
		label = "搜索结果" if from_search else "卡牌详情"
		if last.page==TREASURES and not festival.related:
			label="宝物详情" if last.detail>=0 else TABS[TREASURES]
	Kit.navigation(h,"back",Rect2(48,30,238,65),label,Kit.Nav.BACK,25)
	var quick = "暂停" if h.m.battle_options_open else source
	if label != quick:
		var home = quick=="主菜单"
		Kit.navigation(h,"book_origin",Rect2(1298,30,254,65),quick if home else "返回"+quick,Kit.Nav.HOME if home else Kit.Nav.RETURN_TO,25)
	Kit.label(h,title,353,80,894,46,h.GOLD,true,true)
	for sign0 in [-1,1]:
		var x = 800+sign0*(title.length()*23+40)
		h.wash(Rect2(x if sign0>0 else x-135,62,135,2),h.GOLD if sign0>0 else Color.TRANSPARENT,Color.TRANSPARENT if sign0>0 else h.GOLD)
		h.jewel(Vector2(x,63),7,h.GOLD)


func draw(h):
	if reader.card>=0:
		reader.draw_card(h)
		header(h,"牌中往事")
		return
	h.playmat()
	h.draw_rect(Rect2(16,16,1568,868),Color("08172994"))
	var title = "游戏百科" if page == HOME else TABS[page]
	if detail >= 0 and reader.return_card<0:
		if page == TREASURES and not festival.related:
			title = "宝物详情"
			atlas.treasure_detail(h,treasure_groups[treasure_filter][detail])
		else:
			title = "卡牌详情"
			card_detail(h)
	elif grid():
		if page==TREASURES and festival.related:
			title=festival.rows[festival.selected].name+" · 适用卡牌"
		if page==TREASURES and festival.chapter!=festival.LOOT and not festival.related:
			festival.draw(h,self)
		else:atlas.draw(h,self)
	elif page == HOME: atlas.home(h,self)
	elif page == TERMS: dictionary(h)
	elif page == UNITS: units(h)
	elif page == BASICS: guide(h)
	elif page == WORLD: reader.draw(h)
	header(h,title)
	if page == CARDS and grid():
		atlas.overlay(h,self)


func index_button(h, id, rect, label, selected, indent=0):
	h.buttons[id] = rect
	var hot = rect.has_point(h.mouse) or h.keyboard_id==id
	var fill = Kit.CHOSEN if selected else (Kit.HOVER if hot else Color("10263acc"))
	Metal.cut(h,rect,10,Kit.NAVY if h.pressing(id) else fill)
	if selected or hot: Kit.edge(h,rect,Kit.TEAL if selected else Kit.BRASS,13.,2.)
	Kit.label(h,label,rect.position.x+indent,rect.get_center().y+8,rect.size.x-indent,19 if label.length()>6 else 23,Kit.TEAL if selected else h.GOLD if hot else Kit.CREAM,true,selected)


func dictionary(h):
	h.draw_line(Vector2(656,138),Vector2(656,834),Kit.LINE,2.)
	Metal.cut(h,Rect2(677,119,878,740),18,Color("0b1c2cc9"))
	Kit.button(h,"clear_terms",Rect2(545,151,89,56),"清空",Kit.Role.SECONDARY,false,not search.text.is_empty(),19)
	var groups = D.TERM_GROUPS.keys()
	for i in groups.size():
		var section = groups[i]
		var enabled = matches.any(func(w): return word_groups[w] == section)
		var area = Rect2(65 + i % 3 * 193, 230 + int(i / 3) * 68, 182, 57)
		if enabled: index_button(h,"section_"+section,area,section,group==section)
		else: Kit.label(h,section,area.position.x,area.position.y+36,area.size.x,21,Kit.LINE,true)
	if unit_lookup() != "" and not term.is_empty():
		Kit.button(h,"lookup_unit",Rect2(65,772,568,62),"查看"+unit_lookup()+"单位  ›",Kit.Role.NORMAL,false,true,22)
	if term.is_empty():
		if unit_lookup() != "":
			Kit.button(h,"lookup_unit",Rect2(933,418,366,68),"查看"+unit_lookup()+"单位  ›",Kit.Role.PRIMARY)
		else:
			h.mid("没有匹配的词条",677,500,878,32,h.GOLD)
		return
	var top = 452
	if search.text.is_empty():
		top = 423
	else:
		Kit.label(h,"匹配 %d 个词条" % matches.size(),69,398,526,20,Kit.SUB)
	Metal.trim_line(h,top-36,69,562,Kit.LINE)
	var words = matches.filter(func(w): return word_groups[w] == group)
	for i in words.size():
		var word = words[i]
		var rect = Rect2(65 + (i % 3) * 193, top + int(i / 3) * 65, 182, 56)
		index_button(h, "word_" + word, rect, D.term_title(word), word == term)
	var label = term_label()
	h.txt(label, 722, 204, 42, h.GOLD)
	if term in ["幻魂","余魂","残影","回影"]:
		var other = {"幻魂":"余魂","余魂":"幻魂","残影":"回影","回影":"残影"}[term]
		Kit.button(h,"lookup_"+other,Rect2(1280,151,230,57),"查看"+other+"  ›",Kit.Role.NORMAL,false,true,22)
	Metal.trim_line(h, 236, 719, 790, h.EDGE)
	var definition = D.meaning(term,label)
	var size = maxi(23,h.rules.fit(definition,Vector2(785,31),26))
	h.rules.draw(h,definition,Rect2(722,253,785,68),size)
	var bottom = 253 + h.rules.lines(definition,785,size).size() * (size+5)
	# The general example may describe a different printed value.
	if term_value().is_empty():
		bottom += 42
		Kit.label(h,EXAMPLES[term],722,bottom,785,22,Kit.ARMOR)
	var total = examples().size()
	if not total and term not in D.NUMBERED: return
	Kit.label(h,"相关卡牌" if total else "没有符合数值的例牌",722,bottom+76,462,24,Kit.GOLD,false,true)
	Kit.pager(h,Rect2(1240,bottom+38,270,52),int(offset/PAGE_SIZE),ceili(float(total)/PAGE_SIZE),"prev_examples","next_examples")
	var cards = visible_examples()
	for i in cards.size():
		var k = cards[i]
		card_row(h, k, Vector2(719 + i % 2 * 406, bottom+107 + int(i / 2) * 122), example_hint(k))


func example_hint(k):
	# A keyword links several different effects, including effects which
	# consume or extend the named status. Only specialize the matching cards.
	if term in ["残影","回影"]:
		if k == 75: return "瞬移留影，夹击增伤"
		if k in D.RETURN_CARDS: return D.RETURN_CARDS[k]
	if term == "己方回合结束时" and k == 88:
		return "召唤的幻魂到期消散"
	if term == "被消灭时":
		if k == 88: return "检查己方士兵阵亡"
		if D.describes(k,"余魂"): return "收集阵亡士兵的余魂"
	return D.list_hint(k)


func card_row(h, k, pos, hint):
	var r = Rect2(pos, Vector2(389, 103))
	h.buttons["example_" + str(k)] = r
	var hot = r.has_point(h.mouse)
	Metal.cut(h,r,11,Color("193549") if hot else Color("12293c"))
	if hot: Kit.edge(h,r,Kit.BRASS,14.,2.)
	h.source_art(k, Rect2(pos + Vector2(6, 6), Vector2(82, 91)), 1.)
	Kit.label(h,D.CARDS[k].n,pos.x+106,pos.y+(60 if hint.is_empty() else 44),225,23,h.CREAM)
	if not hint.is_empty():
		Kit.label(h,hint,pos.x+106,pos.y+78,241,19,Kit.ARMOR)
	if D.crest(k) >= 0:
		h.profession_crest(D.crest(k), pos + Vector2(337, 12), 32)
	h.jewel(r.end - Vector2(25, 26), 5, h.GOLD if hot else h.EDGE)


func unit_list():
	return D.TRIBES[tribe] + D.UNIT_LINKS.get(tribe, [])


func visible_units():
	return unit_list().slice(unit_start, unit_start + UNITS_PER_PAGE)


func units(h):
	h.draw_line(Vector2(656,138),Vector2(656,834),Kit.LINE,2.)
	Metal.cut(h,Rect2(677,119,878,740),18,Color("0b1c2cc9"))
	var names = D.TRIBES.keys()
	for i in names.size():
		var name = names[i]
		var r = Rect2(69 + i % 2 * 289, 173 + int(i / 2) * 133, 272, 96)
		index_button(h, "tribe_" + name, r, name, name == tribe,72)
		h.source_art(D.TRIBES[name][0], Rect2(r.position + Vector2(23, 12), Vector2(65, 72)), 1.)
	var total = unit_list().size()
	h.txt(tribe, 722, 202, 42, h.GOLD)
	Kit.pager(h,Rect2(1240,156,270,52),int(unit_start/UNITS_PER_PAGE),ceili(float(total)/UNITS_PER_PAGE),"prev_units","next_units")
	Metal.trim_line(h, 234, 719, 790, h.EDGE)
	var cards = visible_units()
	for i in cards.size():
		var k = cards[i]
		var hint = D.list_hint(k)
		card_row(h, k, Vector2(719 + i % 2 * 406, 258 + int(i / 2) * 118), hint)


func card_detail(h):
	var d = D.CARDS[detail]
	var face = Rect2(207,165,447,601)
	h.buttons.artwork = face
	h.full_card(detail,face,true,1.,true)
	Kit.label(h,d.n,770,221,680,44,h.GOLD,false,true)
	Kit.label(h,D.type_line(detail)+"    ·    "+D.RANKS[d.rank],770,277,680,25,Color(D.TINT[d.rank]))
	Metal.trim_line(h,307,770,650,h.EDGE)
	Kit.label(h,D.info(detail),770,355,655,24,Kit.ARMOR)
	# Keep the story readable without opening a second page. Only the printed
	# lines link to the full chronicle, leaving the space below inactive.
	var area = Rect2(770,536,655,230)
	var bottom = h.rules.draw(h,d.story+"\n"+d.lore.text,area,24,false,false,Color("b7bac3"))
	h.buttons.story_text = Rect2(area.position,Vector2(area.size.x,bottom-area.position.y))
	h.rules.draw(h,D.full_rule(detail),Rect2(770,389,655,140),27,true)


func guide(h):
	h.draw_line(Vector2(408,137),Vector2(408,836),Kit.LINE,2.)
	Metal.cut(h,Rect2(425,119,1130,740),20,Color("0b1c2cab"))
	for i in LESSONS.size():
		index_button(h, "lesson_" + str(i), Rect2(68, 148 + i * 77, 314, 65), LESSONS[i][0], i == lesson)
	var item = LESSONS[lesson]
	h.txt(item[2], 480, 215, 37, h.GOLD)
	Metal.trim_line(h, 253, 478, 1018, h.EDGE)
	h.full_card(item[1], Rect2(1196, 301, 289, 410), true, 1., true)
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
