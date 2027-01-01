extends RefCounted
## Presentation only. A reveal never rolls, grants or writes an item.
const R = preload("res://src/app/festival_run.gd")
const S = R.S
const F = R.F
const D = F.DB
const H = preload("res://data/heroes.gd")
const K = preload("res://src/ui/command_theme.gd")
const G = R.G
const WORLD = preload("res://assets/festival/world_art.png")
const Hearth=preload("res://src/ui/festival_hearth.gd")
const CAMP=Hearth.SCENE
var hearth=Hearth.new()
const SHOP = preload("res://assets/festival/shop_art.png")
const Icons = preload("res://src/ui/festival_icons.gd")
const RARITY = ["常规","精良","珍稀","传奇","荣耀"]
const ICONS = {"banner":8,"anchor":9,"scroll":10,"supply":15,"trail":9,"torch":8,"watch":11,"oath":14}
const RANKS = {"banner":3,"anchor":2,"scroll":4,"supply":0,"trail":1,"torch":1,"watch":1,"oath":3,"edition":4}
const NODE = {"supply":8,"event":9,"market":10,"smith":11,"forge":12,"clean":13,"clinic":14,"study":15,"contract":16,"trial":17}
var preview=preload("res://src/ui/festival_match.gd").new()
const Exhibition=preload("res://src/ui/festival_showcase.gd")
var shop_scene=Exhibition.new()
var loot_scene=Exhibition.new()
var selected=-1
var focused_at=-100.
var focused_rev=-1

# Only a second tap on the same saved offer may collect it.
func focus_reward(i,rev,now):
	var again=selected==i and rev==focused_rev and now>=focused_at and now-focused_at<=.45
	selected=i
	focused_at=now
	focused_rev=rev
	return again
var part=0
var opened_at=-100.
var sounded=-1
var flight={}
var reveal_log=[]
const Gilt=preload("res://src/ui/festival_gilt.gd")
var gilt=Gilt.new()

static func rank(item):
	if item is int: return D.CARDS[item].rank
	if item in RANKS:return RANKS[item]
	for race in F.HERO:
		if item==F.HERO[race][1]:return 4
	if item in R.Items.LOCAL or item in R.Prayers.REGION:return 3
	for pool in R.Items.SPECIAL:
		if item in pool:return 3
	if item in ["plume","sand","salve","stone","rope","oil"]:return 1
	return 2

static func icon(item):
	for race in F.HERO:
		if item in F.HERO[race].slice(0,2):return race
	return ICONS.get(item,10)

static func tile(h,tex,id,rows,rect,shade=1.):
	var cell=tex.get_size()/Vector2(4,rows)
	h.draw_texture_rect_region(tex,rect,Rect2(Vector2(id%4,id/4)*cell,cell),Color(shade,shade,shade))

static func loot(h,id,pos,size):
	Icons.loot(h,id,pos,size)

static func center(h,t,pos,w,size=22,tint=K.CREAM):
	K.label(h,t,pos.x-w*.5,pos.y+size*.32,w,size,tint,true,size>=24)

static func plate(h,t,pos,w,lit=false):
	var box=Rect2(pos-Vector2(w*.5,21),Vector2(w,42))
	K.plaque(h,box,lit)
	Icons.label(h,t,pos.x-w*.5+14,pos.y+7,w-28,20,K.TEAL if lit else K.GOLD,true)

static func hit(h,id,box):
	h.buttons["cup:"+id]=box
	return box.has_point(h.mouse)

static func glow(h,pos,radius,tint,amount=1.):
	var extent=Vector2.ONE*radius*1.3
	h.draw_texture_rect(h.shadow_map,Rect2(pos-extent,extent*2.),false,Color(tint,minf(.85,.56*amount)))

static func backdrop(h,realm):
	# A continuous scenic crop of this venue, underneath the route.
	var cell=WORLD.get_size()/Vector2(4,2)
	var top=Vector2(realm%4,realm/4)*cell+Vector2(0,cell.y*.14)
	h.draw_texture_rect_region(WORLD,K.SHEET,Rect2(top,Vector2(cell.x,cell.x*.5625)),Color(.41,.44,.52))
	h.draw_rect(K.SHEET,Color("081b3090"))

static func emblem(h,item,pos,size):
	if item in F.RELICS:Icons.treasure(h,item,pos,size)
	elif item in Gilt.IDS:Gilt.still(h,item,pos,size)
	else:loot(h,icon(item),pos,size)

static func name_of(item,r):
	if item in R.Camp.GOODS:return R.Camp.SERVICES[R.Camp.GOODS.find(item)]
	if item is int:return D.CARDS[item].n
	if item=="edition":return F.HERO[r.race][4]
	if item=="scroll":return "王庭行军令"
	if item=="supply":return "军需嘉奖 × 3"
	return F.SIGNS[item][0]

static func description(item,r=null):
	var legacy=r and r.get("rules",1)<2
	if item in R.Camp.GOODS:return R.Camp.INFO[R.Camp.GOODS.find(item)]
	if item is int:return " · ".join(F.tags(item))
	if item=="edition":return F.EXTRAS[3]
	if item in F.RELICS:
		var data=F.Items.RELICS[item] if legacy else F.RELICS[item]
		return data[1]+"。每战 %d 次 · %d 能量"%[data[2],data[4]]+(" · 冷却 %d 轮"%data[3] if data[3] else "")
	if item=="supply":return "带到本届市集与营地"
	return F.OLD[item][1] if legacy and item in F.OLD else F.SIGNS[item][1]

func start(h):
	opened_at=h.m.tick
	sounded=-1
	selected=-1
	part=0
	reveal_log.clear()

func skip():
	opened_at=-100.

func pickup(h,item,pos):
	if not h.m.profile.reduced_motion:flight={"time":h.m.tick,"item":item,"from":pos}

