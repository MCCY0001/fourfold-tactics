extends "res://tests/grove.gd"
## Render both the compact preview and full-size flag posts on a live board.
func frame(dt,label):
	m._process(dt)
	await process_frame
	await RenderingServer.frame_post_draw
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/standard-"+label+".png")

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
	check(markers.posts[31].mesh==markers.flags[0] and markers.flashes.is_empty(),"occupation alone does not score")
	await frame(.27,"raised")
	for z in [31,49]:
		var post=markers.posts[z]
		var cloth=m.cam.unproject_position(post.to_global(markers.fabric(.5,.5)))
		check(post.mesh==markers.flags[0] and cloth.x>m.board_c[z].x+m.tile.x*.3 and cloth.y<m.board_c[z].y-40,"held flag projects beyond shoulder")
	var ghost=g.preview_copy()
	ghost.act("end")
	check(markers.flashes.is_empty(),"simulation cannot light real flags")
	m.wait=0.
	m.command("end")
	await frame(.07,"guarding")
	check(g.objective.points==[0,0] and markers.flashes.is_empty(),"first hold shows progress only")
	m.wait=1.
	await frame(.34,"their-turn")
	check(h.button_at(h.buttons.objective.get_center())=="objective","score remains interactive on enemy turn")
	m.wait=0.
	m.command("end")
	m.wait=0.
	m.command("end")
	await frame(.07,"scored")
	check(markers.posts.keys()==g.objective.marks and 31 not in markers.posts and 49 not in markers.posts,"standards relocated")
	check(g.objective.points==[2,0] and markers.flashes.size()==2,"both scores visible")
	check(m.feedback.banner_title(m)=="" and not markers.arriving.is_empty(),"score visible before next banner")
	await frame(.47,"fading")
	await frame(.15,"settled")
	check(markers.flashes.is_empty(),"flashes expire")
	check(not m.feedback.banner_title(m).is_empty() and markers.arriving.is_empty(),"new flags settle before banner")
	m.wait=0.
	m.command("end")
	await frame(.03,"other")
	check(markers.flashes.is_empty(),"no flash for non-owner")
	for z in g.objective.marks:g.spawn(4,0,z)
	m.sync()
	m.wait=0.
	m.command("end")
	m.wait=0.
	m.command("end")
	m.wait=0.
	m.command("end")
	await frame(.12,"win")
	check(g.winner==0 and m.wait>0 and markers.flashes.size()==2,"last point visible before result")
	m.start(413,1)
	m.feedback.settle()
	markers=m.rim.covenant.standards
	g.spawn(4,0,31).phantom=true
	g.spawn(9,0,49)
	m.sync()
	await frame(1.,"decoys")
	g.objective.finish(g)
	check(g.objective.points==[0,0] and markers.flashes.is_empty(),"phantom and building cannot score")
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
	m.profile.reduced_motion=true
	await frame(.14,"still")
	check(g.objective.points==[0,1] and markers.flashes.keys()==[31],"static signal only on scoring flag")
	g.units.erase(31)
	m.sync()
	await frame(.7,"left")
	g.objective.finish(g)
	check(31 not in markers.posts and markers.posts[49].mesh==markers.flags[2] and markers.flashes.is_empty(),"vacated flag resets")
	print("STANDARD_VIEW_OK ",checks," ERRORS ",failures)
	m.finish(int(failures>0))
