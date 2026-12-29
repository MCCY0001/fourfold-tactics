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
var deck_open = false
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
	deck_open = false
	pressed_id = ""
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
			opponent_picker()
		"settings":
			settings()
		"editor":
			editor()
	if expiry > m.tick:
		box(Rect2(446, 20, 708, 54), INK, GOLD)
		mid(notice, 446, 56, 708, 21, GOLD, true)
	if deck_open:
		draw_loadout()
	if modal != "":
		buttons.clear()
		draw_rect(Rect2(0, 0, 1600, 900), Color("091224c4"))
		box(Rect2(475, 323, 650, 243), INK, GOLD)
		Metal.seal(self, Vector2(800, 323), 34., Color("8f3128"))
		mid("!", 770, 334, 60, 31, GOLD)
		mid(
			"退出本届大典？本届赛程将清空。" if modal == "withdraw" else ("确定删除「" + m.profile.get_deck(m.deck).name + "」？" if modal == "delete" else "放弃尚未保存的改动？"),
			475,
			407,
			650,
			27,
			CREAM,
			true
		)
		btn("no", Rect2(533, 455, 245, 68), "取消")
		btn("yes", Rect2(821, 455, 245, 68), "退出本届" if modal == "withdraw" else ("删除牌组" if modal == "delete" else "放弃改动"), true)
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
	ThemeKit.primary(self, r, label, hot, pressing(button_at(r.get_center())), 31 if large else 24, large)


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
	# Preserve the hand-painted centre of the poster and quiet only its left edge.
	wash(Rect2(0,0,435,900),Color("051322fa"),Color("061526d6"))
	wash(Rect2(435,0,308,900),Color("061526d6"),Color("06152600"))
	wash(Rect2(0,724,1600,176),Color("060d1a00"),Color("050b1877"),true)
	wordmark()
	var newcomer = m.previous < 0 and m.profile.guide_enabled and not m.profile.guide_done
	for i in HOME_ITEMS.size():
		var r = Rect2(88,335,404,84)
		if i in [1,2,3]:
			r = Rect2(92,467+(i-1)*73,396,67)
		elif i >= 4:
			r = Rect2(89+(i-4)*204,733,194,61)
		var item = HOME_ITEMS[i]
		buttons[item[0]] = r
		var hot = menu_focus == i if menu_focus >= 0 else r.has_point(mouse)
		if i == 0:
			menu_action(r,"开始第一局" if newcomer else item[1],hot,true)
			continue
		var p = r.get_center()
		if hot:
			wash(r,Color("154f64c9"),Color("1849590d"))
			draw_line(r.position+Vector2(0,6),Vector2(r.position.x,r.end.y-6),ThemeKit.TEAL,3.)
		var ink = GOLD if hot else (CREAM if i < 4 else MUTED)
		if i < 4:
			home_symbol(p+Vector2(-106,0),i,ink)
			ThemeKit.label(self,item[1],r.position.x+142,p.y+10,195,27,ink,false,true)
			if hot: arrow(p+Vector2(137,0),ink)
		else:
			if i == 4: home_symbol(p+Vector2(-61,0),i,ink)
			ThemeKit.label(self,item[1],r.position.x+(17 if i==4 else 0),p.y+8,r.size.x,21,ink,true)
	Metal.trim_line(self,701,111,358,EDGE.darkened(.24))
	draw_line(Vector2(290,750),Vector2(290,777),Color(EDGE,.62),1.5)
	ThemeKit.label(self,"八方盟约    ·    v"+str(ProjectSettings.get_setting("application/config/version")),0,859,580,17,MUTED,true)
	if m.profile.last_issue != "":
		ThemeKit.panel(self,Rect2(570,812,976,60),ThemeKit.DANGER)
		ThemeKit.label(self,m.profile.last_issue,596,851,922,20,RED)


func diamond(pt, r, c):
	draw_colored_polygon(
		PackedVector2Array(
			[pt + Vector2(-r, 0), pt + Vector2(0, -r), pt + Vector2(r, 0), pt + Vector2(0, r)]
		),
		c
	)


