extends RefCounted
const R = preload("res://src/app/festival_run.gd")
const F = R.F
const K = preload("res://src/ui/command_theme.gd")
const H = preload("res://data/heroes.gd")
const G = R.G
const DB = F.DB
const Icons = preload("res://src/ui/festival_icons.gd")
var fx=Icons.new()
var shadow=preload("res://src/ui/festival_shadows.gd").new()
var page = ""
var playing = false
# Leaving the scene never spends a visit. The saved run owns the station.
var at_map = false
var parents = []
var race = -1
var length = 5
var lane = 0
var basic=false
var diff = 0
var revision = -1
var at = 0
const ITEM_PAGE=14
var starting=-1
var first_card=0
const ROWS=5
const ROW_HEIGHT=59
const LIST=Rect2(768,422,444,ROWS*ROW_HEIGHT)
const TRACK=Rect2(1195,422,6,ROWS*ROW_HEIGHT-8)
const SUMMARY=Rect2(454,623,274,96)
const PREVIEW=Rect2(340,156,920,588)
const RULES=Rect2(778,358,426,206)
const BACKGROUNDS=[Color("104344"),Color("3a285a"),Color("602337")]
const ACCENTS=[K.TEAL,Color("cfb0ff"),Color("ffab87")]
var offset = 0
var old = -1
var legacy = preload("res://src/ui/classic_view.gd").new()
var report=preload("res://src/ui/festival_report.gd").new()
var editions = []
var prompt = ""
var confirm_text = ""
var confirm_curse = ""
var confirm_seal = 0
var action = ""
var swap_at = -1
var pact_kind=-1
var pact_choice=0
var stage = preload("res://src/ui/festival_stage.gd").new()

func fullscreen(r):
	return playing and not r.is_empty() and r.phase!="report" and page in ["","spring","event","fire","store","deck","effects","enchant","plan","recast","exchange","visitor"]

# Selecting a mode always lands in setup. Changing scenes within an edition
# only clears transient controls and keeps the player inside that edition.
func reset():
	at_map=false
	playing=false
	clear_page()

# Inspection pages remember only UI state. The run, stock and branch always
# come from the latest successful save, even after changing the deck.
func inspect_page(next):
	if page==next: return
	var trail=parents.duplicate()
	var seen=trail.find_custom(func(item):return item.page==next)
	if seen>=0:
		parents.resize(seen+1)
		restore_page()
		return
	if page!="":
		trail.append({"page":page,"at":at,"offset":offset,"swap":swap_at,"old":old,
			"kind":pact_kind,"choice":pact_choice,"pages":report.pages.duplicate()})
	clear_page()
	parents=trail
	page=next


func restore_page():
	var trail=parents.duplicate()
	var state=trail.pop_back()
	clear_page()
	parents=trail
	page=state.page
	at=state.at
	offset=state.offset
	swap_at=state.swap
	old=state.old
	pact_kind=state.kind
	pact_choice=state.choice
	report.pages=state.pages


func clear_page():
	parents.clear()
	report.reset()
	shadow.dragged=-1
	shadow.chosen=-1
	stage.shop_scene.release()
	stage.loot_scene.release()
	starting=-1
	first_card=0
	stage.hearth.clear()
	stage.selected=-1
	stage.map_key=[]
	stage.tapped=""
	stage.marked=""
	stage.pending_stop=""
	stage.destination=Vector2.INF
	stage.showing_map=false
	stage.peeking=false
	stage.preview.picked=""
	stage.skip()
	page = ""
	prompt = ""
	old = -1
	legacy.doc={}
	editions=[]
	offset = 0
	swap_at = -1
	pact_kind=-1
	pact_choice=0
	at = 0

func back(h):
	var before=scene(h.m.profile.saga.run)
	var handled=close_page(h)
	if handled:change_scene(h,before)
	return handled

func close_page(h):
	if stage.peeking:
		stage.peeking=false
		return true
	if report.close():return true
	if not legacy.doc.is_empty():
		legacy.doc={}
		return true
	if starting>=0:
		starting=-1
		return true
	if prompt!="":
		prompt = ""
		return true
	if stage.selected>=0:
		stage.selected=-1
		return true
	if page=="event" and pact_kind>=0:
		pact_kind=-1
		return true
	if page=="visitor" and swap_at>=0:
		swap_at=-1
		return true
	if not parents.is_empty():
		restore_page()
		return true
	if page!="":
		if page in ["fire","store"]:
			at_map=true
		clear_page()
		return true
	if playing:
		reset()
		return true
	return false

func button(h,id,title,x,y,w,primary=false,on=false,enabled=true):
	var op=id.get_slice(":",0)
	var icon=Icons.IDS.get(op,-1)
	var rich=Icons.tagged(title) or icon>=0
	var rect=Rect2(x,y,w,56)
	var key="cup:"+id
	if primary and enabled:
		K.button(h,key,rect,"" if rich else title,K.Role.PRIMARY,on,enabled,21)
	elif enabled and w>=95:
		h.buttons[key]=rect
		var hot=on or rect.has_point(h.mouse) or h.keyboard_id==key
		K.plaque(h,rect,hot,h.pressing(key))
		if not rich:K.label(h,title,x+12,y+35+int(h.pressing(key))*3,w-24,21,K.TEAL if hot else K.CREAM,true,hot)
	else:K.button(h,key,rect,"" if rich else title,K.Role.NORMAL,on,enabled,21)
	if rich:
		var pad=45 if icon>=0 else 0
		if op=="train":h.Enchant.rune(h,int(id.get_slice(":",1)),Vector2(x+33,y+28),17)
		elif icon>=0:Icons.glyph(h,icon,Vector2(x+28,y+28),39)
		Icons.label(h,title,x+pad+3,y+36,w-pad-8,20,(K.NAVY if primary else K.CREAM) if enabled else K.QUIET,true)

func line(h,title,x,y,width,size=21,color=K.CREAM):
	Icons.label(h,title,x,y,width,size,color)

func details(h,title,x,y,w):
	for row in h.card_lines(title,w,20):
		line(h,row,x,y,w,20,K.SUB)
		y+=28

