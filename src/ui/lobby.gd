extends "res://src/ui/hud.gd"


func testing_deck():
	return m.tryout!=null and m.tryout.editing


func edit_race():
	if testing_deck(): return m.tryout.race
	return trying if section=="editor" and road.full() else m.profile.hero


func visible_decks():
	var items = D.ROUTES[m.profile.hero] + [0, 1, 2, 3]
	for j in m.profile.decks.size():
		items.append(D.PRESETS + j)
	return items


var trying = 0
var road = preload("res://src/ui/hero_road.gd").new()
var festival_view = preload("res://src/ui/festival_view.gd").new()
var board_model
const Wardrobe = preload("res://data/wardrobe.gd")
var outfit = Wardrobe.expand(0)
const HeroView = preload("res://src/ui/hero_view.gd")
var viewer = HeroView.new()
var turntable:
	get:
		return viewer.angle
	set(value):
		viewer.angle = value
var hero_from = "home"
var trials = {}
var tiles
var tile_key = []
var studio
var statue
var section = "home"
var slot = -1
var page_start = 0
var setup_drag = {}
var mode_slide = 0.
var mode_since = 0.
const Workshop = preload("res://src/ui/deck_workshop.gd")
var draft = []
var undo_decks = []
var last_added = -1
var original = []
var original_name = ""
var notice = ""
var expiry = 0.
var modal = ""
var category = 0
var input = LineEdit.new()
var hover = -1
var last_pick = 0
var return_to = "home"
const HOME_ITEMS = [
	["modes", "开始游戏"], ["heroes", "英雄殿堂"], ["decks", "我的牌组"], ["book", "游戏百科"],
	["settings", "游戏设置"], ["exit", "退出游戏"]
]
var menu_focus = -1
var deck_open = false
const FX = ["落叶与树影", "飘雪与寒雾", "沙尘与阵风", "萤光与星辉"]


func _ready():
	super()
	add_child(input)
	input.position = Vector2(1125, 82)
	input.size = Vector2(410, 52)
	ThemeKit.input_style(input,bold,23)
	input.max_length = 12
	input.placeholder_text = "输入牌组名称"
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.text_submitted.connect(func(_s): input.release_focus())
	input.hide()
	deck_filter.changed.connect(func(): expiry = 0)


func release_studio():
	if board_model != null:
		board_model.surface.queue_free()
		board_model = null
	if studio != null:
		studio.queue_free()
		studio = null
		statue = null


func go(next):
	if section in ["setup","decks"] and next in ["heroes","decks","editor"] and next!=section:
		saved_rows[section] = [m.strategy,m.profile.hero,m.deck,page_start]
	if next=="home": saved_rows.clear()
	if next=="home" and festival_view.playing:festival_view.reset()
	# Return from editing to the same archived championship or deck comparison.
	var parent="decks" if road.page=="versions" else "heroes"
	var road_edit = road.full() and ((section==parent and next=="editor") or (section=="editor" and next==parent))
	if not road_edit: road.page=""
	mode_slide = 0.
	setup_drag.clear()
	deck_open = false
	pressed_id = ""
	if road_edit: viewer.cancel()
	else: viewer.reset()
	rules.ready([], m.tick)
	menu_focus = -1
	keyboard_id = ""
	if section == "editor":
		input.release_focus()
	section = next
	if tiles != null and section != "heroes":
		tiles.queue_free()
		tiles = null
		tile_key.clear()
	if section not in ["heroes","decks","setup"]:
		release_studio()
	input.visible = section == "editor" and not testing_deck()
	modal = ""
	buttons.clear()
	expiry = 0
	hover = -1
	if next == "setup":
		sync_setup()
	elif next == "decks":
		var race = m.profile.hero
		build_model(race,Wardrobe.expand(m.profile.outfits[race],race),HeroView.DECK_RECT)
		if m.deck >= 4 and m.deck < D.PRESETS and D.deck_race(m.deck) != m.profile.hero:
			m.deck = D.change_race(m.deck, m.profile.hero)
		page_start = int(maxi(0, visible_decks().find(m.deck)) / 4) * 4
	if next in saved_rows:
		var row=saved_rows[next]
		saved_rows.erase(next)
		if row.slice(0,3)==[m.strategy,m.profile.hero,m.deck]:
			var last=maxi(0,ready_decks().size()-CampaignView.ROWS) if next=="setup" else maxi(0,(visible_decks().size()-1)/4*4)
			page_start=mini(row[3],last)


func tip(text):
	notice = text
	expiry = m.tick + 2.4


func menu():
	if section in ["heroes", "editor", "setup", "decks"]:
		playmat()
	elif section != "home":
		draw_rect(Rect2(0, 0, 1600, 900), Color("071325c9"))
		draw_texture_rect(shadow_map, Rect2(40, -220, 1520, 1300), false, Color("09101daa"))
	match section:
		"home":
			home()
		"setup":
			setup()
		"heroes":
			hero_room()
		"decks":
			collection()
		"settings":
			settings()
		"editor":
			editor()
	if expiry > m.tick and modal == "" and not deck_open and section not in ["editor","decks","heroes"]:
		var y = 96 if section == "home" else 25
		ThemeKit.badge(self, Rect2(446,y,708,54), notice, ThemeKit.GOLD,21)
	if deck_open:
		draw_loadout()
	if modal == "inspect":
		Workshop.detail(self)
	elif modal != "":
		confirmation()


func battle_options():
	if modal=="abandon_festival":confirmation()
	else:super.battle_options()

func confirmation():
	if modal == "leave_closet":
		var who = H.ALL[trials.keys()[0]].name if trials.size() == 1 else "%d 位英雄" % trials.size()
		ThemeKit.shade(self,Rect2(473,340,654,220))
		ThemeKit.label(self,"返回前保存%s的装扮吗？" % who,496,419,608,30,GOLD,true,true)
		ThemeKit.button(self,"no",Rect2(508,460,180,62),"继续试穿",ThemeKit.Role.LINK,false,true,21)
		ThemeKit.button(self,"yes",Rect2(710,460,180,62),"不保存",ThemeKit.Role.NORMAL,false,true,21)
		ThemeKit.button(self,"keep_all",Rect2(912,460,180,62),"保存",ThemeKit.Role.PRIMARY,false,true,22)
		return
	var picking = modal == "keep_trials"
	var heading = "放弃这次编辑？"
	var message = "返回英雄之路后，未保存的改动会丢失。" if road.full() else "返回牌组列表后，未保存的改动会丢失。"
	if road.page=="versions": message="返回版本战绩后，未保存的改动会丢失。"
	if testing_deck(): message="返回结算，保留上场牌组。"
	if pending_origin!="": message="未保存的改动会丢失。"
	var accept = "放弃改动"
	var secondary = "继续编辑"
	var save_label = ""
	match modal:
		"abandon_festival":
			heading="放弃本届大典？"
			message="本届大典将结束并记为退赛，已获战术和正赛胜场会保留。"
			accept="确认退赛"
			secondary="取消"
		"delete":
			heading = "删除「"+m.profile.get_deck(m.deck).name+"」？"
			message = "删除后无法恢复。"
			accept = "删除牌组"
			secondary = "取消"
		"keep_trials":
			heading = "选用%s出战？" % H.ALL[trying].name
			message = "其他英雄也有试穿的装扮。"
			save_label = "保存全部装扮"
			accept = "仅保存当前英雄"
			secondary = "继续试穿"
		"empty":
			heading = "清空这套牌？"
			message = "移除编辑中的 %d 张牌。保存后才会替换原牌组。" % draft.size()
			accept = "清空牌组"
	ThemeKit.shade(self,Rect2(393,291,814,318))
	ThemeKit.label(self,heading,427,370,746,32,GOLD,true,true)
	ThemeKit.label(self,message,426,432,748,22,CREAM,true)
	if picking:
		ThemeKit.button(self,"no",Rect2(422,501,185,67),secondary,ThemeKit.Role.LINK,false,true,22)
		ThemeKit.button(self,"yes",Rect2(620,501,251,67),accept,ThemeKit.Role.DANGER_ACTION,false,true,22)
		ThemeKit.button(self,"keep_all",Rect2(888,501,282,67),save_label,ThemeKit.Role.PRIMARY,false,true,23)
	else:
		ThemeKit.button(self,"no",Rect2(502,501,278,67),secondary)
		ThemeKit.button(self,"yes",Rect2(821,501,278,67),accept,ThemeKit.Role.DANGER_ACTION)


