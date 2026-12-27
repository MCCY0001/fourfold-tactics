extends SceneTree
const D=preload("res://data/cards.gd")
var m
var g
var h
var checks=0
var failures=0
var loadouts=0


func _initialize():
	OS.set_environment("FJ_TEST","1")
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
				m.command("card",0,hero.z)
				var figure=rig(hero)
				check(hero.w==k and figure.race==race and figure.joints.has("grip"),[race,k,"model"])
				check(h.equipped(side).w==old,"previous equipment until catch")
				var grip=figure.joints.grip
				var from=Vector2(800,791) if side==0 else h.indicator.FACE.get_center()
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
			for z in [40,31,41,32,30,39,49]:
				var p=m.board_c[z]
				var stride=absf(m.board_c[z+1].x-p.x)
				var radius=clampf(stride*.162,10.,15.)
				var offset=h.badge_offset(stride,radius,radius)
				var center=(p+Vector2.DOWN*minf(m.tile.y*.32,22.)).round()
				var unit={"id":z,"k":12 if z==40 else 4,"s":mode%2}
				var heart=h.heart_radius(unit,radius)
				var right=center+Vector2.RIGHT*h.badge_offset(stride,radius,heart)
				check(heart+right.x-center.x<stride*.5,"heart within cell")
				check((heart>radius)==(z==40),"only heroes enlarged")
				h.gear.reserve(unit,center,right,center+Vector2.LEFT*offset,radius,true,z==40,heart)
			var icon=h.gear.placement(40,m.tile.x)
			check(not h.gear.occupied.any(func(b):return b.intersects(icon)),"reserves HP, armour, AP and concealment "+str([mode,zoom,icon]))
			check(icon.end.y<h.gear.anchors[40][0].y and icon.size.x>=13.,"weapon above heart")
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
	h.gear.rects[u.id]=h.card_rect(0)
	check(h.subject_at(h.card_rect(0).get_center()).get("i")==0,"hand takes priority over obscured badge")
	m.command("card",0,u.z)
	var old=h.inspect_effects(u)[0]
	check(old.size()==1 and old[0][3]==0,"new weapon passive waits for catch")
	advance(.5)
	var current=h.inspect_effects(u)
	check(current[0].size()==1 and current[0][0][3]==36 and current[1].size()==1,"weapon and passive switch together in separate groups")
	check(h.UnitEffects.layout(current).size()==2,"no debuff panel without debuffs")
	g.apply_curse(u,2)
	var boxes=h.UnitEffects.layout(h.inspect_effects(u))
	check(boxes.map(func(box):return box.kind)==[0,1,2],"ordered equipment, buffs and debuffs")
	for i in range(1,boxes.size()):
		check(boxes[i].top>=boxes[i-1].top+boxes[i-1].height+10.,"stacked without overlap")


func run():
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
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
	print("WEAPONS_OK ",checks," loadouts ",loadouts," ERRORS ",failures)
	m.finish()
