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
const RARITY = D.RANKS
const ICONS = {"banner":8,"anchor":9,"scroll":10,"supply":15,"trail":9,"torch":8,"watch":11,"oath":14}
const RANKS = {"supply":0,"edition":4}
const NODE = {"camp":Icons.CAMP,"supply":8,"event":9,"market":10,"smith":11,"forge":12,"clean":13,"clinic":14,"study":15,"contract":16,"trial":17}
var preview=preload("res://src/ui/festival_match.gd").new()
const Exhibition=preload("res://src/ui/festival_showcase.gd")
const Chest=preload("res://src/ui/festival_chest.gd")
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
var pack_hover=-1
var opened_at=-100.
var sounded=-1
var flight={}
var reveal_log=[]
const Gilt=preload("res://src/ui/festival_gilt.gd")
var gilt=Gilt.new()

static func rank(item):
	if item is int: return D.CARDS[item].rank
	if item in F.GRADES:return F.GRADES[item]
	if item in RANKS:return RANKS[item]
	# Retired items may still be shown in old chronicles.
	for race in F.HERO:
		if item==F.HERO[race][1]:return 4
	if item in R.Items.LOCAL or item in R.Prayers.REGION:return 3
	for pool in R.Items.SPECIAL:
		if item in pool:return 3
	if item in ["plume","sand","rope","oil"]:return 1
	return 2

static func rarity_color(item):
	return Color(D.TINT[rank(item)])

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
	if item in Gilt.IDS:Gilt.still(h,item,pos,size)
	else:loot(h,icon(item),pos,size)

# Keep the hit box fixed. Sprite children must not cover confirmation dialogs.
func showcase(h,item,pos,size,focus=false,arrival=0.):
	if item in Gilt.IDS and h.festival_view.prompt=="":
		gilt.draw(h,item,pos,size,focus,arrival,rank(item))
	else:emblem(h,item,pos,size)

static func name_of(item,r):
	if item in R.Camp.GOODS:return R.Camp.SERVICES[R.Camp.GOODS.find(item)]
	if item is int:return D.CARDS[item].n
	if item=="edition":
		var prefix="" if r.get("trial",false) else "传承补偿 · "
		return prefix+F.HERO[r.race][4]
	if item=="scroll":return "王庭行军令"
	if item=="supply":return "军需嘉奖 × 3"
	return F.SIGNS[item][0]

static func category(item):
	var race=F.owner(item)
	return H.ALL[race].name+"专属" if race>=0 else "通用"

static func description(item,r=null):
	var legacy=r and r.get("rules",1)<2
	if item in R.Camp.GOODS:return R.Camp.INFO[R.Camp.GOODS.find(item)]
	if item is int:return " · ".join(F.tags(item))
	if item=="edition":return F.extra({"mod":3,"k":F.HERO[r.race][3]})
	if item in F.RELICS:return F.SIGNS[item][1]
	if item=="supply":return "带到本届市集与营地"
	return F.OLD[item][1] if legacy and item in F.OLD else F.SIGNS[item][1]

func start(h):
	opened_at=h.m.tick
	sounded=-1
	selected=-1
	reveal_log.clear()

func skip():
	opened_at=-100.

func pickup(h,item,pos):
	if not h.m.profile.reduced_motion:flight={"time":h.m.tick,"item":item,"from":pos}

const TOP=66
const SLOT=55
const DECK_POS=Vector2(1282,33)
var map_title=""
var peeking=false

