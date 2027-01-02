extends RefCounted
## Five slots rotate around the active mode. The other columns follow its format.
const Kit = preload("res://src/ui/command_theme.gd")
const C = preload("res://data/campaign.gd")
const Book = preload("res://data/chronicle.gd")
const Story = preload("res://src/ui/story_view.gd")
const Heroes = preload("res://data/heroes.gd")
const ICONS = [33,45,4,79,38,6]
const ORDER = [C.TUTORIAL,C.DUEL,C.FLAGS,C.STORY,C.PUZZLE,C.FESTIVAL]
const MODE_BADGE = Rect2(1245,20,334,50)
const MODES_RECT = Rect2(56,166,347,588)
const HERO_RECT = Rect2(510,224,410,410)
const DECKS_RECT = Rect2(1025,169,520,489)
const ROWS = 5
const BOARD_NAMES = ["大局","标准","窄阵"]
const BOARD_RECT = Rect2(69,777,305,96)
const Miniature=preload("res://src/ui/board_miniature.gd")


static func heading(h,label,x,width):
	Kit.label(h,label,x,139,width,25,Kit.GOLD,true,true)
	var gap = 17+label.length()*13
	for side in [-1,1]:
		var center = x+width*.5
		h.draw_line(Vector2(center+side*(gap+4),131),Vector2(center+side*(width*.5-9),131),Kit.LINE,1.)
		h.jewel(Vector2(center+side*gap,131),4,Kit.BRASS)


static func custom_loadout(m):
	return m.strategy in [C.DUEL,C.FLAGS]


static func mode_wheel(h):
	var origin = MODES_RECT.get_center()
	var focus = ORDER.find(h.m.strategy)
	var offset = h.mode_offset()
	var half = ORDER.size()*.5
	for i in ORDER.size():
		var slot = wrapf(i-focus+offset,-half,half)
		var distance = absf(slot)
		if distance >= 2.5:
			continue
		var emphasis = 1. - smoothstep(0.,1.,distance)
		var outer = smoothstep(1.,2.,distance)
		var size = Vector2(310,86) + Vector2(38,26)*emphasis - Vector2(34,12)*outer
		var y = minf(distance,1.)*115. + clampf(distance-1.,0.,1.)*96.
		# Fold the leaving row into the edge of the wheel, clear of the arrows.
		var exit = smoothstep(2.,2.5,distance)
		y = signf(slot)*(y+20.*exit)
		size.y -= 32.*exit
		var center = (origin + Vector2.DOWN*y).round()
		var rect = Rect2(center-size*.5,size)
		var mode = ORDER[i]
		var on = focus == i
		var hot = rect.has_point(h.mouse)
		h.choice_frame("game"+str(mode),rect,on)
		var art = Rect2(rect.position+Vector2(8,7),Vector2(size.y+14,size.y-14))
		h.source_art(ICONS[mode],art,1. if on else .74-outer*.18)
		var fade = Rect2(art.position+Vector2.RIGHT*art.size.x*.45,art.size*Vector2(.55,1))
		h.wash(fade,Color("0c1b2c00"),Kit.CHOSEN if on else (Kit.HOVER if hot else Kit.INSET))
		var font_size = roundi(24+5*emphasis-3*outer)
		var ink = Kit.TEAL if on else (Kit.SUB if outer>.5 and not hot else Kit.CREAM)
		Kit.label(h,C.MODES[mode],art.end.x+5,center.y+roundi(font_size*.36),145,font_size,ink,true,on)
		if on:
			Kit.check_seal(h,Vector2(rect.end.x-31,center.y),14.)
	for side in [-1,1]:
		var p = origin+Vector2.DOWN*side*274
		var hit = Rect2(p-Vector2(62,20),Vector2(124,40))
		h.buttons["mode_up" if side<0 else "mode_down"] = hit
		var tip = Vector2.UP*side*4
		h.draw_polyline(PackedVector2Array([p+tip+Vector2.LEFT*10,p-tip,p+tip+Vector2.RIGHT*10]),Kit.GOLD if hit.has_point(h.mouse) else Kit.SUB,3.,true)


