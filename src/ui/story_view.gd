extends RefCounted
## An explicit modal between the existing voiced entrance and the opening hand.
const C = preload("res://data/campaign.gd")
const Book = preload("res://data/chronicle.gd")
const ART = [preload("res://assets/chronicle/memory.png"),preload("res://assets/chronicle/passages.png")]
const SCREEN = Rect2(0,0,1600,900)
const SKIP = Rect2(1376,34,170,58)
const BACK = Rect2(78,785,178,64)
const TITLES = ["断桥之冬","桥下的方格","八方盟约","英雄刻印","盟约之战","余生的分量","最后一张纸"]
var panel = ""
var cursor = 0
var return_to_goal = false
var since = 0.
var lines = []
var title = ""
var goal = ""
var detail = ""


static func picture(h, index, rect, tone = Color.WHITE):
	var sheet = ART[int(index/4)]
	var cell = sheet.get_size() * .5
	var origin = Vector2(index%2, int((index%4)/2)) * cell
	var size = rect.size * minf((cell.x-6.)/rect.size.x,(cell.y-6.)/rect.size.y)
	h.draw_texture_rect_region(sheet,rect,Rect2(origin+(cell-size)*.5,size),tone)


func show_panel(m, kind):
	m.hud.keyboard_id = ""
	panel = kind
	cursor = 0
	since = m.tick
	m.hud.buttons.clear()
	m.hud.dismiss_preview()
	m.touch.reset()
	m.hud.queue_redraw()


func chapter(m):
	return C.chapters(m.strategy)[m.stage]


func open_duel(m):
	if m.strategy == C.STORY:
		var page = chapter(m)
		title = page.title
		goal = page.goal + "   ·   双方英雄须存活"
		lines = page.lines
	elif m.strategy == C.PUZZLE:
		title = chapter(m).title
		goal = chapter(m).get("goal","在本次行动内击败对手")
		lines = chapter(m).lines
	elif m.strategy == C.FESTIVAL:
		var b = m.g.heroes[1].race
		var part = C.ROUNDS[m.stage]
		title = "方境 %d 年大典  ·  " % m.profile.year +part
		goal = "击败对方英雄" + ("，保留剩余生命进入下一战" if m.stage+1<C.FINALS else "，赢得本届大典")
		if m.classic.practice:
			title = "独立练习  ·  方境 %d 年  ·  "%m.classic.config.year+part
			goal = "从头练习，重新选择起手牌。练习不会改变正式赛果。"
		if not m.g.festival.is_empty():
			var r=m.profile.saga.run
			title="传承试炼" if r.trial else "方境 %d 年   ·   第 %d / %d 战" % [r.year,r.stage+1,r.length]
			if r.trial: goal="6 次己方行动内获胜 · 禁用英雄技能 · 英雄倒下将出局"
		lines = [C.OPENERS[b],C.ANSWERS[b]]
	else:
		deal(m)
		return
	show_panel(m,"duel")


func deal(m):
	if m.strategy == C.PUZZLE:
		m.feedback.settle()
		m.change_time = m.tick
		m.clear_focus()
		m.sound.turn_start()
	else:
		m.opening_hand.begin(m)


func objective(m):
	var o = m.g.objective
	if o == null: return
	if m.strategy == C.FLAGS:
		title = "双旗闪击"
		goal = "先夺 4 枚旗印，或击败对方英雄"
		detail = "双方结束各自的行动时，英雄和士兵每占一面金旗就获得 1 枚旗印。建筑和幻魂不能占旗。"
	else:
		var page = chapter(m)
		title = page.title
		goal = page.get("goal","在本次行动结束前击败对方英雄")
		detail = page.get("detail",page.get("hint",""))
		if m.strategy == C.STORY:
			goal += "   ·   双方英雄须存活"
	show_panel(m,"goal")


func close(m):
	var was = panel
	show_panel(m,"")
	if was == "opening" and not m.profile.prologue_seen:
		m.profile.prologue_seen = true
		if not m.save_options():
			m.hud.tip(m.profile.last_issue)
	if was == "duel":
		deal(m)