func ask(kind):
	viewer.cancel()
	input.release_focus()
	input.hide()
	modal = kind
	buttons.clear()


func remember_look():
	if outfit == Wardrobe.expand(m.profile.outfits[trying],trying):
		trials.erase(trying)
	else:
		trials[trying] = outfit.duplicate()


func save_looks(pick, all_heroes, stay_in_hall = false):
	var race = m.profile.hero
	var before = m.deck
	var previous = m.profile.outfits.duplicate(true)
	for id in trials:
		if all_heroes or id == trying:
			m.profile.outfits[id] = Wardrobe.compact(trials[id])
	if pick:
		if 4 <= m.deck and m.deck < D.PRESETS:
			m.deck = D.change_race(m.deck,trying)
		m.profile.hero = trying
	modal = ""
	buttons.clear()
	if not m.save_options():
		m.deck = before
		m.profile.hero = race
		m.profile.outfits = previous
		tip("装扮没能保存，试穿已保留" if not trials.is_empty() else "未能选用英雄，请检查存档")
		return
	if stay_in_hall:
		trials.erase(trying)
		expiry = 0.
		return
	trials.clear()
	go(hero_from)
	tip("已选用"+H.ALL[trying].name if pick else "装扮已保存")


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


const Wordmark = preload("res://src/ui/wordmark.gd")


func cover_lights():
	var t = m.tick
	for j in 13:
		var fall = fposmod(j * .423 + t * (.067 + .008 * (j % 4)), 1.)
		var phase = j + t * 2.6
		var p = Vector2(545 + (j * 68) % 620 + 469 * fall + 51 * sin(phase), 950 * fall - 30)
		var axis = Vector2.from_angle(.56 + .7 * sin(phase * .85)) * (5 + j % 5)
		var side = axis.orthogonal() * maxf(.035, absf(cos(phase)) * .45)
		draw_colored_polygon(PackedVector2Array([p + axis, p + side, p - axis, p - side]), Color(Color("ffe57b" if j % 3 else "ff992f"), .74 * sin(PI * fall)))


func home_items():
	if m.profile.guide_enabled and not m.profile.guide_done:
		var done = m.journey.Tutorial.count(m.profile.lesson_mask)
		var title = "开始第一局" if done == 0 else "继续引导   %d / 5"%done
		return [["tutorial",title],["modes","其他模式"]] + HOME_ITEMS.slice(1)
	return HOME_ITEMS


func home():
	if m.animals:
		cover_lights()
	# Preserve the hand-painted centre of the poster and quiet only its left edge.
	wash(Rect2(0,0,435,900),Color("051322fa"),Color("061526d6"))
	wash(Rect2(435,0,308,900),Color("061526d6"),Color("06152600"))
	wash(Rect2(0,724,1600,176),Color("060d1a00"),Color("050b1877"),true)
	Wordmark.draw(self,m.tick,m.animals and not m.profile.reduced_motion)
	var items = home_items()
	var newcomer = items[0][0] == "tutorial"
	for index in items.size():
		var item = items[index]
		var i = index - int(newcomer)
		var r = Rect2(88,335,404,84)
		if i == -1:
			r = Rect2(88,309,404,84)
		elif i == 0 and newcomer:
			r = Rect2(92,403,396,54)
		elif i in [1,2,3]:
			r = Rect2(92,467+(i-1)*73,396,67)
		elif i >= 4:
			r = Rect2(89+(i-4)*204,733,194,61)
		buttons[item[0]] = r
		var hot = menu_focus == index if menu_focus >= 0 else r.has_point(mouse)
		if index == 0:
			menu_action(r,item[1],hot,true)
			continue
		if i == 0:
			ThemeKit.label(self,item[1],r.position.x,r.get_center().y+8,r.size.x,22,GOLD if hot else CREAM,true)
			arrow(r.get_center()+Vector2(76,0),GOLD if hot else MUTED)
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


var saved_rows = {}
var from_review = false
var pending_origin = ""


func restore_review():
	from_review=false
	go("home")
	m.screen="battle"
	if not m.result_only: m.world.show()


func origin():
	if from_review: return "result"
	if section=="editor" and testing_deck(): return ""
	if section=="heroes" or (section=="editor" and road.page=="crowns"):
		if hero_from=="decks": return return_to
		if road.full(): return hero_from
	if section=="editor" or (section=="decks" and road.full()):
		return return_to
	return ""


func shortcut():
	var target=origin()
	if target=="": return
	var label={"home":"主菜单","setup":"返回出战准备","result":"返回结算"}.get(target,"")
	if label=="": return
	var box=Rect2(1290,29,255,59)
	if section=="editor": box=Rect2(1133,28,260,52)
	ThemeKit.button(self,"nav_origin",box,label,ThemeKit.Role.LINK,false,true,22)


func return_origin(target):
	if section=="editor" and (input.text!=original_name or draft!=original):
		pending_origin=target
		ask("discard")
		return
	if (section=="heroes" or road.page=="crowns") and not trials.is_empty():
		pending_origin=target
		ask("leave_closet")
		return
	if target=="result":
		m.journey.review=-1
		restore_review()
	elif target in ["setup","home"]: go(target)


func menu_backdrop():
	draw_rect(Rect2(16,16,1568,868),Color("08172994"))
	ThemeKit.button(self,"prev",Rect2(46,28,150,62),"‹  复盘" if from_review and road.compare<0 else "‹  返回",ThemeKit.Role.LINK)
	shortcut()


func title_bar(s):
	menu_backdrop()
	wings(Vector2(800,58),125,90,EDGE)
	ThemeKit.label(self,s,450,73,700,ThemeKit.TITLE,GOLD,true,true)


func ready_decks():
	var picks = visible_decks()
	return picks.filter(func(i): return i < D.PRESETS or D.compatible(m.profile.get_deck(i).counts, m.profile.hero))


func sync_setup():
	if not CampaignView.custom_loadout(m):
		release_studio()
		return
	var picks = ready_decks()
	if m.deck not in picks:
		m.deck = picks[0]
	page_start = clampi(picks.find(m.deck)-2,0,maxi(0,picks.size()-CampaignView.ROWS))
	var race = m.profile.hero
	viewer.reset()
	build_model(race,Wardrobe.expand(m.profile.outfits[race],race),CampaignView.HERO_RECT)