static func tabs(h):
	var m = h.m
	heading(h,"模式",56,347)
	mode_wheel(h)
	if m.journey.modern(m):
		h.festival_view.show(h)
	elif m.strategy == C.TUTORIAL:
		tutorial(h)
	elif C.fixed(m.strategy):
		chapters(h)
	else:
		return false
	return true


static func tutorial(h):
	var course = h.m.journey.Tutorial
	var mask = h.m.profile.lesson_mask
	var recommended = course.recommended(mask)
	heading(h,"实战练习",457,697)
	heading(h,"完整对战",1178,351)
	for i in course.LESSONS.size():
		var item = course.LESSONS[i]
		var final = i == course.FINAL
		var r = Rect2(1178,166,351,588) if final else Rect2(457+(i%2)*359,166+(i/2)*304,338,284)
		var id = "learn_"+str(i)
		var hot = r.has_point(h.mouse) or h.keyboard_id == id
		var done = mask & (1<<i)
		var tint = Kit.GOLD if hot or recommended==i else (Kit.TEAL if done else Kit.BRASS)
		h.buttons[id] = r
		Kit.panel(h,r,tint)
		var art = r.grow(-8)
		h.source_art(item.art,art,1. if hot else .88)
		h.wash(art,Color("07142700"),Color("061424ce"),true)
		var base = r.end.y-86
		h.wash(Rect2(art.position.x,base-93,art.size.x,171),Color("07142700"),Color("051427"),true)
		Kit.badge(h,Rect2(r.position+Vector2(15,15),Vector2(65,41)),"%02d"%(i+1),tint,21)
		if done:
			Kit.check_seal(h,r.end-Vector2(41,r.size.y-38),18.)
		elif recommended==i:
			Kit.badge(h,Rect2(r.end.x-103,r.position.y+15,88,41),"推荐",Kit.GOLD,20)
		Kit.label(h,item.name,r.position.x+25,base+22,258,32,Kit.CREAM,false,true)
		Kit.label(h,item.topic,r.position.x+26,base+60,245,22,tint)
		h.arrow(Vector2(r.end.x-35,base+28),tint)
		if hot: Kit.edge(h,r,Kit.GOLD,21.,3.)
	var selected = h.m.journey.lesson
	for i in course.LESSONS.size():
		if h.buttons["learn_"+str(i)].has_point(h.mouse): selected=i
	Kit.label(h,course.LESSONS[selected].goal,460,827,830,23,Kit.CREAM)
	Kit.label(h,"已完成  %d / 5"%course.count(mask),1302,827,228,23,Kit.TEAL,true,true)


static func board_preview(h):
	var flags = h.m.strategy == C.FLAGS
	var layout = 2 if flags else h.m.layout
	var size = h.g.SIZES[layout]
	var ink = Kit.CREAM
	var offset = 0
	if not flags:
		h.buttons.map = BOARD_RECT
		var hot = BOARD_RECT.has_point(h.mouse) or h.keyboard_id == "map"
		var pressed = h.pressing("map")
		Kit.secondary_face(h,BOARD_RECT,hot,pressed,true)
		if hot: ink = Kit.GOLD
		if pressed: offset = 2
		h.arrow(Vector2(353,825+offset),Kit.GOLD)
	else:
		h.wash(BOARD_RECT,Color("f8c4680a"),Color("f4ad5212"),false)
	if h.board_model == null:
		h.board_model = Miniature.new()
		h.board_model.mount(h)
	h.board_model.paint(h,size,flags,BOARD_RECT.position+Vector2.DOWN*offset)
	Kit.label(h,"%s %d × %d" % [BOARD_NAMES[layout],size.x,size.y],218,833+offset,122,23,ink,true)
	h.draw_line(Vector2(384,806),Vector2(384,844),Kit.LINE,2.)
	var peak = Vector2(429,825)
	h.draw_polyline(PackedVector2Array([peak+Vector2(-19,12),peak+Vector2(-5,-13),
		peak+Vector2(3,1),peak+Vector2(9,-7),peak+Vector2(20,12),peak+Vector2(-19,12)]),Kit.SUB,2.,true)
	Kit.label(h,"随机",464,833,96,23,Kit.CREAM)