func show(h):
	var p = h.m.profile
	var b = p.saga
	var r = b.run
	if r.is_empty() or r.phase=="report":playing=false
	if revision!=b.rev:
		revision=b.rev
		if page=="": offset=0
	if race<0: race=p.hero if p.hero in F.ROSTER else 0
	if fullscreen(r):
		# Returning from the deck, relics or a save stays in the same visit.
		if page=="" and not at_map:
			if R.Camp.here(r,"camp"):page="fire"
			elif R.Camp.here(r,"market"):page="store"
		stage.show(h,self,r)
		overlay(h)
		return
	stage.showing_map=false
	var empty = r.is_empty()
	var tab = page if page!="" else ("join" if empty else "report")
	var who = race if empty else r.race
	var status = "%s    ·    方境 %d 年" % [H.ALL[who].name,r.get("year",p.year)]
	if page=="archive":
		status="历届战绩    ·    累计夺冠 %d 次"%p.cups
		button(h,"catalogue","大典图鉴",1190,100,196)
	elif tab=="report":
		status="本届战绩"
		Icons.stats(h,r,904,135)
	elif not empty:
		status+="    正赛 %d / %d"%[r.stage,r.length]
		Icons.stats(h,r,904,135)
	else: status="方境 %d 年    ·    累计夺冠 %d 次"%[p.year,p.cups]
	line(h,status,444,144,920,23,K.GOLD)
	if page!="": button(h,"back","收起",1405,100,132)
	var panel=Rect2(430,174,1107,563)
	K.panel(h,panel,ACCENTS[diff] if tab=="join" else K.BRASS)
	if tab=="join":
		var right=BACKGROUNDS[diff]
		var left=right.lerp(K.NAVY,.76)
		h.draw_polygon(K.Metal.outline(panel.grow(-3),14.),PackedColorArray([left,right,right,right,right,left,left,left]))
	match tab:
		"join": enrollment(h,b)
		"report","archive": archive(h,b)
		"catalogue":catalogue(h,b,who)
	if page=="" and starting<0:
		button(h,"archive","历届战绩",445,784,157)
	overlay(h)

func overlay(h):
	stage.animate(h)
	shadow.animate(h,self)
	if prompt!="":
		h.buttons.clear()
		h.draw_rect(Rect2(0,0,1600,900),Color("020915ce"))
		if action.begins_with("dotrain:") or action=="doprepare":
			var face=Rect2(495,208,336,448)
			var c=h.m.profile.saga.run.cards[at]
			h.full_card(c.k,face,true,1.,true)
			var preview=F.Enchant.with_preparation(c,c.id) if action=="doprepare" else {"k":c.k,"mod":int(action.get_slice(":",1))}
			h.Enchant.face_tag(h,face,preview,-1,true)
			K.panel(h,Rect2(860,258,474,347))
			line(h,prompt,903,326,397,26,h.Enchant.tint(0 if action=="doprepare" else preview.mod))
			details(h,confirm_text,903,395,385)
			button(h,"cancel","取消",894,503,183)
			button(h,"yes","确认附魔",1095,503,202,true)
			return
		if action=="fight:2":
			var r=h.m.profile.saga.run
			K.panel(h,Rect2(436,234,728,434))
			line(h,prompt,483,301,475,29,K.GOLD)
			stage.preview.stats(h,r,Vector2(1044,291),47)
			details(h,confirm_text,483,365,635)
			line(h,"胜利奖励",484,505,183,24,K.GOLD)
			stage.preview.rewards(h,r,"trial",Vector2(903,497),false)
			button(h,"cancel","取消",490,582,245)
			button(h,"yes","开始试炼",843,582,245,true)
			return
		if confirm_curse!="":
			var tip={}
			K.panel(h,Rect2(436,241,728,418))
			var color=h.Enchant.tint(confirm_seal) if confirm_seal else K.SUCCESS
			shadow.offer(h,self,Rect2(469,265,662,255),prompt,confirm_text,confirm_curse,tip,color)
			button(h,"cancel","取消",490,565,245)
			button(h,"yes","确认契约",843,565,245,true)
			h.rules.effect_note(h,tip)
			return
		K.panel(h,Rect2(436,300,728,278))
		line(h,prompt,483,367,635,29,h.Enchant.tint(confirm_seal) if confirm_seal else K.GOLD)
		details(h,confirm_text,483,413,628)
		button(h,"cancel","取消",490,484,245)
		button(h,"yes","确认",843,484,245,true)
	fx.draw(h)

func enrollment(h,b):
	var lv=R.Path.level(b,race)
	lane=mini(lane,lv)
	for i in F.ROSTER.size():
		var id=F.ROSTER[i]
		var tile=Rect2(453+132*i,194,123,59)
		K.button(h,"cup:hero:"+str(id),tile,"",K.Role.NORMAL,id==race)
		Icons.portrait(h,id,tile.position+Vector2(30,30),22.)
		K.label(h,H.ALL[id].name,tile.position.x+55,231,58,20,K.TEAL if id==race else K.CREAM,true,true)
	for x in [748,1226]:
		h.draw_line(Vector2(x,277),Vector2(x,710),Color(ACCENTS[diff],.38),1.5)
		h.jewel(Vector2(x,277),4.,ACCENTS[diff])
		h.jewel(Vector2(x,710),4.,ACCENTS[diff])
	line(h,"初始牌组",768,298,148,25,K.GOLD)
	for j in 3:
		var x=768+j*151
		K.button(h,"cup:lane:"+str(j),Rect2(x,314,139,53),F.TRACKS[race][j],K.Role.NORMAL,lane==j,lv>=j,22)
		if lv<j:
			var p=Vector2(x+28,340)
			h.draw_arc(p,6,PI,TAU,12,K.QUIET,2.,true)
			K.Metal.cut(h,Rect2(p-Vector2(8,1),Vector2(16,12)),2.,K.QUIET)
			h.draw_circle(p+Vector2(0,4),2.,K.NAVY)
	line(h,F.STARTER_TIPS[F.TRACKS[race][lane]],770,403,440,20,K.CREAM)
	var cards=F.start(race,lane)
	var hovered=starter_list(h,cards)
	if hovered>=0:
		card_summary(h,cards[hovered])
	else:
		hero_summary(h,b)
	settings(h)
	button(h,"open","报名",1245,779,288,true)
	if starting>=0:
		preview(h,cards[starting])

func hero_summary(h,b):
	var hero=H.ALL[race]
	var portrait=Rect2(454,276,274,295)
	var source=h.hero_region(race)
	source.size.y=source.size.x*portrait.size.y/portrait.size.x
	h.draw_texture_rect_region(h.HERO_ART,portrait,source)
	h.wash(Rect2(454,478,274,93),Color(K.NAVY,0.),K.NAVY,true)
	h.road.marks(h,race,Vector2(485,308),22)
	var title=R.Path.title(R.Path.read(b,race),race)
	line(h,hero.name,469,554,86,28,K.GOLD)
	line(h,hero.role if title=="" else title,555,553,166,19,K.CREAM)
	K.edge(h,portrait,K.BRASS)
	h.skill_art(race,Vector2(480,604),23.)
	line(h,hero.skill,518,612,210,24,ACCENTS[diff])
	h.rules.draw(h,hero.desc,Rect2(455,637,264,79),19)