func title_bar(s):
	btn("prev", Rect2(55, 49, 152, 56), "‹   返回")
	mid(s, 225, 110, 1150, 46, GOLD, true)
	Metal.trim_line(self, 174, 85, 1430, EDGE)
	for sign0 in [-1, 1]:
		var p = Vector2(800 + sign0 * (s.length() * 22 + 40), 94)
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
	ThemeKit.field(self,r,selected,r.has_point(mouse),pressing(id))


func realm_picker():
	title_bar("方境")
	var notes = g.Realm.SHORT
	for j in g.THEMES.size() + 1:
		var theme = j - 1
		var r = Rect2(85 + (j % 3) * 484, 210 + int(j / 3) * 211, 460, 182)
		var p = r.position
		var selected = theme == m.realm_choice
		choice_frame("realm_" + str(theme), r, selected)
		if theme < 0:
			mid("随机方境", p.x, p.y+100, r.size.x, 34, GOLD, true)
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


func opponent_picker():
	title_bar("电脑对手")
	var random_foe = m.opponent < 0
	ThemeKit.button(self,"enemy0",Rect2(568,207,464,60),"随机英雄与牌组",ThemeKit.Role.TOGGLE,random_foe,true,22)
	for j in D.PRESETS:
		var r = Rect2(96 + j % 4 * 357, 287 + int(j/4)*81, 337,71)
		var active = j == m.opponent
		choice_frame("enemy"+str(j+1),r,active)
		var owner = "随机英雄" if j < 4 else H.ALL[D.deck_race(j)].name
		var icon = D.DECKS[j].pics[0] if j < 4 else 200 + D.deck_race(j)
		art(icon,Rect2(r.position+Vector2(8,6),Vector2(60,59)),1. if active else .85)
		ThemeKit.label(self,owner,r.position.x+86,r.position.y+27,191,17,ThemeKit.TEAL if active else MUTED)
		ThemeKit.label(self,D.DECKS[j].name,r.position.x+86,r.position.y+56,202,22,CREAM,false,true)
		if active: ThemeKit.check_seal(self,r.end-Vector2(34,35))