# An inset progress track shares the header's baseline. The folded map opens
# a read-only view without committing the pending choice.
func progress_tab(h,r):
	var tab=Rect2(660,0,280,TOP)
	var hot=hit(h,"progress",tab) or h.keyboard_id=="cup:progress"
	var accent=K.TEAL if peeking or hot else K.GOLD
	var down=int(h.pressing("cup:progress"))
	var light=Color(accent,.19 if hot or peeking else .08)
	h.wash(Rect2(648,0,152,TOP),Color(accent,0.),light,false)
	h.wash(Rect2(800,0,152,TOP),light,Color(accent,0.),false)
	# Three folded leaves with a single route across the creases.
	var p=Vector2(693,30+down)
	for i in 3:
		var a=p+Vector2(10*i,3 if i%2==0 else -1)
		var b=a+Vector2(10,-4 if i%2==0 else 4)
		var v=Vector2(0,11)
		h.draw_colored_polygon(PackedVector2Array([a-v,b-v,b+v,a+v]),Color(accent,.55 if i==1 else .94))
	h.draw_polyline(PackedVector2Array([p+Vector2(5,6),p+Vector2(12,0),p+Vector2(18,4),p+Vector2(25,-4)]),K.NAVY,1.7,true)
	h.draw_circle(p+Vector2(25,-4),2.5,K.NAVY,true,-1.,true)
	K.label(h,"正赛",738,39+down,78,23,K.CREAM,false,true)
	K.label(h,str(r.stage),823,40+down,38,27,accent,true,true)
	K.label(h,"/ "+str(r.length),864,39+down,62,22,K.SUB)
	var start=Vector2(691,52)
	var step=218./r.length
	h.draw_rect(Rect2(start,Vector2(218,5)),Color("394d60"))
	if r.stage:h.draw_rect(Rect2(start,Vector2(step*r.stage,5)),accent)
	for i in range(1,r.length):
		var mark=start+Vector2(roundf(i*step),0)
		h.draw_colored_polygon(PackedVector2Array([mark-Vector2(4,0),mark-Vector2(0,5),mark+Vector2(4,0)]),accent if i<=r.stage else Color("526b80"))

func header(h,v,r,modal):
	h.draw_rect(Rect2(0,0,1600,TOP),Color("071423fa"))
	h.draw_line(Vector2(0,TOP-1),Vector2(1600,TOP-1),Color("ba986479"),1.5)
	for x in [149,298,1209,1392]:
		h.draw_line(Vector2(x,16),Vector2(x,50),Color("8ba8b63d"),1.5)
	K.navigation(h,"prev",Rect2(16,1,120,64),"返回",K.Nav.BACK,21,7)
	Icons.portrait(h,r.race,Vector2(204,33),25)
	v.line(h,H.ALL[r.race].name,245,41,71,23,K.CREAM)
	h.road.marks(h,r.race,Vector2(188,50),10)
	Icons.stats(h,r,338,33)
	progress_tab(h,r)
	if showing_map and not peeking:
		center(h,map_title,Vector2(1081,33),222,22,K.GOLD)
	elif v.page!="" or peeking:
		K.navigation(h,"cup:overview",Rect2(972,1,215,64),"本届战绩",K.Nav.PLAIN,21,7)
	var over=hit(h,"deck",Rect2(1221,1,160,64))
	if over:glow(h,DECK_POS,52,K.TEAL)
	for i in range(2,-1,-1):
		h.draw_set_transform(DECK_POS+Vector2(-4,1)*i,-.07-i*.12,Vector2.ONE*.295)
		h.m.feedback.card_back(h,h.BLUE if i==0 else h.BLUE.darkened(.35))
	h.transform_card()
	K.label(h,str(R.active(r).size()),1310,41,65,23,K.TEAL if over else K.CREAM,false,true)
	K.navigation(h,"cup:settings",Rect2(1416,1,159,64),"设置",K.Nav.PLAIN,21,7)
	var target=item_strip(h,v,r,modal)
	if not flight.is_empty() and h.m.tick>=flight.time:
		var t=clampf((h.m.tick-flight.time)/.55,0.,1.)
		var pos=flight.from.lerp(DECK_POS if flight.item is int else target,t)
		pos.y-=sin(PI*t)*140
		var w=110.-70*t
		if flight.item is int:h.full_card(flight.item,Rect2(pos-Vector2(w/2,w*.667),Vector2(w,w*1.333)),true,1.,true)
		else:emblem(h,flight.item,pos,w)
		if t>=1.:flight={}

# The rail and the inventory use the same order and the same hit indices.
func item_strip(h,v,r,modal):
	var items=F.inventory(r).values()
	var limit=15 if showing_map else 21
	var slots=clampi(items.size(),1,limit)
	var end=22+slots*SLOT
	var y=116 if showing_map else TOP+26
	var target=Vector2(591,33)
	var flying_id=str(flight.get("item",""))
	if not showing_map:
		h.draw_rect(Rect2(0,TOP,end,52),Color("081929ed"))
		h.wash(Rect2(end,TOP,46,52),Color("081929ed"),Color("08192900"),false)
		h.draw_line(Vector2(0,TOP+52),Vector2(end,TOP+52),Color(K.BRASS,.58),1.)
		h.jewel(Vector2(end,TOP+52),3,K.GOLD)
	var size=50 if showing_map else 43
	var hover=-1
	for i in slots:
		var box=Rect2(22+i*SLOT,y-26,SLOT,52)
		var key="effects"+(":"+str(i) if i else "")
		var over=hit(h,key,box)
		var hot=not modal and v.prompt=="" and (h.keyboard_id=="cup:"+key or (over and not h.m.handheld))
		var p=box.get_center()
		if hot:glow(h,p,38,K.TEAL)
		if not items:
			Icons.loot(h,12,p,40)
			continue
		if items[i].id==flying_id or (i==slots-1 and items.size()>slots):target=p
		if i==slots-1 and items.size()>slots:
			center(h,"+"+str(items.size()-i),p,SLOT,22,K.TEAL if hot else K.GOLD)
			continue
		if hot and not (v.page=="effects" and v.at==i):hover=i
		Icons.holding(h,items[i],p,size+4*int(hot))
	if hover>=0:v.report.detail(h,r,0,items[hover],Rect2(22+hover*SLOT,y-26,SLOT,52),16)
	return target