static func chapters(h):
	var m = h.m
	var story = m.strategy == C.STORY
	var pages = C.chapters(m.strategy)
	var i = m.journey.selected(m.strategy)
	var mask = m.journey.clear_mask(m)
	var page = pages[i]
	heading(h,"章节" if story else "残局",438,407)
	heading(h,"战役" if story else "题面",879,665)
	var count = 0
	for j in pages.size():
		var done = (mask & (1 << j)) != 0
		count += int(done)
		var r = Rect2(438,171+j*73,407,64)
		var pos = r.position
		h.choice_frame("episode_"+str(j),r,i==j)
		h.mid("%02d" % (j+1),pos.x+3,pos.y+39,49,18,h.GOLD)
		h.source_art(pages[j].card,Rect2(pos.x+52,pos.y+6,58,52),1.)
		Kit.label(h,pages[j].title,pos.x+126,pos.y+40,232,21,h.CREAM,false,i==j)
		if done:
			Kit.check_seal(h,pos+Vector2(378,32),12.)
	Kit.label(h,"已通过  %d / %d" % [count,pages.size()],438,823,407,21,Kit.TEAL,true)
	Kit.panel(h,Rect2(879,171,665,581))
	var art = Rect2(888,180,647,245)
	if story:
		Story.picture(h,page.art,art)
	else:
		h.source_art(page.card,art,1.)
	h.wash(Rect2(888,241,647,184),Color("07142700"),Color("081629"),true)
	h.txt(page.get("date","制牌师的习题  /  第 %d 题" % (i+1)),912,351,20,h.GOLD)
	Kit.label(h,page.title,912,404,588,36,h.CREAM,false,true)
	for seat in 2:
		var race = page.cast[seat]
		var x = 914+290*seat
		h.art(Heroes.PORTRAIT_BASE + race,Rect2(x,444,58,58))
		h.draw_rect(Rect2(x,444,58,58),h.BLUE if seat==0 else h.RED,false,2.)
		Kit.label(h,("我方  " if seat==0 else "对方  ")+h.H.ALL[race].name,x+74,481,202,21,h.BLUE if seat==0 else h.RED)
	h.paragraph(page.brief,913,546,592,21,h.CREAM,3)
	h.Metal.trim_line(h,626,914,592,h.EDGE)
	var label = page.get("goal","用现有手牌和棋子，在本次行动结束前击败对方英雄")
	Kit.label(h,label,913,674,595,22,h.GOLD,false,true)
	h.txt(m.Game.THEMES[page.realm]+"   ·   "+(h.D.DECKS[page.decks[0]].name if story else "固定手牌"),913,720,20,h.MUTED)
	if story:
		Kit.label(h,"双方英雄须存活",1285,720,220,20,h.MUTED,true)
	Kit.button(h,"page_background",Rect2(879,787,263,70),"读相关故事",Kit.Role.NORMAL,false,true,22)
	Kit.button(h,"begin",Rect2(1166,782,378,78),"重演此战" if story else "解开残局",Kit.Role.PRIMARY,false,true,26)


const SCORE_BOX=Rect2(672,76,256,50)

static func flag_socket(seat):
	return SCORE_BOX.get_center()+Vector2(89*(2*seat-1),-1)