func header(h,v,r):
	# Visual groups share a baseline. Their touch targets are deliberately larger.
	h.draw_rect(Rect2(0,0,1600,78),Color("071423f5"))
	h.draw_line(Vector2(0,77),Vector2(1600,77),Color("ba986479"),1.5)
	for x in [149,519,970,1392]:
		h.draw_line(Vector2(x,21),Vector2(x,56),Color("8ba8b63d"),1.5)
	Icons.top_button(h,"prev","返回",Rect2(16,7,120,64))
	h.draw_polyline(PackedVector2Array([Vector2(43,31),Vector2(35,39),Vector2(43,47)]),K.SUB,2.2,true)
	Icons.portrait(h,r.race,Vector2(204,39),26)
	v.line(h,H.ALL[r.race].name,245,47,71,23,K.CREAM)
	h.road.marks(h,r.race,Vector2(188,57),10)
	Icons.stats(h,r,319,39)
	center(h,"正赛   %d / %d"%[r.stage,r.length],Vector2(816,30),205,20,K.CREAM)
	var stride=mini(22,142/r.length)
	for i in r.length:
		var x=816+(i-(r.length-1)*.5)*stride
		h.draw_rect(Rect2(x-stride*.4,53,stride*.8,3),K.GOLD if i<r.stage else K.LINE)
	var over=hit(h,"deck",Rect2(1007,5,123,68))
	var deck=Vector2(1051,39)
	if over:glow(h,deck,52,K.TEAL)
	for i in range(2,-1,-1):
		h.draw_set_transform(deck+Vector2(-4,1)*i,-.07-i*.12,Vector2.ONE*.295)
		h.m.feedback.card_back(h,h.BLUE if i==0 else h.BLUE.darkened(.35))
	h.transform_card()
	K.label(h,str(R.active(r).size()),1078,47,51,23,K.TEAL if over else K.CREAM,false,true)
	if r.slots.is_empty():hit(h,"effects",Rect2(1134,5,174 if r.curses else 244,68))
	for i in 3:
		var p=Vector2(1158+61*i if r.curses else 1176+78*i,39)
		var hot=p.distance_to(h.mouse)<34.
		if not r.slots.is_empty():
			hot=hit(h,"worn:"+str(i),Rect2(p-Vector2(30,34),Vector2(60,68)) if r.curses else Rect2(p-Vector2(39,34),Vector2(78,68)))
		if hot:glow(h,p,46,K.TEAL)
		if i<r.slots.size():Icons.treasure(h,r.slots[i],p,60 if hot else 55)
		else:
			h.draw_circle(p,21,Color("101f30"))
			h.draw_circle(p,21,Color(K.TEAL if hot else K.SUB,.42),false,1.35,true)
			h.jewel(p,4,Color(K.SUB,.45))
	if r.curses:
		var mark=Vector2(1350,39)
		if r.curses.size()<=3:
			for j in r.curses.size():
				Icons.Sigil.draw(h,r.curses[j],mark+Vector2((j-(r.curses.size()-1)*.5)*31,0),54 if r.curses.size()==1 else 39)
		else:
			Icons.Sigil.draw(h,r.curses.front(),mark,54)
			h.draw_circle(mark+Vector2(19,15),13,K.NAVY)
			center(h,str(r.curses.size()),mark+Vector2(19,15),27,17,K.GOLD)
		hit(h,"curses",Rect2(1300,5,92,68))
	Icons.top_button(h,"cup:leave","退出本届",Rect2(1416,7,159,64),K.DANGER)
	if not flight.is_empty():
		var t=clampf((h.m.tick-flight.time)/.55,0.,1.)
		var pos=flight.from.lerp(Vector2(1049 if flight.item is int else 1258,46),t)
		pos.y-=sin(PI*t)*140
		var w=110.-70*t
		if flight.item is int:h.full_card(flight.item,Rect2(pos-Vector2(w/2,w*.667),Vector2(w,w*1.333)),true,1.,true)
		else:emblem(h,flight.item,pos,w)
		if t>=1.:flight={}

func show(h,v,r):
	showing_map=false
	if v.page not in ["fire","plan","visitor"] and not hearth.actors.is_empty():hearth.clear()
	if v.page!="store" and shop_scene.view:shop_scene.release()
	if v.page=="" and r.get("dark",{}):
		v.shadow.chest(h,v,r)
		return
	if loot_scene.view and (v.page!="" or r.phase not in ["boon","reward"]):loot_scene.release()
	if h.m.profile.reduced_motion: skip()
	if v.page=="spring":v.shadow.spring(h,v,r)
	elif v.page=="effects":
		v.effects(h,r)
	elif v.page in ["deck","plan","enchant","recast","exchange"]:
		h.draw_texture_rect(CAMP,K.SHEET,false)
		h.draw_rect(K.SHEET,Color("051323da"))
		v.workshop(h,r)
	elif v.page=="store": shop(h,v,r)
	elif v.page=="fire": hearth.show(h,v,r)
	elif v.page=="visitor":v.guest(h,r)
	elif r.phase=="camp" and r.grant!="":v.grant(h,r)
	elif r.phase in ["gift","boon"] or (r.phase=="reward" and r.opened):
		backdrop(h,r.host if r.visited.is_empty() else r.visited.back())
		rewards(h,v,r)
	else:
		map(h,v,r)
		draw_map_name(h)
	# Preserve modal hit regions when the shared status bar is painted last.
	var modal=selected>=0 and (v.page=="store" or r.phase=="reward")
	var controls=h.buttons.duplicate() if modal else null
	header(h,v,r)
	if modal:
		h.buttons.assign(controls)
		h.draw_rect(Rect2(0,0,1600,78),Color("02091573"))

# The viewport follows the current decision. Scrolling never changes the route.
var map_area=Rect2(0,168,1106,608)
const CAMP_BUTTON=Rect2(16,790,92,92)
const STEP=310.
const Chart=preload("res://src/ui/festival_chart.gd")
var map_key=[]
var map_scroll=0.
var map_min=0.
var map_max=0.
var showing_map=false
var tapped=""
var tapped_at=-1.
var marked=""
var marked_at=-1.
var pending_stop=""
# Revealed landmarks are inspectable even when they are not destinations.
var map_names={}

func name_box(pos):
	for box in map_names:
		if box.has_point(pos):return box
	return Rect2()

func label_node(h,p,size,label,key=""):
	var box=Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size).intersection(map_area)
	if box.size.y<minf(36.,size*.5):return false
	map_names[box]=label
	if key!="":h.buttons[key]=box
	return box.has_point(h.mouse) or (key!="" and h.keyboard_id==key)

func shown_name_box(h):
	if pending_stop!="" or h.festival_view.prompt!="":return Rect2()
	var drag=h.setup_drag
	if drag.get("lane")=="map":
		if not drag.moved and Time.get_ticks_msec()>=drag.hold_at and map_names.has(drag.box):
			return drag.box
	elif not h.m.handheld and h.m.touch.active<0 and h.button_at(h.mouse)!="cup:locate":
		return name_box(h.mouse)
	return Rect2()

func draw_map_name(h):
	var box=shown_name_box(h)
	if not box.has_area():return
	var label=map_names[box]
	var width=maxf(80.,h.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+30.)
	var pos=Vector2(box.get_center().x-width*.5,box.position.y-46.)
	if box.position.y<map_area.position.y:
		pos=Vector2(box.position.x-width-12,box.get_center().y-18)
	elif pos.y<map_area.position.y:
		pos=Vector2(box.end.x+10,box.get_center().y-18)
	pos.x=clampf(pos.x,8,map_area.end.x-width-8)
	K.badge(h,Rect2(pos,Vector2(width,36)),label,K.GOLD,21)