func show(h,v,r):
	pack_hover=-1
	showing_map=false
	if v.page not in ["fire","plan","visitor"] and not hearth.actors.is_empty():hearth.clear()
	if v.page!="store" and shop_scene.view:shop_scene.release()
	if peeking:
		map(h,v,r)
		draw_map_name(h,r)
		header(h,v,r,false)
		return
	if v.page=="" and r.get("dark",{}):
		v.shadow.chest(h,v,r)
		header(h,v,r,false)
		return
	if loot_scene.view and (v.page!="" or r.phase not in ["boon","reward"]):loot_scene.release()
	if h.m.profile.reduced_motion: skip()
	if v.page=="spring":v.shadow.spring(h,v,r)
	elif v.page=="event":v.bargain(h,r)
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
		draw_map_name(h,r)
	# Preserve modal hit regions when the shared status bar is painted last.
	var modal=selected>=0 and v.page=="store"
	var controls=h.buttons.duplicate() if modal else null
	header(h,v,r,modal)
	if modal:
		h.buttons.assign(controls)
		h.draw_rect(Rect2(0,0,1600,TOP+52),Color("02091573"))

# The viewport follows the current decision. Scrolling never changes the route.
var map_area=Rect2(0,168,1106,608)
const STEP=310.
const Chart=preload("res://src/ui/festival_chart.gd")
var map_key=[]
var map_scroll=0.
var map_goal=0.
var map_time=0.
var map_min=0.
var map_max=0.
var showing_map=false
var tapped=""
var tapped_at=-1.
var marked=""
var marked_at=-1.
var pending_stop=""
var destination=Vector2.INF
var challenge_at=-100.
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

func draw_map_name(h,r):
	var box=shown_name_box(h)
	if not box.has_area():return
	var label=map_names[box]
	if label=="禁制挑战":
		preview.hazard_detail(h,r)
		return
	var width=maxf(80.,h.bold.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+30.)
	var pos=Vector2(box.get_center().x-width*.5,box.position.y-46.)
	if pos.y<map_area.position.y:
		pos=Vector2(box.end.x+10,box.get_center().y-18)
	pos.x=clampf(pos.x,8,map_area.end.x-width-8)
	K.badge(h,Rect2(pos,Vector2(width,36)),label,K.GOLD,21)

func advance_stop(h):
	if h.m.tick-marked_at<.32:return
	var id=pending_stop
	pending_stop=""
	marked=""
	if not showing_map or h.section!="setup":return
	# Confirming a trial clears the modal's buttons. At low frame rates
	# the next update can arrive before the map's buttons are drawn again.
	if id=="cup:trial":
		h.festival_view.activate(h,"fight:2")
	elif h.buttons.has(id):h.activate(id)

func mark_stop(h,id):
	if h.m.profile.reduced_motion:return false
	marked=id
	marked_at=h.m.tick
	pending_stop=id
	return true

func tap_node(h,id):
	var r=h.m.profile.saga.run
	var again=id==tapped and h.m.tick-tapped_at<=.4
	tapped=""
	if id.begins_with("cup:branch:") and mark_stop(h,id):return
	if id.begins_with("cup:route:") or id.begins_with("cup:node:"):
		var target="cup:resume" if r.phase=="battle" else "cup:fight:"+str(r.choice)
		if again and h.buttons.has(target) and int(id.get_slice(":",2))==r.choice:
			h.activate(target)
			return
		tapped=id
		tapped_at=h.m.tick
		if id.begins_with("cup:node:"):return
	h.activate(id)

