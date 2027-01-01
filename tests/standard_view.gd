extends "res://tests/grove.gd"
## Render both the compact preview and full-size flag posts on a live board.
func frame(dt,label):
	m._process(dt)
	await process_frame
	await RenderingServer.frame_post_draw
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/standard-"+label+".png")


func depth_and_banner():
	m.profile.hero=5
	m.deck=m.DB.ROUTES[5][0]
	m.start(412,1)
	m.feedback.settle()
	await frame(3.,"depth-start")
	var fx=m.status_fx
	var hero=g.heroes[0]
	g.units.erase(hero.z)
	hero.z=49
	g.units[49]=hero
	var body=m.bodies[hero.id]
	body.position=m.point(49)
	var pivot=body.get_child(0)
	hero.shadow=40
	hero.shade_end=g.turn+2
	m.sync()
	await frame(.35,"echo-behind")
	var echo=body.get_node("FoxEcho")
	check(echo.visible and echo.top_level and is_equal_approx(echo.global_position.z,m.point(40).z-.19),"depth-tested echo on previous square")
	var rear=g.spawn(4,0,40)
	rear.armor=3
	rear.ap=2
	var neighbour=g.spawn(4,0,50)
	m.sync()
	m.wait=0.
	await frame(.1,"crowd")
	check(not echo.visible,"occupied echo hidden")
	var post=m.rim.covenant.standards.posts[49]
	var original=post.material_override
	for level in [.76,1.,1.55]:
		m.zoom=level
		m.zoom_goal=level
		m.pan_offset=Vector3(-.66,0.,.12)
		await frame(.02,"crowd-"+str(level))
		var layout=m.hud.badge_layout(rear,m.board_c[40])
		check(fx.badge_hidden(rear.id,layout.center) and fx.badge_hidden(rear.id,layout.dots),"rear armour and AP behind the head")
		check(not fx.badge_hidden(rear.id,layout.right),"unobstructed health remains visible")
		m.select_unit(40)
		await frame(.02,"inspect-"+str(level))
		check(pivot.get_meta("blocking_view",false) and post.material_override==fx.foreground,"foreground figure and flag fade together")
		check(not m.bodies[neighbour.id].get_child(0).get_meta("blocking_view",false),"side neighbour remains solid")
		check(not fx.badge_hidden(rear.id,layout.center) and not fx.badge_hidden(rear.id,layout.dots),"selection restores rear badges")
		m.clear_focus()
		await frame(.02,"unfocus-"+str(level))
		check(not pivot.get_meta("blocking_view",false) and post.material_override==original and fx.badge_hidden(rear.id,layout.dots),"cancel restores the original depth order")
	m.hud.pin_preview({"z":40,"id":rear.id,"k":rear.k})
	await frame(.02,"pinned-rear")
	check(pivot.get_meta("blocking_view",false),"pinned rear inspection")
	m.hud.dismiss_preview()
	hero.shade_end=-1
	m.feedback.start_turn(m,g.players[0].hand.size())
	await frame(.6,"panned-ribbon")
	var center=m.feedback.banner_center(m.hud)
	check(center.distance_to(m.board_c[40])>40. and center==m.hud.size*.5,"ribbon remains centred in the viewport when panned and zoomed")
	check(not pivot.get_meta("blocking_view",false),"unpin restores material")