func advance_stop(h):
	if h.m.tick-marked_at<.32:return
	var id=pending_stop
	pending_stop=""
	if showing_map and h.section=="setup" and h.buttons.has(id):h.activate(id)

func tap_node(h,id):
	var r=h.m.profile.saga.run
	var again=id==tapped and h.m.tick-tapped_at<=.4
	tapped=""
	if not h.m.profile.reduced_motion:
		marked=id
		marked_at=h.m.tick
		if id.begins_with("cup:branch:") or id in ["cup:trial","cup:fire","cup:cart"]:
			pending_stop=id
			return
	if id.begins_with("cup:route:") or id.begins_with("cup:node:"):
		var target="cup:resume" if r.phase=="battle" else "cup:fight:"+str(r.choice)
		if again and h.buttons.has(target) and int(id.get_slice(":",2))==r.choice:
			h.activate(target)
			return
		tapped=id
		tapped_at=h.m.tick
		if id.begins_with("cup:node:"):return
	h.activate(id)

func map_input(h,e):
	if not showing_map or not h.buttons.has("cup:leave"):return false
	if pending_stop!="":return true
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):return false
	if h.setup_drag.get("lane")=="map":
		var drag=h.setup_drag
		var delta=e.position-drag.start
		if delta.length()>12:
			drag.moved=true
			tapped=""
		if drag.moved:map_scroll=clampf(drag.scroll+delta.y,map_min,map_max)
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			h.setup_drag={}
			if Time.get_ticks_msec()>=drag.hold_at:
				tapped=""
			elif not e.canceled and not drag.moved and drag.id!="" and h.button_at(e.position)==drag.id:
				tap_node(h,drag.id)
		return true
	if not (e is InputEventMouseButton and e.pressed):return false
	var box=name_box(e.position)
	if not map_area.has_point(e.position) and not box.has_area():return false
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		tapped=""
		var amount=STEP*.5*maxf(.1,e.factor)
		map_scroll=clampf(map_scroll+(amount if e.button_index==MOUSE_BUTTON_WHEEL_UP else -amount),map_min,map_max)
		return true
	if e.button_index==MOUSE_BUTTON_LEFT:
		var id=h.button_at(e.position)
		var touch=h.m.touch
		var can_hold=touch.active>=0 and box.has_area() and id!="cup:locate"
		h.setup_drag={"lane":"map","start":e.position,"scroll":map_scroll,"id":id,"moved":false,
			"box":box,"hold_at":touch.started_ms+touch.HOLD_MS if can_hold else INF}
		return true
	return false

# Stages above the current one have no rolled opponents yet. Show only the
# scheduled stops and the known host, never guess a future venue.
func road_rows(r,waiting,pending,live):
	var current=r.stage-int(pending and not r.trial)
	var key=[r.seed,current,r.phase,r.branch,r.trial]
	if key!=map_key:
		map_key=key
		map_scroll=0.
	var focus=map_area.end.y-(412. if waiting or r.trial else 222.)
	var base=focus+current*STEP
	map_min=map_area.end.y-222.-base
	map_max=STEP*(r.length-1)+238.-base
	map_scroll=clampf(map_scroll,map_min,map_max)
	base+=roundf(map_scroll)
	var rows=[{"points":[Vector2(Chart.AXIS,base+STEP*.5)],"kind":"start","index":-1}]
	for i in r.length:
		var y=base-i*STEP
		if i>0:
			var places=[]
			var kind="future"
			if i==r.stage and waiting:
				places=S.places(r)
				kind="branch"
			elif i==r.stage and r.trial:
				places=["trial"]
				kind="trial"
			elif i>r.stage or (pending and not r.trial and i==r.stage):
				places=S.PLAN[r.length][i-1][2]
			else:
				for entry in r.get("trail",[]):
					if entry[0]==i and entry[1] in NODE:
						places=[entry[1]]
						kind="taken"
						break
			if places:
				rows.append({"points":Chart.spots(r.seed,2*i-1,places.size(),y+STEP*.5),"kind":kind,"index":i,"places":places})
		var kind="past" if i<r.stage else "later"
		var count=1
		if i==current and not r.trial:
			kind="current"
			if not pending and not live and r.branch=="":count=r.route.size()
		elif kind=="later" and i<r.length-1:
			count=mini(2,G.THEMES.size()-1-i)
		rows.append({"points":Chart.spots(r.seed,2*i,count,y),"kind":kind,"index":i})
	return rows

func roads(h,r,rows):
	for i in range(1,rows.size()):
		var lower=rows[i-1]
		var upper=rows[i]
		var a=lower.points
		var b=upper.points
		if a[0].y<map_area.position.y-20 or b[0].y>map_area.end.y+20:continue
		var ink=Chart.ACTIVE if upper.kind in ["current","trial","branch"] else (Chart.PASSED if upper.kind in ["past","taken"] else Chart.FAINT)
		# Fan out from the selected opponent. Never cross two sets of forks.
		if b.size()>1 and upper.kind=="current":
			for j in a.size():
				var dim=lower.kind=="branch" and pending_stop!="" and pending_stop!=stop_key(lower.places[j])
				Chart.trail(h,a[j],b[r.choice],Chart.FAINT if dim else ink)
			Chart.trail(h,a.back() if r.choice==0 else a.front(),b[1-r.choice],Chart.FAINT)
		elif a.size()>1 and lower.kind=="current":
			for p in b:Chart.trail(h,a[r.choice],p,ink)
		elif a.size()==1 or b.size()==1:
			for from in a:
				for j in b.size():
					var dim=upper.kind=="branch" and pending_stop!="" and pending_stop!=stop_key(upper.places[j])
					Chart.trail(h,from,b[j],Chart.FAINT if dim else ink)
		else:
			# Future forks keep their left/right order. Vary where the middle
			# path rejoins instead of drawing every possible connection.
			Chart.trail(h,a.front(),b.front(),ink)
			Chart.trail(h,a.back(),b.back(),ink)
			var edge=0 if Chart.drift(r.seed,i,19)<0 else -1
			if a.size()==3:Chart.trail(h,a[1],b[edge],ink)
			elif b.size()==3:Chart.trail(h,a[edge],b[1],ink)
			elif i%2:Chart.trail(h,a[edge],b[-1-edge],ink)