func locate():
	map_goal=0.
	map_scroll=0.

func glide(h):
	var now=h.rules.elapsed
	var dt=maxf(0.,now-map_time)
	map_time=now
	map_goal=clampf(map_goal,map_min,map_max)
	if h.m.profile.reduced_motion or absf(map_goal-map_scroll)<.25:
		map_scroll=map_goal
	else:
		map_scroll=lerpf(map_scroll,map_goal,1.-exp(-dt*13.))

func map_input(h,e):
	if not showing_map or not h.buttons.has("cup:progress"):return false
	if pending_stop!="":return true
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):return false
	if h.setup_drag.get("lane")=="map":
		var drag=h.setup_drag
		var delta=e.position-drag.start
		if delta.length()>12:
			drag.moved=true
			tapped=""
		if drag.moved:
			var dt=h.rules.elapsed-drag.time
			map_scroll=clampf(drag.scroll+delta.y,map_min,map_max)
			map_goal=map_scroll
			if dt>0. and e is InputEventMouseMotion:
				drag.speed=lerpf(drag.speed,(map_scroll-drag.last)/dt,1.-exp(-dt*24.))
				drag.last=map_scroll
				drag.time=h.rules.elapsed
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			h.setup_drag={}
			if drag.moved and not e.canceled and not h.m.profile.reduced_motion and h.rules.elapsed-drag.time<.08:
				map_goal=clampf(map_scroll+clampf(drag.speed/13.,-172.,172.),map_min,map_max)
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
		map_goal=clampf(map_goal+(amount if e.button_index==MOUSE_BUTTON_WHEEL_UP else -amount),map_min,map_max)
		return true
	if e.button_index==MOUSE_BUTTON_LEFT:
		var id=h.button_at(e.position)
		var touch=h.m.touch
		var can_hold=touch.active>=0 and box.has_area() and id!="cup:locate"
		map_goal=map_scroll
		h.setup_drag={"lane":"map","time":h.rules.elapsed,"last":map_scroll,"speed":0.,"start":e.position,"scroll":map_scroll,"id":id,"moved":false,
			"box":box,"hold_at":touch.started_ms+touch.HOLD_MS if can_hold else INF}
		return true
	return false

# All rows keep their original columns, including the paths we passed by.
func road_rows(h,r):
	var map=r.atlas
	var key=[r.seed,r.length,map.path.size(),r.phase]
	if key!=map_key:
		map_key=key
		locate()
	var focus=map.path.size()-int(r.phase in ["battle","reward"])
	var base=map_area.end.y-222.+(focus-1)*STEP*.5
	map_min=map_area.end.y-222.-base
	map_max=STEP*(r.length-1)+map_area.position.y+128.-base
	glide(h)
	map_scroll=clampf(map_scroll,map_min,map_max)
	base+=roundf(map_scroll)
	var rows=[[Vector2(Chart.AXIS,base+STEP*.5)]]
	for i in r.length:
		var y=base-i*STEP
		if i>0:rows.append(Chart.spots(r.seed,2*i-1,map.stops[i-1].size(),y+STEP*.5))
		rows.append(Chart.spots(r.seed,2*i,S.Map.fights(r.length,i),y))
	if peeking:
		for row in rows:
			for j in row.size():row[j].x+=map_area.position.x
	return rows

func roads(h,r,rows):
	var map=r.atlas
	for y in map.links.size():
		var a=rows[y]
		var b=rows[y+1]
		if a[0].y<map_area.position.y-20 or b[0].y>map_area.end.y+20:continue
		for j in a.size():
			if not S.Map.visible(map,y,j):continue
			for k in map.links[y][j]:
				var ink=Chart.FAINT
				if y<map.path.size() and j==map.path[y]:
					if y+1<map.path.size():
						if k==map.path[y+1]:ink=Chart.PASSED
					elif r.phase not in ["reward","battle"]:
						if pending_stop=="" or y%2==0 or pending_stop==stop_key(map.stops[y/2][k]):
							ink=Chart.ACTIVE
				Chart.trail(h,a[j],b[k],ink)