func choice_frame(id, r, selected):
	buttons[id] = r
	ThemeKit.field(self,r,selected,r.has_point(mouse),pressing(id))


func _draw():
	festival_view.stage.gilt.clear()
	super._draw()


func setup():
	if m.journey.modern(m) and festival_view.fullscreen(m.profile.saga.run):
		festival_view.show(self)
		return
	title_bar("出战准备")
	if CampaignView.tabs(self):
		return
	setup_hero()
	setup_decks()
	ThemeKit.button(self,"road_setup",Rect2(1311,29,229,59),"英雄之路",ThemeKit.Role.NORMAL,false,true,20)
	Metal.trim_line(self,768,60,1480,EDGE)
	CampaignView.board_preview(self)
	buttons.begin = Rect2(1100,784,426,82)
	menu_action(buttons.begin,"出战",buttons.begin.has_point(mouse),true)


func setup_hero():
	var race = m.profile.hero
	var spec = H.ALL[race]
	var area = CampaignView.HERO_RECT
	var tint = Color(spec.hue)
	CampaignView.heading(self,"英雄",438,554)
	draw_texture_rect(shadow_map,area.grow(90),false,Color(tint,.44))
	var center = area.get_center()
	for radius in [179,187]:
		draw_arc(center,radius,0,TAU,96,Color(tint,.42),1.5,true)
	for j in 12:
		jewel(center+Vector2.from_angle(j*TAU/12.)*183.,5 if j%3==0 else 3,tint)
	road.rings(self,race,center,173)
	var title=road.Path.title(road.Path.read(m.profile.saga,race),race)
	ThemeKit.label(self,title if title!="" else spec.role,470,185,490,19,GOLD,true,true)
	ThemeKit.label(self,spec.name,470,223,490,32,CREAM,true,true)
	draw_set_transform(viewer.floor_point(area),0,Vector2(1,.19))
	draw_circle(Vector2.ZERO,140,Color(INK,.9))
	for radius in [135,143]:
		draw_arc(Vector2.ZERO,radius,0,TAU,96,tint,2.)
	draw_set_transform(Vector2.ZERO)
	draw_model(area)
	for step in [-1,1]:
		var id = "hero_"+str(posmod(race+step,H.ALL.size()))
		var r = Rect2(682+step*239,386,66,84)
		buttons[id] = r
		var hot = r.has_point(mouse) or keyboard_id == id
		var p = r.get_center() + Vector2.DOWN*(2 if pressing(id) else 0)
		draw_circle(p,29,ThemeKit.HOVER if hot else ThemeKit.INSET,true,-1.,true)
		draw_circle(p,29,GOLD if hot else ThemeKit.LINE,false,1.5,true)
		arrow(p+Vector2.RIGHT*step*4,GOLD,step)
	skill_art(race,Vector2(508,690),32.)
	cost_badge(H.COST,Vector2(532,665),15.)
	ThemeKit.label(self,spec.skill,566,668,390,22,GOLD,false,true)
	rules.draw(self,spec.desc,Rect2(566,680,391,61),20,true)


func setup_decks():
	var picks = ready_decks()
	var count = CampaignView.ROWS
	CampaignView.heading(self,"牌组",1025,485)
	for j in mini(count,picks.size()-page_start):
		var id = picks[page_start+j]
		var item = m.profile.get_deck(id)
		var r = Rect2(1025,171+j*98,487,86)
		var pos = r.position
		var selected = m.deck == id
		choice_frame("pick"+str(id),r,selected)
		art(item.pics[0],Rect2(pos+Vector2(8,7),Vector2(87,72)))
		ThemeKit.label(self,item.name,pos.x+113,pos.y+37,309,23,CREAM,false,true)
		ThemeKit.label(self,item.get("tag",item.kind),pos.x+113,pos.y+68,355,18,ThemeKit.TEAL if selected else MUTED)
		if selected:
			ThemeKit.check_seal(self,Vector2(r.end.x-32,pos.y+31),14.)
	if picks.size() > count:
		var track = Rect2(1531,225,5,370)
		var size_y = track.size.y*count/picks.size()
		var at = track.position.y+(track.size.y-size_y)*page_start/(picks.size()-count)
		draw_rect(track,ThemeKit.INSET)
		Metal.cut(self,Rect2(1530,at,7,size_y),3,ThemeKit.TEAL)
		for step in [-1,1]:
			var id = "earlier" if step<0 else "later"
			var r = Rect2(1512,386+step*216,48,48)
			var enabled = page_start>0 if step<0 else page_start+count<picks.size()
			if enabled:
				buttons[id] = r
			var p = r.get_center()
			var color = (GOLD if r.has_point(mouse) else CREAM) if enabled else ThemeKit.LINE
			draw_polyline(PackedVector2Array([p+Vector2(-8,-4*step),p+Vector2(0,4*step),p+Vector2(8,-4*step)]),color,2.5,true)
	ThemeKit.button(self,"deck_list",Rect2(1025,678,236,66),"查看牌表",ThemeKit.Role.NORMAL,false,true,21)
	ThemeKit.button(self,"decks",Rect2(1277,678,235,66),"管理牌组",ThemeKit.Role.NORMAL,false,true,21)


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
	var owner = D.owner(deck.counts)
	ThemeKit.label(self,(H.ALL[owner].race if owner>=0 else "通用")+"   ·   %d 张" % D.DECK_SIZE,739,top+69,490,23,CREAM)
	ThemeKit.button(self,"close_list",Rect2(1275,top+23,208,62),"返回准备" if section=="setup" else "返回牌组")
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
	if road.page=="versions": road.history(self)
	else: Workshop.collection(self)


func setting_toggle(id, label, x, y, on, yes = "开", no = "关"):
	ThemeKit.label(self,label,x,y+40,301,23,CREAM)
	ThemeKit.button(self,id,Rect2(x+343,y,249,62),yes if on else no,ThemeKit.Role.TOGGLE,on,true,22)