static func flag_score(h,o):
	var standards=h.m.rim.covenant.standards
	var now=h.m.tick
	var box=SCORE_BOX
	var active=h.g.winner<0
	if active:h.buttons.objective=box
	Kit.plaque(h,box,active and box.has_point(h.mouse),active and h.pressing("objective"),Kit.GOLD)
	var center=box.get_center()
	h.Metal.cut(h,Rect2(center-Vector2(22,21),Vector2(44,42)),12,Kit.GOLD)
	h.Metal.cut(h,Rect2(center-Vector2(20,19),Vector2(40,38)),11,Color("362315"))
	Kit.label(h,str(o.QUOTA),center.x-20,110,40,26,Kit.GOLD,true,true)
	for s in 2:
		var direction=1-2*s
		var ink=Color("38baff") if s==0 else Color("ff5260")
		var p=flag_socket(s)
		var x=center.x-50*direction
		var points=standards.displayed_points(o,s,now)
		var t=standards.landing_age(s,now)/standards.LANDING
		var still=h.m.profile.reduced_motion
		var pulse=0. if still else sin(PI*pow(t,.58))*(1.-t)
		if t<1.:
			if not still and h.m.profile.flash>0:
				h.draw_arc(p,12.+24.*t,0.,TAU,32,Color(Kit.GOLD,1.-t),2.,true)
			var y=box.end.y+29-(0. if still else 7.*t)
			var alpha=1.-smoothstep(.52,1.,t)
			var gain="+"+str(standards.flights.size() if still else 1)
			h.draw_texture_rect(h.shadow_map,Rect2(x-46,y-38,92,60),false,Color(Kit.NAVY,.94*alpha))
			h.mid(gain,x-25,y+2,50,25,Color(Kit.NAVY,alpha),true)
			h.mid(gain,x-25,y,50,25,Color(Kit.GOLD,alpha),true)
		standards.emblem(h,p,s,ink,1.+.38*pulse)
		Kit.label(h,str(points),x-22,110+3*pulse,44,26+roundi(10*pulse),ink.lightened(.32).lerp(Kit.CREAM,pulse),true,true)
		standards.draw_flights(h,s,p,ink)


static func hourglass(h,p):
	for side in [-1,1]:
		var end = p+Vector2(0,side*12)
		h.draw_line(end-Vector2(11,0),end+Vector2(11,0),Kit.BRASS,5.)
		h.draw_line(end-Vector2(10,1),end+Vector2(10,-1),Kit.CREAM,1.)
		h.draw_polyline(PackedVector2Array([end-Vector2(8,0),p,end+Vector2(8,0)]),Kit.ARMOR,2.,true)
		h.draw_colored_polygon(PackedVector2Array([end-Vector2(6,side*3),end+Vector2(6,-side*3),p+Vector2(0,side*3)]),Kit.GOLD)
	h.draw_line(p-Vector2(0,5),p+Vector2(0,5),Kit.GOLD,1.5)


static func goal_portrait(h,k,p):
	var face=Rect2(p-Vector2(16,16),Vector2(32,32))
	h.draw_rect(face.grow(2),Kit.NAVY)
	h.art(k,face)
	Kit.edge(h,face.grow(1),Kit.GOLD,9.,2.)


# Use the same contact timing as the numbers on the board. A unit can
# already be absent from the rules while the killing shot is in flight.
static func riddle_progress(h):
	var g=h.g
	var o=g.objective
	var guards=[]
	var cleared=0
	for id in o.riddle_cards:
		var unit=o.present(g,id)
		var hp=h.visible_life(unit if unit!=null else {"id":id,"hp":0})
		var done=id not in o.targets and hp<=0
		guards.append({"k":o.riddle_cards[id],"hp":hp,"done":done})
		if done:cleared+=1
	var seal=not o.marks.is_empty()
	return {"guards":guards,"cleared":cleared,"seal":seal,"covered":seal and o.holds(g,o.marks[0],0)}


# A goal is a short row of icon, copy and optional completed state. Read
# progress from the battle itself so undo, resumed games and previews agree.
const TIME = -1
const SOUL = -2
const ENERGY = -3
const STRIKE = -4
const LIFE = -6
const SEAL = -5
const DEFEND = -7
const GOAL_BOTTOM = 130.