func run():
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet=true
	m.profile.volatile_mode=true
	m.profile.reduced_motion=false
	m.handheld=true
	g=m.g
	var h=m.hud
	m.strategy=m.Campaign.DUEL
	h.go("setup")
	for j in 3:
		m.layout=j
		await frame(0.,"layout-"+str(j))
		var model=h.board_model
		check(model.dimensions==g.SIZES[j] and model.posts.is_empty(),"matching duel grid")
		var far=model.rim(4.,0.)
		var rear=far[1]-far[0]
		var front=far[4]-far[5]
		check(far[4].y>far[1].y and front.x>rear.x,"front rail is lower and wider")
		check(model.rim(3.,-6.)[4].y-far[4].y>3.,"visible gold base")
		await frame(2.,"right-"+str(j))
		check(model.last_angle>0.,"right turn")
		await frame(4.,"left-"+str(j))
		check(model.last_angle<0.,"left turn")
		await frame(2.,"front-"+str(j))
		check(absf(model.last_angle)<.001,"one full cycle")
		check(h.buttons.get("map")==h.CampaignView.BOARD_RECT,"fixed layout hit box")
	m.profile.reduced_motion=true
	await frame(1.,"static")
	check(h.board_model.last_angle==0.,"reduced motion stays front-facing")
	m.profile.reduced_motion=false
	m.strategy=m.Campaign.FLAGS
	await frame(.25,"preview")
	check(h.board_model.posts==g.Objective.POST and h.board_model.dimensions==Vector2i(7,5),"both objectives on narrow board")
	check(not h.buttons.has("map"),"flags cannot switch layout")
	m.start(412,1)
	check(h.board_model==null,"preview released before combat")
	m.feedback.settle()
	await frame(3.,"neutral")
	var markers=m.rim.covenant.standards
	check(markers.posts.size()==2,"two standards")
	check(h.buttons.objective.get_center().x==800,"scoreboard centered")
	m.feedback.start_turn(m,0)
	await frame(.36,"own-turn")
	check(h.button_at(h.buttons.objective.get_center())=="objective","score remains interactive")
	tap(h.buttons.objective.get_center())
	await frame(.1,"rules")
	check(m.story_view.panel=="goal","score opens flag rules")
	m.system_back()
	for post in markers.posts.values():
		check(post.position.x==0. and post.position.z==0. and post.rotation==Vector3.ZERO,"pole centered in socket")
	m.battle_settings=true
	await frame(.1,"pause")
	check(h.buttons.has("menu") and h.buttons.has("resume"),"pause controls")
	tap(h.buttons.menu.get_center())
	await frame(.1,"confirm")
	check(m.confirm and h.buttons.has("leave") and h.buttons.has("stay"),"confirm return to menu")
	tap(h.buttons.stay.get_center())
	await frame(.1,"resume")
	check(not m.confirm and m.battle_settings and m.screen=="battle","stay returns to pause")
	tap(h.buttons.resume.get_center())
	await frame(.1,"resumed")
	check(not m.battle_settings,"explicitly resume")
	g.spawn(4,0,31)
	g.units.erase(g.heroes[0].z)
	g.heroes[0].z=48
	g.units[48]=g.heroes[0]
	m.bodies[g.heroes[0].id].position=m.point(48)
	m.sync()
	m.wait=0.
	m.command("walk",48,49)
	await frame(.01,"approach")
	check(g.heroes[0].z==49 and markers.posts[49].mesh==markers.flags[2],"keep flag neutral until the hero steps onto it")
	await frame(.35,"held")
	check(markers.posts[31].position==markers.posts[49].position and markers.posts[31].position.normalized()==Vector3.UP,"occupied pole pivots around center")
	check(markers.posts[31].mesh==markers.flags[0] and markers.flights.is_empty(),"occupation alone does not score")
	await frame(.27,"raised")
	for z in [31,49]:
		var post=markers.posts[z]
		var cloth=m.cam.unproject_position(post.to_global(markers.fabric(.5,.5)))
		check(post.mesh==markers.flags[0] and cloth.x>m.board_c[z].x+m.tile.x*.3 and cloth.y<m.board_c[z].y-40,"held flag projects beyond shoulder")
	var ghost=g.preview_copy()
	ghost.act("end")
	check(markers.flights.is_empty(),"simulation cannot light real flags")
	m.wait=0.
	m.command("end")
	await frame(.07,"guarding")
	check(g.objective.points==[0,0] and markers.flights.is_empty(),"first hold shows progress only")
	m.wait=1.
	await frame(.34,"their-turn")
	check(h.button_at(h.buttons.objective.get_center())=="objective","score remains interactive on enemy turn")
	m.wait=0.
	m.command("end")
	await frame(.02,"guard-actions")
	for z in [31,49]:
		var unit=g.units[z]
		var foot=m.cam.unproject_position(m.bodies[unit.id].position-Vector3(0,.02,.19))
		var layout=h.badge_layout(unit,foot)
		var progress=markers.guard_rect(layout)
		check(layout.actions.end.y<progress.position.y and progress.get_center().x==layout.dots.x,"own turn progress below action gems")
		check(progress in h.gear.occupied and progress.size.y<26.,"compact progress reserved in live layout")
	m.wait=0.
	m.command("end")
	await frame(.07,"scored")
	check(markers.posts.keys()==g.objective.marks and 31 not in markers.posts and 49 not in markers.posts,"standards relocated")
	check(g.objective.points==[2,0] and markers.flights.size()==2,"both scores visible")
	check(m.feedback.banner_title(m)=="" and not markers.arriving.is_empty(),"score visible before next banner")
	for side in 2:
		var socket=h.CampaignView.flag_socket(side)
		check(h.buttons.objective.has_point(socket) and (socket.x<800)==(side==0),"each flight reaches its own half")
		check(markers.path(markers.flights[31].origin,socket,side,1.).is_equal_approx(socket),"flight lands at flag")
	await frame(markers.FLIGHT-.09,"flying")
	check(markers.displayed_points(g.objective,0,m.tick)==0,"no points before landing")
	await frame(.06,"first-point")
	check(markers.displayed_points(g.objective,0,m.tick)==1,"first arrival")
	await frame(markers.STAGGER,"second-point")
	check(markers.displayed_points(g.objective,0,m.tick)==2 and m.feedback.banner_title(m)=="","second arrival before banner")
	await frame(markers.LANDING,"settled")
	check(markers.flights.is_empty(),"flights expire")
	check(not m.feedback.banner_title(m).is_empty() and markers.arriving.is_empty(),"new flags settle before banner")
	m.wait=0.
	m.command("end")
	await frame(.03,"other")
	check(markers.flights.is_empty(),"no flash for non-owner")
	for z in g.objective.marks:g.spawn(4,0,z)
	m.sync()
	m.wait=0.
	m.command("end")
	m.wait=0.
	m.command("end")
	m.wait=0.
	m.command("end")
	await frame(.12,"win")
	check(g.winner==0 and m.wait>0 and markers.flights.size()==2,"last point visible before result")
	check(markers.displayed_points(g.objective,0,m.tick)==2 and m.wait>=markers.remaining(m.tick)-.001,"winner waits for both flags")
	await frame(markers.FLIGHT+markers.STAGGER,"winning-point")
	check(markers.displayed_points(g.objective,0,m.tick)==4 and m.wait>0.,"winning score before results")
	m.start(413,1)
	m.feedback.settle()
	markers=m.rim.covenant.standards
	g.spawn(4,0,31).phantom=true
	g.spawn(9,0,49)
	m.sync()
	await frame(1.,"decoys")
	g.objective.finish(g)
	check(g.objective.points==[0,0] and markers.flights.is_empty(),"phantom and building cannot score")
	g.units.erase(31)
	g.units.erase(49)
	g.spawn(4,1,31)
	m.sync()
	await frame(.12,"red")
	check(markers.posts[31].mesh==markers.flags[1] and markers.posts[49].mesh==markers.flags[2],"red and neutral")
	g.side=1
	g.objective.finish(g)
	g.turn+=2
	g.objective.finish(g)
	m.sync()
	await frame(.14,"red-flight")
	check(g.objective.points==[0,1] and markers.flights.keys()==[31] and markers.displayed_points(g.objective,1,m.tick)==0,"red flag in flight")
	await frame(markers.FLIGHT,"red-point")
	check(markers.displayed_points(g.objective,1,m.tick)==1,"red flag arrival")
	g.units.erase(31)
	m.sync()
	await frame(.7,"left")
	g.objective.finish(g)
	check(31 not in markers.posts and markers.posts[49].mesh==markers.flags[2] and markers.flights.is_empty(),"vacated flag resets")
	m.profile.reduced_motion=true
	markers.score(49,1,m)
	check(markers.flights[49].land==m.tick and markers.displayed_points(g.objective,1,m.tick)==1,"reduced motion has no travel delay")
	m.profile.reduced_motion=false
	await depth_and_banner()
	print("STANDARD_VIEW_OK ",checks," ERRORS ",failures)
	m.finish(int(failures>0))