func starter_list(h,cards):
	var hovered=-1
	for j in ROWS:
		var i=first_card+j
		var key="cup:starter:"+str(i)
		var rect=Rect2(LIST.position+Vector2(0,j*ROW_HEIGHT),Vector2(411,51))
		var hot=rect.has_point(h.mouse) or h.keyboard_id==key
		if hot and starting<0 and h.setup_drag.is_empty() and (not h.m.handheld or h.keyboard_id==key):
			hovered=i
		h.choice_frame(key,rect,hot)
		var art=Rect2(rect.position+Vector2(8,6),Vector2(165,39))
		var crop=h.source_crop(cards[i],art)
		var points=PackedVector2Array()
		var uv=PackedVector2Array()
		for p in [Vector2.ZERO,Vector2(.45,0),Vector2.RIGHT,Vector2.ONE,Vector2(.45,1),Vector2.DOWN]:
			points.append(art.position+p*art.size)
			uv.append((crop[1].position+p*crop[1].size)/crop[0].get_size())
		var ink=Color.WHITE
		var clear=Color(ink,0.)
		h.draw_polygon(points,PackedColorArray([ink,ink,clear,clear,ink,ink]),uv,crop[0])
		K.label(h,DB.CARDS[cards[i]].n,art.end.x,rect.position.y+33,219,22,K.TEAL if hot else K.CREAM,true,hot)
	h.draw_rect(TRACK,K.NAVY)
	var thumb=TRACK.size.y/cards.size()
	h.draw_rect(Rect2(TRACK.position+Vector2(0,thumb*first_card),Vector2(TRACK.size.x,thumb*ROWS)),ACCENTS[diff])
	return hovered if h.rules.ready([] if hovered<0 else ["signup",race,lane,hovered],h.m.tick) else -1

func card_summary(h,k):
	h.full_card(k,Rect2(480,276,222,296),true,1.,true)
	stage.center(h,DB.type_line(k)+"   ·   "+DB.PURPOSE[k],Vector2(591,600),272,19,h.frame_color(k))
	h.rules.draw(h,DB.mechanic(k),SUMMARY,19)

func settings(h):
	var hint=R.S.HINT[length]
	line(h,"正赛场次",1246,298,145,25,K.GOLD)
	for j in R.LENGTHS.size():
		var n=R.LENGTHS[j]
		K.button(h,"cup:len:"+str(n),Rect2(1246+92*j,314,82,53),"%d 战"%n,K.Role.NORMAL,length==n,true,21)
	line(h,hint[0],1246,404,270,21,K.CREAM)
	line(h,hint[1],1246,436,270,21,K.CREAM)
	K.Metal.trim_line(h,462,1246,266,ACCENTS[diff])
	line(h,"挑战难度",1246,504,270,25,K.GOLD)
	for j in F.DIFFICULTY.size():
		var key="cup:diff:"+str(j)
		var box=Rect2(1246,522+66*j,266,55)
		var hot=diff==j or box.has_point(h.mouse) or h.keyboard_id==key
		h.buttons[key]=box
		K.plaque(h,box,hot,h.pressing(key),ACCENTS[j])
		var p=box.get_center()
		for dot in j+1:h.jewel(p+Vector2(-87+14*dot-7*j,0),6.,ACCENTS[j])
		stage.center(h,F.DIFFICULTY[j],p,115,23,ACCENTS[j] if hot else K.CREAM)
		if diff==j:K.tick(h,p+Vector2(91,0),12.,ACCENTS[j])

func preview(h,k):
	K.shade(h,PREVIEW)
	h.full_card(k,Rect2(384,210,360,480),true,1.,true)
	line(h,DB.CARDS[k].n,778,270,426,34,K.GOLD)
	line(h,DB.type_line(k)+"   ·   "+DB.PURPOSE[k],778,315,426,22,h.frame_color(k))
	h.draw_line(Vector2(778,335),Vector2(1204,335),K.LINE)
	h.rules.draw(h,DB.mechanic(k),RULES,24)
	button(h,"unpeek","返回报名",778,620,426,true)

func signup_input(h,e):
	if race<0 or page!="" or not h.m.profile.saga.run.is_empty():return false
	if starting>=0:
		h.setup_drag.clear()
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
			if not PREVIEW.has_point(e.position):h.back()
			elif h.button_at(e.position)=="cup:unpeek":h.activate("cup:unpeek")
			return true
		if e is InputEventKey:return e.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER]
		return not (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT)
	if not (e is InputEventMouseMotion or e is InputEventMouseButton):return false
	if h.setup_drag.get("lane")=="starter":
		var drag=h.setup_drag
		var dy=e.position.y-drag.start.y
		if drag.bar:
			first_card=clampi(roundi(drag.first+dy/drag.step),0,drag.limit)
		elif e.position.distance_to(drag.start)>12 or drag.moved:
			drag.moved=true
			first_card=clampi(drag.first-roundi(dy/ROW_HEIGHT),0,drag.limit)
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			h.setup_drag={}
			if not e.canceled and not drag.moved and not drag.bar and drag.id!="" and h.button_at(e.position)==drag.id:
				h.activate(drag.id)
		return true
	if not (e is InputEventMouseButton and e.pressed and LIST.has_point(e.position)):return false
	var limit=F.start(race,lane).size()-ROWS
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		first_card=clampi(first_card+(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),0,limit)
		return true
	if e.button_index==MOUSE_BUTTON_LEFT:
		var bar=TRACK.grow(12).has_point(e.position)
		var step=TRACK.size.y/(limit+ROWS)
		if bar:
			var row=(e.position.y-TRACK.position.y)/step
			if row<first_card or row>=first_card+ROWS:
				first_card=clampi(roundi(row-ROWS*.5),0,limit)
		h.setup_drag={"lane":"starter","id":h.button_at(e.position),"start":e.position,
			"first":first_card,"limit":limit,"moved":false,"bar":bar,"step":step}
		return true
	return false

func item_frame(h,key,rect,selected):
	var hot=stage.hit(h,key,rect) or h.keyboard_id=="cup:"+key
	if selected or hot:
		K.field(h,rect,selected,hot)
	else:
		K.Metal.cut(h,rect,14,K.LINE.darkened(.4))
		K.Metal.cut(h,rect.grow(-1.5),12.5,K.INSET)

