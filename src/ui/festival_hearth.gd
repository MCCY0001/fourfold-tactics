extends RefCounted
const Run=preload("res://src/app/festival_run.gd")
const Camp=Run.Camp
const Icons=preload("res://src/ui/festival_icons.gd")
const K=Icons.K
const HeroView=preload("res://src/ui/hero_view.gd")
const Wardrobe=preload("res://data/wardrobe.gd")
const SCENE=preload("res://assets/festival/camp_dusk.png")
const SLOT=Rect2(1182,357,210,280)
const ZONES=[
	["enchant","附魔",Rect2(78,149,387,305),Vector2(302,437),4],
	["spring","净化",Rect2(1155,147,387,310),Vector2(1344,428),3],
	["heal","休息",Rect2(598,327,398,324),Vector2(796,623),0],
	["cart","营地商店",Rect2(31,489,448,357),Vector2(264,803),6],
	["plan","备战",Rect2(1091,500,462,281),Vector2(1311,751),2]]
var actors={}
var drag=-1
var motion=Vector2.ZERO
var origin=Vector2.ZERO

func clear():
	for a in actors.values():
		if is_instance_valid(a[0]):a[0].queue_free()
	actors.clear()
	drag=-1

func figure(h,race,area,yaw,kind,night=false):
	var key=[race,kind]
	if not actors.has(key):
		var world=SubViewport.new()
		world.size=Vector2i(360,360)
		world.own_world_3d=true
		world.transparent_bg=true
		h.add_child(world)
		var camera=Camera3D.new()
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		world.add_child(camera)
		var env=Environment.new()
		env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color=Color("e6deff")
		env.ambient_light_energy=.61
		camera.environment=env
		var lamp=DirectionalLight3D.new()
		lamp.rotation_degrees=Vector3(-33,-45,0)
		lamp.light_color=Color("ffdfac")
		world.add_child(lamp)
		var look=Wardrobe.expand(h.m.profile.outfits[race],race) if kind=="hero" else 0
		var u=h.m.model.actor({"k":12,"w":-1,"s":0,"race":race,"look":look})
		world.add_child(u)
		var viewer=HeroView.new()
		viewer.fit(u,area)
		viewer.angle=yaw
		viewer.apply(camera,u)
		actors[key]=[world,u,lamp]
	var a=actors[key]
	var t=0. if h.m.profile.reduced_motion else h.m.tick
	a[2].light_energy=.3 if night else 1.2+sin(t*5)*.15
	if a[1].has_meta("sculpt"):a[1].get_meta("sculpt").idle(t*1.6,not h.m.profile.reduced_motion)
	var p=area.get_center()+Vector2(0,area.size.y*.38)
	h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2(119,29),Vector2(238,58)),false,Color("080517bf"))
	h.draw_texture_rect(a[0].get_texture(),area,false)

func fire(h,stage,t,night):
	var p=Vector2(799,492)
	stage.glow(h,p,210 if not night else 95,Color("ff7512"),1.2)
	for j in (8 if night else 29):
		var f=fposmod(j*.613+t*.64,1.)
		var pt=p+Vector2(sin(j*7.+t*.8)*93,-f*(55 if night else 189))
		h.draw_rect(Rect2(pt,Vector2.ONE*(2+4*(1-f))),Color(K.GOLD,1-f))
	if night:return
	# Use whole pixel cells so the fire matches the landscape's pixel scale.
	# A broad ember bed feeds several independent, curling tongues.
	var ink=["f0400e","ff740b","ffb516","ffed46","ffffc4"]
	var flow=t*4.
	for row in range(-4,28):
		var y=row/26.
		var side=sin(y*5.+flow*.66)*y*.23
		var sway=sin(y*11.-flow)*.078
		var start=-16
		var color=-1
		for col in range(-16,18):
			var x=col/15.
			var shift=x+side+sway
			var wave=sin(shift*9.+flow*.8)+.67*sin(x*17.-y*9.+flow)
			var heat=1.02-y-absf(shift)*.85+.145*wave
			heat-=maxf(0.,-y-.035)*7.
			heat-=maxf(0.,absf(x)-.65)*1.8
			var tone=-1 if col==17 or heat<.13 else mini(4,int((heat-.13)*5.7))
			if tone==color:continue
			if color>=0:
				h.draw_rect(Rect2(799+start*7,496-row*7,(col-start)*7,7),Color(Color(ink[color]),.73 if color==0 else .96))
			color=tone
			start=col
	stage.glow(h,Vector2(795,475),113,Color("ffb223"),.53)