func route_marker(h,r,row,j,node):
	var p=row.points[j]
	var i=row.index
	var final=i==r.length-1
	var active=row.kind=="current"
	var chosen=active and (row.points.size()==1 or j==r.choice)
	var passed=row.kind=="past" or (active and r.phase=="reward")
	if not (active or passed or final):
		Icons.emblem(h,Icons.UNKNOWN,p,53,false,false,true)
		return
	var realm=r.visited[i] if passed else r.host
	var key=""
	if active:
		var target=r.route[j] if row.points.size()>1 else node
		realm=target.realm
		if not passed:
			key="cup:route:"+str(j) if r.phase!="battle" and r.branch=="" else "cup:node:"+str(r.choice)
	var size=101 if chosen else 81
	var hot=label_node(h,p,106 if active else 86,G.THEMES[realm],key)
	if chosen or hot:glow(h,p,118,K.TEAL if hot else K.GOLD)
	Icons.emblem(h,realm,p,size,chosen,passed,not (active or passed))
	if key!="" and marked==key:Chart.arrival(h,p,51,h.m.tick-marked_at)
	if final:loot(h,14,p+Vector2(38,-32),51)
	if chosen and i>0 and not passed:Icons.portrait(h,r.race,p-Vector2(46,30),23.)

static func stop_key(id):
	return "cup:trial" if id=="trial" else "cup:branch:"+id

func stop_marker(h,r,row,j):
	var p=row.points[j]
	var id=row.places[j]
	var available=row.kind=="branch"
	var lit=available or row.kind=="trial"
	var label=S.TRIAL[r.length].get(row.index,"试炼") if id=="trial" else S.NAMES[id]
	var key=stop_key(id) if available else ""
	var hot=label_node(h,p,90 if lit else 64,label,key)
	var focus=hot or (available and pending_stop==key) or row.kind=="trial"
	if lit and (pending_stop=="" or focus):glow(h,p,95,K.TEAL if not focus else K.GOLD)
	Icons.emblem(h,NODE[id],p,84 if lit else 61,focus and lit,row.kind=="taken",row.kind=="future")
	if available and marked==key:Chart.arrival(h,p,42,h.m.tick-marked_at)
	if row.kind=="trial":Icons.portrait(h,r.race,p-Vector2(39,25),21.)

func shortcut(h,key,rect,market=false):
	h.buttons[key]=rect
	map_names[rect]="商店" if key=="cup:cart" else "营地"
	var hovered=h.button_at(h.mouse)==key
	var hot=hovered or h.keyboard_id==key or pending_stop==key
	var down=h.pressing(key)
	K.plaque(h,rect,hot,down,K.GOLD)
	var p=rect.get_center()+Vector2(0,3 if down else 0)
	glow(h,p,68,Color("cb80ff") if market else Color("ff8832"),.85 if hot else .43)
	if key=="cup:cart":Icons.stall(h,p,72 if hot else 66,market)
	else:Icons.glyph(h,Icons.IDS.fire,p,79 if hot else 72)
	if marked==key:Chart.arrival(h,p,39,h.m.tick-marked_at)

func direction(h,p):
	var sign_y=-1 if p.y<map_area.position.y else 1
	if map_area.has_point(p):return
	var pos=Vector2(clampf(p.x,90,1016),map_area.get_center().y+sign_y*(map_area.size.y*.5-45))
	var hot=hit(h,"locate",Rect2(pos-Vector2(39,39),Vector2(78,78)))
	var bob=0. if h.m.profile.reduced_motion else sin(h.m.tick*4.)*3.
	pos.y+=bob*sign_y
	h.draw_circle(pos,32,K.NAVY)
	h.draw_circle(pos,31,K.TEAL if hot else K.GOLD,false,3.,true)
	for y in [-6,6]:
		var tip=pos+Vector2(0,(y+6)*sign_y)
		h.draw_polyline(PackedVector2Array([tip+Vector2(-13,-10*sign_y),tip,tip+Vector2(13,-10*sign_y)]),K.TEAL if hot else K.GOLD,5,true)

func map(h,v,r):
	showing_map=true
	map_names.clear()
	var pending=r.phase=="reward"
	var waiting=r.phase=="camp" and r.branch==""
	var live=r.phase=="battle"
	var node=r.matchup if pending or live else r.route[r.choice]
	map_area.size.y=608 if r.phase=="camp" and not waiting else 732
	backdrop(h,node.realm)
	var rows=road_rows(r,waiting,pending,live)
	var challenged=r.get("challenge",false) and not r.trial and not pending
	Chart.paper(h,map_area,challenged)
	roads(h,r,rows)
	for row in rows:
		if row.points[0].y<85 or row.points[0].y>map_area.end.y+80:continue
		for j in row.points.size():
			if row.kind=="start":
				var p=row.points[j]
				Icons.portrait(h,r.race,p,31)
			elif row.has("places"):stop_marker(h,r,row,j)
			else:route_marker(h,r,row,j,node)
	var edge=Color("0b1b2d")
	h.draw_rect(Rect2(0,78,1107,90),edge)
	if map_area.end.y<900:h.draw_rect(Rect2(0,776,1107,124),edge)
	h.wash(Rect2(0,168,1107,16),Color(edge,.42),Color(edge,0.),true)
	h.wash(Rect2(0,map_area.end.y-16,1107,16),Color(edge,0.),Color(edge,.42),true)
	var height=map_area.size.y
	var thumb=height*height/(height+map_max-map_min)
	var y=map_area.position.y+inverse_lerp(map_max,map_min,map_scroll)*(height-thumb)
	h.draw_rect(Rect2(1090,map_area.position.y,5,height),K.NAVY)
	h.draw_rect(Rect2(1090,y,5,thumb),K.BRASS)
	for row in rows:
		if row.kind in ["current","trial"]:
			direction(h,row.points[r.choice if row.points.size()>1 else 0])
			break
	var current=r.stage-int(pending and not r.trial)
	var title="第 %d 战   ·   %s"%[current+1,S.PLAN[r.length][current][0]]
	if r.trial:title=S.TRIAL[r.length].get(r.stage,"试炼")
	v.line(h,title,52,135,342,28,K.GOLD)
	var selectable=not pending and not live and r.branch=="" and r.get("rules",1)>=3
	if selectable or challenged:map_names[preview.hazard(h,r,selectable)]="禁制挑战"
	K.panel(h,Rect2(1118,124,445,651 if waiting else 730))
	if pending:
		preview.victory(h,r)
		var chest=Vector2(1340,652)
		glow(h,chest,150,K.GOLD,1.3)
		loot(h,12,chest,200)
		hit(h,"chest",Rect2(1150,552,380,262))
		K.primary(h,Rect2(1150,758,380,56),"开启宝箱",h.buttons["cup:chest"].has_point(h.mouse),h.pressing("cup:chest"),22)
		return
	preview.show(h,r,node,challenged)
	if r.phase=="camp":shortcut(h,"cup:branch:camp" if waiting else "cup:fire",CAMP_BUTTON)
	if r.phase=="camp" and not waiting:
		if r.branch in ["event","contract"] and not r.event:
			v.button(h,"event_tab","查看契约",137,808,236)
		else:
			shortcut(h,"cup:cart",Rect2(CAMP_BUTTON.position+Vector2(110,0),CAMP_BUTTON.size),r.branch=="market")
		if r.tried and not r.fights.back().win:v.line(h,"试炼未过，带伤回营",586,844,281,21,K.DANGER)
	if not waiting:
		var needs_plan=r.phase=="camp" and r.activity=="prepare" and r.prepared<0
		if needs_plan:v.button(h,"plan","重新指定起手",1150,758,380,true)
		elif live:v.button(h,"resume","继续本战",1150,758,380,true)
		else:v.button(h,"fight:"+str(r.choice),"进入战斗",1150,758,380,true)