func catalogue(h,b,who):
	var discovered=R.hero(b,who).found
	var group=F.pool(who)+F.CONTRACT
	var items=[]
	for id in group:
		if id in discovered:items.append(id)
	var count=items.size()
	for id in group:
		if id not in discovered:items.append(id)
	offset=clampi(offset,0,(items.size()-1)/12)
	at=clampi(at,offset*12,mini(items.size()-1,offset*12+11))
	line(h,"宝物收藏",462,241,366,27,K.GOLD)
	line(h,H.ALL[who].name+"   ·   已发现 %d / %d"%[count,items.size()],1090,244,395,22,K.GOLD)
	for i in range(offset*12,mini(items.size(),offset*12+12)):
		var id=items[i]
		var cell=Rect2(460+145*(i%4),278+120*((i%12)/4),134,110)
		item_frame(h,"effect:"+str(i),cell,i==at)
		var p=cell.get_center()-Vector2(0,12)
		if id in discovered:h.jewel(cell.position+Vector2(17,17),6,K.GOLD)
		stage.glow(h,p,45,stage.rarity_color(id),.68)
		stage.emblem(h,id,p,79)
		stage.center(h,F.effects([id]),p+Vector2(0,49),127,17,K.GOLD if id in discovered else K.SUB)
	button(h,"less","上一页",460,660,160,false,false,offset>0)
	button(h,"more","下一页",628,660,160,false,false,offset+1<(items.size()+11)/12)
	button(h,"archive","返回历届战绩",795,660,231)
	var current=items[at]
	var pos=Vector2(1280,392)
	stage.showcase(h,current,pos,208,true)
	stage.center(h,F.effects([current]),Vector2(1280,534),415,28,K.GOLD)
	var effect=stage.description(current)
	h.rules.draw(h,h.rules.effect_text(effect),Rect2(1076,552,411,112),20,true,true)
	var status="此英雄已发现" if current in discovered else "此英雄尚未发现"
	var marker=stage.RARITY[stage.rank(current)]+"   ·   "+stage.category(current)+"   ·   "+status
	stage.center(h,marker,Vector2(1282,693),427,20,stage.rarity_color(current))

func grant(h,r):
	stage.backdrop(h,r.visited.back() if r.branch=="" else r.route[r.choice].realm)
	var kind=r.grant
	K.panel(h,Rect2(416,165,768,591))
	var title={"train":"附魔赠礼","heal":"疗养地","supply":"补给站","forge":"免费重铸","study":"传承修习","clean":"净化泉"}[kind]
	var id={"train":4,"heal":0,"supply":6,"forge":7,"study":5,"clean":3}[kind]
	stage.center(h,title,Vector2(800,235),620,34,K.GOLD)
	stage.glow(h,Vector2(800,397),148,Icons.INKS[id])
	Icons.glyph(h,id,Vector2(800,397),200)
	if kind=="supply":
		button(h,"supply:0","岗楼新兵",503,593,280)
		button(h,"supply:1",Icons.MONEY+"+2",819,593,280)
	else:
		button(h,{"train":"enchant","heal":"heal","forge":"recast","study":"study","clean":"spring"}[kind],"领取赠礼",654,590,292,true)
	button(h,"pass","放弃",690,675,220)

func guest(h,r):
	var j=r.visitor
	stage.backdrop(h,r.route[r.choice].realm)
	K.panel(h,Rect2(246,160,1110,586))
	stage.hearth.figure(h,R.Camp.GUESTS[j],Rect2(266,211,416,416),.51,"guest")
	stage.center(h,R.Camp.VENDORS[j],Vector2(965,259),590,37,K.GOLD)
	details(h,R.Camp.visitor_text(r),710,345,524)
	var enough=r.coins>=R.Camp.COSTS[j]
	if j==4 and ("oath" in r.signs or ("scar" if r.get("rules",1)>=2 else "burden") in r.curses):enough=false
	if j>=8:
		var choices=R.Camp.trade_options(r,swap_at)
		if not choices:
			var n=0
			for index in r.curses.size():
				if not R.Camp.trade_options(r,index):continue
				button(h,"select_hex:"+str(index),F.effects([r.curses[index]]),691+(n%3)*188,421+66*(n/3),176)
				n+=1
			if not n:line(h,"暂无可解除的长期代价",710,488,502)
		else:
			button(h,"select_hex:-1","‹ "+F.effects([r.curses[swap_at]]),701,389,255,false,true)
			if j==11:button(h,"engrave","选择未附魔卡牌",716,485,440,true)
			else:
				var end=mini(choices.size(),offset*6+6)
				for index in range(offset*6,end):
					button(h,"visitor_choice:"+str(index),F.effects([choices[index]]),691+(index%3)*188,457+66*(index%6/3),176)
				if choices.size()>6:button(h,"trade_next","换一页",984,389,211)
	elif j==7:
		var items=r.curses
		var buttons=0
		for i in items.size():
			if items[i] in ["ban","scar"] or not F.Hex.unlocked(r,items[i]):continue
			button(h,"visitor_choice:"+str(i),F.effects([items[i]]),692+188*(buttons%3),416+65*(buttons/3),178,false,false,enough)
			buttons+=1
		if not buttons:line(h,"暂无可选目标",710,488,502)
	else:
		button(h,"exchange" if j in [0,2,3] else "visitor_choice:0","选择卡牌" if j in [0,2,3] else "接受",715,473,451,true,false,enough)
	if not enough:line(h,"战勋不足或已有该契约",714,573,522,21,K.DANGER)
	button(h,"fire","返回营地",712,623,464)

func choices(h,r,c):
	var options=F.Enchant.offers(r,c)
	stage.center(h,"选择附魔",Vector2(1310,245),422,28,K.GOLD)
	var center=Vector2(1312,362)
	var face=Rect2(center-Vector2(67,89),Vector2(134,178))
	h.full_card(c.k,face,true,1.,true)
	h.Enchant.face_tag(h,face,c)
	for j in options.size():
		var seal=options[j]
		var id="train:"+str(seal)
		var rect=Rect2(1100,463+113*j,430,105)
		var hot=stage.hit(h,id,rect)
		K.plaque(h,rect,hot,h.pressing("cup:"+id),h.Enchant.tint(seal))
		h.Enchant.rune(h,seal,Vector2(1150,rect.get_center().y),31,true)
		line(h,F.BRANCH[seal]+"  ·  "+F.Enchant.grade_name(seal),1202,rect.position.y+32,282,23,h.Enchant.tint(seal))
		h.rules.draw(h,F.EXTRAS[seal],Rect2(1202,rect.position.y+43,306,52),18)
	if not options:stage.center(h,"这张牌已有印记",Vector2(1311,585),406,23,K.SUB)