func route_marker(h,r,p,y,j,reachable,taken):
	var i=y/2
	var final=i==r.length-1
	var passed=taken and i<r.stage
	var live=taken and not passed
	var size=53
	if not (reachable or taken):
		label_node(h,p,64,"决赛" if final else "战斗")
		Icons.emblem(h,Icons.UNKNOWN,p,53,false,false,true)
	else:
		var realm=r.visited[i] if passed else r.route[j].realm
		var chosen=live or (reachable and j==r.choice)
		if chosen and map_area.has_point(p):destination=p
		var key=""
		if not peeking and (live or reachable):
			key=("cup:node:" if live or S.Map.next(r.atlas).size()==1 else "cup:route:")+str(j)
		var hot=label_node(h,p,106 if chosen else 86,G.THEMES[realm],key)
		if chosen or hot:glow(h,p,118,K.TEAL if hot else K.GOLD)
		size=101 if chosen else 81
		Icons.emblem(h,realm,p,size,chosen,passed)
	if final:Icons.crown(h,p,size,not (reachable or taken))

static func stop_key(id):
	return "cup:trial" if id=="trial" else "cup:branch:"+id

func stop_marker(h,r,p,y,j,available,taken):
	var id=r.atlas.stops[y/2-1][j]
	var live=taken and r.trial and y==2*r.stage
	if live and map_area.has_point(p):destination=p
	var lit=available or live
	var label=S.TRIAL[r.length].get(y/2,"试炼") if id=="trial" else S.NAMES[id]
	var key=stop_key(id) if available and not peeking else ""
	var hot=label_node(h,p,90 if lit else 64,label,key)
	var focus=hot or (available and pending_stop==key) or live
	if lit and (pending_stop=="" or focus):glow(h,p,95,K.TEAL if not focus else K.GOLD)
	Icons.emblem(h,NODE[id],p,84 if lit else 61,focus and lit,taken and not live,not lit and not taken)
	if available and marked==key:Chart.arrival(h,p,42,h.m.tick-marked_at)

func direction(h,p):
	var sign_y=-1 if p.y<map_area.position.y else 1
	if map_area.has_point(p):return
	# Keep the return arrow in the margin so it never masks a route icon.
	var pos=Vector2(map_area.position.x+(62 if p.x<map_area.get_center().x else 1044),map_area.get_center().y+sign_y*(map_area.size.y*.5-45))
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
	destination=Vector2.INF
	map_names.clear()
	var pending=r.phase=="reward"
	var waiting=r.phase=="camp" and r.branch==""
	var live=r.phase=="battle"
	var node={} if peeking else (r.matchup if pending or live else r.route[r.choice])
	var contract=r.phase=="camp" and r.branch in ["event","contract"] and not r.event
	map_area.position.x=247 if peeking else 0
	var station = R.Camp.here(r,"camp") or R.Camp.here(r,"market")
	map_area.size.y=608 if (contract or station) and not peeking else 732
	backdrop(h,r.host if peeking else (r.visited.back() if waiting else node.realm))
	var rows=road_rows(h,r)
	var challenged=r.get("challenge",false) and not r.trial and not pending and not waiting
	Chart.paper(h,map_area,challenged,h.m.tick-challenge_at,rows[0][0].y)
	roads(h,r,rows)
	var path=r.atlas.path
	var options=[] if pending or live or r.phase=="gift" else S.Map.next(r.atlas)
	for y in range(1,rows.size()):
		if rows[y][0].y<85 or rows[y][0].y>map_area.end.y+80:continue
		for j in rows[y].size():
			if not S.Map.visible(r.atlas,y,j):continue
			var taken=y<path.size() and path[y]==j
			var reachable=y==path.size() and j in options
			if y%2:route_marker(h,r,rows[y][j],y,j,reachable,taken)
			else:stop_marker(h,r,rows[y][j],y,j,reachable,taken)
	var here=rows[path.size()-1][path.back()]
	Icons.portrait(h,r.race,rows[0][0],31)
	if path.size()>1:Icons.portrait(h,r.race,here-Vector2(41,29),22.)
	var edge=Color("0b1b2d")
	h.draw_rect(Rect2(0,TOP,1600 if peeking else 1107,168-TOP),edge)
	if map_area.end.y<900:h.draw_rect(Rect2(0,776,1107,124),edge)
	h.wash(Rect2(map_area.position.x,168,1107,16),Color(edge,.42),Color(edge,0.),true)
	h.wash(Rect2(map_area.position.x,map_area.end.y-16,1107,16),Color(edge,0.),Color(edge,.42),true)
	var height=map_area.size.y
	var thumb=height*height/(height+map_max-map_min)
	var y=map_area.position.y+inverse_lerp(map_max,map_min,map_scroll)*(height-thumb)
	h.draw_rect(Rect2(map_area.position.x+1090,map_area.position.y,5,height),K.NAVY)
	h.draw_rect(Rect2(map_area.position.x+1090,y,5,thumb),K.BRASS)
	direction(h,here)
	if peeking:return
	var current=r.stage-int(pending and not r.trial)
	var title="第 %d 战   ·   %s"%[current+1,S.PLAN[r.length][current][0]]
	if waiting:title="下一站"
	elif r.trial:title=S.TRIAL[r.length].get(r.stage,"试炼")
	map_title=title
	var selectable=not waiting and not pending and not live and r.get("rules",1)>=3
	if selectable or challenged:map_names[preview.hazard(h,r,selectable)]="禁制挑战"
	if waiting:
		K.panel(h,Rect2(1118,175,445,597))
		var realm=r.visited.back()
		var banner=Rect2(1132,190,417,205)
		h.draw_texture_rect_region(WORLD,banner,preview.scenery(realm,banner.size))
		h.wash(banner.grow_individual(0,-116,0,0),Color("0b1c2c00"),Color("0b1c2c"),true)
		if r.fights:preview.victory(h,r,206)
		return
	K.panel(h,Rect2(1118,124,445,730))
	if pending:
		preview.victory(h,r)
		var chest=Vector2(1340,652)
		glow(h,chest,150,K.GOLD,1.3)
		Chest.draw(h,chest,170,false,-1.,K.GOLD)
		hit(h,"chest",Rect2(1150,552,380,262))
		K.primary(h,Rect2(1150,758,380,56),"开启宝箱",h.buttons["cup:chest"].has_point(h.mouse),h.pressing("cup:chest"),22)
		return
	preview.show(h,r,node,challenged)
	if station:
		var camp = r.branch=="camp"
		v.button(h,"fire" if camp else "store","返回营地" if camp else "返回商店",422,808,265)
	if contract:v.button(h,"event_tab","查看契约",436,808,236)
	var needs_plan=r.phase=="camp" and r.activity=="prepare" and r.prepared<0
	if needs_plan:v.button(h,"plan","重新指定起手",1150,758,380,true)
	elif live:v.button(h,"resume","继续本战",1150,758,380,true)
	else:v.button(h,"fight:"+str(r.choice),"进入战斗",1150,758,380,true)