static func group(r,i):
	var items=r.offers[i].duplicate() if r.phase=="reward" else [r.offers[i]]
	if r.phase=="reward" and S.bonus(r)=="pair":
		items.append([F.HERO[r.race][1],"banner","anchor"][i])
	return items

static func schedule(r):
	var seq=[]
	var clock=.15
	for i in 3:
		var items=group(r,i)
		for j in items.size():
			var item=items[j]
			var quality=rank(item)
			if quality>=3:clock+=.055
			seq.append([i,j,item,quality,clock])
			clock+=[.068,.076,.092,.135,.17][quality]
	return seq

func chime(h,quality,index):
	reveal_log.append([index,quality,h.m.tick])
	if quality<2:
		h.m.sound.fx("clasp" if quality==0 else "card",-8.,1.+quality*.16)
	else:
		h.m.sound.fx("reveal",[-9.,-9.,-6.,-2.,1.][quality],[1.,1.,1.35,1.08,.88][quality])
		if quality==4:h.m.sound.fx("magic",-7.,1.16)

static func aura(h,p,r,q,t):
	var tint=Color(D.TINT[q])
	glow(h,p,r*(1.+q*.15),tint,.5+.24*q)
	if t>=1.:return
	if q>=1:glow(h,p,r*.76,K.GOLD,.52*(1.-t))
	if q>=2:h.draw_arc(p,r*(.44+t*.84),-PI,PI,64,Color(tint,.6*pow(1.-t,2.)),1.5,true)
	if q>=3:
		for j in 22:
			var dir=Vector2.from_angle(TAU*j/22+t*.37)
			var point=p+dir*r*(.51+.72*t+sin(25*j)*.19)
			var c=Color(tint.lightened(.38),1.-t)
			h.draw_circle(point,1.+1.8*sin(t*PI),c,true,-1,true)
			if q==4:
				h.draw_line(point-dir*19*(1.-t),point,c,1.,true)
				h.draw_line(point-Vector2.UP*5,point+Vector2.UP*5,c,1.,true)

