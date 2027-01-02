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
		check(fx.badge_hidden(rear.id,layout.center,fx.Badge.ARMOR) and fx.badge_hidden(rear.id,layout.dots,fx.Badge.ACTIONS),"rear armour and AP behind the head")
		check(not fx.badge_hidden(rear.id,layout.right,fx.Badge.HEALTH),"unobstructed health remains visible")
		m.select_unit(40)
		await frame(.02,"inspect-"+str(level))
		check(pivot.get_meta("blocking_view",false) and post.material_override==fx.foreground,"foreground figure and flag fade together")
		check(not m.bodies[neighbour.id].get_child(0).get_meta("blocking_view",false),"side neighbour remains solid")
		check(not fx.badge_hidden(rear.id,layout.center,fx.Badge.ARMOR) and not fx.badge_hidden(rear.id,layout.dots,fx.Badge.ACTIONS),"selection restores rear badges")
		m.clear_focus()
		await frame(.02,"unfocus-"+str(level))
		check(not pivot.get_meta("blocking_view",false) and post.material_override==original and fx.badge_hidden(rear.id,layout.dots,fx.Badge.ACTIONS),"cancel restores the original depth order")
	# Sample a point clear of the silhouette while reversing camera direction.
	var at=m.board_c[40]+Vector2.RIGHT*300
	var slot=fx.Badge.ARMOR
	for i in 6:
		m.pan_offset.x=.28 if i%2 else -.28
		await frame(.04,"orbit-"+str(i))
		check(fx.hold_badges and fx.badge_hidden(rear.id,at,slot),"hold visibility through pan")
	await frame(.18,"settled")
	check(not fx.hold_badges and not fx.badge_hidden(rear.id,at,slot),"resample after camera settles")
	m.hud.pin_preview({"z":40,"id":rear.id,"k":rear.k})
	await frame(.02,"pinned-rear")
	check(pivot.get_meta("blocking_view",false),"pinned rear inspection")
	m.hud.dismiss_preview()
	hero.shade_end=-1
	m.feedback.start_turn(m,g.players[0].hand.size())
	await frame(.6,"panned-ribbon")
	var center=m.feedback.banner_center(m.hud)
	check(center.is_equal_approx(m.hud.size*Vector2(.5,.36)),"ribbon remains upper centre when panned and zoomed")
	check(not pivot.get_meta("blocking_view",false),"unpin restores material")


func board_paths():
	var h=m.hud
	m.profile.hero=5
	m.deck=m.DB.ROUTES[5][0]
	reset(1)
	m.handheld=true
	var hero=g.heroes[0]
	g.players[0].round=3
	hero.ap=3
	var foe=g.spawn(4,1,40)
	g.obstacles=[46]
	m.sync()
	m.select_unit(hero.z)
	for z in [38,40]:
		m.touch.position=m.board_c[z]
		await frame(.21,"path-"+str(z))
		check(h.indicator.lines and h.indicator.lines.get_surface_count()==1,"depth-tested paths")
		var landing=38 if z==38 else 39
		check(landing in h.ground_targets and h.ground_targets[landing].r>.95,"movement seal "+str(z))
		if z==40:check(40 in h.ground_targets,"approach and target")
	check(m.ground_fx.get_shader_parameter("show_walk") and 46 not in m.focus_path,"range does not authorize walking into obstacles")
	check(m.mark_pixels.get_pixel(1,5).a==0. and m.mark_pixels.get_pixel(2,4).b>.95,"only legal destinations get blue fill")
	for n in 81:
		var lit=m.walk_pixels.get_pixel(n%9+1,int(n/9)+1).r>.5
		check(lit==(g.inside(n) and g.dist(n,hero.z)<=3),["theoretical radius",n])
	m.select_unit(40)
	await frame(.1,"foe-range")
	check(m.focus_path.is_empty() and m.ground_fx.get_shader_parameter("show_walk") and foe.ap==0,"enemy range is read only")
	m.clear_focus()
	g.obstacles=[]
	m.touch.position=Vector2.ZERO
	await frame(.26,"path-clear")
	check(not m.ground_fx.get_shader_parameter("show_walk"),"clear range")
	check(h.indicator.lines.get_surface_count()==0 and not 38 in h.ground_targets,"no stale path")
	g.spawn(5,0,46)
	g.players[0].hand=[4]
	g.players[0].cap=5
	g.players[0].energy=5
	m.sync()
	m.zoom=1.34
	m.zoom_goal=m.zoom
	await frame(.26,"path-setup")
	check(m.pick_card(0),"preview deployment")
	m.dragging=true
	m.drag_position=m.board_c[38]
	await frame(.34,"path-drop")
	check(outline_is(hero.z,2),"range follows drag")
	check(m.deployment.cell==38 and h.ground_targets.get(38,Color.BLACK).g>.96,"drop ring belongs to ground")
	check(m.deployment.ghost.position.is_equal_approx(m.point(38)),"preview stands on tile")
	m.dragging=false
	m.deployment.clear()
	m.clear_focus()
	await frame(.25,"path-end")
	m.handheld=true