static func chapter_parts(g):
	var o=g.objective
	var parts=[[TIME,"%d/%d轮"%[maxi(1,g.round_number()),o.limit]]]
	match o.rule:
		"guard":
			parts.append([4,"桥心结阵",o.guard_ready(g)])
			parts.append([DEFEND,"守住 %d/3"%o.points[0]])
		"muster":
			var n=o.marks.filter(func(z):return o.runner(g,z)).size()
			parts.append([133,"兽人距格隆 ≥3 格"])
			parts.append([SEAL,"占鼓印 %d/2"%n,n==2])
		"escort":
			parts.append([91,"送到北哨" if o.marks[0]==31 else "送到东岸"])
			parts.append([SEAL,"消印 %d/2"%o.points[0],o.points[0]>=2])
		"breach":
			var paid=g.side==0 and g.paid
			parts.append([Heroes.PORTRAIT_BASE + g.heroes[0].race,"已付血契" if paid else "先付血契",paid])
			parts.append([126,"破门 %d/2"%(2-o.targets.size())])
		"gale":
			var repeat=o.points[0]==1 and o.wind_row==int(g.heroes[0].z/9)
			if o.points[0]<2:parts.append([11,("换行左筑墙" if repeat else "偶数轮左筑墙")+" %d/2"%o.points[0]])
			if o.targets:parts.append([80,"拆塔 %d/2"%(2-o.targets.size())])
		"beacon":
			parts.append([165,"龙裔点灯 %d/3"%o.points[0],o.can_light(g)])
			parts.append([ENERGY,"留 2",g.players[0].energy>=2])
			parts.append([SEAL,"四邻无敌方机械"])
		"mirror":
			var text="一人一影占双镜"
			if o.first_mirror>=0:
				text="下次行动换镜" if g.turn==o.mirror_turn else ("实身到下镜" if o.first_mirror==0 else "实身到上镜")
			parts.append([Heroes.PORTRAIT_BASE + g.heroes[0].race,text])
		"return":
			var mark=o.marks[0]
			var need=1 if mark==41 else 2
			var n=o.phantoms(g,mark)
			parts.append([Heroes.PORTRAIT_BASE + g.heroes[0].race,"站麦壳" if mark==41 else "回渡口",g.heroes[0].z==mark])
			parts.append([SOUL,"四邻幻魂 %d/%d"%[n,need],n>=need])
	return parts


static func lesson_parts(h):
	var course=h.m.guide.course
	var g=h.g
	match course.level:
		0:
			if course.step==0:return [[137,"部署扈从"]]
			if course.step<9:return [[137,"拦住弓手"]]
			return [[5,"击败敌方弓手"]]
		1:
			var left=0
			for u in g.units.values():
				if u.s==1 and u.k==5:left+=1
			return [[5,"击退射手 %d/2"%(2-left)]]
		2:
			if course.step==0:return [[4,"治疗盾兵"]]
			if course.step==1:return [[16,"冻住敌方盾兵"]]
			if course.step>=3 and course.step<8:return [[5,"击败敌方弓手"]]
			return [[4,"盾兵反击"]]
		3:return [[4,"清空中路"]] if course.step<10 else [[6,"冲锋破后排"]]
	return [[STRIKE,"击败"],[Heroes.PORTRAIT_BASE + g.heroes[1].race,h.H.ALL[g.heroes[1].race].name]]


static func riddle_parts(h):
	var state=riddle_progress(h)
	var count=state.guards.size()
	var parts=[[TIME,"本次行动内"]]
	if state.cleared<count:
		if count>1:
			var next=state.guards.filter(func(unit):return not unit.done).front()
			parts.append([next.k,"清除灵狐 %d/%d"%[state.cleared,count]])
		else:
			var guard=state.guards[0]
			var verb="一击斩杀" if guard.k==132 else ("摧毁" if guard.k in h.D.BUILDINGS else "击破")
			parts.append([guard.k,verb+" "+h.C[guard.k].n])
			parts.append([LIFE,str(guard.hp)])
	elif state.seal and not state.covered:
		parts.append([SOUL,"实身封残影"])
	else:
		if state.seal:parts.append([SEAL,"守住残影",true])
		var foe=h.g.heroes[1]
		parts.append([Heroes.PORTRAIT_BASE + foe.race,"击败 "+h.H.ALL[foe.race].name])
		if not foe.get("unseen",false):h.target_seal(foe.z,Kit.GOLD,.32)
	return parts