func rewards(h,v,r):
	var gift=r.phase=="gift"
	var cards=r.phase=="reward"
	var short=cards and S.bonus(r)=="pair"
	var t=h.m.tick-opened_at
	var seq=schedule(r)
	var reduced=h.m.profile.reduced_motion
	if reduced:t=100.
	var opening=t<seq.back()[4]+.36
	var origin=Vector2(800,732)
	var title="起始祝福" if gift else ("选择牌包" if cards else S.BONUS[S.bonus(r)])
	if short:title="牌包与宝物 · 成套领取"
	center(h,title+"     /     三选一",Vector2(800,145),930,32,K.GOLD)
	if not gift:
		var lid=clampf(t/.19,0.,1.)
		var settle=0. if cards else smoothstep(.35,.89,t)
		var chest=origin+Vector2(0,113*settle)
		glow(h,chest,161+30*lid-93*settle,K.GOLD,1.2-settle)
		loot(h,12 if lid<.42 else 13,chest-Vector2(0,sin(lid*PI)*17),245+30*sin(lid*PI)-160*settle)
		if t<.45:
			for j in 19:
				var a=Vector2.from_angle(PI*(1.12+j*.042))
				h.draw_line(origin,origin+a*420*lid,Color(K.GOLD,.62*(1.-t/.45)),6,true)
	if not gift:loot_scene.present(h,seq,r)
	var cue=-1
	for index in seq.size():
		var entry=seq[index]
		var i=entry[0]
		var j=entry[1]
		var item=entry[2]
		var q=entry[3]
		var age=t-entry[4]
		if age<0: continue
		if index>sounded and t<50. and age<.20:
			if cue<0 or q>=seq[cue][3]:cue=index
		sounded=maxi(sounded,index)
		var items=group(r,i)
		var midpoint=Vector2(292+508*i,353)
		var w=minf(222.,490./items.size())
		var gap=minf(205.,425./items.size())
		var offset=j-(items.size()-1)*.5
		var dest=midpoint+Vector2(gap*offset,absf(offset)*24)
		var focus=selected==i and j==part
		if focus and cards:dest.y-=24
		if not cards and selected==i:glow(h,dest,175,Color(D.TINT[q]),1.2)
		var u=clampf(age/.34,0.,1.)
		var p=origin.lerp(dest,1.-pow(1.-u,3))-Vector2(0,sin(PI*u)*81)
		var size=w*(.56+.44*u+.12*sin(u*PI))
		var tint=Color(D.TINT[q])
		if item not in Gilt.IDS:aura(h,p,size*.69,q,clampf(age/.61,0.,1.))
		if not gift and (item is int or item!="supply"):
			if item in Gilt.IDS:
				if opening:glow(h,p,size*.75,tint,1.2)
				elif (not cards or selected<0) and v.prompt=="":gilt.draw(h,item,p,size*1.05,not reduced and p.distance_to(h.mouse)<120,0.)
			if opening or item not in Gilt.IDS or (cards and selected>=0):
				loot_scene.rise(h,index,p,size,offset,u,item is int or item=="edition",not opening and (not cards or selected<0) and p.distance_to(h.mouse)<gap*.46)
			else:loot_scene.objects[index].visible=false
		elif item in Gilt.IDS and (not cards or selected<0) and v.prompt=="":
			gilt.draw(h,item,p,size*1.12,not opening and p.distance_to(h.mouse)<120,1.-clampf(age/.75,0.,1.))
		else:emblem(h,item,p,size*.91)
		if not opening:
			hit(h,"peek:%d:%d"%[i,j],Rect2(dest-Vector2(gap*.5,w*.67),Vector2(gap,w*1.34)))
			center(h,RARITY[q],Vector2(dest.x,526),100,18,tint)
	if not gift:loot_scene.render(h)
	if cue>=0:chime(h,seq[cue][3],cue)
	if opening:
		v.button(h,"skip","跳过动画",1358,119,193)
		return
	for i in 3:
		var items=group(r,i)
		var label=(R.LANES[i]+"  ·  " if cards else "")+" / ".join(items.map(func(k):return name_of(k,r)))
		if cards and i==1 and S.bonus(r) in ["fusion","foreign"]:label=H.ALL[r.foreign].name+" · "+label
		var x=292+508*i
		if cards:plate(h,label,Vector2(x,570),473,selected==i)
		var hot=hit(h,"pack:"+str(i),Rect2(x-239,549,478,45 if cards else 184))
		if not cards or short:
			var panel=Rect2(x-236,600,472,126) if cards else Rect2(x-236,549,472,181)
			var item=items.back()
			var text=description(item,r)
			if item is String and item=="edition":text=F.extra({"mod":3,"k":F.HERO[r.race][3]})
			var accent=K.TEAL if selected==i else (K.GOLD if hot else K.BRASS)
			K.panel(h,panel,accent)
			if not cards:
				center(h,label,Vector2(x,581),415,26,accent if selected==i else K.GOLD)
				h.draw_line(Vector2(x-185,607),Vector2(x+185,607),Color(accent,.42),1.,true)
				h.jewel(Vector2(x,607),4,accent)
			var lines=h.card_lines(text,421,21)
			if item in F.RELICS:
				var info=(F.RELICS if r.get("rules",1)>=2 else F.Items.RELICS)[item]
				lines=h.card_lines(info[1],429,21)
				lines.append("每战 %d 次   ·   %d 能量"%[info[2],info[4]]+("   ·   冷却 %d 轮"%info[3] if info[3] else ""))
			for j in lines.size():
				var sub=item in F.RELICS and j==lines.size()-1
				center(h,lines[j],Vector2(x,663+32*(j-(lines.size()-1)*.5)),438,19 if sub else 21,K.GOLD if sub else K.CREAM)
	if not cards:
		if gift and r.get("rules",1)>=3 and not r.forbidden and R.Path.level(h.m.profile.saga,r.race)>=2:
			v.button(h,"forbidden","禁忌传承",663,808,274)
		if selected>=0:v.button(h,"take:"+str(selected),"领取",179+508*selected,756,226,true)
		return
	if cards:
		v.button(h,"bench","放入备牌" if v.separate else "加入出战",63,766 if short else 689,243,false,v.separate)
		v.button(h,"take:3","跳过    "+Icons.MONEY+"+2",1286,766 if short else 689,247)
	if selected>=0:
		var items=group(r,selected)
		var item=items[part]
		h.buttons.clear()
		h.draw_rect(K.SHEET,Color("041021ce"))
		K.panel(h,Rect2(291,145,1018,625))
		var p=Vector2(518,451)
		if item not in Gilt.IDS:aura(h,p,190,rank(item),1.)
		if item is int or item=="edition":
			h.full_card(item if item is int else F.HERO[r.race][3],Rect2(338,205,360,480),true,1.,true)
			if item is String:h.Enchant.stamp(h,Rect2(338,205,360,480),3)
		elif item in Gilt.IDS and v.prompt=="":gilt.draw(h,item,p,306,true,0.)
		else:emblem(h,item,p,304)
		v.line(h,RARITY[rank(item)]+"    "+name_of(item,r),741,242,505,31,Color(D.TINT[rank(item)]))
		v.details(h,F.extra({"mod":3,"k":F.HERO[r.race][3]}) if item is String and item=="edition" else description(item,r),741,303,510)
		if item is int:
			v.details(h,D.CARDS[item].desc.replace("**",""),741,393,505)
		if item in F.BLESSINGS or item in F.RELICS:hit(h,"inspect:"+item,Rect2(358,295,320,312))
		if items.size()>1:
			for j in items.size():
				var width=516./items.size()
				v.button(h,"peek:%d:%d"%[selected,j],name_of(items[j],r),737+width*j,480,width-7,false,j==part)
		if cards:
			v.button(h,"bench","备牌" if v.separate else "出战",738,566,168,false,v.separate)
			v.line(h,"整组领取"+(" · 含宝物" if short else ""),927,603,316,20,K.TEAL)
		v.button(h,"dismiss","继续比较",738,660,223)
		v.button(h,"take:"+str(selected),"确认领取",978,660,269,true)

func shop(h,v,r):
	h.draw_texture_rect(SHOP,K.SHEET,false)
	var cart=v.basic
	var stock=r.cart if cart else r.market
	var start=6 if cart else 0
	var columns=2 if cart else 3
	var hover=-1
	for i in columns*2:
		var p=Exhibition.position(i,columns)
		if stock[i]==null:continue
		var rect=Rect2(p-Vector2(138,116),Vector2(276,276))
		if hit(h,"stock:"+str(i),rect) and selected<0:
			hover=i
			glow(h,p,153,K.GOLD)
		h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2(133,38),Vector2(265,166)),false,Color("0c0305df"))
	shop_scene.shelf(h,{"length":3 if cart else 5,"market":stock},hover)
	for i in columns*2:
		var pos=Exhibition.position(i,columns)+Vector2(0,6)
		var item=stock[i]
		if item==null:
			Icons.sold(h,pos+Vector2(37 if i==0 else 0,126))
			continue
		var hot=i==hover
		var name=F.edition(item) if item is int and not cart and i in [2,5] else name_of(item,r)
		Icons.price_tag(h,pos+Vector2(0,128),name,R.price(r,start+i),hot,r.coins>=R.price(r,start+i),h.pressing("cup:stock:"+str(i)))
	v.button(h,"fire","返回营地",1277,798,265,true)
	if r.branch=="market":v.button(h,"shelf","珍宝商会" if cart else "营地商店",958,798,262)
	plate(h,"营地商店" if cart else "珍宝商会",Vector2(193,142),224)
	if not cart and r.get("bargain",{}) and selected<0:
		var o=r.bargain
		var pos=Vector2(228,685)
		K.panel(h,Rect2(18,621,422,161),Color("bb739d"))
		if o.id in ["rare","heir"]:
			h.full_card(o.arg,Rect2(49,635,81,108),false,1.,true)
		else:emblem(h,o.id,pos-Vector2(150,0),111)
		Icons.Sigil.draw(h,o.cost,pos+Vector2(144,0),82)
		Icons.Sigil.chain(h,pos-Vector2(98,0),pos+Vector2(98,0))
		center(h,o.label,Vector2(228,653),205,21,K.GOLD)
		Icons.price_tag(h,Vector2(228,746),"禁忌交易",o.price,false,r.coins>=o.price,false)
		hit(h,"discount",Rect2(18,621,422,161))
	if selected<0:return
	h.buttons.clear()
	h.draw_rect(K.SHEET,Color("060c19bf"))
	K.panel(h,Rect2(397,171,870,554))
	var item=stock[selected]
	var title=name_of(item,r)
	var desc=description(item,r)
	if item is int:
		h.full_card(item,Rect2(446,240,303,404),true,1.,true)
		desc=D.CARDS[item].desc.replace("**","")
		if not cart and selected in [2,5,3]:
			h.Enchant.stamp(h,Rect2(446,240,303,404),4 if selected==3 else 3)
			title=F.edition(item) if selected!=3 else "王庭行军令"
			desc=F.extra({"k":item,"mod":3 if selected!=3 else 4})
	else:
		if item=="flask":emblem(h,"salve",Vector2(582,407),268)
		elif item=="forge":
			h.full_card(r.forge,Rect2(446,240,303,404),true,1.,true)
			desc="换成"+D.CARDS[r.forge].n+"。原附魔消失。"
		else:
			emblem(h,item,Vector2(582,407),270)
			hit(h,"inspect:"+item,Rect2(446,269,278,278))
	v.line(h,title,789,267,434,32,K.GOLD)
	v.details(h,desc,789,321,423)
	if item in F.RELICS:v.line(h,"主动宝物 · "+("放入背包，营地可换装" if r.slots.size()==3 else "购买后自动装备"),789,457,427,20,K.TEAL)
	elif item in F.BLESSINGS:v.line(h,"祝福 · 获得后自动生效",789,457,427,20,K.TEAL)
	var remain=r.coins-R.price(r,start+selected)
	v.line(h,Icons.MONEY+"%d  →  %d"%[r.coins,remain] if remain>=0 else "还差 "+Icons.MONEY+str(-remain),788,525,409,28,K.TEAL if remain>=0 else K.DANGER)
	v.button(h,"dismiss","放回",790,591,162)
	if item is String and item=="forge":v.button(h,"recast","选择原牌",969,591,237,true,false,remain>=0)
	else:v.button(h,"buy:"+str(start+selected),"购入   "+Icons.MONEY+str(R.price(r,start+selected)),969,591,237,true,false,remain>=0)

