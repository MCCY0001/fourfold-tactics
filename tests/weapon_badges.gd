extends SceneTree
const D=preload("res://data/cards.gd")
var m
var g
var h
var checks=0
var failures=0
var loadouts=0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func check(ok,what):
	checks+=1
	if not ok:
		failures+=1
		if failures<10: printerr("FAIL ",what)


func advance(dt):
	m.tick+=dt
	m.advance_visuals()
	m.wait=maxf(0.,m.wait-dt)
	m.status_fx.update(m)


func rig(hero):
	return m.bodies[hero.id].get_child(0).get_child(0).get_meta("sculpt")


func check_rack():
	for side in 2:
		for race in 8:
			m.start(630,4)
			g.side=side
			var hero=g.heroes[side]
			hero.race=race
			hero.look=[4,4,4,4,4,4]
			m.bodies[hero.id].set_meta("weapon",-99)
			m.sync()
			var player=g.players[side]
			var seen={}
			for k in D.WEAPONS:
				if not D.allowed(k,race): continue
				var old=hero.w
				player.hand=[k]
				player.energy=10
				var from=h.card_rect(0).get_center() if side==0 else h.indicator.FACE.get_center()
				m.command("card",0,hero.z)
				var figure=rig(hero)
				check(hero.w==k and figure.race==race and figure.joints.has("grip"),[race,k,"model"])
				check(h.equipped(side).w==old,"previous equipment until catch")
				var grip=figure.joints.grip
				check(m.cam.unproject_position(grip.global_position).distance_to(from)<1.,"flight starts at card")
				advance(.82*figure.CATCH+.001)
				check(h.equipped(side).w==k and grip.global_position.distance_to(figure.joints.palm1.global_position)<.001,"catch and badge coincide")
				check(figure.weapon==m.Model.ExpansionArt.gear(k),"matching pose")
				var mesh=grip.get_child(0).mesh
				check(not seen.has(mesh),"distinct weapon geometry")
				seen[mesh]=true
				var details=h.inspect_effects(hero)[0][0]
				check(details[3]==k and details[0]==g.C[k].n and details[2].contains(h.durability(hero)),"weapon detail")
				advance(1.)
				check(hero.look==[4,4,4,4,4,4] and not figure.hitting,"outfit and rest restored")
				loadouts+=1
			await process_frame


func timing():
	for side in 2:
		for w in [0,1,3]:
			m.start(221,4)
			g.side=side
			var hero=g.heroes[side]
			hero.w=w
			hero.dur=g.C[w].dur
			hero.ap=2
			var old=hero.dur
			var dest=hero.z+(1 if side==0 else -1)
			g.spawn(4,1-side,dest)
			m.sync()
			m.command("hit",hero.z,dest)
			var hit=m.cues.filter(func(c):return c.event.has("strike"))[0]
			advance(hit.time-m.tick-.01)
			check(h.equipped(side).dur==old,"old wear in flight")
			advance(.012)
			if old==1:
				check(hero.w==-1 and h.equipped(side).dur==1,"last impact keeps blade until snap")
				var snap=m.cues.filter(func(c):return c.event.t=="break")[0]
				advance(snap.time-m.tick+.002)
				check(h.gear.transitions[hero.id].kind=="break" and h.equipped(side).w==-1 and not rig(hero).joints.has("grip"),"broken and disarmed")
			else:
				check(h.equipped(side).dur==(old-1 if old>0 else old),"contact wear")
				if old<0: check(h.gear.wear(old)=="∞","infinite")
			await process_frame
	m.start(333,0)
	var foe=g.heroes[1]
	g.grass=[foe.z]
	g.side=1
	g.players[1].hand=[0]
	g.players[1].energy=10
	m.command("card",0,foe.z)
	advance(.02)
	check(foe.w==0 and h.equipped(1).w==-1 and h.gear.transitions.is_empty(),"private equipment")
	check(not m.bodies[foe.id].visible and m.cues.is_empty() and m.films.is_empty(),"no hidden trails or cue")
	m.start(389,4)
	check(h.gear.anchors.is_empty() and h.gear.rects.is_empty(),"new board clears layout")