func setup():
	draw_rect(Rect2(16,16,1568,868),Color("0817297a"))
	ThemeKit.button(self,"prev",Rect2(46,28,150,62),"‹  返回",ThemeKit.Role.LINK)
	wings(Vector2(800,58),125,90,EDGE)
	ThemeKit.label(self,"出战准备",450,73,700,ThemeKit.TITLE,GOLD,true,true)
	if m.strategy == m.Campaign.DUEL:
		ThemeKit.button(self,"guide_toggle",Rect2(1319,29,218,59),"首战指引",
			ThemeKit.Role.TOGGLE,m.profile.guide_enabled,true,21)
	if CampaignView.tabs(self):
		return

	var race = m.profile.hero
	var spec = H.ALL[race]
	ThemeKit.label(self,"出战英雄",74,269,196,ThemeKit.SECTION,GOLD,false,true)
	Metal.trim_line(self,260,214,397,Color(EDGE,.62))
	var face = Rect2(74,295,339,450)
	ThemeKit.panel(self,face.grow(3))
	hero_portrait({"race":race},face)
	wash(Rect2(74,470,339,227),Color("06132500"),Color("061325fb"),true)
	draw_rect(Rect2(74,697,339,48),Color("061325fb"))
	ThemeKit.edge(self,face.grow(2),ThemeKit.BRASS,28.)
	ThemeKit.label(self,spec.name,98,594,152,37,CREAM,false,true)
	ThemeKit.label(self,spec.race,98+spec.name.length()*38+12,591,128,21,MUTED)
	skill_art(race,Vector2(119,636),22.)
	ThemeKit.label(self,spec.skill,154,644,164,23,GOLD,false,true)
	cost_badge(H.COST,Vector2(367,635),18.)
	rules.draw(self,spec.desc,Rect2(98,668,294,66),20)
	for i in 8:
		var r = Rect2(434+(i%2)*106,295+int(i/2)*115,99,105)
		var active = i == race
		choice_frame("hero_"+str(i),r,active)
		art(200+i,r.grow(-5),1. if active or r.has_point(mouse) else .8)
		if active:
			ThemeKit.check_seal(self,r.end-Vector2(14,14),14.)

	var picks = ready_decks()
	var d = m.profile.get_deck(m.deck)
	ThemeKit.label(self,"出战牌组",682,269,152,ThemeKit.SECTION,GOLD,false,true)
	Metal.trim_line(self,260,820,465,Color(EDGE,.62))
	if picks.size() > 6:
		ThemeKit.button(self,"earlier",Rect2(1321,229,60,54),"‹",ThemeKit.Role.NORMAL,false,page_start>0,29)
		ThemeKit.label(self,"%d / %d" % [int(page_start/6)+1,ceili(picks.size()/6.)],1381,264,85,20,MUTED,true)
		ThemeKit.button(self,"later",Rect2(1466,229,60,54),"›",ThemeKit.Role.NORMAL,false,page_start+6<picks.size(),29)
	for j in mini(6,picks.size()-page_start):
		var id = picks[page_start+j]
		var item = m.profile.get_deck(id)
		var r = Rect2(682+j%2*429,295+int(j/2)*118,415,104)
		var pos = r.position
		var selected = m.deck == id
		choice_frame("pick"+str(id),r,selected)
		art(item.pics[0],Rect2(pos+Vector2(9,7),Vector2(96,90)))
		var line = item.get("tag","自建牌组  ·  "+item.kind)
		ThemeKit.label(self,item.name,pos.x+121,pos.y+43,245,25,CREAM,false,true)
		ThemeKit.label(self,line,pos.x+121,pos.y+77,277,19,ThemeKit.TEAL if selected else MUTED)
		if selected:
			ThemeKit.check_seal(self,Vector2(r.end.x-26,pos.y+29))
	# The loadout is still visible when the selected card set is on another page.
	Metal.trim_line(self,664,682,844,Color(EDGE,.66))
	ThemeKit.label(self,d.name,683,718,265,22,CREAM,false,true)
	ThemeKit.label(self,"%d 张" % d.counts.reduce(func(total,value):return total+value,0),953,717,95,21,ThemeKit.TEAL)
	ThemeKit.button(self,"deck_list",Rect2(1100,682,202,62),"查看牌表",ThemeKit.Role.NORMAL,false,true,21)
	ThemeKit.button(self,"decks",Rect2(1321,682,205,62),"管理牌组",ThemeKit.Role.NORMAL,false,true,21)
	Metal.trim_line(self,768,73,1454,EDGE)
	if m.strategy == m.Campaign.FESTIVAL:
		var host = g.THEMES[g.THEME_ART.find(m.journey.host(m.profile.year))]
		ThemeKit.label(self,"方境 %d 年   ·   %s主办     /     历届夺冠 %d 次" % [m.profile.year,host,m.profile.cups],76,836,1000,23,CREAM)
	elif m.strategy == m.Campaign.FLAGS:
		ThemeKit.label(self,"固定窄阵   7 × 5      ·      随机方境",74,836,530,22,MUTED)
	else:
		var realm = "随机方境" if m.realm_choice < 0 else g.THEMES[m.realm_choice]
		ThemeKit.button(self,"map",Rect2(74,790,235,70),MAPS[m.layout]+"  ›",ThemeKit.Role.NORMAL,false,true,22)
		ThemeKit.button(self,"realms",Rect2(326,790,266,70),realm+"  ›",ThemeKit.Role.NORMAL,false,true,22)
	if m.strategy != m.Campaign.FESTIVAL:
		var foe = "随机对手" if m.opponent < 0 else "对手  "+D.DECKS[m.opponent].name
		ThemeKit.button(self,"foe",Rect2(609,790,305,70),foe+"  ›",ThemeKit.Role.NORMAL,false,true,22)
	buttons.begin = Rect2(1100,784,426,82)
	var ready = "报名大典" if m.strategy==m.Campaign.FESTIVAL else "出战"
	menu_action(buttons.begin,ready,buttons.begin.has_point(mouse),true)