func input(m, e):
	var step = 0
	if e is InputEventKey and e.pressed and not e.echo:
		if panel == "goal" and e.keycode in [KEY_LEFT,KEY_RIGHT]:
			return
		if e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_RIGHT]:
			step = 1
		elif e.keycode == KEY_LEFT:
			step = -1
		elif e.keycode == KEY_ESCAPE:
			close(m)
			return
	elif (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or (e is InputEventScreenTouch and e.index == 0 and e.pressed):
		if panel != "goal" and SKIP.has_point(e.position):
			close(m)
			return
		step = -1 if cursor>0 and BACK.has_point(e.position) else 1
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
		if panel == "goal":
			close(m)
		else:
			step = -1
	if step == 0:
		return
	if panel == "goal" and (e is InputEventScreenTouch or e is InputEventMouseButton):
		var choice = m.hud.button_at(e.position)
		if choice == "restart_fragment":
			close(m)
			m.start(1,-1,false,0)
			return
		if choice == "goal_lore":
			var page = chapter(m)
			close(m)
			m.battle_settings = true
			m.book = true
			return_to_goal = true
			m.hud.library.open_tale(page.card)
			return
		if choice != "resume_goal":
			return
	m.sound.fx("tap",-6.)
	if panel == "goal":
		close(m)
		return
	cursor = maxi(0,cursor+step)
	since = m.tick
	if cursor >= (Book.PROLOGUE.size() if panel == "opening" else lines.size()):
		close(m)


func draw(h):
	var elapsed = h.m.tick - since if h.m.animals else 1.
	if panel == "goal":
		h.ThemeKit.shade(h,Rect2(285,213,1030,475))
		h.mid(title,315,292,970,42,h.GOLD,true)
		h.Metal.trim_line(h,329,400,800,h.EDGE)
		h.ThemeKit.label(h,goal,338,387,924,28,h.CREAM,true,true)
		h.rules.draw(h,detail,Rect2(371,420,858,132),24)
		var x = 663
		if C.fixed(h.m.strategy):
			h.ThemeKit.button(h,"goal_lore",Rect2(350,583,273,69),h.C[chapter(h.m).card].n+" · 往事",h.ThemeKit.Role.NORMAL,false,true,21)
			if h.m.strategy == C.PUZZLE:
				h.ThemeKit.button(h,"restart_fragment",Rect2(663,583,274,69),"重置本题",h.ThemeKit.Role.NORMAL,false,true,23)
			x = 975
		h.ThemeKit.button(h,"resume_goal",Rect2(x,583,274,69),"继续战斗",h.ThemeKit.Role.PRIMARY)
		return
	var opening = panel == "opening"
	if opening:
		var row = Book.PROLOGUE[cursor]
		picture(h,row[0],SCREEN)
		h.wash(Rect2(0,0,1600,195),Color("020718af"),Color("02071800"),true)
		h.wash(Rect2(0,410,1600,441),Color("06132700"),Color("030b1b"),true)
		h.draw_rect(Rect2(0,851,1600,49),Color("030b1b"))
		if h.m.animals:
			# Illuminated specks move only while turning the page.
			for j in 35:
				var pos = Vector2(fposmod(j*191.,1600.),fposmod(j*237.+minf(elapsed,1.)*52.,629.))
				h.diamond(pos,2.+j%4,Color(h.CREAM,.28))
		h.mid("方 境 战 纪     /     序  章",0,80,1600,23,h.CREAM)
		h.wings(Vector2(800,600),215,134,h.EDGE)
		h.mid(TITLES[cursor],0,616,1600,44,h.GOLD,true)
		var captions = h.card_lines(row[1],1260,33)
		for i in captions.size():
			h.mid(captions[i],0,716-(captions.size()-1)*24+i*48,1600,33,h.CREAM)
	else:
		portraits(h,elapsed)
	var total = Book.PROLOGUE.size() if opening else lines.size()
	var last = cursor == total-1
	if not last:
		h.ThemeKit.button(h,"story_skip",SKIP,"跳过序章" if opening else "跳过对话",h.ThemeKit.Role.NORMAL,false,true,22)
	if cursor > 0:
		h.ThemeKit.button(h,"story_prev",BACK,"上一页" if opening else "上一句",h.ThemeKit.Role.NORMAL,false,true,21)
	for i in total:
		var pt = Vector2(800+(i-(total-1)*.5)*32,817)
		h.diamond(pt,10 if i==cursor else 6,h.GOLD if i<=cursor else h.EDGE.darkened(.45))
	var destination = ("继续阅读" if h.m.book else "进入主菜单") if opening else "开始战斗"
	h.ThemeKit.button(h,"story_next",Rect2(1209,780,315,73),destination if last else "继续  ›",h.ThemeKit.Role.PRIMARY,false,true,26)
	if h.m.animals and elapsed < .22:
		h.draw_rect(SCREEN,Color(Color("051326"),.26*(1.0-elapsed/.22)))


func portraits(h, elapsed):
	h.draw_rect(SCREEN,Color("030918b5"))
	h.wash(Rect2(0,0,1600,220),Color("020819ee"),Color("02081900"),true)
	h.mid(title,0,88,1600,43,h.GOLD,true)
	h.mid(goal,0,142,1600,24,h.CREAM)
	var speaker = 1-cursor%2
	for s in 2:
		var live = speaker == s
		var face = h.g.heroes[s].race
		var d = smoothstep(0.,.28,elapsed)
		var width = 308. if not live else 318.+13.*d
		var center = Vector2(446+708*s+(1-d)*(s*2-1)*45,379.)
		var r = Rect2(center-Vector2(width,width*1.33)*.5,Vector2(width,width*1.33))
		var accent = (h.BLUE if s==0 else h.RED) if live else h.EDGE
		h.draw_texture_rect(h.shadow_map,r.grow(125),false,Color(accent,.43 if live else .15))
		h.box(r.grow(7.),h.INK,accent)
		if s == 1:
			h.draw_set_transform(Vector2(2.*center.x,0.),0.,Vector2(-1.,1.))
		h.hero_portrait({"race":face},r)
		if s == 1:
			h.draw_set_transform(Vector2.ZERO)
		if not live: h.draw_rect(r,Color("05132a8b"))
	h.draw_texture_rect(h.shadow_map,Rect2(565,214,470,327),false,Color("071228c9"))
	h.mid("对  阵",640,397,320,34,h.GOLD)
	var mark = "刻印重演" if h.m.strategy == C.STORY else "名局残篇" if h.m.strategy == C.PUZZLE else "借印参赛"
	h.mid(mark,640,473,320,21,h.MUTED)
	h.Metal.trim_line(h,429,730,140,h.EDGE)
	h.box(Rect2(138,580,1324,166),Color("0b1d2ff7"),h.EDGE)
	var tag = "我方" if speaker == 0 else "对方"
	var name = h.H.ALL[h.g.heroes[speaker].race].name
	if h.m.strategy == C.STORY and h.m.stage == 6:
		name += "  ·  " + ("左廊学徒" if speaker==0 else "右廊学徒")
	h.mid(tag+"   /   "+name,170,631,1260,25,h.BLUE if speaker==0 else h.RED,true)
	h.mid(lines[cursor],165,700,1270,31,h.CREAM,true)