func density():
	for mode in 3:
		m.layout=mode
		m.start(418,4)
		for zoom in [.76,1.,1.84]:
			m.zoom=zoom
			m.pan_offset=Vector3(.28,0.,-.18)
			m.position_view()
			h.gear.begin_layout()
			var footprint=[]
			for z in [40,31,41,32,30,39,49,48,50]:
				var unit={"id":z,"z":z,"k":12 if z==40 else 4,"s":mode%2}
				var a=h.badge_layout(unit,m.board_c[z])
				check((a.heart>a.radius)==(z==40),"only heroes enlarged")
				check(a.left.x<a.center.x and a.right.x>a.center.x and a.actions.position.y>a.center.y+a.radius,"attack, armor, life and actions below")
				for pair in [[a.right,a.heart],[a.center,a.radius],[a.left,a.radius]]:
					var extent=Vector2.ONE*(pair[1]*1.19)
					var cover=Rect2(pair[0]-extent,extent*2.)
					check(a.bounds.encloses(cover),"impact stays in tile "+str([mode,zoom,z,cover,a.bounds]))
					check(not footprint.any(func(b):return b.intersects(cover)),"no crossing")
					footprint.append(cover)
				h.gear.reserve(unit,a,true,z==40)
			var icon=h.gear.placement(40,m.tile.x)
			check(not h.gear.occupied.any(func(b):return b.intersects(icon)),"reserves HP, armour, AP and concealment "+str([mode,zoom,icon]))
			check(icon.position.y<h.gear.anchors[40][0].y and icon.size.x>=13.,"weapon above heart")
			check(icon.size.x>=24. or icon.size.y>=24.,"art beside durability "+str([mode,zoom,icon,h.gear.cells[40]]))
			check(h.gear.cells[40].encloses(icon),"weapon in tile "+str([mode,zoom,icon,h.gear.cells[40]]))
			h.gear.occupied.append(icon)
			var area=preload("res://src/ui/realm_marks.gd").label_rect(h,40)
			check(not h.gear.occupied.any(func(b):return b.intersects(area)),"charge avoids gear "+str([mode,zoom,area]))


func inspect_replacement():
	m.start(873,4)
	var u=g.heroes[0]
	u.w=0
	u.dur=3
	u.hp=12
	u.race=D.crest(36)
	g.players[0].hand=[36]
	g.players[0].energy=10
	m.sync()
	var old_power=h.visible_attack(u)
	h.gear.rects[u.id]=h.card_rect(0)
	check(h.subject_at(h.card_rect(0).get_center()).get("i")==0,"hand takes priority over obscured badge")
	m.command("card",0,u.z)
	check(h.visible_attack(u)==old_power,"displayed attack waits for catch")
	var old=h.inspect_effects(u)[0]
	check(old.size()==1 and old[0][3]==0,"new weapon passive waits for catch")
	advance(.5)
	check(h.visible_attack(u)==g.power(u) and h.visible_attack(u)==g.C[36].atk+3,"live weapon and low life bonus")
	var defender=g.heroes[1]
	defender.mark=g.turn
	check(g.power(u,defender)==h.visible_attack(u)+2,"target modifiers only count against the chosen defender")
	var current=h.inspect_effects(u)
	check(current[0].size()==1 and current[0][0][3]==36 and current[1].size()==1,"weapon and passive switch together in separate groups")
	check(h.UnitEffects.layout(current).size()==2,"no debuff panel without debuffs")
	g.apply_curse(u,2)
	var boxes=h.UnitEffects.layout(h.inspect_effects(u))
	check(boxes.map(func(box):return box.kind)==[0,1,2],"ordered equipment, buffs and debuffs")
	for i in range(1,boxes.size()):
		check(boxes[i].top>=boxes[i-1].top+boxes[i-1].height+10.,"stacked without overlap")