func workshop(h,r):
	at=clampi(at,0,r.cards.size()-1)
	var c=r.cards[at]
	var can=R.Camp.ready(r)
	var cards=r.cards
	var curve=[0,0,0,0]
	for item in cards:curve[mini(3,F.Enchant.printed(item,r.get("purged",0))/2)]+=1
	line(h,"卡牌 %d"%cards.size(),57,158,463,27,K.GOLD)
	for i in 4:
		var x=560+136*i
		line(h,["0–1","2–3","4–5","6+"][i]+" 费",x,148,66,17,K.SUB)
		h.draw_rect(Rect2(x,158,105,5),K.LINE)
		h.draw_rect(Rect2(x,158,105.*curve[i]/cards.size(),5),K.TEAL)
		line(h,str(curve[i]),x+76,148,43,19,K.GOLD)
	button(h,"back","返回",1364,118,199)
	offset=clampi(offset,0,(r.cards.size()-1)/10)
	for i in range(offset*10,mini(r.cards.size(),offset*10+10)):
		var a=r.cards[i]
		var pos=Vector2(50+205*(i%5),202+284*((i%10)/5))
		var face=Rect2(pos,Vector2(164,218))
		var hot=stage.hit(h,"card:"+str(i),face.grow(13))
		if i==at or hot or (i==swap_at and page!="exchange"):stage.glow(h,face.get_center(),145,K.TEAL)
		h.full_card(a.k,face,hot or i==at,1.,true)
		if i==at or i==swap_at:K.edge(h,face.grow(5),K.TEAL if i!=swap_at else K.GOLD,11,3)
		h.Enchant.face_tag(h,face,F.Enchant.with_preparation(a,r.prepared))
	K.panel(h,Rect2(1077,193,475,632 if page=="enchant" else 551))
	if r.cards.size()>10:
		button(h,"less","‹",42,784,74,false,false,offset>0)
		line(h,"%d / %d"%[offset+1,(r.cards.size()+9)/10],132,821,86)
		button(h,"more","›",211,784,74,false,false,offset+1<(r.cards.size()+9)/10)
	if page=="plan":stage.hearth.draft(h,self,r,c);return
	if page=="enchant":choices(h,r,c);return
	c=F.Enchant.with_preparation(c,r.prepared)
	h.full_card(c.k,Rect2(1196,213,235,313),true,1.,true)
	h.Enchant.face_tag(h,Rect2(1196,213,235,313),c,-1,true)
	line(h,"%s   ·   %s"%[F.title(c) if c.mod in [3,4] or c.has("rite") else DB.CARDS[c.k].n,DB.PURPOSE[c.k]],1106,562,425,22,K.TEAL)
	h.rules.draw(h,h.Enchant.describe(DB.mechanic(c.k),c),Rect2(1106,584,418,145),20)
	if page=="recast":
		var gift=r.grant=="forge"
		var k=r.gift_forge if gift else r.forge
		button(h,"forge" if gift else "recycle","换成 "+DB.CARDS[k].n+(" · 赠礼" if gift else " · "+Icons.MONEY+str(R.price(r,9))),1037,784,509,true)
		return
	if page=="exchange":
		var valid=(c.mod==0 and DB.CARDS[c.k].rank==0) if r.visitor==3 else (c.mod==0 or r.visitor==2)
		if r.visitor!=2 and c.has("rite"):valid=false
		button(h,"visitor_choice:"+str(at),"选定第二张" if swap_at>=0 and r.visitor==3 else "选定卡牌",1102,784,410,true,false,valid)
		return
	if not can:return
	button(h,"remove","永久舍弃",336,784,215,false,false,cards.size()>1)
	if R.Camp.here(r,"camp") and not r.activity:button(h,"enchant","前往附魔",1190,784,310,true)


func deeper(h,r):
	var c=R.Contracts
	var rows=c.variants(r,pact_kind)
	stage.center(h,"禁忌契约",Vector2(800,144),840,32,K.GOLD)
	button(h,"pact_kind:-1","‹ 方境契约",1282,116,235)
	K.panel(h,Rect2(113,203,1374,601))
	for index in c.TITLES.size():
		var available=not c.variants(r,index).is_empty()
		button(h,"pact_kind:"+str(index),c.TITLES[index],164,252+index*74,268,false,index==pact_kind,available)
	h.draw_line(Vector2(478,247),Vector2(478,759),Color(K.BRASS,.48),1.,true)
	if not rows:return
	pact_choice=clampi(pact_choice,0,rows.size()-1)
	var offer=rows[pact_choice]
	var p=Vector2(679,427)
	if pact_kind in [1,4,6]:
		var k=offer[0] if pact_kind==1 else r.cards.filter(func(a):return a.id==(offer[0][0] if pact_kind==4 else offer[0]))[0].k
		var face=Rect2(p-Vector2(90,120),Vector2(180,240))
		h.full_card(k,face,true,1.,true)
		if pact_kind!=6:h.Enchant.stamp(h,face,3 if pact_kind==1 else offer[0][1],1.,true)
	elif pact_kind==2:stage.loot(h,15,p,170)
	else:stage.showcase(h,offer[0],p,202)
	if rows.size()>1:
		button(h,"pact_step:-1","‹",535,576,76)
		button(h,"pact_step:1","›",747,576,76)
		stage.center(h,"%d / %d"%[pact_choice+1,rows.size()],Vector2(679,604),120,20,K.GOLD)
	var tip={} if prompt=="" else null
	if pact_kind==4:
		var seal=offer[0][1]
		line(h,offer[1]+" · "+F.Enchant.grade_name(seal),892,308,536,28,h.Enchant.tint(seal))
	else:line(h,offer[1],892,308,536,28,K.SUCCESS)
	h.rules.effect(h,offer[2],Rect2(892,341,536,114),22,K.SUCCESS,tip,false)
	line(h,"代价",892,519,536,26,K.DANGER)
	h.rules.effect(h,c.price_text(pact_kind).get_slice(" · ",1),Rect2(892,551,536,121),22,K.DANGER,tip,false)
	button(h,"pact_check","签订契约",892,699,442,true)
	h.rules.effect_note(h,tip)