func outline_is(center,radius,diagonal=false):
	for n in 81:
		var lit = m.walk_pixels.get_pixel(n%9+1,int(n/9)+1).r>.5
		var d = maxi(absi(n%9-center%9),absi(int(n/9)-int(center/9))) if diagonal else g.dist(n,center)
		if lit != (g.inside(n) and d<=radius):return false
	return m.ground_fx.get_shader_parameter("show_walk")


# Check the card's printed distance independently of which targets are
# available in this position. Actual selections are exercised below.
func printed_ranges():
	var hero = g.heroes[0]
	var p = g.players[0]
	var hand = p.hand
	var race = hero.race
	m.clear_focus()
	m.chosen = 0
	for k in m.DB.SPELLS + m.DB.ARMY + m.DB.BUILDINGS:
		p.hand = [k]
		m.update_walk_mask(true)
		var radius = g.C[k].r if k in m.DB.SPELLS else 2
		check(outline_is(hero.z,radius),["first pick distance",k,radius])
	p.hand = [158]
	m.anchor = hero.z+2
	m.update_walk_mask(true)
	check(m.walk_pixels.get_pixel((hero.z+3)%9+1,int(hero.z/9)+1).r>.5,"guide uses hero blink distance, not weapon range")
	m.anchor = -1
	p.hand = [208]
	m.aim = [hero.z+1]
	m.update_walk_mask(true)
	check(outline_is(hero.z,1),"paper umbrella uses adjacent summoning range")
	p.hand = hand
	m.clear_focus()
	m.casting = "skill"
	for i in 8:
		hero.race = i
		m.update_walk_mask(true)
		check(outline_is(hero.z,[3,2,4,3,2,3,2,3][i]),["hero skill distance",i])
	hero.race = race
	m.clear_focus()


func command_ranges():
	m.profile.hero=2
	m.deck=m.DB.ROUTES[2][0]
	reset(1)
	printed_ranges()
	var hero=g.heroes[0]
	var p=g.players[0]
	var h=m.hud
	m.touch.position=Vector2.ZERO
	g.obstacles=[46]
	p.hand=[54,57,5,22]
	p.round=4
	p.cap=6
	p.energy=6
	hero.ap=3
	g.spawn(4,1,40)
	var trooper=g.spawn(6,0,47)
	trooper.ap=0
	m.sync()
	m.select_unit(47)
	await frame(.2,"recruit")
	check(outline_is(47,g.action_cap(trooper),true) and m.focus_path.is_empty(),"new diagonal soldier can be inspected only")
	check(m.pick_card(0),"choose moon watch")
	await frame(.2,"build")
	check(outline_is(hero.z,2) and 46 not in m.aim and 47 not in m.aim,"construction ignores blockers only in outline")
	check(h.ground_targets.has(38) and h.ground_targets[38].a<.1,"legal empty cell has a ground point")
	m.clear_focus()
	check(m.pick_card(1),"aim spell")
	await frame(.15,"spell")
	check(outline_is(hero.z,4) and 40 in m.aim,"spell range")
	m.clear_focus()
	g.talents=true
	m.prepare_skill()
	await frame(.15,"skill")
	check(m.casting=="skill" and outline_is(hero.z,4),"skill range")
	m.clear_focus()
	var base=g.spawn(9,0,41)
	g.spawn(54,0,56)
	g.spawn(10,0,57)
	m.sync()
	for n in [56,57]:
		m.select_unit(n)
		await frame(.1,"structure-"+str(n))
		check(outline_is(n,3),"passive or armed tower")
	check(m.pick_card(2),"choose reinforcement")
	await frame(.15,"barracks")
	check(42 in m.aim and m.walk_pixels.get_pixel(7,5).r>.5 and m.walk_pixels.get_pixel(6,5).r>.5,"barracks expands soldier deployment")
	m.clear_focus()
	check(m.pick_card(3),"aim blink")
	await frame(.1,"blink")
	check(outline_is(hero.z,2) and base.z not in m.aim,"barracks never extends blink")
	m.clear_focus()
	g.offer_walk(hero,"游射")
	await frame(.2,"skate")
	check(outline_is(hero.z,1),"skirmish range")
	check(46 not in m.bonus_targets() and 38 in m.bonus_targets(),"step destinations stay legal")
	check(roundi(m.target_pixels.get_pixel(2,4).a*255)==h.Glyph.RIGHT,"direction encoded on board")
	m.zoom=1.27
	m.zoom_goal=m.zoom
	m.current_pan=Vector2(.26,.04)
	await frame(.01,"skate-pan")
	check(roundi(m.target_pixels.get_pixel(2,4).a*255)==h.Glyph.RIGHT,"same cell during camera motion")
	g.steps.clear()
	m.clear_focus()
	await frame(.2,"skate-end")
	check(not m.ground_fx.get_shader_parameter("show_walk") and not h.ground_targets.has(38),"no stale step")
	m.profile.hero=5
	m.deck=m.DB.ROUTES[5][0]
	reset(1)
	g.obstacles=[]
	g.players[0].hand=[71]
	g.players[0].energy=7
	var scout=g.spawn(73,0,39)
	m.sync()
	check(m.pick_card(0) and scout.z in m.aim,"choose teleport subject")
	m.play_card(scout.z)
	await frame(.2,"second-pick")
	check(m.anchor==39 and outline_is(39,2),"switch to selected soldier for teleport")
	m.back_pick()
	await frame(.2,"back-pick")
	check(m.anchor<0 and outline_is(g.heroes[0].z,g.C[71].r),"return to first pick")
	m.clear_focus()