# Test every vertex of the actual seeded moss and provincial obstacles, including
# the peak size of a crowned heart during a hit in the preceding row.
func obstacle_clearance():
	var outcrop=preload("res://src/world/outcrop.gd")
	for mode in 3:
		m.layout=mode
		for theme in 8:
			m.start(361,theme)
			for z in g.obstacles:
				var obstacle=outcrop.new().build([z],m.spacing,theme)
				var vertices=obstacle.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var at = Vector3((z % 9 - 4) * m.spacing.x, 0., (int(z / 9) - 4) * m.spacing.y)
				var footprint = obstacle.mesh.get_aabb()
				var size = m.spacing.x * .48
				check(
					absf(footprint.position.x-at.x)<size and absf(footprint.end.x-at.x)<size
					and absf(footprint.position.z-at.z)<size and absf(footprint.end.z-at.z)<size,
					["obstacle footprint",theme,mode,z]
				)
				if theme != 0:
					var source = outcrop.MESHES[theme]
					var variant = outcrop.variant_at(theme,z)
					if variant:
						source = source.get_meta("variants")[variant-1]
					var original = source.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					# Rotation and translation preserve every distance at one uniform scale.
					var ratio = footprint.size.y / source.get_aabb().size.y
					var upright = vertices.size() == original.size()
					for j in mini(vertices.size(),original.size()):
						var delta = vertices[j] - vertices[0]
						var expected = (original[j] - original[0]) * ratio
						if absf(delta.y-expected.y) > .0001 or absf(delta.length()-expected.length()) > .0001:
							upright = false
							break
					check(upright,["upright obstacle",theme,mode,z])
				obstacle.free()
				if not g.inside(z-9): continue
				for zoom in [.76,1.,1.84]:
					m.zoom=zoom
					m.position_view()
					var a=h.badge_layout({"z":z-9,"k":12,"s":1},m.board_c[z-9])
					for pair in [[a.right,a.heart],[a.left,a.radius]]:
						var limit=pair[1]*1.19
						var clear=true
						for p in vertices:
							if p.y<=0.: continue
							var d=m.cam.unproject_position(p)-pair[0]
							if absf(d.x)<=limit and d.y<limit:
								clear=false
								break
						check(clear,["obstacle under badge",theme,mode,z,zoom])
			await process_frame


func all_cells():
	for layout in 3:
		m.layout=layout
		m.start(45,0)
		for zoom in [.76,.79,.83,.9,1.,1.14,1.55,1.84]:
			m.zoom=zoom
			m.position_view()
			for z in 81:
				if not m.g.inside(z):continue
				h.gear.begin_layout()
				for j in [z,z-1,z+1,z-9,z+9]:
					if j<0 or j>80 or not m.g.inside(j):continue
					var unit={"id":j,"z":j,"k":12,"s":0}
					var a=h.badge_layout(unit,m.board_c[j])
					h.gear.reserve(unit,a,true,true)
				var slot=h.gear.placement(z,m.tile.x)
				var clear=not h.gear.occupied.any(func(b):return b.intersects(slot))
				var space=absf(slot.size.x-slot.size.y)
				check(clear and slot.has_area() and (minf(slot.size.x,slot.size.y)>=24. or space>=13.),
					["weapon and durability",layout,zoom,z,slot])


func hover_frame(dt):
	m.tick+=dt
	h.queue_redraw()
	await RenderingServer.frame_post_draw


func hover_sequence(view):
	m.start(412,1)
	m.handheld=false
	m.profile.reduced_motion=false
	m.feedback.settle()
	m.wait=0.
	var hero=g.heroes[0]
	hero.armor=4
	g.apply_curse(hero,2)
	var motion=InputEventMouseMotion.new()
	motion.position=m.board_c[hero.z]
	view.push_input(motion,true)
	await hover_frame(0.)
	var card=h.hover_layer
	var effects=card.hover_layer
	check(not card.visible,"no immediate popup")
	await hover_frame(h.HOVER_DELAY+.01)
	await hover_frame(h.HOVER_REVEAL*.5)
	check(card.visible and card.scale.x<1. and card.self_modulate.a>0. and card.self_modulate.a<1. and not effects.visible,"card alone grows and fades in")
	var anchor=card.pivot_offset
	await hover_frame(h.HOVER_REVEAL)
	check(card.scale==Vector2.ONE and card.self_modulate.a==1. and effects.visible and effects.scale.x<1. and effects.self_modulate.a>0. and effects.self_modulate.a<1.,"effects follow the complete card")
	await hover_frame(h.HOVER_REVEAL)
	check(card.pivot_offset==anchor and effects.scale==Vector2.ONE and effects.self_modulate.a==1.,"stable card while effects open")
	motion.position=Vector2.ZERO
	view.push_input(motion,true)
	await hover_frame(0.)
	check(not card.visible and not effects.is_visible_in_tree(),"moving away hides both")
	m.profile.reduced_motion=true
	motion.position=m.board_c[hero.z]
	view.push_input(motion,true)
	await hover_frame(0.)
	await hover_frame(h.HOVER_DELAY+.01)
	check(effects.is_visible_in_tree() and effects.scale==Vector2.ONE and card.scale==Vector2.ONE,"reduced motion skips both animations")