static func group(r,i):
	var items=r.offers[i].duplicate() if r.phase=="reward" else [r.offers[i]]
	if r.phase=="reward" and S.bonus(r)=="pair":
		items.append(R.bonuses(r,"pair")[i])
	return items

static func schedule(r):
	var seq=[]
	var clock=Chest.RELEASE if r.phase=="reward" else (Chest.REBOUND if r.phase=="boon" else .15)
	for i in 3:
		var items=group(r,i)
		for j in items.size():
			var item=items[j]
			var quality=rank(item)
			if quality>=3:clock+=.045
			seq.append([i,j,item,quality,clock])
			clock+=[.074,.083,.10,.126,.15][quality]
	return seq

func chime(h,quality,index):
	reveal_log.append([index,quality,h.m.tick])
	if quality<2:
		h.m.sound.fx("clasp" if quality==0 else "card",-8.,1.+quality*.16)
	else:
		h.m.sound.fx("reveal",[-9.,-9.,-6.,-2.,1.][quality],[1.,1.,1.35,1.08,.88][quality])
		if quality==4:h.m.sound.fx("magic",-7.,1.16)

static func chest_tint(seq):
	var best=0
	for entry in seq:best=maxi(best,entry[3])
	return Color(D.TINT[best]) if best>0 else K.GOLD