static func goal_parts(h):
	var g=h.g
	if h.m.guide.course!=null:return lesson_parts(h)
	if g.objective:
		if g.objective.rule=="riddle":return riddle_parts(h)
		return chapter_parts(g)
	var foe=g.heroes[1]
	var parts=[[STRIKE,"击败"],[Heroes.PORTRAIT_BASE + foe.race,h.H.ALL[foe.race].name]]
	if g.festival.get("limit",0)>0:
		parts[0]=[TIME,"行动 %d/%d  禁技能"%[g.players[0].round,g.festival.limit]]
		parts[1][1]="击败 "+parts[1][1]
	return parts


static func goal_icon(h,id,p):
	if id>=0:
		goal_portrait(h,id,p)
	elif id==TIME:
		hourglass(h,p)
	elif id==SOUL:
		for side in [-1,1]:
			h.draw_colored_polygon(PackedVector2Array([p,p+Vector2(side*14,-16),p+Vector2(side*9,4)]),Kit.ARMOR)
		h.draw_circle(p,12,Color("142646"))
		for side in [-1,1]:h.jewel(p+Vector2(5*side,0),3.,Kit.ARMOR)
	elif id==STRIKE:
		h.badge_sprite(h.GLYPHS.atk,p,.82)
	elif id==LIFE or id==DEFEND:
		h.badge_sprite(h.GLYPHS.heart if id==LIFE else h.GLYPHS.shield,p,.8)
	elif id==ENERGY:
		h.badge_sprite(19,p,.86)
	else:
		h.Metal.seal(h,p,12.,Kit.INSET)
		h.jewel(p,8.,Kit.GOLD)


static func stage_key(h,parts):
	var o=h.g.objective
	if h.m.guide.course!=null:return parts[0][0]
	if not o:return 0
	match o.rule:
		"escort","return","beacon":return o.marks[0]
		"mirror":return o.first_mirror
		"riddle":return parts[1][0]
		"breach":return o.targets.size()
	return o.points[0]