func end_choices():
	m.profile.hero=6
	m.deck=m.DB.ROUTES[6][0]
	reset(1)
	g.obstacles=[]
	g.players[0].energy=3
	g.spawn(205,0,38)
	g.spawn(205,0,40)
	g.spawn(165,0,39)
	m.sync()
	m.select_unit(g.heroes[0].z)
	m.request_end()
	check(m.focused==-1 and not m.focus_path,"end choices replace prior selection")
	var answers=m.hud.belt.answers
	await frame(.18,"guard-first")
	check(answers.queue.size()==2 and answers.end_source()==38 and outline_is(38,2),"first guardian has own range")
	check(m.hud.ground_targets.has(38) and m.hud.ground_targets.has(39),"source and recipients on the ground")
	answers.commit(m,answers.active(m),false)
	await frame(.18,"guard-second")
	check(answers.end_source()==40 and outline_is(40,2),"skip leaves next guardian available")
	answers.reset()
	await frame(.18,"guard-cancel")
	check(not m.ground_fx.get_shader_parameter("show_walk"),"cancel clears guardian outline")


func landings():
	m.profile.hero=2
	m.deck=m.DB.ROUTES[2][0]
	for k in [5,54]:
		reset(1)
		var p=g.players[0]
		p.hand=[k]
		p.cap=5
		p.energy=5
		m.sync()
		check(m.pick_card(0) and 39 in m.aim,"legal placement")
		await frame(.15,"before-"+str(k))
		check(not m.films.any(func(f):return f.kind=="dust"),"no dust while previewing")
		m.play_card(39)
		await frame(.1,"drop-"+str(k))
		check(not m.films.any(func(f):return f.kind=="dust"),"no dust before contact")
		await frame(.13,"contact-"+str(k))
		var effects=m.films.filter(func(f):return f.kind=="dust")
		check(effects.size()==1 and effects[0].building==(k==54) and effects[0].body.position==m.point(39),"one grounded plume")
		check(m.deployment.pulses.any(func(f):return f.z==39 and f.k==k),"keep landing ripple")
		var wave = m.ground_fx.get_shader_parameter("shock")
		check(wave.w>0. and wave.x==0. and wave.y==0. and wave.z==float(k==54),"landing weight and vertical impact")
		var batch = effects[0].body.multimesh
		check(batch.get_instance_custom_data(batch.instance_count-1).b==float(k==54),"only buildings throw grit")
		await frame(.21,"dust-"+str(k))
		var centre = batch.get_instance_transform(16).origin
		await frame(.50,"drift-"+str(k))
		check(effects[0] in m.films and m.wait==0. and effects[0].len>1.,"lingering smoke never delays play")
		check(batch.get_instance_transform(16).origin.distance_to(centre)>.035,"dust keeps drifting")
		await frame(.50,"settled-"+str(k))
		check(not m.films.any(func(f):return f.kind=="dust"),"finished batch retires")
	reset(1)
	m.profile.reduced_motion=true
	await frame(.15,"reduced")
	check(not m.ground_fx.get_shader_parameter("seal_glint"),"static action frames")
	g.players[0].hand=[5]
	g.players[0].energy=5
	m.command("card",0,39)
	await frame(.25,"quiet-drop")
	check(39 in g.units and not m.films.any(func(f):return f.kind=="dust"),"quiet landing still deploys")
	m.profile.reduced_motion=false


