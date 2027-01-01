extends "res://tests/festival_scenes.gd"

func check(ok,message):
	if ok:return
	printerr("FAIL ",message)
	quit(1)
	assert(ok,message)

func shot(label):
	await finish_fade()
	await frame(.52)
	if "shots" in OS.get_cmdline_user_args():
		await create_timer(.32).timeout
		await frame()
		root.get_texture().get_image().save_png("res://build/map-"+label+".png")

func check_name(pos,label,tag,drag=false):
	var stage=h.festival_view.stage
	var before=m.profile.saga.duplicate(true)
	m.handheld=false
	m.dragging=true
	m.drag_position=pos
	await frame(.03)
	check(stage.map_names.get(stage.shown_name_box(h))==label,"hover "+label)
	m.drag_position=Vector2(456,117)
	await frame(.03)
	check(not stage.shown_name_box(h).has_area(),"hover ends")
	m.dragging=false
	m.handheld=true
	var down=InputEventScreenTouch.new()
	down.position=pos
	down.pressed=true
	root.push_input(down,true)
	check(h.setup_drag.get("lane")=="map" and not stage.shown_name_box(h).has_area(),"short press "+label)
	await create_timer(.5).timeout
	await shot(tag)
	check(stage.map_names.get(stage.shown_name_box(h))==label,"hold "+label)
	var up=InputEventScreenTouch.new()
	up.position=pos
	if drag:
		var move=InputEventScreenDrag.new()
		move.position=pos+Vector2(15,86)
		up.position=move.position
		root.push_input(move,true)
		await frame(.03)
		check(not stage.shown_name_box(h).has_area() and stage.map_scroll==86,"hold to drag")
	root.push_input(up,true)
	await frame(.38)
	check(not stage.shown_name_box(h).has_area() and stage.pending_stop=="" and stage.tapped=="","release hides "+label)
	check(m.profile.saga==before and h.festival_view.prompt=="" and h.festival_view.page=="" and m.screen=="menu","inspect only "+label)
	if drag:
		stage.locate()
		await frame()