func point_at(view,z,button=0):
	var motion=InputEventMouseMotion.new()
	motion.position=m.board_c[z] if z>=0 else Vector2.ZERO
	view.push_input(motion,true)
	if button:
		for down in [true,false]:
			var click=InputEventMouseButton.new()
			click.position=motion.position
			click.button_index=button
			click.pressed=down
			view.push_input(click,true)
	m.status_fx.update(m)


func inspect_during_play(view):
	m.start(412,1)
	m.handheld=false
	m.profile.reduced_motion=false
	m.feedback.settle()
	m.wait=0.
	var front=g.heroes[0]
	g.units.erase(front.z)
	front.z=49
	g.units[49]=front
	var rear=g.spawn(4,0,40)
	var enemy=g.spawn(4,1,41)
	g.obstacles=[]
	m.sync()
	m.bodies[front.id].position=m.point(49)
	var pivot=m.bodies[front.id].get_child(0)
	var fx=m.status_fx
	m._process(.9)
	await hover_frame(0.)
	point_at(view,40,MOUSE_BUTTON_LEFT)
	point_at(view,-1)
	check(m.focused==40 and pivot.get_meta("blocking_view",false),"our selection clears foreground")
	m.clear_focus()
	g.side=1
	enemy.ap=2
	m.pending_ai=["hit",41,40]
	m.wait=.3
	point_at(view,40)
	check(pivot.get_meta("blocking_view",false),"hover while opponent aims")
	point_at(view,40,MOUSE_BUTTON_RIGHT)
	await hover_frame(.01)
	check(h.pinned.get("id")==rear.id and h.showing==h.pinned,"explicit unit details during enemy aim")
	point_at(view,40,MOUSE_BUTTON_RIGHT)
	point_at(view,-1)
	check(not pivot.get_meta("blocking_view",false),"leaving clears hover")
	point_at(view,40,MOUSE_BUTTON_LEFT)
	point_at(view,-1)
	check(m.focused<0 and m.marks.is_empty() and m.focus_path.is_empty() and fx.inspected_id==rear.id,"read-only focus after click")
	check(m.pending_ai==["hit",41,40] and m.wait==.3 and pivot.get_meta("blocking_view",false),"inspection preserves enemy aim")
	var hp=rear.hp
	m._process(.31)
	check(rear.hp<hp and h.visible_life(rear)==hp,"attack begins without revealing damage early")
	for i in 36:
		m._process(.016)
		if m.impact.shake_at>=0.:break
	check(h.visible_life(rear)==rear.hp and pivot.get_meta("blocking_view",false),"clicked target remains visible through impact")
	point_at(view,41,MOUSE_BUTTON_LEFT)
	check(fx.inspected_id==enemy.id and not pivot.get_meta("blocking_view",false),"switch to attacker during recovery")
	point_at(view,40,MOUSE_BUTTON_LEFT)
	point_at(view,31,MOUSE_BUTTON_LEFT)
	check(fx.watched_id<0 and not pivot.get_meta("blocking_view",false),"empty square clears inspection")
	point_at(view,41,MOUSE_BUTTON_LEFT)
	g.units.erase(41)
	enemy.z=33
	g.units[33]=enemy
	g.grass=[33]
	enemy.revealed=false
	m.bodies[enemy.id].position=m.point(33)
	point_at(view,-1)
	check(fx.inspected_id<0 and fx.watched_id<0,"concealment cancels inspection")
	point_at(view,40,MOUSE_BUTTON_LEFT)
	point_at(view,-1)
	g.events=[]
	g.hit(40,10)
	m.play_events("effect",{},1.)
	advance(.04)
	check(fx.inspected_id==rear.id and pivot.get_meta("blocking_view",false),"visible through lethal contact")
	advance(.72)
	check(fx.watched_id<0 and not pivot.get_meta("blocking_view",false),"release after collapse")


func run():
	m=load("res://main.tscn").instantiate()
	# Inject a local pointer without moving the system cursor.
	var view=SubViewport.new()
	view.size=Vector2i(1600,900)
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(m)
	m.quiet=true
	m.haste=false
	m.layout=1
	m.set_process(false)
	g=m.g
	h=m.hud
	await check_rack()
	await timing()
	density()
	inspect_replacement()
	all_cells()
	await obstacle_clearance()
	if DisplayServer.get_name()!="headless":
		await hover_sequence(view)
		await inspect_during_play(view)
	print("WEAPONS_OK ",checks," loadouts ",loadouts," ERRORS ",failures)
	m.finish()