func mobile_bars():
	var h=m.hud
	m.handheld=true
	m.strategy=m.Campaign.DUEL
	for mode in 3:
		m.layout=mode
		m.start(24,0,false,0)
		m.feedback.settle()
		g.players[0].hand=[4,5,6,7,9,4,5,6]
		m.history.add(g,m.history.unit_label(g.heroes[0]),"部署",m.history.card_label(4,0))
		m.sync()
		await frame(.5,"mobile-"+str(mode))
		var delta=9*(g.SIZES[mode].y/2)
		var first=m.board_c[40-delta]
		var last=m.board_c[40+delta]
		check(first.y>h.goal_rect.end.y+60 and last.y+24<562,"clear top and bottom ranks "+str(mode))
		check(h.buttons.has("log_toggle") and m.history.panel.size.y<=64 and not m.history.panel.intersects(h.goal_rect),"single event and objective")
		for i in 8:
			var card=h.card_rect(i)
			check(h.card_at(card.get_center())==i and card.size.x>=108 and not card.intersects(h.end_button()),"eight independent hand slots")
	m.strategy=m.Campaign.STORY
	for i in m.Campaign.PAGES.size():
		m.stage=i
		m.start(1,-1,false,0)
		m.feedback.settle()
		await frame(.5,"chapter-"+str(i+1))
		check(h.goal_rect.get_center().x==800 and h.buttons.objective==h.goal_rect,"centred chapter "+str(i+1))
		check(h.goal_rect.position.x>394 and h.goal_rect.end.x<h.mode_rect.position.x,"chapter clear of side panels")
	g.players[0].hand=[22,22]
	g.players[0].energy=4
	g.heroes[0].ap=2
	check(g.act("walk",37,39) and g.act("card",0,41),"reach first mark")
	m.sync()
	await frame(.1,"at-husk")
	check(h.goal_stage==41,"position alone cannot advance")
	g.summon_phantom(40)
	g.objective.observe(g)
	m.sync()
	await frame(.18,"return")
	check(h.goal_stage==37 and g.side==0 and h.goal_since>0,"advance immediately on resolution")


func riddle_bars():
	var h=m.hud
	m.strategy=m.Campaign.PUZZLE
	var plays=preload("res://tests/chronicle_rules.gd").PLAYS
	for i in plays.size():
		m.stage=i
		m.start(1,-1,false,0)
		await frame(.72,"riddle-"+str(i))
		var goal=h.buttons.objective
		check(goal.get_center().x==800 and goal.position.y==h.CampaignView.SCORE_BOX.position.y,"centred riddle "+str(i))
		check(h.button_at(goal.get_center())=="objective" and h.tactic_center().y-50>goal.end.y,"hint button clear of notices")
		var state=h.CampaignView.riddle_progress(h)
		var total=m.Campaign.RIDDLES[i].get("priority",[]).size()
		check(state.guards.size()==total and state.cleared==0 and not state.covered,"initial guard portraits")
		check(g.preview_copy().objective.riddle_cards==g.objective.riddle_cards,"guard identities survive preview")
		if not total:continue
		# Follow the legal solution until just before the last blow.
		for j in plays[i].size()-1:
			m.command.callv(plays[i][j])
			for step in 140:
				m._process(.05)
				if m.wait<=0. and g.pending_magic.is_empty():break
			await frame(.15,"riddle-%d-move-%d"%[i,j])
			state=h.CampaignView.riddle_progress(h)
			check(state.cleared+g.objective.targets.size()==total,"live targets after contact")
		check(state.cleared==total and (not state.seal or state.covered),"all prerequisites before lethal "+str(i))
		if state.seal:
			var z=g.objective.marks[0]
			g.units[z].phantom=true
			check(not h.CampaignView.riddle_progress(h).covered,"a phantom cannot seal a shadow")
			g.units[z].phantom=false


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
	check(h.tactic_center().x==800 and h.tactic_center().y-50>h.buttons.objective.end.y,"notice below both flag totals")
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
	await board_paths()
	await command_ranges()
	await end_choices()
	await landings()
	await riddle_bars()
	await mobile_bars()
	print("STANDARD_VIEW_OK ",checks," ERRORS ",failures)
	m.finish(int(failures>0))