func settings():
	title_bar("游戏设置")
	ThemeKit.button(self,"controls",Rect2(1275,27,225,62),control_label(),ThemeKit.Role.NORMAL,false,true,22)
	ThemeKit.panel(self,Rect2(94,130,688,650),ThemeKit.LINE)
	ThemeKit.panel(self,Rect2(815,130,688,650),ThemeKit.LINE)
	ThemeKit.label(self,"画面与声音",141,195,529,27,GOLD,false,true)
	ThemeKit.label(self,"战斗与提示",860,195,529,27,GOLD,false,true)
	for x in [140,860]:
		Metal.trim_line(self,222,x,592,ThemeKit.LINE)
		draw_line(Vector2(x,465),Vector2(x+592,465),ThemeKit.LINE,1.)
	if m.handheld:
		ThemeKit.label(self,"屏幕方向",140,292,288,23,CREAM)
		ThemeKit.label(self,"横屏",483,292,249,22,ThemeKit.SUB,true)
	else:
		setting_toggle("option0","屏幕模式",140,253,get_window().mode==Window.MODE_FULLSCREEN,"全屏","窗口")
	setting_toggle("option5","天气与环境特效",140,346,m.environment_enabled)
	setting_toggle("option1","声音",140,494,not m.quiet)
	ThemeKit.label(self,"总音量",140,625,158,23,CREAM)
	ThemeKit.button(self,"minus",Rect2(290,584,66,62),"−",ThemeKit.Role.NORMAL,false,m.profile.volume>0,26)
	for n in 10:
		draw_rect(Rect2(379+18*n,604,14,21),ThemeKit.TEAL if n<m.profile.volume/10. else ThemeKit.LINE)
	ThemeKit.label(self,"%d%%" % m.profile.volume,564,625,78,21,GOLD,true)
	ThemeKit.button(self,"louder",Rect2(666,584,66,62),"＋",ThemeKit.Role.NORMAL,false,m.profile.volume<100,25)
	ThemeKit.button(self,"mixer",Rect2(140,682,592,62),"分项音量    ›",ThemeKit.Role.NORMAL,false,true,22)
	setting_toggle("option3","战斗动画",860,253,m.haste,"快速  ×2","标准  ×1")
	var levels = ["关闭","轻柔","标准"]
	for i in [4,6,7]:
		var y = {4:346,6:488,7:574}[i]
		var choices = ["淡","标准","清晰"] if i==4 else levels
		var label = {4:"方境格线",6:"受击与低血提示",7:"重击震屏"}[i]
		var value = {4:m.grid_level,6:m.profile.flash,7:m.profile.shake}[i]
		ThemeKit.label(self,label,860,y+40,200,23,CREAM)
		for j in 3:
			ThemeKit.tabs(self,"level_%d_%d" % [i,j],Rect2(1069+130*j,y,123,61),choices[j],value==j,20)
	setting_toggle("reduce_motion","减弱动效",860,681,m.profile.reduced_motion)
	if m.profile.saga.run.get("phase","") not in ["","report"]:
		ThemeKit.button(self,"abandon_festival",Rect2(1040,27,212,62),"放弃本届大典",ThemeKit.Role.DANGER_ACTION,false,true,22)
	if festival_view.playing:
		ThemeKit.button(self,"festival_home",Rect2(657,804,286,61),"返回主菜单",ThemeKit.Role.EXIT,false,true,23)
	if m.profile.last_issue != "":
		ThemeKit.label(self,m.profile.last_issue,103,883 if festival_view.playing else 839,1394,20,ThemeKit.DANGER,true)


func section_is_editor():
	return section == "editor" and modal == ""


func edit_deck(idx, copy = false, seed_deck = null):
	slot = idx - D.PRESETS if idx >= D.PRESETS and not copy else -1
	draft = []
	undo_decks.clear()
	last_added = -1
	category = 0
	deck_filter.reset()
	if seed_deck != null:
		draft = seed_deck.cards.duplicate()
		original_name = seed_deck.name
	elif idx >= 0:
		var item = D.preset(idx,trying) if road.full() and idx<D.PRESETS else m.profile.get_deck(idx)
		for k in D.LIST:
			for j in item.counts[k]:
				draft.append(k)
		original_name = item.name if slot >= 0 else item.name.left(9) + "·副本"
	else:
		original_name = "新牌组 " + str(m.profile.decks.size() + 1)
	if slot < 0:
		original_name = Workshop.free_name(self,original_name)
	input.text = original_name
	original = draft.duplicate()
	last_pick = draft[0] if draft.size() else 0
	go("editor")


func editor():
	Workshop.editor(self)


func remember_draft():
	undo_decks.append(draft.duplicate())
	if undo_decks.size() > 40:
		undo_decks.pop_front()
	last_added = -1


func add_card(k):
	if k not in D.LIST:
		return
	last_pick = k
	var reason = Workshop.unavailable(self,k)
	if reason != "":
		tip(reason)
		return
	remember_draft()
	last_added = draft.size()
	draft.append(k)
	tip("已加入「%s」    %d / %d" % [C[k].n,draft.count(k),D.cap(k)])


func cut_card(i):
	if i < 0 or i >= draft.size():
		return
	remember_draft()
	last_pick = draft[i]
	draft.remove_at(i)
	tip("已移除「"+C[last_pick].n+"」")


func persist():
	var reason = Workshop.issue(self)
	if reason != "":
		tip(reason)
		return
	var label = input.text.strip_edges()
	var quantities = []
	quantities.resize(D.CARDS.size())
	quantities.fill(0)
	for k in draft:
		quantities[k] += 1
	if not D.compatible(quantities,edit_race()):
		tip("请检查牌组张数、职业和同名牌上限")
		return
	if testing_deck():
		m.tryout.finish_editor(m,quantities)
		return
	var old = m.profile.decks.duplicate()
	var old_saga = m.profile.saga
	var before = m.deck
	var before_hero = m.profile.hero
	var item = m.profile.make_deck(label, quantities)
	if slot < 0:
		if m.profile.decks.size() >= m.profile.LIMIT:
			return
		m.profile.decks.append(item)
		m.deck = m.profile.decks.size() + D.PRESETS - 1
	else:
		if old[slot].has("styles"): item.styles=old[slot].styles.duplicate()
		m.profile.decks[slot] = item
		m.deck = slot + D.PRESETS
	m.profile.hero = edit_race()
	m.profile.saga = old_saga.duplicate(true)
	road.Path.track_deck(m.profile,m.profile.hero,m.deck,old[slot].counts if slot>=0 else [])
	if not m.save_options():
		m.profile.saga = old_saga
		m.profile.decks = old
		m.deck = before
		m.profile.hero = before_hero
		tip("保存失败，已保留本次编辑")
		return
	if road.full(): road.deck=m.deck
	finish_editor()
	tip("已保存并选用「" + label + "」")


func finish_editor():
	if testing_deck():
		m.tryout.finish_editor(m)
	elif road.page=="versions":
		go("decks")
	elif road.full():
		go("heroes")
		show_model()
	else:
		go("decks")


func back():
	pending_origin=""
	if section in ["heroes","decks"] and modal=="" and road.back(self): return
	if section=="settings" and festival_view.playing and modal=="":
		go("setup")
		return
	if section=="setup" and m.journey.modern(m) and festival_view.back(self):
		buttons.clear()
		return
	if deck_open:
		deck_open = false
		buttons.clear()
		return
	if modal != "":
		modal = ""
		buttons.clear()
		input.visible = section == "editor" and not testing_deck()
		return
	if section == "editor" and (input.text != original_name or draft != original):
		ask("discard")
		return
	if section == "heroes" and not trials.is_empty():
		ask("leave_closet")
		return
	match section:
		"heroes":
			go(hero_from)
		"setup":
			go("home")
		"editor":
			finish_editor()
		"decks":
			go(return_to)
		_:
			go("home")


func scroll_decks(step):
	page_start = clampi(page_start+step,0,maxi(0,ready_decks().size()-CampaignView.ROWS))
	buttons.clear()


func mode_offset():
	if m.profile.reduced_motion:
		return 0.
	return mode_slide * (1.-smoothstep(0.,.2,m.tick-mode_since))


func step_mode(step):
	var order = CampaignView.ORDER
	var i = posmod(order.find(m.strategy)+step,order.size())
	if m.strategy != order[i]:
		m.sound.fx("tap")
		select_mode(order[i])