func draw_loadout():
	buttons.clear()
	var deck = m.profile.get_deck(m.deck)
	var rows = D.LIST.filter(func(k): return deck.counts[k]>0)
	rows.sort_custom(func(a,b):return C[a].c < C[b].c if C[a].c!=C[b].c else a<b)
	var split = ceili(rows.size()*.5)
	var text = D.action_text(deck.get("start",deck.get("tag","")))
	var pitch = mini(84, floori(566./split))
	var height = 150 + split*pitch + (58 if text!="" else 0)
	var top = floorf((900-height)*.5)
	draw_rect(ThemeKit.SHEET,Color("020812c9"))
	ThemeKit.panel(self,Rect2(74,top,1452,height))
	ThemeKit.label(self,deck.name,118,top+72,595,34,GOLD,false,true)
	ThemeKit.label(self,H.ALL[m.profile.hero].name+"   ·   %d 张" % D.DECK_SIZE,739,top+69,490,23,CREAM)
	ThemeKit.button(self,"close_list",Rect2(1275,top+23,208,62),"返回准备")
	Metal.trim_line(self,top+104,116,1367,ThemeKit.BRASS)
	for i in rows.size():
		var k = rows[i]
		var p = Vector2(116+int(i/split)*701,top+119+(i%split)*pitch)
		var mid_y = pitch*.5
		draw_line(p+Vector2(0,pitch-1),p+Vector2(654,pitch-1),Color(ThemeKit.LINE,.5),1.)
		var size = mini(pitch-10,62)
		art(k,Rect2(p+Vector2(0,(pitch-size)*.5),Vector2(size,size)))
		cost_badge(C[k].c,p+Vector2(93,mid_y),17.)
		ThemeKit.label(self,C[k].n,p.x+133,p.y+mid_y+8,226,23,CREAM,false,true)
		ThemeKit.label(self,D.type_line(k),p.x+365,p.y+mid_y+7,207,19,MUTED)
		ThemeKit.label(self,"× %d"%deck.counts[k],p.x+581,p.y+mid_y+8,72,22,GOLD)
	if text!="":
		ThemeKit.label(self,text,120,top+height-35,1359,22,ThemeKit.TEAL,true)


func collection():
	var picks = visible_decks()
	var total = picks.size()
	title_bar("我的牌组")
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
		for j in 3:
			art(item.pics[j], Rect2(x + 66 + 67 * j, 466, 55, 55))
			draw_rect(Rect2(x + 66 + 67 * j, 466, 55, 55), EDGE, false, 2)
	btn("earlier", Rect2(43, 345, 63, 75), "‹", false, page_start > 0, 33)
	btn("later", Rect2(1494, 345, 63, 75), "›", false, page_start + 4 < total, 33)
	var race = m.profile.hero
	btn("heroes", Rect2(135, 566, 346, 47), "英雄  ·  " + H.ALL[race].name + "    更换  ›", false, true, 19)
	mid(
		"%d / %d" % [int(page_start / 4) + 1, ceili(total / 4.)],
		490,
		597,
		620,
		18,
		MUTED
	)
	var owner = D.owner(d.counts)
	var ok = D.compatible(d.counts, race)
	if not ok:
		mid("需要" + H.ALL[owner].race + "英雄", 1090, 597, 400, 18, RED)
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