func bargain(h,r):
	var region=r.route[r.choice].realm
	stage.backdrop(h,region)
	if r.get("rules",1)>=3 and not r.event:
		if pact_kind>=0:deeper(h,r);return
		for index in R.Contracts.TITLES.size():
			if not R.Contracts.variants(r,index):continue
			button(h,"pact_kind:"+str(index),"禁忌契约  ›",1282,116,235)
			break
	stage.center(h,"方境契约",Vector2(800,144),840,32,K.GOLD)
	var tip={} if prompt=="" else null
	for i in 5:
		var x=47+304*i
		var mid=x+145
		var offer=terms(r,i)
		var cost=F.CURSES[offer.cost].split(" · ",true,1)
		var title=["断桥契印","军需悬赏","异乡传承",R.REGIONS[region],"险境秘宝"][i]
		K.panel(h,Rect2(x,200,290,622))
		stage.center(h,title,Vector2(mid,242),260,26,K.GOLD)
		var pos=Vector2(mid,367)
		if i==1:stage.loot(h,15,pos,159)
		elif i in [2,3]:
			var face=Rect2(mid-69,275,138,184)
			h.full_card(F.guest(r) if i==2 else F.REGION_CARD[region],face,false,1.,true)
			h.Enchant.stamp(h,face,3 if i==2 else 2)
		else:stage.showcase(h,"oath" if i==0 else r.trophy,pos,176)
		h.rules.effect(h,offer.reward,Rect2(x+16,467,258,77),20,h.Enchant.tint(2) if i==3 else K.SUCCESS,tip)
		h.draw_line(Vector2(x+26,555),Vector2(x+264,555),Color(K.BRASS,.5),1.,true)
		h.jewel(Vector2(mid,555),4,K.BRASS)
		stage.center(h,"代价",Vector2(mid,602),215,23,K.DANGER)
		h.rules.effect(h,cost[1],Rect2(x+16,636,258,90),20,K.DANGER,tip)
		var allowed=F.Hex.allowed(r,offer.cost) if r.get("rules",1)>=3 else (i==2 or offer.cost not in r.curses)
		if i==4 and r.trophy in r.relics:allowed=false
		button(h,"event:"+str(i),"签订契约" if allowed else "不可签订",x+26,740,238,false,false,allowed and not r.event)
	h.rules.effect_note(h,tip)

func terms(r,i):
	var region=r.route[r.choice].realm
	var cost=["scar","weight","night",F.REGION_PRICE[region],r.penalty][i]
	var reward=["打牌只差 1 点能量时自动补足，每个行动阶段一次" if r.get("rules",1)>=2 else "每次行动多 1 能量","获得 4 战勋","获得"+F.edition(F.guest(r)),"获得借势 · "+DB.CARDS[F.REGION_CARD[region]].n,"获得"+F.RELICS[r.trophy][0]][i]
	return {"reward":reward,"cost":cost}

func effects(h,r):
	stage.backdrop(h,r.host if r.visited.is_empty() else r.visited.back())
	var items=F.inventory(r).values()
	K.panel(h,Rect2(50,129,465,703))
	K.panel(h,Rect2(553,129,995,703))
	button(h,"back","返回",1311,150,195)
	line(h,"宝物  "+str(items.size()),602,195,228,27,K.GOLD)
	h.draw_line(Vector2(601,224),Vector2(1498,224),Color(K.BRASS,.6),1.5)
	h.jewel(Vector2(602,224),4,K.GOLD)
	if not items:
		stage.center(h,"暂无宝物",Vector2(282,421),394,26,K.SUB)
		return
	at=clampi(at,0,items.size()-1)
	var first=at/ITEM_PAGE*ITEM_PAGE
	K.pager(h,Rect2(1056,160,214,48),at/ITEM_PAGE,ceili(float(items.size())/ITEM_PAGE),"cup:items_prev","cup:items_next")
	for i in range(first,mini(first+ITEM_PAGE,items.size())):
		var entry=items[i]
		var rect=Rect2(599+(i-first)%7*130,262+229*((i-first)/7),122,191)
		var color=stage.rarity_color(entry.id) if entry.id in F.SIGNS else K.DANGER
		item_frame(h,"item:"+str(i),rect,at==i)
		var pos=rect.get_center()-Vector2(0,18)
		stage.glow(h,pos,58,color,.8 if at==i else .39)
		Icons.holding(h,entry,pos,97)
		stage.center(h,entry.name,pos+Vector2(0,75),rect.size.x-12,19,color)
	var current=items[at]
	var id=current.id
	var cost=current.cost
	var p=Vector2(282,380 if cost else 414)
	stage.center(h,current.name,Vector2(282,187),396,32,K.GOLD)
	var grade=stage.rank(id)
	var tint=Color(DB.TINT[grade])
	if id in F.SIGNS:stage.center(h,stage.RARITY[grade],Vector2(282,239),390,23,tint)
	if cost:
		stage.glow(h,p,179,tint if id in stage.Gilt.IDS else K.DANGER,.69)
		if id in stage.Gilt.IDS:stage.showcase(h,id,p,215,true)
		else:Icons.holding(h,current,p,215)
		var tip={} if prompt=="" else null
		if current.gain:
			h.rules.effect(h,current.gain,Rect2(82,514,400,96),22,K.SUCCESS,tip)
			h.draw_line(Vector2(135,620),Vector2(429,620),Color(K.BRASS,.6),1.,true)
			h.jewel(Vector2(282,620),4,K.BRASS)
		h.rules.effect(h,current.loss,Rect2(82,628 if current.gain else 542,400,95),22,K.DANGER,tip)
		if F.Hex.unlocked(r,cost) and (r.grant=="clean" or (R.Camp.here(r,"camp") and not r.activity)):
			button(h,"clean:"+str(r.curses.find(cost)),"净化",132,735,304,true)
		h.rules.effect_note(h,tip)
		return
	stage.showcase(h,id,p,269,true)
	var text=current.gain
	# Keep clauses together and balance short last lines under the artwork.
	text=h.rules.effect_text(text)
	var box=Rect2(91,593,383,134)
	var size=h.rules.fit(text,box.size,22)
	var rows=h.rules.lines(text,box.size.x,size).size()
	if rows>1:
		var clauses=text.replace("。","。\n") if text.count("。")>1 else text.replace("，","，\n")
		if h.rules.lines(clauses,box.size.x,size).size()==rows:text=clauses
		for width in [352,320,288,256,224]:
			if h.rules.lines(text,width,size).size()>rows:break
			box.position.x=282-width*.5
			box.size.x=width
	h.rules.draw(h,text,box,size,true,true,K.SUCCESS)

func archive(h,b):
	var r=b.run
	if page=="archive":
		if editions.is_empty():
			editions=legacy.catalog(h.m.profile)
		if editions.is_empty():
			line(h,"首届大典结束后，战绩将保存在这里。",520,429,950,25,K.SUB)
			return
		if old<0: old=editions.size()-1
		var entry=editions[old]
		button(h,"older","上一届",463,785,190,false,false,old>0)
		button(h,"newer","下一届",670,785,190,false,false,old+1<editions.size())
		if not entry.modern:
			legacy.summary(h,self,entry)
			if not legacy.doc.is_empty(): legacy.draw_report(h)
			return
		r=entry.data
	Icons.portrait(h,r.race,Vector2(491,217),28)
	line(h,H.ALL[r.race].name+"   ·   "+F.TRACKS[r.race][r.lane],537,226,310,26,K.CREAM)
	line(h,"方境 %d 年   ·   %s   ·   正赛 %d / %d"%[r.year,F.DIFFICULTY[r.diff],r.stage,r.length],864,225,484,21,K.SUB)
	var current=page=="" and r.phase!="report"
	if current:
		stage.center(h,"进行中",Vector2(1436,216),137,26,K.TEAL)
	else:
		stage.center(h,r.result,Vector2(1436,216),137,26,K.GOLD if r.result=="夺冠" else K.SUB)
	report.show(h,r)
	if current:
		if r.phase=="battle":button(h,"leave","放弃本届大典",1015,785,185)
		button(h,"resume","继续大典",1250,785,274,true)
		return
	if r.result=="夺冠": button(h,"champion","试用冠军打法",925,785,275,page=="archive")
	if page!="archive": button(h,"again","开启新一届",1250,785,274,r.result!="夺冠")