func pan(origin,delta):
	var down=InputEventScreenTouch.new()
	down.position=origin
	down.pressed=true
	root.push_input(down,true)
	var move=InputEventScreenDrag.new()
	move.position=origin+delta
	root.push_input(move,true)
	var up=InputEventScreenTouch.new()
	up.position=move.position
	root.push_input(up,true)

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	m.handheld=true
	h=m.hud
	var stage=h.festival_view.stage
	await press("modes")
	await press("game4")
	await press("cup:hero:5")
	await press("cup:len:8")
	seed(3592)
	await press("cup:open")
	map_fixture(23)
	await receive(0)
	await shot("start")
	check(not h.buttons.has("cup:fire") and not h.buttons.has("cup:cart"),"no fixed shortcuts")
	var realm=h.buttons["cup:route:1"].get_center()
	check(h.button_at(realm+Vector2(0,64))=="","old realm caption cannot be clicked")
	await check_name(realm,R.G.THEMES[m.profile.saga.run.route[1].realm],"realm-name")
	await check_name(h.buttons["cup:hazard:0"].get_center(),"禁制挑战","ban-name")
	var supply=stage.map_names.find_key("补给站")
	check(supply!=null and h.button_at(supply.get_center())=="","future supply is preview only")
	await check_name(supply.get_center(),"补给站","future-name")
	check(not h.buttons.has("cup:locate") and h.buttons.has("cup:prize:blessing"),"no arrow at current stage")
	await press("cup:prize:blessing")
	await shot("tip")
	await press("cup:hazard:0")
	check(h.festival_view.prompt=="" and m.profile.saga.run.challenge,"challenge starts immediately")
	await shot("challenge")
	check(m.profile.saga.run.challenge,"challenge active")
	await press("cup:hazard:0")
	await frame()
	check(not m.profile.saga.run.challenge,"challenge can be canceled")
	for seed_id in 40:
		for count in [1,2,3,4]:
			var points=stage.Chart.spots(seed_id,4,count,500.)
			var shifted=stage.Chart.spots(seed_id,4,count,640.)
			for i in count:
				check(shifted[i]==points[i]+Vector2(0,140),"vertical pan leaves layout intact")
				check(points[i].x>130 and points[i].x<976,"inside map")
				if i>0:check(points[i].x-points[i-1].x>226,"separate choices")
	var before=m.profile.saga.duplicate(true)
	var right=h.buttons["cup:route:1"].get_center()
	pan(right,Vector2(-300,0))
	await frame()
	check(stage.map_scroll==0 and m.profile.saga==before,"horizontal gesture ignored")
	var wheel=InputEventMouseButton.new()
	wheel.position=right
	wheel.pressed=true
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	root.push_input(wheel,true)
	await frame(.03)
	check(stage.map_scroll>0 and stage.map_scroll<stage.map_goal,"wheel eases toward final")
	wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
	root.push_input(wheel,true)
	await frame(.55)
	await frame(.03)
	check(stage.map_scroll==0,"wheel back to start")
	pan(right,Vector2(-180,225))
	await frame()
	check(stage.map_scroll==225 and m.profile.saga==before,"vertical only, no tap")
	for j in 2:pan(Vector2(310,200),Vector2(0,360))
	await shot("middle")
	check(stage.map_names.find_key("营地")!=null and stage.map_names.find_key("珍宝商会")!=null,"can plan ahead")
	for box in stage.map_names:check(not box.intersects(h.buttons["cup:locate"]),"arrow clear of landmarks")
	check(not h.buttons.has("cup:branch:camp") and not h.buttons.has("cup:branch:market"),"future facilities cannot be entered")
	for j in 6:pan(Vector2(310,200),Vector2(0,490))
	await shot("top")
	check(stage.map_scroll==stage.map_max and not h.buttons.has("cup:route:0"),"no hidden hits")
	await press("cup:locate")
	await press("cup:route:1")
	await shot("chosen")
	check(m.profile.saga.run.choice==1 and stage.map_scroll==0,"choose opponent")
	check(m.profile.saga.run.atlas==before.run.atlas,"preview keeps every link and the current position")
	await press("cup:hazard:1")
	check(m.profile.saga.run.challenge,"challenge selected on second enemy")
	win(23)
	await shot("chest")
	check(m.profile.saga.run.coins==7,"challenge bonus")
	var pending=m.profile.saga.duplicate(true)
	await press("prev")
	await press("cup:resume")
	check(m.profile.saga==pending,"pending chest unchanged")
	await press("cup:chest")
	await receive(0)
	if m.profile.saga.run.phase=="boon":await receive(0)
	await shot("branch")
	check(h.buttons.has("cup:branch:supply") and not h.buttons.has("cup:branch:event"),"only connected stops")
	check(not h.buttons.has("cup:route:1") and not h.buttons.has("cup:hazard:0"),"next match is hidden")
	var event=stage.map_names.find_key("当地机遇").get_center()
	await check_name(event,"当地机遇","event-name",true)
	tap(event)
	tap(event)
	await frame(.52)
	check(m.profile.saga.run.branch=="" and stage.pending_stop=="","disconnected event cannot be entered")
	var station=h.buttons["cup:branch:supply"].get_center()
	check(h.button_at(station+Vector2(0,60))=="","old supply caption cannot be clicked")
	await check_name(station,"补给站","supply-name")
	var camp=h.buttons["cup:branch:camp"]
	check(stage.map_area.encloses(camp) and camp.position.x>station.x,"camp belongs to the fork")
	await check_name(camp.get_center(),"营地","camp-name")
	pan(Vector2(450,260),Vector2(0,80))
	await frame()
	check(h.buttons["cup:branch:camp"]==Rect2(camp.position+Vector2(0,80),camp.size),"camp pans with road")
	await press("prev")
	await press("game0")
	await press("game4")
	await shot("current")
	check(h.buttons.has("cup:resume") and not h.buttons.has("cup:trial"),"return to setup after victory")
	await press("cup:resume")
	await press("cup:branch:camp")
	await frame(.22)
	check(m.profile.saga.run.branch=="" and stage.pending_stop=="cup:branch:camp","mark before entering")
	if "shots" in OS.get_cmdline_user_args():root.get_texture().get_image().save_png("res://build/map-arrival.png")
	tap(h.buttons["cup:branch:supply"].get_center())
	await shot("camp")
	check(m.profile.saga.run.branch=="camp" and h.festival_view.page=="fire","one choice per fork")
	check(not h.buttons.has("cup:cart") and h.buttons.has("cup:heal"),"camp services only")
	await press("cup:deck")
	await press("cup:back")
	await frame()
	check(h.festival_view.page=="fire","still at camp after inspecting deck")
	await press("cup:back")
	await shot("departed")
	check(h.buttons.has("cup:fire") and not h.buttons.has("cup:store"),"same camp accessible")
	var before_camp=m.profile.saga.duplicate(true)
	await press("cup:fire")
	await press("prev")
	await frame()
	check(before_camp==m.profile.saga and h.buttons.has("cup:fire"),"camp round trip is read only")
	check(h.buttons.has("cup:fight:1") and h.buttons.has("cup:node:1") and not h.buttons.has("cup:route:0"),"locked route")
	await press("prev")
	await press("cup:resume")
	await frame()
	check(h.festival_view.page=="" and h.buttons.has("cup:fire") and not h.buttons.has("cup:branch:camp"),"resume on map with same branch")
	await press("cup:hazard:1")
	check(m.profile.saga.run.challenge,"can toggle until battle")
	await press("cup:hazard:1")
	win(22)
	await press("cup:chest")
	await receive(0)
	if m.profile.saga.run.phase=="boon":await receive(0)
	await shot("trial")
	await check_name(h.buttons["cup:branch:market"].get_center(),"珍宝商会","market-name")
	await press("cup:trial")
	await shot("confirm")
	check(stage.marked=="" and stage.pending_stop=="","trial inspection has no arrival effect")
	check(h.festival_view.prompt!="" and not h.buttons.has("cup:locate"),"trial confirmation")
	await press("cup:cancel")
	await frame()
	if "confirm_trial" in OS.get_cmdline_user_args():
		await press("cup:trial")
		await press("cup:yes")
		check(stage.pending_stop=="cup:trial","only confirmation marks trial")
		await frame(.36)
		check(m.screen=="battle" and m.profile.saga.run.trial,"confirmed trial starts after slow frame")
		print("FESTIVAL_MAP_OK trial")
		m.finish()
		return
	var r=m.profile.saga.run
	check(R.start_fight(r,2),"trial available")
	await shot("live-trial")
	check(h.buttons.has("cup:resume") and not h.buttons.has("cup:trial"),"resume trial")
	# Check each final approach.
	for length in R.LENGTHS:
		r.phase="camp"
		r.trial=false
		r.branch=""
		r.stage=length-1
		r.length=length
		r.visited=range(8)
		r.visited.erase(r.host)
		r.visited.resize(r.stage)
		r.trail.clear()
		r.atlas=R.S.Map.generate({"seed":23,"length":length},R.S.PLAN)
		while r.atlas.path.size()<2*r.stage:r.atlas.path.append(R.S.Map.next(r.atlas).front())
		R.routes(r)
		await shot("final-"+str(length))
		check(not h.buttons.has("cup:prize:crown") and not h.buttons.has("cup:prize:merit"),"no future awards")
		check(r.route.size()==1 and not h.buttons.has("cup:route:0"),"one unrevealed final opponent")
		check(not h.buttons.has("cup:cart"),"no fixed shop at final")
		for place in R.S.places(r):
			var key="cup:trial" if place=="trial" else "cup:branch:"+place
			check(h.buttons.has(key) and h.button_at(h.buttons[key].get_center())==key,"final stop "+key)
			check(h.buttons[key].position.y>stage.map_names.find_key("决赛").end.y,"branches below next battle")
	# The chosen opponent remains the only battle target after leaving camp.
	await press("cup:branch:camp")
	await press("cup:back")
	await finish_fade()
	await frame()
	check(h.buttons.has("cup:prize:crown") and not h.buttons.has("cup:prize:merit"),"final awards only crown")
	var point=h.buttons["cup:node:0"].get_center()
	tap(point)
	await frame(.16)
	check(m.screen=="menu","single tap stays on map")
	check(stage.marked=="" and stage.pending_stop=="","preview has no arrival effect")
	tap(point)
	check(m.screen=="battle","double tap starts the selected fight")
	check(m.intro.map_point.distance_to(point)<1,"transition highlights only the selected opponent")
	await frame(.16)
	if "shots" in OS.get_cmdline_user_args():root.get_texture().get_image().save_png("res://build/map-starting.png")
	print("FESTIVAL_MAP_OK vertical route")
	m.finish()
