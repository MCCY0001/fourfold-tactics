extends SceneTree

const D = preload("res://data/cards.gd")
const Rules = preload("res://src/ui/card_rules.gd")
const Battle = preload("res://src/core/battle.gd")
var g = Battle.new()
var rules = Rules.new()
var checks = 0
var failures = 0


func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)


func check_text(k):
	var text = D.IN_PLAY[k].desc
	var parts = text.split("**")
	check(parts.size() % 2 == 1 and not text.is_empty(), k)
	for i in range(1, parts.size(), 2):
		check(D.term_key(parts[i]) in D.KEYWORDS or parts[i] in D.TIMINGS or parts[i] in D.ACTIONS or parts[i] in D.BATTLE_TERMS, parts[i])
	var labels = []
	for row in rules.lines(D.full_rule(k),301,20):
		for span in row:
			if span[1]:
				labels.append(span[3])
				check(not D.meaning(D.term_key(span[3])).is_empty(), ["inline definition",k,span])
	var expected = []
	for i in range(1,parts.size(),2):
		expected.append(D.action_text(parts[i]))
	check(labels == expected, ["keyword hit areas exclude punctuation",k,labels])
	# Preview, selected card, gallery, redraw, AI and deck editor.
	for spec in [[268,130,21], [268,92,18], [301,145,20], [226,125,19], [208,115,18], [866,71,19], [250,178,21], [329,160,22], [233,160,22]]:
		var rule = D.mechanic(k) if spec[0] in [268,226,208] else D.full_rule(k)
		var size = rules.fit(rule, Vector2(spec[0], spec[1]), spec[2])
		var rows = rules.layout(rule,Rect2(0,0,spec[0],spec[1]),size)
		var result = ""
		var fits = rows.size() * (size + 5) <= spec[1]
		for row in rows:
			for span in row:
				var font = rules.emphasis if span[1] else rules.body
				var w = font.get_string_size(span[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
				fits = fits and span[2] + w <= spec[0] + 1
				result += span[0]
		check(fits and result == rule.replace("**",""), [k, spec, size, rows.size()])


func reset():
	g.reset(3, 2, 710, 1, 0, [], false, [5, 6])
	g.players[0].energy = 10


func round_trip():
	check(g.act("end") and g.act("end"), "next friendly turn")


func mirror():
	for kind in ["walk", "blink", "spell", "expired"]:
		reset()
		var u = g.heroes[0]
		g.spawn(72, 0, 28)
		if kind in ["walk", "expired"]:
			check(g.act("walk", 37, 38), "move off mirror")
		else:
			g.players[0].hand = [22 if kind == "blink" else 71]
			check(g.act("card", 0, 38) if kind == "blink" else g.act("card", 0, 37, false, 38), kind)
		check(g.can_return(u) == (kind == "spell"), "only 回影步 offers immediate return")
		round_trip()
		check(g.can_return(u), kind + " delayed return")
		if kind == "expired":
			round_trip()
			check(not g.can_return(u), "one turn only")
			continue
		g.traps[37] = {"s":1, "k":13}
		check(not g.act("return", 38), "trapped")
		g.traps.clear()
		g.spawn(11, 1, 37)
		check(not g.act("return", 38), "occupied")
		g.units.erase(37)
		var ap = u.ap
		check(g.act("return", 38) and u.z == 37 and u.ap == ap, "free return")
		check(not g.can_return(u) and not g.act("return", 37), "spent")
	reset()
	g.players[0].hand = [71]
	check(g.act("card", 0, 37, false, 38) and g.can_return(g.heroes[0]), "spell alone")
	round_trip()
	check(not g.can_return(g.heroes[0]), "spell return expired")
	reset()
	var sword = g.spawn(76, 0, 38)
	sword.ap = 2
	g.spawn(4, 1, 40)
	check(g.act("walk", 38, 39) and not g.can_return(sword), "swordsman before attack")
	check(g.act("hit", 39, 40) and g.act("return", 39), "swordsman after attack")


func check_flank():
	for position in [19, 28]:
		reset()
		g.spawn(74, 0, position)
		var ally = g.spawn(4, 0, 39)
		ally.hp = 5
		var enemy = g.spawn(4, 1, 38)
		check(g.act("hit", 37, 38), "flank")
		check(enemy.hp == (5 if position == 28 else 6) and ally.hp == (6 if position == 28 else 5), "flag range")
	reset()
	var bow = g.spawn(5, 0, 38)
	bow.ap = 2
	var target = g.spawn(4, 1, 41)
	g.players[0].hand = [75]
	check(g.act("card", 0, 38, false, 39) and g.act("hit", 39, 41), "ranged ambush")
	check(target.hp == 4 and not bow.flank, "one ranged bonus")


func check_search():
	var bar = preload("res://src/ui/card_filter.gd").new()
	bar.setup(rules.emphasis)
	for term in D.KEYWORDS:
		bar.search(term)
		var expected = D.LIST.filter(func(k): return (term in D.CARD_KEYWORDS.get(k, []) or
			(term == "斜走" and k in Battle.FLY)))
		check(bar.cards(0) == expected, term + " filter")
	var aliases = {
		"攻击建筑时": [3, 37, 66], "击败后": [65, 66, 69, 70], "受伤前": [83],
		"怨咒": [85, 86, 87, 88], "护甲": [48, 51, 60], "回影": [71, 72, 76], "留影": [71, 72, 75, 76], "陷阱": [9, 13, 14],
		"突破": [65, 66, 69, 70], "机械": [32, 50, 51, 52], "幻魂": [88],
		"入场": [9, 46, 47, 60, 78, 81], "击退": [29, 79, 80, 82], "瞬移": [22, 71, 72, 75]
	}
	for alias in aliases:
		bar.search(alias)
		var found = bar.cards(0).duplicate()
		found.sort()
		check(found.filter(func(k): return k <= 88) == aliases[alias], [alias, found])
	bar.search("士兵")
	check(bar.cards(0).size() >= D.ARMY.size() and bar.cards(4).size() == 99, "all soldiers searchable")
	bar.search("背水冲锋")
	check(bar.cards(0) == [70], "full title remains searchable")
	var expected = {"首次行动时":[142,143], "行动时":[142,143], "攻城 5":[37], "攻城5":[37], "坚守 1":[42,169,183], "背水3":[30], "背水 4":[132],
		"治疗：3":[43,48,110,160,198], "治疗3":[43,48,110,160,198], "标记2":[53,54,57,58,146], "余能2":[165,166,167], "追猎 2":[20,93,174], "远征":[133,134,135,136,199], "折返":[71,72,76,153,200],
		"修复":[24,34,47,48,50,92,105,109,110,130,179,188], "攻击建筑时":[3,37,66,89,99,171,197]}
	for query in expected:
		bar.search(query)
		var filtered = bar.cards(0).duplicate()
		filtered.sort()
		check(filtered == expected[query], ["effect search",query,filtered])
	for word in D.NUMBERED:
		bar.search(word)
		var targets = bar.cards(0).duplicate()
		for suffix in ["X"," X","x"," x"]:
			bar.search(word+suffix)
			check(not targets.is_empty() and bar.cards(0)==targets,["generic X",word,suffix])
	bar.search("连攻 攻击后")
	check(bar.cards(0) == [38], "plain multi-word rule search")
	bar.reset()
	bar.handle("filter_unit")
	bar.handle("pick_unit_机械")
	check(bar.cards(0) == D.TRIBES["机械"] and bar.cards(2).is_empty(), "members only")
	bar.handle("filter_race")
	bar.handle("pick_race1")
	check(bar.cards(0) == D.TRIBES["机械"].filter(func(k): return D.crest(k)==1), "machine with dwarf deck ownership")
	bar.reset()
	bar.tribe = "野兽"
	check(bar.cards(0) == D.TRIBES["野兽"] and bar.cards(0, 1) == [7,90,177], "cross-class beast and deck limits")
	bar.reset()
	check(bar.cards(0).size() == 208, "clear unit restriction")
	bar.free()


func check_catalogue():
	var handbook=FileAccess.get_file_as_string("res://docs/全卡牌一览.md")
	for group in D.TERM_GROUPS.values():
		for word in group:
			var label = D.term_title(word)
			check("| **"+label+"** | "+D.meaning(word)+" |" in handbook,["glossary",word])
			check(D.meaning(word)==D.meaning(D.action_text(word)),["query alias",word])
	var lines={}
	# Git may check Markdown out with CRLF on Windows. Keep all cell text exact.
	for line in handbook.replace("\r\n","\n").split("\n"):
		if not line.begins_with("| "): continue
		var cols=line.split(" | ")
		if cols.size()==6:
			lines[cols[0].trim_prefix("| ")]=cols
	for k in D.LIST:
		var c=D.CARDS[k]
		var row=lines.get(c.n,[])
		check(not row.is_empty() and row[1]==D.type_line(k) and row[2]==str(c.c) and row[3]==D.RANKS[c.rank] and row[5]==D.full_rule(k)+" |",["card reference",k])
		var rule = D.full_rule(k)
		check(rule==D.action_text(c.desc) and "回合" not in rule,["single display timing",k])
		check(rule.count("**己方行动开始时**")==c.desc.count("**己方回合开始时**"),["start of turn",k])
		check(D.card_caption(k)==("" if k==0 else rule),["only generic durability hidden",k])
	check("耐久" in D.rule_text(0) and D.meaning("己方行动开始时")==D.meaning("己方回合开始时"),"reference and old search term")
	var text=JSON.stringify([D.CARDS,D.PURPOSE,D.DECKS,D.TERM_GROUPS,D.KEYWORDS,D.TIMINGS])
	for retired in ["军队","幻影","护盾","品质","**遗志**"]:
		check(retired not in text,["retired label",retired])


func check_cast_conditions():
	var hints = preload("res://src/ui/turn_hints.gd")
	g.reset(0,0,11,1,0,[],false,[3,0])
	g.players[0].energy=10
	g.heroes[0].hp=2
	check(g.H.ALL[3].desc.begins_with("**血契 2**") and "血契 2" in hints.skill_issue(g),"hero payment uses numbered keyword")
	for k in [59,60,64,121,122]:
		check(("**血契 %d**"%g.blood_price(k)) in D.CARDS[k].desc,["printed payment",k])
	for k in [41,64,65]:
		g.reset(0,0,11,1,0,[],false,[D.CARDS[k].race,0])
		g.players[0].energy = 10
		var hero = g.heroes[0]
		hero.ap = 2
		check(hero.z in g.targets(k,0) and "行动点和攻击次数" in D.full_rule(k),["eligible ally", k])
		hero.used = 1
		check(g.targets(k,0).is_empty() and "还能攻击" in hints.card_issue(g,k),["spent attack", k])
		hero.used = 0
		hero.ap = 0
		check(g.targets(k,0).is_empty() and "还能攻击" in hints.card_issue(g,k),["no AP", k])
	g.reset(0,0,11,1,0,[],false,[5,6])
	g.players[0].energy = 2
	g.heroes[0].ap = 2
	g.ice[38] = {"s":1,"until":g.turn+2}
	check(g.act("skill",-1,38) and g.heroes[0].ap==1,"landing on frost still costs AP")
	for pair in [[0,"治疗 4"],[3,"血契 2"],[5,"瞬移"],[6,"溅射 2"],[7,"迟缓 2"]]:
		check(("**"+pair[1]+"**") in g.H.ALL[pair[0]].desc and D.meaning(D.term_key(pair[1]),pair[1])!="",["hero keyword",pair])
	check("免费" in D.meaning("瞬移") and "无陷阱" in D.meaning("瞬移"),"blink cost and landing")


func _init():
	for face in [Rect2(Vector2.ZERO,preload("res://src/ui/opening_hand.gd").CARD),preload("res://src/ui/action_indicator.gd").FACE]:
		var caption = rules.caption_rect("**斜走**。",face,14.,115.,18)
		check(caption.get_center().x==face.get_center().x and caption.size.x==face.size.x-8.,"aligned caption")
		check(caption.position.y==face.end.y+14. and caption.size.y==23.,"short caption stays near card")
	for word in ["英雄","攻击","行动点","伤害","护甲","陷阱","2 次","+2","击退","超载"]:
		var rows = rules.lines("我方"+word,54,18)
		check(rows.size()==2 and rows[1][0][0]==word,["keep word",word])
	for row in rules.lines("本次行动已攻击 2 次，伤害 +2。",170,18):
		check(not row[0][0].begins_with("次"), "amount and unit stay together")
	check_catalogue()
	for k in D.LIST:
		var rule=D.full_rule(k)
		check(not "**入场**时" in rule and not "**远袭**时" in rule,["timing format",k])
	check(D.full_rule(202).begins_with("**接应**后才能使用。") and D.full_rule(157).begins_with("**接应**：") and "**入场**：若已**接应**" in D.full_rule(160),"usage gate vs conditional effect")
	check(D.full_rule(184).begins_with("**攻击后**：若**背水 2**") and D.full_rule(133).begins_with("**远袭**："),"when and if")
	check("**入场**或**攻击后**：" in D.full_rule(112) and "**入场**：若已**结阵**" in D.full_rule(185),"compound conditions")
	check(D.KEYWORDS.size() == 33, "33 automatic terms")
	var abilities = {
		"远袭":{133:0,134:0,135:0,136:0,199:0}, "攻城":{3:9,37:5,66:1,89:1,99:2,171:2,197:2}, "追猎":{20:2,93:2,174:2},
		"背水":{30:3,132:4,184:2}, "坚守":{42:1,78:2,106:2,169:1,183:1}, "接应":{157:0,160:0,202:0},
		"回影":{71:0,72:0,76:0,153:0,200:0}, "余能":{165:2,166:2,167:2,205:3}
	}
	for word in abilities:
		for k in D.LIST:
			check(D.describes(k,word)==abilities[word].has(k), [word,k])
			if abilities[word].has(k):
				var n = abilities[word][k]
				check(D.note_label(k,word)==word+(" "+str(n) if n else ""), [word,k,n])
	check("攻城 9" in D.full_rule(3) and "双倍" in D.full_rule(32) and "一半" in D.full_rule(36), "multipliers and percentages remain distinct")
	for k in D.LIST:
		check(D.describes(k,"遗志") == (k in [91,125,149]), ["self loss only",k])
	check(D.describes(125,"亡语") and D.describes(125,"被消灭时") and D.describes(96,"调位"), "keyword lookup")
	check(D.describes(154, "残影") and not D.describes(154, "留影"), "only actual shadow creators")
	for k in [113,114]:
		check(D.describes(k, "被消灭时"), "soul trigger")
	check(D.CATEGORIES[4] == "士兵", "soldier category")
	for word in ["遗志","亡语"]:
		var matches = D.LIST.filter(func(k):return D.describes(k,word))
		matches.sort()
		check(matches == [91,125,149], "self destruction search")
	check(D.describes(96,"调位") and D.describes(127,"献祭"), "cost and motion")
	var marked = 0
	for k in D.LIST:
		if k in D.ARMY:
			check(D.type_line(k).begins_with("士兵 · "), ["soldier", k])
		check(D.crest(k) == D.CARDS[k].race and "专属" not in D.type_line(k), ["crest", k])
		marked += int(D.crest(k) >= 0)
		for word in D.ACTIONS:
			if word in D.rule_text(k):
				check(("**" + word + "**") in D.CARDS[k].desc, ["action", k, word])
		if k in D.SPELLS:
			check(("%d 格" % D.CARDS[k].r) in D.rule_text(k), ["range", k])
	check(marked == D.LIST.size()-64 and D.crest(D.CRYSTAL) == -1 and D.crest(12) == -1, "only class cards have a crest")
	check(D.unit_type(4) == "人类" and D.unit_type(4, true) == "幽魂", "phantom identity")
	check(D.unit_type(12) == "" and D.BUILDINGS.all(func(k): return D.unit_type(k) == ""), "exclude heroes and buildings")
	check(D.note_label(48, "护甲") == "护甲 2" and D.note_label(86, "怨咒") == "怨咒 2", "concrete amounts")
	check(rules.note_text("攻城","攻城 5") == "攻击建筑时，伤害 +5。" and D.meaning("攻城") == "攻击建筑时，伤害 +X。","concrete notes, generic dictionary")
	check("最多 2 点" in rules.note_text("汲取","汲取 2") and "最多 3 点" in rules.note_text("汲取","汲取 3"), "separate inline amounts on the same card")
	check("最多 X 点" in rules.note_text("汲取",D.note_label(64, "汲取")), "no single amount for two different values")
	check("不超过 3 点" in rules.note_text("背水","背水 3"),"threshold is not a damage bonus")
	check(D.note_label(64, "汲取") == "汲取", "one shared explanation for two values")
	check(D.CARD_KEYWORDS[48] == ["治疗","护甲"] and D.CARD_KEYWORDS[51] == ["超载", "护甲"], "armor notes")
	check(D.TERM_GROUPS["基础能力"].size() == 17 and D.TERM_GROUPS["特殊机制"].size() == 10, "categories")
	check(D.TIMINGS.size() == 11 and D.TERM_GROUPS["状态效果"].size() == 8, "timing and status")
	check(D.meaning("行动时")==D.meaning("首次行动时") and "行动时" not in D.TIMINGS, "first action alias only")
	for k in [142,143]:
		check("**首次行动时**" in D.full_rule(k) and "**行动时**" not in D.full_rule(k), ["first action timing", k])
	check("0 或以下" in D.meaning("被消灭时"), "lethal damage includes overkill")
	check(D.meaning("汲取")=="主目标每失去 1 点生命，己方英雄恢复 1 点，最多 X 点。","drain definition")
	check(D.meaning("坚守","坚守 2")=="受到的生命值伤害减少 2 点。","guard amount")
	for k in abilities["坚守"]:
		check("每次敌方行动限一次" in D.mechanic(k),["guard limit on card",k])
	for k in [83,84,87,113,114,206]:
		check("限存 1 份" in D.mechanic(k),["soul capacity on collector",k])
	for k in [62,63,64]:
		check("至少具有**汲取" in D.full_rule(k),["higher drain preserved",k])
	for k in [24,34,47,48,50,92,105,109,110,130,179,188]:
		check(D.describes(k,"恢复生命值") and D.describes(k,"维修") and "维修" not in D.full_rule(k),["recovery text",k])
	for k in D.LIST:
		var d=D.CARDS[k]
		check(rules.lines(d.story+"\n"+d.lore.text,655,24).size()*29<=230,["inline story fits",k])
	var short_terms={
		"永久":"攻击不消耗耐久。",
		"击退":"沿行或列将目标推后 1 格。",
		"余能":"己方行动结束时至少剩 X 点能量。",
		"超载":"攻击时可发动额外效果，下次行动不能攻击。",
		"游射":"攻击后可免费移动 1 格。"
	}
	for word in short_terms:
		check(D.meaning(word)==short_terms[word],"short definition "+word)
	for n in [2,3]:
		check(D.meaning("余能","余能 "+str(n))=="己方行动结束时至少剩 %d 点能量。"%n,"numeric reserve")
	for word in ["结阵", "夹击", "汲取"]:
		check(word in D.TERM_GROUPS["基础能力"], word)
	for k in [85, 86, 87, 88]:
		check("**怨咒 %d**" % D.CARDS[k].curse in D.CARDS[k].desc, ["curse value", k])
	for k in [48, 51]:
		check("**护甲 %d**" % D.CARDS[k].armor in D.CARDS[k].desc, ["armor value", k])
	check(D.CARD_KEYWORDS[67] == ["狂怒"] and D.describes(67, "受伤后"), "bold timing without extra note")
	for term in D.KEYWORDS:
		check(not D.KEYWORDS[term].is_empty() and D.CARD_KEYWORDS.values().any(func(a): return term in a), term)
	for k in D.LIST + [D.CRYSTAL]:
		check_text(k)
	check(D.CARD_KEYWORDS[46] == ["治疗","圣盾", "结阵"], "timing has no note")
	check(D.CARD_KEYWORDS[71] == ["残影","回影"] and D.CARD_KEYWORDS[72] == ["残影","回影"], "shadow and return")
	check(D.CARD_KEYWORDS[75] == ["残影", "夹击"] and 75 not in D.RETURN_CARDS, "no implied return")
	check(not D.CARD_KEYWORDS.has(22) and D.CARD_KEYWORDS[82] == ["飞行", "霜地"], "context")
	for k in D.LIST:
		check(D.CARD_KEYWORDS.get(k, []).size() <= 3, ["too many notes", k])
		check(rules.note_stack(k,224,16).height <= 502, ["notes fit the deck editor",k])
		if k in Battle.FLY:
			check("飞行" in D.CARD_KEYWORDS[k], ["diagonal flight", k])
	check(D.CARD_KEYWORDS[38] == ["连攻","治疗"] and "冲锋" not in D.CARD_KEYWORDS[70], "timing and title")
	check(not rules.ready([6], 1.) and not rules.ready([6], 1.29) and rules.ready([6], 1.31), "delay")
	check(not rules.ready([38], 1.32) and not rules.ready([], 2.) and not rules.ready([38], 2.1), "reset")
	check_search()
	check_cast_conditions()
	mirror()
	check_flank()
	print("CARD_RULES_OK ", checks, " ERRORS ", failures)
	quit(int(failures > 0))