func ask(title,explain,cmd,curse="",seal=0):
	confirm_seal=seal
	prompt=title
	confirm_text=explain
	confirm_curse=curse
	action=cmd

# A stop owns its submenus. Deck inspection, prompts and the second draw
# from an already-open chest keep the same scene and its ongoing animation.
func scene(r):
	if not playing or r.is_empty() or r.phase=="report":return "setup"
	if r.get("dark",{}):return "sealed"
	if r.phase=="gift":return "gift"
	if r.phase=="boon" or (r.phase=="reward" and r.opened):return "loot"
	if not at_map and R.Camp.here(r,"camp"):return "camp"
	if not at_map and R.Camp.here(r,"market"):return "market"
	if r.get("grant","")!="":return "grant"
	if page=="event":return "event"
	return "map"

func change_scene(h,before):
	var m=h.m
	if m.screen!="menu" or h.section!="setup":return
	var after=scene(m.profile.saga.run)
	if before==after:
		# The workbench closes back into the same camp with a short page fade.
		if stage.pulse.get("at")==m.tick and stage.pulse.op=="train" and not m.profile.reduced_motion:
			stage.pulse.at+=m.page_fade.REVEAL_AT+.16
		return
	m.intro.launch(m,true)
	if not m.intro.departure:return
	# Let the lid, pickups and engraving start in view, not behind the curtain.
	var reveal=m.tick+lerpf(m.intro.REVEAL_AT,m.intro.FADE_END,.62)
	if stage.opened_at==m.tick:stage.opened_at=reveal
	if stage.flight.get("time")==m.tick:stage.flight.time=reveal
	if stage.pulse.get("at")==m.tick:stage.pulse.at=reveal
	if shadow.fly.get("time")==m.tick:shadow.fly.time=reveal

func activate(h,cmd):
	var before=scene(h.m.profile.saga.run)
	perform(h,cmd)
	if cmd!="back":change_scene(h,before)