func select_mode(target):
	var order = CampaignView.ORDER
	var distance = order.find(target)-order.find(m.strategy)
	var half = order.size()*.5
	mode_slide = wrapf(mode_offset()+distance,-half,half)
	mode_since = m.tick
	m.strategy = target
	festival_view.reset()
	festival_view.race = -1
	m.journey.resume_page(m)
	m.normal_layout = m.layout
	sync_setup()
	buttons.clear()


func step_hero(step):
	if m.strategy == m.Campaign.TUTORIAL:
		m.journey.lesson = posmod(m.journey.lesson+step,m.journey.Tutorial.LESSONS.size())
		keyboard_id = "learn_"+str(m.journey.lesson)
	elif CampaignView.custom_loadout(m):
		activate("hero_"+str(posmod(m.profile.hero+step,H.ALL.size())))


# Touch events arrive here as mouse events too. Defer a row click until release
# so dragging the list never changes the deck that will be taken into battle.
func setup_input(e):
	if festival_view.report.shown!="" and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var id=button_at(e.position)
		if festival_view.report.popup.has_point(e.position) or (festival_view.report.pinned!="" and not id.begins_with("cup:summary:")):
			festival_view.report.close()
			return true
	if m.journey.modern(m) and festival_view.signup_input(self,e):
		return true
	if m.journey.modern(m) and festival_view.fullscreen(m.profile.saga.run):
		if festival_view.stage.map_input(self,e):
			return true
		setup_drag.clear()
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		setup_drag.clear()
		match e.keycode:
			KEY_UP, KEY_DOWN: step_mode(1 if e.keycode == KEY_DOWN else -1)
			KEY_LEFT, KEY_RIGHT: step_hero(1 if e.keycode == KEY_RIGHT else -1)
			KEY_ENTER, KEY_KP_ENTER:
				if m.journey.modern(m):
					for key in buttons:
						if key in ["cup:open","cup:resume","cup:again"] or key.begins_with("cup:fight:"):
							activate(key)
							break
				else: activate("begin")
			_: return false
		return true
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):
		return false
	if not setup_drag.is_empty():
		var delta = e.position-setup_drag.start
		var lane = setup_drag.lane
		if e is InputEventMouseMotion or (e.button_index == MOUSE_BUTTON_LEFT and not e.pressed):
			if lane == "decks":
				var rows = roundi(-delta.y/88.)
				if rows != setup_drag.rows:
					scroll_decks(rows-setup_drag.rows)
					setup_drag.rows = rows
			if delta.length() > 18:
				setup_drag.moved = true
			if e is InputEventMouseButton:
				var drag = setup_drag
				setup_drag = {}
				if not e.canceled:
					if lane == "hero" and absf(delta.x)>48:
						step_hero(-signi(int(delta.x)))
					elif lane == "modes" and absf(delta.y)>45:
						step_mode(-signi(int(delta.y))*maxi(1,roundi(absf(delta.y)/98.)))
					elif not drag.moved and drag.id != "" and button_at(e.position)==drag.id:
						activate(drag.id)
			return true
		setup_drag.clear()
	if not e is InputEventMouseButton or not e.pressed:
		return false
	var lane = ""
	if CampaignView.MODES_RECT.has_point(e.position):
		lane = "modes"
	elif CampaignView.custom_loadout(m):
		if CampaignView.DECKS_RECT.has_point(e.position):
			lane = "decks"
		elif CampaignView.HERO_RECT.grow(6).has_point(e.position):
			lane = "hero"
	elif m.strategy == m.Campaign.TUTORIAL and button_at(e.position).begins_with("learn_"):
		lane = "lessons"
	if lane == "":
		return false
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var step = 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
		if lane == "decks": scroll_decks(step)
		elif lane == "modes": step_mode(step)
		else: step_hero(step)
		return true
	if e.button_index == MOUSE_BUTTON_LEFT:
		setup_drag = {"lane":lane,"start":e.position,"id":button_at(e.position),"rows":0,"moved":false}
		return true
	return false


func handle(e):
	if deck_open:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
			back()
		elif e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_RIGHT or (e.button_index == MOUSE_BUTTON_LEFT and button_at(e.position) == "close_list"):
				back()
		return
	if section == "setup" and modal == "" and setup_input(e):
		return
	if e is InputEventMouseMotion:
		menu_focus = -1
	if section == "heroes" and modal == "":
		if not road.full() and viewer.mouse(e):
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
			elif section == "home":
				var items = home_items()
				var index = maxi(menu_focus,0)
				if e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
					var step = -1 if e.keycode in [KEY_LEFT, KEY_UP] else 1
					menu_focus = clampi(index + step, 0, items.size() - 1)
				elif e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
					activate(items[index][0])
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
	if input.has_focus() and button_at(e.position)=="prev":
		input.release_focus()
		return
	input.release_focus()
	var id = button_at(e.position)
	if section=="heroes" and road.page=="crowns" and road.trophy.shown!="":
		if road.trophy.popup.has_point(e.position) or (road.trophy.pinned!="" and id==""):
			road.trophy.close()
			return
	if section_is_editor() and deck_filter.handle(id):
		if id!="":
			m.sound.fx("tap")
		buttons.clear()
		return
	if id == "":
		return
	if modal != "" and id not in ["yes","no","keep_all","detail_add","detail_remove"]:
		return
	if section == "heroes" and e.double_click and id == "race"+str(trying):
		m.sound.fx("tap")
		if trying != m.profile.hero or trying in trials:
			save_looks(true,false,true)
		return
	activate(id)