var pulse={}
const CEREMONY={
	"heal":["休息","67ffbc","heal"],"armor":["备战","85d7ff","clasp"],
	"clean":["净化","75fff6","spring"],"study":["传承修习","ffd477","reveal"],
	"train":["铭刻","ffbd6a","clasp"],"forge":["重铸","ff995c","clasp"],
	"event":["契约落印","c39fff","magic"],"supply":["补给","ffda72","deal"],
	"equip":["换装","76e8d9","clasp"],"buy":["购入","ffe890","clasp"],"remove":["永久舍弃","c8cbeb","card"],
	"move":["整备","84ded8","deal"],"swap":["交换","89e4f3","card"]
}

func feedback(h,op,i,before,r):
	if op=="take" and i<3:
		var pack=group(before,i)
		pickup(h,pack.back(),Vector2(520,438) if before.phase=="reward" else Vector2(292+508*i,353))
		h.m.sound.fx("clasp")
		return
	if op=="take" and i==3:
		pickup(h,"supply",Vector2(1379,677))
		h.m.sound.fx("clasp")
		return
	if op=="prepare":op="armor"
	if op not in CEREMONY:return
	var row=CEREMONY[op]
	var title=row[0]
	var card=null
	var inscription=0
	var mark=null
	match op:
		"heal":title+="   +%d"%[r.hp-before.hp]
		"armor":title+="   +%d"%[r.armor-before.armor]
		"clean":title+="   "+F.CURSES[before.curses[i]].get_slice(" · ",0)
		"train","forge":
			card=r.cards[i].k
			inscription=r.cards[i].mod
			title+="   "+F.title(r.cards[i])
		"study":
			mark=F.HERO[r.race][1]
			if mark in before.relics:card=r.cards.back().k
		"equip":
			mark=r.relics[i]
			title=("已装备  " if mark in r.slots else "已卸下  ")+F.RELICS[mark][0]
		"event":
			if i==4:mark=r.trophy
			else:mark=3 if i==0 else 10
		"buy":
			var bought=before.cart[i-6] if i>=6 else before.market[i]
			if bought not in R.Camp.GOODS:pickup(h,bought,Vector2(588,413))
			title+="   "+Icons.MONEY+"−%d"%R.price(before,i)
			mark=15
		"move","swap","remove":
			card=before.cards[i].k
			inscription=before.cards[i].mod
			if op=="move":title="移入备牌" if r.cards[i].bench else "加入出战"
		"supply":mark=15 if i else 8
	h.m.sound.fx(row[2],-2.)
	pulse={"at":h.m.tick,"op":op,"text":title,"color":Color(row[1]),"card":card,"mark":mark,"mod":inscription,
		"rested":before.activity=="" and r.activity!="","start":before.hp,"end":r.hp,"cap":r.cap,"hero":r.race}

# The same cut brass, inset enamel and beveled facets as the combat HUD.
const Metal=preload("res://src/ui/ornaments.gd")
static func ring(h,p,r):
	h.draw_circle(p+Vector2(0,5),r+3,Color("090f1b"))
	for band in [[0,Metal.OXIDE],[2,Metal.LIGHT],[4,Metal.BRASS],[7,Metal.OXIDE],[9,K.INSET],[13,K.NAVY]]:
		h.draw_circle(p,r-band[0],band[1])
	h.draw_arc(p,r-5,PI*1.12,PI*1.85,40,Metal.LIGHT,2.,true)

static func glass(h,x,y,w,bright):
	if w<1.:return
	var palette=["0c9271","baffd9","61ffb4","18d686","08ac76","24f8be"] if bright else ["0a634b","7eeec6","29ca94","0c976a","076452","14ac87"]
	var cuts=[0,3,5,12,22,25,27]
	for n in 6:
		var inset=absf(n-2.5)*2.
		Metal.cut(h,Rect2(x+inset,y+cuts[n],maxf(.1,w-inset),cuts[n+1]-cuts[n]),1.,Color(palette[n]))