func show(h,v,r):
	var stage=v.stage
	var t=0. if h.m.profile.reduced_motion else h.m.tick
	var night=r.activity!=""
	h.draw_texture_rect(SCENE,K.SHEET,false)
	if night:
		var amount=1. if stage.pulse.is_empty() or h.m.profile.reduced_motion else smoothstep(.0,.85,t-stage.pulse.at)
		if not stage.pulse.get("rested",false):amount=1.
		h.draw_rect(K.SHEET,Color(Color("051539"),.56*amount))
	fire(h,stage,t,night)
	figure(h,r.race,Rect2(464,332,233,233),1.64,"hero",night)
	var reselect=r.activity=="prepare" and r.prepared<0
	var texts=["选一张牌，三选一烙印","查看祝福与诅咒" if not r.curses else "移除一项诅咒","生命已满" if r.hp==r.cap else "生命  %d → %d"%[r.hp,r.hp+Camp.rest_amount(r)],"购入道具与重铸","护甲 +5  ·  指定一张起手"]
	for j in ZONES.size():
		var entry=ZONES[j]
		var id=entry[0]
		var free=id=="cart" or id=="spring"
		var live=free or not night or (id=="plan" and reselect)
		var enabled=live and (id!="heal" or r.hp<r.cap)
		var hot=stage.hit(h,id,entry[2]) if live else false
		var pos=entry[3]
		var tint=Icons.INKS[entry[4]]
		if not night or free and hot:stage.glow(h,entry[2].get_center(),138,tint,.16+.26*int(hot))
		var box=Rect2(pos-Vector2(80,25),Vector2(160,50))
		K.plaque(h,box,hot and enabled,h.pressing("cup:"+id),tint,not enabled)
		if id=="cart":Icons.stall(h,pos-Vector2(52,0),33,r.branch=="market")
		else:Icons.glyph(h,entry[4],pos-Vector2(46,0),38)
		stage.center(h,"重选" if id=="plan" and reselect else ("珍宝商会" if id=="cart" and r.branch=="market" else entry[1]),pos+Vector2(18,0),108,21,tint if enabled else K.QUIET)
		if hot and (not night or free or reselect):
			stage.plate(h,texts[j] if not night or id=="cart" else ("重选起手" if reselect and id=="plan" else "查看祝福与诅咒"),pos-Vector2(0,63),290,true)
	if r.visitor>=0 and not r.visited_guest:
		figure(h,Camp.GUESTS[r.visitor],Rect2(936,341,195,195),-.75,"guest",night)
		stage.hit(h,"visitor",Rect2(944,329,190,247))
		stage.plate(h,Camp.VENDORS[r.visitor],Vector2(1041,552),175,true)
	var node=r.route[r.choice]
	stage.plate(h,Run.G.THEMES[node.realm]+"    ·    "+h.H.ALL[node.rival].name,Vector2(801,772),340)
	v.button(h,"back","查看路线",435,808,213)
	v.button(h,"depart","继续旅程",673,807,256,night and not reselect,false,not reselect)
	if r.stargaze:
		stage.plate(h,"预见   "+"  →  ".join(r.stargaze.map(func(n):return Run.G.THEMES[n.realm]+" · "+h.H.ALL[n.rival].name)),Vector2(796,146),667)

func draft(h,v,r,c):
	var stage=v.stage
	var next=r.route[r.choice]
	stage.center(h,"战术沙盘",Vector2(1313,242),423,28,K.GOLD)
	Icons.emblem(h,next.realm,Vector2(1205,304),84)
	figure(h,next.rival,Rect2(1352,232,126,126),-.27,"rival")
	stage.center(h,Run.G.THEMES[next.realm]+" · "+h.H.ALL[next.rival].name,Vector2(1307,366),393,20)
	var target=SLOT
	target.position.y+=25
	K.edge(h,target.grow(5),K.TEAL,18,3.)
	if not c.bench:
		h.full_card(c.k,target,true,1.,true)
		h.Enchant.face_tag(h,target,c)
	else:stage.center(h,"仅可选择出战牌",target.get_center(),218,21,K.SUB)
	stage.center(h,"指定起手  ·  占用一个名额",Vector2(1305,707),408,20,K.SUB)
	v.button(h,"prepare","确认备战    +5 护甲" if r.activity=="" else "重新指定起手",1130,772,380,true,false,not c.bench)
	if drag>=0 and motion.distance_to(origin)>9:
		var face=Rect2(motion-Vector2(71,95),Vector2(142,190))
		h.full_card(r.cards[drag].k,face,true,1.,true)
		h.Enchant.face_tag(h,face,r.cards[drag])

func handle(v,h,e):
	if v.page!="plan" or v.prompt!="" or v.exhibit.item!="":drag=-1;return false
	if drag>=0 and (e is InputEventMouseMotion or e is InputEventScreenDrag):
		motion=e.position
		return true
	if not (e is InputEventMouseButton or e is InputEventScreenTouch):return false
	if e is InputEventScreenTouch and e.index!=0:return false
	if e is InputEventMouseButton and e.button_index!=MOUSE_BUTTON_LEFT:return false
	if e.pressed:
		var id=h.button_at(e.position)
		if not id.begins_with("cup:card:"):return false
		drag=int(id.get_slice(":",2))
		origin=e.position
		motion=origin
		return true
	if drag<0:return false
	if origin.distance_to(e.position)<16 or SLOT.grow(30).has_point(e.position):v.at=drag
	drag=-1
	return true