func activate(id):
	if id=="nav_origin" and modal=="":
		return_origin(origin())
		return
	if pending_origin!="" and id in ["yes","keep_all"]:
		var target=pending_origin
		pending_origin=""
		if modal=="discard":
			finish_editor()
			return_origin(target)
		elif modal=="leave_closet":
			if id=="keep_all": save_looks(false,true)
			else: trials.clear()
			if trials.is_empty() and section!=target: return_origin(target)
		return
	if id=="festival_home" and section=="settings" and festival_view.playing and modal=="":
		go("home")
		return
	if id=="abandon_festival":
		ask(id)
		return
	if modal=="abandon_festival":
		if id=="no":
			modal=""
			buttons.clear()
		elif id=="yes" and m.journey.save_change(m,m.profile.saga.rev,"leave"):
			m.lobby()
			m.strategy=m.Campaign.FESTIVAL
			festival_view.reset()
			go("setup")
		return
	if id.begins_with("road:"):
		road.activate(self,id.trim_prefix("road:"))
		return
	if id=="road_setup":
		var selected_race=m.profile.hero
		if m.journey.modern(m): selected_race=m.profile.saga.run.get("race",festival_view.race)
		activate("heroes")
		activate("race"+str(selected_race))
		road.page="home"
		road.reset(self)
		return
	if section=="setup" and m.journey.modern(m):
		if festival_view.prompt!="" and id not in ["cup:yes","cup:cancel","prev"]: return
		if id.begins_with("cup:"):
			if not buttons.has(id): return
			if id.begins_with("cup:pack_card:"):return
			if not festival_view.stage.showing_map or id.get_slice(":",1) not in ["branch","trial","route","node","yes","cancel","hazard"]:
				festival_view.fx.tap(self,id,buttons[id])
			buttons.clear()
			m.sound.fx("tap")
			festival_view.activate(self,id.trim_prefix("cup:"))
			return
	if id in ["mode_up","mode_down"]:
		step_mode(-1 if id == "mode_up" else 1)
		return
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
	elif id.begins_with("race"):
		trying = int(id.substr(4))
		road.reset(self)
		viewer.reset()
		expiry = 0.
		outfit = trials.get(trying,Wardrobe.expand(m.profile.outfits[trying],trying)).duplicate()
		shelf = 0
		show_model()
	elif id.begins_with("socket_"):
		var previous = socket
		socket = int(id.trim_prefix("socket_"))
		if not viewer.manual and socket == Wardrobe.BACK:
			turntable = 1.08
		elif not viewer.manual and previous == Wardrobe.BACK:
			turntable = HeroView.DEFAULT_ANGLE
		shelf = 0
		refresh_tiles()
	elif id in ["shelf_prev", "shelf_next"]:
		shelf += 1 if id == "shelf_next" else -1
		refresh_tiles()
	elif section == "heroes" and id.begins_with("look") and id.substr(4).is_valid_int():
		var group = int(id.substr(4))
		if group in Wardrobe.SETS and outfit.count(group) != Wardrobe.SLOTS.size():
			expiry = 0.
			outfit = Wardrobe.expand(group, trying)
			show_model()
	elif id.begins_with("wear_"):
		var params = id.split("_")
		var pick = int(params[2])
		if int(params[1]) == socket and Wardrobe.items(trying, socket).has(pick):
			outfit[socket] = pick
			show_model()
	elif id == "restore":
		expiry = 0.
		outfit = Wardrobe.expand(m.profile.outfits[trying], trying)
		show_model()
	elif id == "reset_view":
		viewer.reset()
	elif id == "match_hero" or (id.begins_with("hero_") and id.trim_prefix("hero_").is_valid_int()):
		var race = D.owner(m.profile.get_deck(m.deck).counts) if id == "match_hero" else int(id.trim_prefix("hero_"))
		if race < 0 or race >= H.ALL.size():
			return
		var old_hero = m.profile.hero
		var old_deck = m.deck
		if m.deck >= 4 and m.deck < D.PRESETS:
			m.deck = D.change_race(m.deck,race)
		m.profile.hero = race
		if section == "setup":
			if old_hero != race and m.deck not in D.ROUTES[race]:
				m.deck = D.ROUTES[race][0]
			sync_setup()
		buttons.clear()
		if not m.save_options():
			m.profile.hero = old_hero
			m.deck = old_deck
			if section == "setup":
				sync_setup()
			tip("更换失败，已保留原英雄和牌组")
		elif section == "decks":
			go("decks")
			tip("已选用"+H.ALL[race].name)
	elif id == "tutorial":
		m.strategy = m.Campaign.TUTORIAL
		m.journey.recommend(m)
		m.begin_run()
	elif id.begins_with("learn_") and m.strategy == m.Campaign.TUTORIAL:
		m.journey.lesson = int(id.trim_prefix("learn_"))
		m.begin_run()
	elif id.begins_with("game"):
		select_mode(int(id.substr(4)))
	elif id.begins_with("episode_"):
		m.journey.pick(m.strategy,int(id.trim_prefix("episode_")))
	elif id == "hero_bio":
		m.book = true
		library.open_volume(8,H.ALL[trying].name+" ·")
		buttons.clear()
	elif id == "page_background":
		var page = m.Campaign.chapters(m.strategy)[m.journey.selected(m.strategy)]
		m.book = true
		library.open_volume(page.volume,page.topic)
		buttons.clear()
	elif id.begins_with("pick"):
		var previous = m.deck
		m.deck = int(id.substr(4))
		if not m.save_options():
			m.deck = previous
			tip("更换失败，已保留原牌组")
	elif id.begins_with("group"):
		editor_start = 0
		expiry = 0
		category = int(id.substr(5))
		if category != 0:
			last_pick = D.GROUPS[category - 1][0]
	elif id.begins_with("inspect_"):
		last_pick = int(id.trim_prefix("inspect_"))
		ask("inspect")
	elif id.begins_with("add"):
		add_card(int(id.substr(3)))
	elif id.begins_with("cut"):
		cut_card(int(id.substr(3)))
	else:
		match id:
			"keep_all":
				if modal in ["leave_closet","keep_trials"]:
					save_looks(modal == "keep_trials",true)
			"detail_add", "detail_remove":
				if modal == "inspect":
					back()
					if id == "detail_add":
						add_card(last_pick)
					else:
						cut_card(draft.rfind(last_pick))
			"yes":
				if modal == "empty":
					remember_draft()
					draft.clear()
					back()
					tip("已清空，可撤销")
					return
				if modal == "leave_closet":
					trials.clear()
					go(hero_from)
					return
				if modal == "keep_trials":
					save_looks(true,false)
					return
				if modal == "delete":
					var before = m.deck
					var old = m.profile.decks.duplicate()
					m.profile.decks.remove_at(m.deck - D.PRESETS)
					m.deck = 3
					if not m.save_options():
						m.profile.decks = old
						m.deck = before
						back()
						tip("删除失败，原牌组已保留")
						return
					go("decks")
					tip("牌组已删除")
					return
				if modal == "discard":
					finish_editor()
			"prev", "no":
				back()
			"heroes":
				trials.clear()
				shelf = 0
				socket = Wardrobe.SHOULDERS
				hero_from = section
				trying = m.profile.hero
				outfit = Wardrobe.expand(m.profile.outfits[trying], trying)
				go("heroes")
				show_model()
			"choosehero":
				if trials.size() > int(trying in trials):
					ask("keep_trials" if trying != m.profile.hero or trying in trials else "leave_closet")
				elif trials.is_empty() and trying == m.profile.hero:
					go(hero_from)
				else:
					save_looks(true,false)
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
			"earlier", "later":
				var step = -1 if id == "earlier" else 1
				if section == "setup":
					scroll_decks(step)
				else:
					page_start = clampi(page_start+step*4,0,int((visible_decks().size()-1)/4)*4)
			"new", "plus":
				edit_deck(-1)
			"copy":
				edit_deck(m.deck, true)
			"edit":
				edit_deck(m.deck)
			"delete":
				ask("delete")
			"clearfilters":
				category = 0
				deck_filter.reset()
			"leftpage":
				editor_start = maxi(0, editor_start - 14)
			"rightpage":
				editor_start += 14
			"empty":
				ask("empty")
			"undo":
				if not undo_decks.is_empty():
					draft = undo_decks.pop_back()
					last_added = -1
					tip("已撤销上一步")
			"fill":
				remember_draft()
				for k in D.FILL_ORDER:
					if draft.size() == D.DECK_SIZE:
						break
					if k not in draft and D.allowed(k,edit_race()):
						draft.append(k)
				tip("已补满，可撤销")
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
				m.environment_enabled = not m.environment_enabled
			"reduce_motion":
				m.profile.reduced_motion = not m.profile.reduced_motion
			"map":
				if m.strategy == m.Campaign.DUEL:
					m.layout = (m.layout + 1) % g.SIZES.size()
					m.save_options()
			"deck_list":
				deck_open = true
				buttons.clear()
			"begin":
				m.begin_run()
		if section == "settings":
			m.set_volume()
			m.save_options()