func perform(h,cmd):
	var m=h.m
	var p=m.profile
	var r=p.saga.run
	if revision!=p.saga.rev:return
	if prompt!="":
		if cmd=="cancel":
			prompt=""
			return
		if cmd!="yes":return
		prompt=""
		cmd=action
		if cmd=="fight:2" and stage.mark_stop(h,"cup:trial"):return
	var op=cmd.get_slice(":",0)
	var i=int(cmd.get_slice(":",1))
	var arg=0
	if not legacy.doc.is_empty():
		legacy.activate(op,i)
		return
	match op:
		"prize":
			stage.preview.picked=cmd.get_slice(":",1)
			stage.preview.until=m.tick+1.8
			return
		"settings":h.go("settings");return
		"overview":
			reset()
			return
		"progress":
			if stage.peeking:stage.peeking=false
			elif stage.showing_map:stage.locate()
			else:stage.peeking=true
			return
		"locate":stage.locate();return
		"legacy": legacy.open(h,i);return
		"champion":
			var record=b_record(p)
			m.Tryout.from_crown(m,record.race,record)
			return
		"back":back(h);return
		"spring":
			inspect_page("spring")
			return
		"water":shadow.chosen=i;return
		"hazard":op="challenge"
		"shadow","shadow_confirm":
			if op=="shadow" and not stage.focus_reward(i,revision,m.tick):return
			var opt=r.dark.list[i]
			ask(opt.label,R.Contracts.desc(r,opt),"pledge:"+str(i),F.CURSES[opt.cost],opt.arg[1] if opt.id=="seal_card" else 0)
			return
		"discount":
			var opt=r.bargain
			ask(opt.label+" · %d 战勋"%opt.price,R.Contracts.desc(r,opt),"bargain",F.CURSES[opt.cost])
			return
		"catalogue":inspect_page("catalogue");return
		"starter":starting=i;return
		"unpeek":starting=-1;return
		"item":at=i;return
		"items_prev","items_next":
			at=(at/ITEM_PAGE+(1 if op=="items_next" else -1))*ITEM_PAGE
			return
		"stock":stage.selected=i;return
		"peek","pack":
			if r.phase not in ["gift","boon"] or not stage.focus_reward(i,revision,m.tick):return
			op="take"
		"dismiss":stage.selected=-1;return
		"branch":
			var id=cmd.get_slice(":",1)
			if m.journey.save_change(m,revision,"branch",id):
				at_map=false
				clear_page()
				if id in ["event","contract"]:page="event"
				basic=false
			return
		"effects":
			stage.peeking=false
			inspect_page("effects")
			at=i
			return
		"deck","archive","event_tab":
			inspect_page({"event_tab":"event"}.get(op,op))
			return
		"hero":race=i;lane=0;first_card=0;return
		"lane":lane=i;first_card=0;return
		"len":length=i;return
		"diff":diff=i;return
		"card","effect":at=i;return
		"less":offset-=1;return
		"more":offset+=1;return
		"older","newer":old+=1 if op=="newer" else -1;report.reset();return
		"summary":
			report.pinned="" if report.pinned=="cup:"+cmd else "cup:"+cmd
			return
		"report_prev","report_next":
			report.close()
			report.pages[i]+=1 if op=="report_next" else -1
			return
		"resume":
			var point=stage.destination if playing else Vector2.INF
			at_map=R.Camp.here(r,"camp") or R.Camp.here(r,"market")
			if r.phase=="battle" and (r.journal or r.follow):
				if not m.journey.save_change(m,revision,"restart_fight"):return
			clear_page()
			playing=true
			if r.phase=="battle":
				m.begin_run()
				m.intro.map_point=point
			return
		"open":
			if m.journey.save_change(m,revision,"open",-1,0,[race,lane,length,diff,p.year,randi()]):
				reset()
				playing=true
				stage.start(h)
			return
		"trial":
			ask(R.S.TRIAL[r.length][r.stage],"英雄技能被封印。请在 6 次行动内击败敌方英雄。超时或撤退会带伤返回地图，阵亡则出局。","fight:2")
			return
		"leave":
			ask("放弃本届大典？","本届构筑将写入战纪，已获战术和正赛胜场保留。","quit")
			return
		"quit":op="leave"
		"fire","store":
			if not R.Camp.here(r,"camp" if op=="fire" else "market"):return
			clear_page()
			at_map=false
			page=op
			return
		"enchant","plan","recast","visitor","exchange":
			inspect_page(op)
			if op=="enchant":
				at=maxi(0,r.cards.find_custom(func(c):return c.mod==0))
				offset=at/10
			return
		"pass":
			ask("放弃赠礼？","离开后无法再领取这一份赠礼。","pass_grant")
			return
		"shelf":basic=not basic;stage.shop_scene.release();return
		"select_hex":swap_at=i;offset=0;return
		"trade_next":offset=(offset+1)%ceili(R.Camp.trade_options(r,swap_at).size()/6.);return
		"engrave":
			var selected_hex=swap_at
			inspect_page("exchange")
			swap_at=selected_hex
			return
		"visitor_choice":
			if r.visitor==3:
				if swap_at<0:swap_at=i;h.tip("再选一张普通牌");return
				if swap_at==i:h.tip("需要另一张普通牌");return
			var text=R.Camp.visitor_text(r)
			if r.visitor in [0,2,3]:text+="  "+DB.CARDS[r.cards[i].k].n
			if r.visitor==7:text+="  "+F.effects([r.curses[i]])
			if r.visitor>=8:
				var options=R.Camp.trade_options(r,swap_at)
				if not options:return
				text=F.effects([r.curses[swap_at]])+("（失去断桥契印，恢复 4 上限）" if r.curses[swap_at]=="scar" else "")
				if r.visitor==8:text+=" · 交出 "+F.effects([options[i]])+" 并净化"
				elif r.visitor==11:
					var mod_id=options[r.cards[i].id%options.size()]
					var name=F.BRANCH[mod_id]+" · "+F.Enchant.grade_name(mod_id)+" · 禁忌"
					text+=" → "+F.title(r.cards[i])+"。"+F.EXTRAS[mod_id]
					ask(name,text,"visit:"+str(i),"",mod_id)
					return
				else:text+=" → "+F.CURSES[options[i]]
			ask(R.Camp.VENDORS[r.visitor],text,"visit:"+str(i))
			return
		"visit":arg=swap_at
		"remove","forge","recycle":
			var k=r.gift_forge if op=="forge" else r.forge
			var text="本届无法找回这张牌。" if op=="remove" else "换成"+DB.CARDS[k].n+"，原附魔消失。"
			if op=="recycle":text+="  消耗 %d 战勋"%R.price(r,9)
			ask("舍弃 "+F.title(r.cards[at])+"？",text,"do"+op)
			return
		"dorecycle":op="buy";arg=at;i=9
		"doremove","doforge":op=op.substr(2);i=at
		"heal","prepare","study","clean","train":
			if op=="heal" and r.hp>=r.cap:h.tip("生命已满");return
			var detail=""
			var title="营地活动" if not r.grant else "支路赠礼"
			match op:
				"heal":detail="生命 %d → %d"%[r.hp,r.hp+R.Camp.rest_amount(r)]
				"prepare":
					detail="这张牌会出现在下一战的起手里，可换掉。原附魔保留。"
					title="附魔-备战   ·   护甲 +5" if not r.activity else "重选备战牌"
				"train":
					title=F.BRANCH[i]+" · "+F.Enchant.grade_name(i)+" / "+DB.CARDS[r.cards[at].k].n
					detail=F.EXTRAS[i]
				"clean":detail=("生命上限 %d → %d，失去断桥契印。"%[r.cap,r.cap+4]) if r.curses[i]=="scar" else "移除 "+F.curse_text(r,r.curses[i])
				"study":
					var relic=F.HERO[r.race][1]
					detail=stage.description(relic) if relic not in r.relics else "已拥有宝物，改得"+F.HERO[r.race][4]
			ask(title,detail,"do"+cmd)
			return
		"doheal","doprepare","dostudy","doclean","dotrain":
			op=op.substr(2)
			if op=="train":arg=i;i=at
			if op=="prepare":i=at
		"pact_kind":pact_kind=i;pact_choice=0;return
		"pact_step":pact_choice=posmod(pact_choice+i,R.Contracts.variants(r,pact_kind).size());return
		"pact_check":
			var option=R.Contracts.variants(r,pact_kind)[pact_choice]
			ask(option[1],option[2],"pact:"+str(pact_kind),R.Contracts.price_text(pact_kind),option[0][1] if pact_kind==4 else 0)
			return
		"pact":arg=pact_choice
		"event":
			var offer=terms(r,i)
			ask("方境契约",offer.reward,"sign:"+str(i),F.CURSES[offer.cost])
			return
		"sign":op="event"
	if m.journey.save_change(m,revision,op,i,arg):
		var next=p.saga.run
		if op=="challenge" and next.challenge:stage.challenge_at=m.tick
		if op=="pact" or op=="event" or (op=="visit" and r.visitor==4):
			shadow.receive(m,next,next.curses.back())
			m.sound.fx("reveal",-2.,.72)
		elif op=="clean":
			shadow.cleanse(m,r,r.curses[i])
			m.sound.fx("magic",-3.,1.24)
		else:stage.feedback(h,op,i,r,next)
		if op in ["unlock","forbidden"]:
			shadow.start=m.tick
			shadow.played=-1
			stage.selected=-1
			m.sound.fx("magic",-3.,.62)
			return
		if op in ["refuse","pledge","bargain"]:
			if op!="refuse":
				var offer=r.bargain if op=="bargain" else r.dark.list[i]
				m.sound.fx("reveal",-2.,.72)
				if op=="bargain" or offer.id not in F.SIGNS:shadow.receive(m,next,offer.cost)
				else:stage.pickup(h,offer.id,Vector2(298+502*i,310))
			if op!="bargain":clear_page()
			return
		if op=="fight":
			var point=stage.destination if stage.showing_map and not next.trial else Vector2.INF
			clear_page()
			m.begin_run()
			m.intro.map_point=point
		elif op=="chest":
			m.sound.fx("clasp")
			stage.start(h)
		elif op=="buy":
			stage.selected=-1
			if i==9:
				clear_page()
				page="store"
				basic=true
		elif op in ["heal","train","prepare","clean","study","forge","supply","visit","pass_grant","event","pact"]:
			clear_page()
			if op=="visit":h.tip("已完成 · "+R.Camp.VENDORS[r.visitor])
		elif op in ["again","leave","take"]:
			clear_page()
			if op=="take" and next.phase=="boon":stage.start(h)
	elif op=="visit":h.tip("条件不符，请检查战勋和所选目标")

func b_record(p):
	return editions[old].data if page=="archive" else p.saga.run