static func goal_row(h,parts):
	var widths=[]
	var size=24 if h.m.handheld else 22
	var help=h.g.objective!=null
	var width=20+(42 if help else 0)
	for item in parts:
		var w=ceilf(h.bold.get_string_size(item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)+66
		widths.append(w)
		width+=w
	var box=Rect2(800.-width*.5,SCORE_BOX.position.y,width,GOAL_BOTTOM-SCORE_BOX.position.y)
	h.goal_rect=box
	if help:h.buttons.objective=box
	var hot=help and box.has_point(h.mouse)
	var pressed=help and h.pressing("objective")
	Kit.plaque(h,box,hot,pressed,Kit.GOLD)
	var stage=stage_key(h,parts)
	if stage!=h.goal_stage:
		h.goal_since=h.m.tick if h.goal_stage!=null else -1.
		h.goal_stage=stage
	var age=h.m.tick-h.goal_since
	if age<.56 and not h.m.profile.reduced_motion and h.m.profile.flash>0:
		Kit.edge(h,box.grow(2.),Color(Kit.CREAM,sin(PI*age/.56)*.4*h.m.profile.flash),10,2.)
	var y=box.get_center().y+(2 if pressed else 0)
	var x=box.position.x+10.
	for i in parts.size():
		var item=parts[i]
		if i:
			h.draw_line(Vector2(x,y-13),Vector2(x,y+13),Kit.LINE,1.6)
		goal_icon(h,item[0],Vector2(x+28,y))
		var color=Kit.CREAM if item[0]==TIME else Kit.GOLD
		if item.size()>2 and item[2]:color=Kit.TEAL
		Kit.label(h,item[1],x+53,y+size*.36,widths[i]-63,size,color,true,true)
		x+=widths[i]
	if help:
		var p=Vector2(x+19,y)
		h.Metal.seal(h,p,14.,Kit.CHOSEN if hot else Kit.NAVY)
		Kit.label(h,"?",p.x-12,y+7,24,20,Kit.GOLD,true,true)


static func mode_plate(h):
	var m=h.m
	var title=C.MODES[m.strategy]
	var suffix=battle_label(m).trim_prefix(title).strip_edges()
	var size=23 if m.handheld else 21
	var right=minf(MODE_BADGE.end.x,h.battle_safe.end.x-12.)
	var extra=0 if suffix.is_empty() else 30+ceilf(h.bold.get_string_size(suffix,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var left=ceilf(h.bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var box=Rect2(right-left-extra-64,maxf(MODE_BADGE.position.y,h.battle_safe.position.y+6.),left+extra+64,50)
	h.mode_rect=box
	h.Metal.cut(h,box,11,Kit.BRASS)
	h.Metal.cut(h,box.grow(-1.6),10,Kit.NAVY)
	h.Metal.cut(h,box.grow(-4),9,Color("162d41"))
	var x=box.position.x+32
	var y=box.get_center().y
	h.jewel(Vector2(box.position.x+17,y),5,Kit.GOLD)
	h.jewel(Vector2(right-17,y),5,Kit.GOLD)
	Kit.label(h,title,x,y+8,left,size,Kit.CREAM,true,true)
	if extra:
		x+=left+15
		h.draw_line(Vector2(x,y-13),Vector2(x,y+13),Kit.BRASS,1.4)
		Kit.label(h,suffix,x+15,y+8,extra-30,size,Kit.GOLD,true,true)


static func battle_label(m):
	var label = C.MODES[m.strategy]
	match m.strategy:
		C.STORY: return label+"  第 %d 章"%(m.stage+1)
		C.PUZZLE: return label+"  第 %d 题"%(m.stage+1)
		C.FESTIVAL:
			# m.stage is only a difficulty tier. The run counts formal matches.
			var run = m.profile.saga.run
			if run.get("trial",false): return label+"  传承试炼"
			if run.has("stage"): return label+"  第 %d 战"%(run.stage+1)
		C.TUTORIAL:
			var course = m.guide.course
			if course != null:
				return label+"  第 %d/%d 关  %s"%[course.level+1,course.LESSONS.size(),course.page().name]
		C.DUEL:
			if m.tryout != null: return label+"  试战"
	return label


static func target(h):
	var m=h.m
	var g=h.g
	if g.winner<0 and (m.guide.course==null or not m.guide.course.current().is_empty()):
		mode_plate(h)
		if g.objective and g.objective.rule=="flags":
			h.goal_rect=SCORE_BOX
			flag_score(h,g.objective)
		else:
			goal_row(h,goal_parts(h))
	elif g.objective and g.objective.rule=="flags" and m.rim.covenant.standards.remaining(m.tick)>0.:
		flag_score(h,g.objective)
	return maxf(21,h.battle_safe.position.y+8.)


static func ground(h):
	var g = h.g
	if g.objective!=null and g.objective.rule=="flags":
		h.m.rim.covenant.standards.draw(h)
		return
	if g.objective == null or g.winner >= 0:
		return
	var m = h.m
	var o = g.objective
	for z in o.markers(g):
		var p = m.board_c[z]
		var shade = Color("ffda64")
		h.target_seal(z,shade,.31)
		if z in g.units and not g.hidden_at(z,0): continue
		if not m.can_inspect() or (z in m.rim.covenant.objectives and m.rim.covenant.objectives[z].visible): continue
		if o.rule == "return" and z==41:
			h.draw_line(p+Vector2.DOWN*14,p+Vector2.UP*10,shade,2.)
			for i in 3:
				for s in [-1,1]:
					h.draw_line(p+Vector2(0,i*6-6),p+Vector2(s*6,i*6-12),shade,3.5,true)
		else:
			h.jewel(p,10,shade)