func show_model():
	remember_look()
	refresh_tiles()
	build_model(trying,outfit,HeroView.RECT)


func build_model(race, look, area):
	if studio == null:
		studio = SubViewport.new()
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
	var unit = {"k":12, "w":-1, "s":0, "race":race, "look":look}
	statue = m.model.actor(unit)
	studio.add_child(statue)
	studio.size = Vector2i(area.size * 1.6)
	viewer.fit(statue,area)
	if section in ["decks","setup"]:
		# Full turns need extra room for cloaks and tails. The deck preview only idles.
		viewer.zoom = clampf(viewer.span / 1.78,1.,1.24)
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


# The frame follows the preview. The seal stays with the saved choice.
func hall_seal(r, text, color):
	var center = r.get_center().round()
	var face = Rect2(center - Vector2(39,16), Vector2(78,32))
	ThemeKit.Metal.cut(self,face.grow(2),11.,ThemeKit.NAVY)
	ThemeKit.Metal.cut(self,face,10.,color.darkened(.18))
	ThemeKit.Metal.cut(self,face.grow(-2),9.,ThemeKit.NAVY.lerp(color,.09))
	for side in [-1,1]:
		var tip = center + Vector2(side*38,0)
		jewel(tip,8.,ThemeKit.NAVY)
		jewel(tip,6.,color)
	ThemeKit.label(self,text,face.position.x,center.y+7,face.size.x,19,color,true,true)


func hall_tile(id, r, selected):
	buttons[id] = r
	var hot = r.has_point(mouse) or keyboard_id == id
	var rim = ThemeKit.TEAL if selected else (GOLD if hot else ThemeKit.LINE)
	var fill = ThemeKit.CHOSEN if selected else (ThemeKit.HOVER if hot else ThemeKit.INSET)
	var inset = 2.5 if selected or hot else 1.5
	Metal.cut(self,r,11.,rim)
	Metal.cut(self,r.grow(-inset),11.-inset,ThemeKit.NAVY if pressing(id) else fill)
	draw_line(r.position+Vector2(11,1),Vector2(r.end.x-11,r.position.y+1),rim.lightened(.24),1.)
	return hot


func dressing_room():
	var entries = Wardrobe.items(trying, socket)
	ThemeKit.label(self,"整套试穿",1025,175,98,22,GOLD,false,true)
	for i in Wardrobe.SETS.size():
		var set_id = Wardrobe.SETS[i]
		var rank = entries[set_id].rank
		var label = Wardrobe.collection_name(trying, set_id) if set_id == 0 else D.RANKS[rank]
		var selected = outfit.count(set_id) == Wardrobe.SLOTS.size()
		var r = Rect2(1128 + 101*i, 140, 95, 56)
		hall_tile("look"+str(set_id),r,selected)
		jewel(r.position + Vector2(22,28),9.,Color(D.TINT[rank]))
		ThemeKit.label(self,label,r.position.x+33,175,51,20,ThemeKit.TEAL if selected else CREAM,true,selected)
	var saved = Wardrobe.expand(m.profile.outfits[trying], trying)
	var current = entries[outfit[socket]]
	for j in Wardrobe.SLOTS.size():
		var item = Wardrobe.items(trying, j)[outfit[j]]
		var r = Rect2(1023 + 85*j, 214, 78, 89)
		hall_tile("socket_" + str(j), r, j == socket)
		Metal.icon(self,r.get_center()-Vector2(0,13),j,Color(item.cloth),Color(item.trim),item.id,3.8)
		mid(Wardrobe.SLOTS[j], r.position.x, r.end.y-12, r.size.x, 19, ThemeKit.TEAL if j == socket else CREAM)
		if outfit[j] != saved[j]:
			jewel(r.position + Vector2(11,12), 5., GOLD)
	var ids = entries.keys()
	var start = shelf * SHELF_SIZE
	var visible_ids = ids.slice(start, start + SHELF_SIZE)
	var hint = "已装备" if saved[socket] == outfit[socket] else "试穿中"
	ThemeKit.label(self,Wardrobe.SLOTS[socket]+"   ·   "+hint,1026,348,235,22,GOLD,false,true)
	ThemeKit.pager(self,Rect2(1282,310,242,52),shelf,ceili(ids.size()/float(SHELF_SIZE)),"shelf_prev","shelf_next")
	for i in visible_ids.size():
		var item = entries[visible_ids[i]]
		var r = Rect2(1023 + (i % 3)*173, 368 + floori(i/3.)*132, 161, 121)
		var selected = item.id == outfit[socket]
		var color = Color(D.TINT[item.rank])
		hall_tile("wear_%d_%d" % [socket,item.id],r,selected)
		jewel(r.position + Vector2(16,17), 7., color)
		var equipped = item.id == saved[socket]
		var tile = Rect2(r.get_center() - Vector2(41,59),Vector2(82,82))
		if equipped:
			tile = Rect2(r.get_center() - Vector2(35,71),Vector2(70,70))
		draw_texture_rect(shadow_map,tile.grow(7),false,Color(color,.29))
		if tiles != null:
			draw_texture_rect_region(tiles.get_texture(),tile,Rect2(i*96,0,96,96))
		ThemeKit.label(self,item.name,r.position.x+5,r.end.y-15,r.size.x-10,19,ThemeKit.TEAL if selected else CREAM,true,selected)
		if equipped:
			hall_seal(r,"使用",ThemeKit.TEAL)
		if r.has_point(mouse) and not m.handheld:
			current = item
	var group = Wardrobe.collection_name(trying, current.set_id)
	if current.set_id >= 0:
		group += "   %d / 6" % outfit.count(current.set_id)
	ThemeKit.label(self,D.RANKS[current.rank]+"  ·  "+current.name,1026,661,248,20,Color(D.TINT[current.rank]))
	ThemeKit.label(self,group,1280,661,246,19,MUTED,true)


func draw_model(area):
	if studio == null or not is_instance_valid(statue):
		return
	viewer.apply(studio.get_camera_3d(),statue)
	var moving = m.animals and modal == "" and not deck_open
	statue.get_meta("sculpt").idle(m.tick*2.3,moving)
	if not viewer.manual and moving:
		statue.rotation.y += sin(m.tick*.87)*.10
	draw_texture_rect(studio.get_texture(),area,false)


func deck_hero():
	var spec = H.ALL[m.profile.hero]
	var area = HeroView.DECK_RECT
	buttons["heroes"] = area.grow_side(SIDE_TOP,48)
	var hot = buttons.heroes.has_point(mouse) and not m.handheld
	var ink = Color(spec.hue)
	draw_texture_rect(shadow_map,area.grow(35),false,Color(ink,.56 if hot else .27))
	draw_set_transform(viewer.floor_point(area),0,Vector2(1,.19))
	draw_circle(Vector2.ZERO,123,Color(INK,.83))
	draw_circle(Vector2.ZERO,119,Color(ink,.8),false,3.)
	draw_set_transform(Vector2.ZERO)
	draw_model(area)
	ThemeKit.label(self,spec.name,area.position.x,156,area.size.x,28,ThemeKit.TEAL if hot else GOLD,true,true)


const HALL_DESCRIPTION = Rect2(552,778,318,72)