static func restoration(h,a,p,u,reduced):
	var t=1. if reduced else smoothstep(.09,.76,u)
	var hp=lerpf(float(a.start),float(a.end),t)
	var glint=0. if reduced else sin(t*PI)
	glow(h,p,245,K.SUCCESS,.57+.48*glint)
	ring(h,p,122.)
	Icons.portrait(h,a.hero,p,107.)
	for side in [-1,1]:
		for j in 6:
			var angle=side*(.6+j*.237)
			var dir=Vector2(sin(angle),cos(angle))
			var origin=p+dir*134
			var rise=Vector2(dir.y,-dir.x)*side
			var shade=Metal.LIGHT if j%2==0 else Metal.BRASS
			h.draw_colored_polygon(PackedVector2Array([origin-rise*20,origin+dir*12,origin+dir*18+rise*20,origin+rise*6]),shade)
			h.draw_colored_polygon(PackedVector2Array([origin-rise*20,origin,origin+dir*18+rise*20]),Metal.OXIDE)
		h.jewel(p+Vector2(side*123,-58),6,K.GOLD)
	var pos=p+Vector2(0,163)
	var rail=Rect2(pos-Vector2(266,32),Vector2(532,64))
	for layer in [[4,Metal.INSET],[1,Metal.BRASS],[-1,Metal.LIGHT],[-3,Metal.OXIDE],[-6,K.INSET]]:
		Metal.cut(h,rail.grow(layer[0]),19.+layer[0],layer[1])
	var start=pos.x-206
	var span=335.
	var y=pos.y-13
	var track=Rect2(start,y,span,27)
	Metal.cut(h,track.grow(4),8,Metal.OXIDE)
	Metal.cut(h,track.grow(2),7,Color("020f19"))
	Metal.cut(h,track,6,Color("132835"))
	glass(h,start,y,span*hp/a.cap,true)
	glass(h,start,y,span*a.start/a.cap,false)
	for mark in range(5,a.cap,5):
		var x=roundf(start+span*mark/a.cap)
		h.draw_line(Vector2(x,y),Vector2(x,y+27),Color("04212f8f"),2.)
		h.jewel(Vector2(x,y-6),2,Metal.BRASS)
		h.jewel(Vector2(x,y+33),2,Metal.BRASS)
	if glint>.16:
		var ray=Vector2(start+span*hp/a.cap,pos.y)
		glow(h,ray,67,Color("bdffba"),glint)
		h.draw_line(ray-Vector2(0,13),ray+Vector2(0,13),Color(K.CREAM,glint),3.)
		h.jewel(ray,8.*glint,K.CREAM)
	var badge=pos-Vector2(248,0)
	ring(h,badge,45)
	Icons.glyph(h,0,badge,64+4*glint)
	var amount=pos+Vector2(195,0)
	center(h,"%d / %d"%[roundi(hp),a.cap],amount,109,25,K.CREAM)
	Metal.stud(h,pos+Vector2(255,0),4,Metal.BRASS)
	var label=pos+Vector2(0,67)
	Metal.frame(h,Rect2(label-Vector2(132,23),Vector2(264,46)),K.NAVY,Metal.BRASS)
	center(h,a.text,label,228,24,K.SUCCESS)
	for side in [-1,1]:h.jewel(label+Vector2(side*110,0),5,Metal.LIGHT)

func animate(h):
	if pulse.is_empty():return
	var a=pulse
	var reduced=h.m.profile.reduced_motion
	var small=a.op in ["equip","move","swap","buy","remove"]
	var t=(h.m.tick-a.at)/(.62 if small else 1.17)
	if t>=1.:
		pulse={}
		return
	var f=1. if reduced else minf(1.,minf(t*6,(1.-t)*4))
	var u=.64 if reduced else t
	var p=Vector2(800,388 if not small else 220)
	var color=a.color
	if not small:
		h.draw_rect(K.SHEET,Color(K.NAVY,.62*f))
		h.draw_rect(K.SHEET,Color(color,.105*f))
		glow(h,p,390,color,1.38*f)
		if not reduced:
			for j in 3:
				h.draw_arc(p,149+300*fposmod(u+j*.18,1.),0,TAU,80,Color(color,.5*f),3,true)
			for j in 52:
				var q=fposmod(j*.618+u,1.)
				var loc=p+Vector2.from_angle(j*2.4+u)*(110+378*q)
				if a.op=="heal":
					loc=p+Vector2(sin(j*7.31)*575*(1.-q*.84),325-615*q)
					h.draw_line(loc-Vector2(0,10),loc+Vector2(0,10),Color(color,f*sin(q*PI)),5,true)
					h.draw_line(loc-Vector2(10,0),loc+Vector2(10,0),Color(color,f*sin(q*PI)),5,true)
				elif a.op in ["train","forge"]:
					var ray=Vector2.from_angle(-PI*.94+PI*.88*fposmod(j*.52,1.))
					loc=p+ray*q*410+Vector2(0,q*q*350)
					h.draw_line(loc,loc+ray*16,Color(color,sin(PI*q)*f),3.,true)
				elif a.op=="study":
					var v=p+Vector2(238*cos(q*TAU*2.+u*4),346.-692*q)
					h.jewel(v,maxf(1.2,6*f*sin(q*PI)),Color(color,f))
				elif 9*f*sin(q*PI)>1.2:h.jewel(loc,9*f*sin(q*PI),color)
	if small and not reduced:
		for j in 22:
			var dir=Vector2.from_angle(j*TAU/22+u)
			var spread=1.-u if a.op=="remove" else u
			h.jewel(p+dir*(64+87*spread),maxf(1.2,5*f),Color(color,f))
	if a.op=="heal":
		restoration(h,a,p,u,reduced)
		return
	elif a.op=="armor":
		Icons.glyph(h,2,p,maxf(16.,231*f))
		for side in [-1,1]:
			var loc=p+Vector2(side*(125.+180.*(1.-u)),0)
			h.draw_arc(loc,76.,-1.2+(PI if side<0 else 0.),1.2+(PI if side<0 else 0.),40,Color(color,f),8,true)
	elif a.op=="clean":
		Icons.glyph(h,3,p,218)
		for j in 8:
			var pos=p+Vector2.from_angle(PI/4*j)*(112+190*u)
			h.draw_arc(pos,24,j,j+PI,18,Color(Color("7012a1"),1.-u),8,true)
			if u<.92:h.jewel(pos,22*(1.-u),Color("271139"))
	elif a.card!=null:
		var w=(98 if small else 220)*(.87+.13*f)
		var face=Rect2(p-Vector2(w*.5,w*.666),Vector2(w,w*1.333))
		h.full_card(a.card,face,true,f,true)
		var stamp=1. if reduced or small else smoothstep(.16,.42,t)
		h.Enchant.stamp(h,face,a.mod,stamp+.39*sin(PI*stamp))
		if not small and not reduced:
			h.draw_line(p+Vector2(-133,280*u-140),p+Vector2(133,280*u-140),K.GOLD,7,true)
	elif a.mark is int:loot(h,a.mark,p,(92 if small else 224)*f)
	elif a.mark!=null:emblem(h,a.mark,p,(108 if small else 222)*f)
	plate(h,a.text,p+Vector2(0,107 if small else 247-33*u),405,true)