func rewards(h,v,r):
	var gift=r.phase=="gift"
	var cards=r.phase=="reward"
	var t=h.m.tick-opened_at
	var seq=schedule(r)
	var reduced=h.m.profile.reduced_motion
	if reduced:t=100.
	var opening=t<seq.back()[4]+Chest.FLIGHT
	var origin=Vector2(800,714 if r.phase=="boon" else 732)
	var title="选择你的奖励" if cards or "edition" in r.offers else "选择你的宝物"
	center(h,title,Vector2(800,145),930,32,K.GOLD)
	if r.phase=="boon":
		Chest.rebound(h,t,chest_tint(seq))
	elif cards and opening:
		var settle=smoothstep(Chest.RELEASE,Chest.RELEASE+.52,t)
		Chest.draw(h,origin+Vector2(0,20*settle),lerpf(234.,160.,settle),false,t,chest_tint(seq))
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
		var w=minf(216.,456./items.size()) if cards else 222.
		var gap=minf(224.,470./items.size()) if cards else 205.
		var offset=j-(items.size()-1)*.5
		var dest=midpoint+Vector2(gap*offset,absf(offset)*24)
		var focus=false
		if not opening and v.prompt=="":
			# Keep hit boxes anchored while the hovered card lifts.
			var id=("pack_card:" if cards else "peek:")+"%d:%d"%[i,j]
			var hot=hit(h,id,Rect2(dest-Vector2(gap*.5,w*.67),Vector2(gap,w*1.34)))
			if cards:
				focus=h.keyboard_id=="cup:"+id if h.keyboard_id!="" else hot and (not h.m.handheld or h.m.touch.active>=0)
				if focus:
					pack_hover=index
					if not reduced and not item is int:dest.y-=14
					glow(h,dest,w*.85,Color(D.TINT[q]),1.25)
		if not cards and selected==i:glow(h,dest,175,Color(D.TINT[q]),1.2)
		var u=clampf(age/Chest.FLIGHT,0.,1.)
		var p=origin.lerp(dest,1.-pow(1.-u,3))-Vector2(0,sin(PI*u)*81)
		var size=w*(.56+.44*u+.12*sin(u*PI))
		Chest.arrival(h,p,size*.69,q,age)
		if item is int or item=="edition":
			loot_scene.rise(h,index,p,size,offset,u,focus if cards else not opening and p.distance_to(h.mouse)<gap*.46)
		elif item in Gilt.IDS:
			showcase(h,item,p,size*(1.12 if gift else 1.05),focus if cards else not opening and dest.distance_to(h.mouse)<120,1.-clampf(age/.75,0.,1.))
		else:emblem(h,item,p,size*.91)
	if not gift:loot_scene.render(h)
	if cue>=0:chime(h,seq[cue][3],cue)
	if opening:
		return
	if cards:
		packs(h,v,r,seq)
		return
	var tip={} if v.prompt=="" else null
	for i in 3:
		var x=292+508*i
		var panel=Rect2(x-236,505,472,218)
		var hot=hit(h,"pack:"+str(i),panel)
		var item=group(r,i)[0]
		var label=name_of(item,r)
		var text=description(item,r)
		var accent=K.TEAL if selected==i else (K.GOLD if hot else K.BRASS)
		K.panel(h,panel,accent)
		center(h,label,Vector2(x,543),415,26,accent if selected==i else K.GOLD)
		var grade=rank(item)
		center(h,RARITY[grade]+("   ·   "+category(item) if item in F.SIGNS else ""),Vector2(x,583),391,19,Color(D.TINT[grade]))
		h.rules.effect(h,text,Rect2(x-210,605,420,98),21,null,tip)
	h.rules.effect_note(h,tip)
	if gift and r.get("rules",1)>=3 and not r.forbidden and R.Path.level(h.m.profile.saga,r.race)>=2:
		v.button(h,"forbidden","禁忌传承",663,808,274)
	if selected>=0:v.button(h,"take:"+str(selected),"领取",179+508*selected,756,226,true)