func hall_skill():
	var spec = H.ALL[trying]
	skill_art(trying,Vector2(494,797),35.)
	cost_badge(H.COST,Vector2(524,766),16.)
	ThemeKit.label(self,spec.skill,552,773,318,22,GOLD,false,true)
	rules.draw(self,spec.desc,HALL_DESCRIPTION,20,true)


func biography_icon():
	# Above the turntable, so the book never captures a rotation gesture.
	var r = Rect2(901,129,62,54)
	buttons["hero_bio"] = r
	var hot = r.has_point(mouse) or keyboard_id == "hero_bio"
	var p = r.get_center() + Vector2.DOWN * (2 if pressing("hero_bio") else 0)
	var rim = ThemeKit.TEAL if hot else GOLD
	draw_circle(p,25,Color("081827df"),true,-1.,true)
	draw_circle(p,25,rim if hot else ThemeKit.BRASS,false,1.5,true)
	for side in [-1,1]:
		var x = Vector2.RIGHT * side
		var page = PackedVector2Array([p+Vector2.UP*8,p+x*6+Vector2.UP*11,p+x*14+Vector2.UP*11,
			p+x*14+Vector2.DOWN*8,p+x*6+Vector2.DOWN*8,p+Vector2.DOWN*11])
		draw_colored_polygon(page,rim)
		draw_colored_polygon(PackedVector2Array([p+Vector2.UP*6,p+x*6+Vector2.UP*9,p+x*12+Vector2.UP*9,
			p+x*12+Vector2.DOWN*6,p+x*6+Vector2.DOWN*6,p+Vector2.DOWN*8]),ThemeKit.INSET)
		for y in [-4,0,4]:
			draw_line(p+x*3+Vector2.DOWN*y,p+x*10+Vector2.DOWN*(y-2),rim,1.4,true)
	draw_line(p+Vector2.UP*8,p+Vector2.DOWN*10,rim,1.5,true)


func hall_tab(id, r, label, selected):
	buttons[id] = r
	var hot = r.has_point(mouse) or keyboard_id == id
	var ink = ThemeKit.TEAL if selected else (GOLD if hot else MUTED)
	var p = r.get_center() + Vector2.DOWN * (2 if pressing(id) else 0)
	if selected or hot:
		wash(r,Color(ink,0),Color(ink,.16 if selected else .09),true)
		draw_line(Vector2(r.position.x,r.end.y),r.end,ink,2.)
		if selected:
			jewel(Vector2(p.x,r.end.y),7,ink)
	ThemeKit.label(self,label,r.position.x,p.y+9,r.size.x,26,ink,true,true)


func hall_header():
	menu_backdrop()
	draw_line(Vector2(201,44),Vector2(201,75),ThemeKit.LINE,1.5)
	ThemeKit.label(self,"英雄殿堂",230,70,170,29,GOLD,false,true)
	wings(Vector2(800,60),218,110,EDGE)
	hall_tab("road:dress",Rect2(602,27,198,68),"装扮",road.page=="")
	hall_tab("road:home",Rect2(800,27,198,68),"英雄之路",road.page=="home")


func hero_room():
	if road.full():
		road.show(self)
		return
	hall_header()
	var spec = H.ALL[trying]
	var color = Color(spec.hue)
	for j in H.ALL.size():
		var x = 53 + (j%2)*180
		var y = 120 + int(j/2)*188
		var r = Rect2(x,y,168,174)
		var hot = hall_tile("race"+str(j),r,j == trying)
		art(200+j,Rect2(x+7,y+7,154,119),1. if hot or j == trying else .82)
		road.marks(self,j,Vector2(x+25,y+25),15)
		mid(H.ALL[j].race,x,y+157,168,21,ThemeKit.TEAL if j==trying else CREAM,j==trying)
		if j == m.profile.hero:
			ThemeKit.badge(self,Rect2(x+100,y+94,61,32),"出战",ThemeKit.GOLD)
		if j in trials:
			ThemeKit.badge(self,Rect2(x+93,y+9,68,32),"试穿",ThemeKit.TEAL)
	ThemeKit.panel(self,Rect2(426,120,558,738),ThemeKit.LINE)
	var alcove = Rect2(437,132,536,606)
	draw_texture_rect(m.TEXTURES[[0,2,0,2,2,3,1,3][trying]],alcove,false,Color(.42,.45,.55,.64))
	draw_texture_rect(gradient,alcove,false)
	var center = HeroView.RECT.get_center() + Vector2.DOWN * 10
	for j in 2:
		draw_arc(center,236+j*10,0,TAU,96,Color(color,.32 if j==1 else .18),1.6,true)
	for i in 16:
		var a = i*TAU/16. + (m.tick*.045 if m.animals else 0.)
		jewel(center + Vector2.from_angle(a)*241.,5 if i%4 else 8,Color(color,.68))
	draw_texture_rect(shadow_map,HeroView.RECT,false,Color(color,.23))
	road.rings(self,trying,center,225)
	var title=road.Path.title(road.Path.read(m.profile.saga,trying),trying)
	ThemeKit.label(self,title if title!="" else spec.role,444,166,522,19,GOLD,true,true)
	ThemeKit.label(self,spec.name,444,207,522,34,CREAM,true,true)
	if viewer.zoom == 1. and viewer.pitch > 0.:
		draw_set_transform(viewer.floor_point(HeroView.RECT),0,Vector2(1,.21))
		draw_circle(Vector2.ZERO,165,Color(INK,.94))
		for j in 3:
			draw_circle(Vector2.ZERO,147+j*8,Color(color,.56),false,2.)
		draw_set_transform(Vector2.ZERO)
	draw_model(HeroView.RECT)
	hall_skill()
	var reset = Rect2(881,757,72,72)
	buttons["reset_view"] = reset
	var hot = reset.has_point(mouse)
	var center_arrow = reset.get_center() + Vector2.DOWN * (2 if pressing("reset_view") else 0)
	var ink = ThemeKit.TEAL if hot else GOLD
	draw_circle(center_arrow,30,ThemeKit.INSET)
	draw_arc(center_arrow,30,0,TAU,48,ink if hot else ThemeKit.LINE,1.5,true)
	draw_arc(center_arrow,15,-PI*.82,PI*.85,36,ink,3.,true)
	var tip = center_arrow + Vector2(-14,-6)
	draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(1,-13),tip+Vector2(12,-2)]),ink)
	ThemeKit.panel(self,Rect2(1001,120,552,738))
	biography_icon()
	if road.page=="home":
		road.overview(self)
		return
	dressing_room()
	draw_line(Vector2(1025,687),Vector2(1526,687),ThemeKit.LINE,1.)
	if expiry > m.tick and modal == "":
		ThemeKit.label(self,notice,1026,733,309,20,GOLD)
	elif trying in trials:
		ThemeKit.label(self,"试穿尚未保存",1026,733,277,20,GOLD)
	if trying in trials:
		ThemeKit.button(self,"restore",Rect2(1353,700,176,53),"还原装扮",ThemeKit.Role.NORMAL,false,true,20)
	var label = "保存并选用" if trying in trials else ("完成" if trying == m.profile.hero else "选用"+spec.name)
	ThemeKit.button(self,"choosehero",Rect2(1024,770,505,67),label,ThemeKit.Role.PRIMARY,false,true,26)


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