func settings():
	title_bar("游戏设置")
	btn("mixer", Rect2(1054, 47, 195, 61), "分项音量")
	btn("controls", Rect2(1266, 47, 220, 61), control_label())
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

	txt("%d / %d" % [draft.size(), D.DECK_SIZE], 1128, 182, 22, GOLD)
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
	cost_badge(d.c,Vector2(90,753),15.)
	txt(
		(
			d.n
			+ "   ·   "
			+ D.type_line(selected)
			+ "   ·   "
			+ D.RANKS[d.rank]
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
	rules.draw(self, D.mechanic(selected), Rect2(190, 776, 865, 66), 18)
	var active_slot = inspected != "" and deck_filter.menu == "" and modal == "" and inspecting_slot()
	if rules.ready(["deck", inspected, selected] if active_slot else [], m.tick):
		rules.notes(self, selected, buttons[inspected], false, 1100 if inspected.begins_with("add") else 1600, Vector2(245, 724))
	var legal = draft.all(func(k): return D.allowed(k, m.profile.hero))
	if not legal:
		mid("职业不匹配",1105,755,439,17,RED)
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
	if deck_open:
		deck_open = false
		buttons.clear()
		return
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
	if deck_open:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
			back()
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT or (e.button_index == MOUSE_BUTTON_LEFT and button_at(e.position) == "close_list"):
				back()
		return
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
					menu_focus = clampi(index + step, 0, HOME_ITEMS.size() - 1 if home_page else m.Campaign.MODES.size()-1)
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
	elif id.begins_with("hero_") and id.trim_prefix("hero_").is_valid_int():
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
		m.journey.resume_page(m)
		m.normal_layout = m.layout
		buttons.clear()
	elif id.begins_with("episode_"):
		m.journey.pick(m.strategy,int(id.trim_prefix("episode_")))
	elif id.begins_with("tour_path_"):
		m.journey.route = int(id.trim_prefix("tour_path_"))
	elif id == "hero_bio":
		m.book = true
		library.open_volume(8,H.ALL[trying].name+" ·")
		buttons.clear()
	elif id == "page_background":
		var page = m.Campaign.chapters(m.strategy)[m.journey.selected(m.strategy)]
		m.book = true
		library.open_volume(page.volume,page.topic)
		buttons.clear()
	elif id == "withdraw":
		modal = "withdraw"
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
				if modal == "withdraw":
					var old = m.profile.festival
					m.profile.festival = {}
					m.profile.year += 1
					if not m.save_options():
						m.profile.festival = old
						m.profile.year -= 1
						tip(m.profile.last_issue)
					modal = ""
					buttons.clear()
					return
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
			"mixer":
				m.settings_action(id)
				return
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
			"guide_toggle":
				m.guide.toggle(m)
			"deck_list":
				deck_open = true
				buttons.clear()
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
	btn("restore", Rect2(1038, 676, 147, 46), "撤销试穿", false, true, 17)
	if ids.size() > SHELF_SIZE:
		btn("shelf_prev", Rect2(1200, 676, 63, 46), "‹", false, shelf > 0)
		mid("%d / %d" % [shelf + 1, ceili(ids.size() / float(SHELF_SIZE))], 1265, 706, 143, 18)
		btn("shelf_next", Rect2(1422, 676, 63, 46), "›", false, start + SHELF_SIZE < ids.size())


func hero_room():
	title_bar("英 雄 殿 堂")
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
	btn("hero_bio",Rect2(1241,221,103,51),"小传",false,true,18)
	btn("hero_info", Rect2(1352, 221, 160, 51), "返回换装" if info_open else "技能与武器", false, true, 18)
	Metal.trim_line(self, 279, 1055, 443, EDGE)
	if not info_open:
		dressing_room()
	else:
		skill_art(trying, Vector2(1092, 361), 40.)
		txt(spec.skill, 1150, 353, 25, color)
		cost_badge(H.COST,Vector2(1126,327),15.)
		txt("间隔 1 次我方行动", 1150, 389, 18, MUTED)
		var split = spec.desc.length() if spec.desc.length() <= 24 else 16
		mid(spec.desc.left(split), 1022, 437, 517, 19)
		mid(spec.desc.substr(split), 1022, 462, 517, 19)
		draw_line(Vector2(1061, 480), Vector2(1500, 480), EDGE, 1.5)
		art(33 + trying, Rect2(1052, 506, 80, 80))
		cost_badge(w.c,Vector2(1067,521),15.)
		txt(w.n, 1150, 538, 24, GOLD)
		txt("攻击 %d    射程 %d    耐久 %d" % [w.atk, w.r, w.dur], 1150, 575, 19, MUTED)
		rules.draw(self, D.mechanic(33 + trying), Rect2(1050, 600, 461, 43), 18)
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