func packs(h,v,r,seq):
	for i in 3:
		v.button(h,"take:"+str(i),"领取",166+508*i,534,252,false,pack_hover>=0 and seq[pack_hover][0]==i)
	v.button(h,"take:3","跳过    "+Icons.MONEY+"+2",1286,710,247)
	if pack_hover<0:
		Chest.draw(h,Vector2(800,752),160.,false,100.,chest_tint(seq))
		return
	var item=seq[pack_hover][2]
	var grade=seq[pack_hover][3]
	K.panel(h,Rect2(350,619,900,231))
	center(h,name_of(item,r),Vector2(800,661),808,28,K.GOLD)
	center(h,RARITY[grade],Vector2(800,701),808,20,Color(D.TINT[grade]))
	if item is String:
		h.rules.draw(h,h.rules.effect_text(description(item,r)),Rect2(390,716,820,112),23,false,true)
	else:
		var text=D.full_rule(item)
		h.rules.draw(h,text if text else "无额外效果",Rect2(390,716,820,112),23,false,true)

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
			glow(h,p,153,rarity_color(stock[i]) if stock[i] is int or stock[i] in Gilt.IDS else K.GOLD)
		h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2(133,38),Vector2(265,166)),false,Color("0c0305df"))
	shop_scene.shelf(h,{"length":3 if cart else 5,"market":stock},hover)
	for i in columns*2:
		var pos=Exhibition.position(i,columns)+Vector2(0,6)
		var item=stock[i]
		if item==null:
			Icons.sold(h,pos+Vector2(37 if i==0 else 0,126))
			continue
		var hot=i==hover
		if not item is int:
			var art_pos=pos-Vector2(0,14 if hot else 6)
			var size=195 if hot else 182
			if item=="forge":Icons.glyph(h,Icons.IDS.forge,art_pos,size)
			elif selected<0 and item in Gilt.IDS:showcase(h,item,art_pos,182,hot)
			else:emblem(h,"salve" if item=="flask" else item,art_pos,size)
		var name=F.edition(item) if item is int and not cart and i in [2,5] else name_of(item,r)
		Icons.price_tag(h,pos+Vector2(0,128),name,R.price(r,start+i),hot,r.coins>=R.price(r,start+i),h.pressing("cup:stock:"+str(i)))
	v.button(h,"back","返回地图",1277,798,265,true)
	if r.branch=="market":v.button(h,"shelf","珍宝商会" if cart else "补给货架",958,798,262)
	plate(h,"补给货架" if cart else "珍宝商会",Vector2(193,142),224)
	if not cart and r.get("bargain",{}) and selected<0:
		var o=r.bargain
		var pos=Vector2(228,685)
		K.panel(h,Rect2(18,621,422,161),Color("bb739d"))
		if o.id in ["rare","heir"]:
			h.full_card(o.arg,Rect2(49,635,81,108),false,1.,true)
		else:showcase(h,o.id,pos-Vector2(150,0),111)
		center(h,o.label,Vector2(279,648),277,21,K.SUCCESS)
		h.rules.effect(h,F.CURSES[o.cost].get_slice(" · ",1),Rect2(143,666,270,53),17,K.DANGER)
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
		desc=D.full_rule(item)
		if not cart and selected in [2,5,3]:
			h.Enchant.stamp(h,Rect2(446,240,303,404),4 if selected==3 else 3)
			title=F.edition(item) if selected!=3 else "王庭行军令"
			desc=h.Enchant.describe(desc,{"k":item,"mod":3 if selected!=3 else 4})
	else:
		if item=="flask":emblem(h,"salve",Vector2(582,407),268)
		elif item=="forge":
			h.full_card(r.forge,Rect2(446,240,303,404),true,1.,true)
			desc="换成"+D.CARDS[r.forge].n+"。原附魔消失。"
		else:
			showcase(h,item,Vector2(582,407),270)
	v.line(h,title,789,267,434,32,K.GOLD)
	if item is int:h.rules.draw(h,desc,Rect2(789,300,423,190),20)
	elif item in F.SIGNS:h.rules.draw(h,h.rules.effect_text(desc),Rect2(789,304,423,122),20,true)
	else:v.details(h,desc,789,321,423)
	if item in F.SIGNS:v.line(h,RARITY[rank(item)]+"   ·   "+category(item),789,457,427,20,Color(D.TINT[rank(item)]))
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
	"buy":["购入","ffe890","clasp"],"remove":["永久舍弃","c8cbeb","card"]
}

func feedback(h,op,i,before,r):
	if op=="take" and i<3:
		var pack=group(before,i)
		pickup(h,pack.back(),Vector2(292+508*i,353))
		h.m.sound.fx("clasp")
		return
	if op=="take" and i==3:
		pickup(h,"supply",Vector2(1410,738))
		h.m.sound.fx("clasp")
		return
	if op=="prepare":op="armor"
	if op=="visit" and before.visitor in [0,11]:op="train"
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
		"event":
			if i==4:mark=r.trophy
			else:mark=3 if i==0 else 10
		"buy":
			var bought=before.cart[i-6] if i>=6 else before.market[i]
			if bought not in R.Camp.GOODS:pickup(h,bought,Vector2(588,413))
			title+="   "+Icons.MONEY+"−%d"%R.price(before,i)
			mark=15
		"remove":
			card=before.cards[i].k
			inscription=before.cards[i].mod
		"supply":mark=15 if i else 8
	if op!="train":h.m.sound.fx(row[2],-2.)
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
	if a.op=="train":
		if h.Enchant.imprint(h,a,h.m.tick-a.at,DECK_POS,reduced):pulse={}
		return
	var small=a.op in ["buy","remove"]
	var t=(h.m.tick-a.at)/(.62 if small else 1.17)
	if t<0.:return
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
				elif a.op=="forge":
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
