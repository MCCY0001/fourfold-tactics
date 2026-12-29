extends SceneTree
## Deterministic visual fixtures. Use the *same script* against each revision.
## --resolution 1600x900 --fixed-fps 30 -s tools/figures/study.gd -- DIRECTORY plates boards
## Add --write-movie before -s and use one film name per run.
const Review = preload("res://src/ui/figure_review.gd")
const Cards = preload("res://data/cards.gd")
const Heroes = preload("res://data/heroes.gd")
const HUD = preload("res://src/ui/hud.gd")
const CAST = ["H0","H2","H1","H5","4","32"]
const FPS = 30.
var directory
var room
var m
var g
var commands = []
var errors = 0
var saves = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func require(ok, info):
	if not ok:
		printerr("FAIL ",info)
		errors += 1


func still(tag, width = 1600):
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	require(image.get_size() == Vector2i(1600,900), "use --resolution 1600x900")
	if width < 1600:
		image = image.get_region(Rect2i((1600-width)/2,0,width,900))
	require(image.save_png(directory.path_join(tag + ".png")) == OK, tag)
	saves += 1


func source(key):
	var sheet
	var index
	if key.begins_with("H"):
		sheet = HUD.HERO_ART
		index = int(key.substr(1))
	else:
		var k = int(key)
		index = Cards.TALE_ART.find(k)
		var alt = index >= 0
		if not alt: index = Cards.FOLIO.find(k)
		sheet = (HUD.TALE_SHEETS if alt else HUD.FOLIOS)[index/8]
	var size = sheet.get_size() / Vector2(4,2)
	var r = Rect2(Vector2(index%4,(index%8)/4) * size, size).grow(-5)
	var img = sheet.get_image()
	if img.is_compressed(): img.decompress()
	require(img.get_region(Rect2i(r)).save_png(directory.path_join(key + "-art.png")) == OK,key)


func select(key, mode = 0):
	var hero = key.begins_with("H")
	var index = int(key.substr(1)) if hero else 8 + Cards.ARMY.find(int(key))
	room.actor = index
	room.mode = mode
	room.gear = 33 + index if hero else -1
	room.play = false
	room.close_up = false
	room.suit = 0
	room.stage.rotation.y = 0.
	room.rebuild()
	# Use the same two-tile preview flight on both revisions.
	if key=="32" and mode==2:
		room.film.release=.31
		room.film.landing=.62
		room.film.len=.746
	require((room.figure.race == index if hero else room.reviewed_card() == int(key)), key)


func frame(angle, height, center = Vector3(0,.615,0), pitch = .12):
	room.stage.rotation.y = -PI/2 - room.model.rotation.y + angle
	room.camera.size = height
	room.camera.rotation.x = -pitch
	room.camera.position = center + room.camera.basis.z * 5.


# Same fitted section on each revision. Center the hands in the frame,
# without changing the length of a limb or the scale of the prop.
func seams():
	for key in CAST:
		select(key)
		var engine = key=="32"
		var hero = key.begins_with("H")
		if hero:
			room.gear = -1
			room.rebuild()
		room.at = .03125
		room.sample()
		var height = .48 if hero else .36
		var size = .81 if hero else .62
		frame(-.27 if not engine else -.81,size,Vector3(0,height,0),-.05 if not engine else .17)
		await still(key+"-fit",1150)
		var reverse = {"H0":3.56,"H2":3.73,"H1":2.52,"H5":2.03,"4":2.68,"32":2.51}[key]
		frame(reverse,size+.16,Vector3(0,height,0),.22)
		await still(key+"-mount",1150)
		select(key,2)
		room.at = room.film.release / room.film.len * (.84 if key in ["H1","H2"] else .18)
		room.sample()
		var head = {"H0":-.81,"H2":1.15,"H1":1.28,"H5":-.38,"4":2.27,"32":1.45}[key]
		var joint = "arm" if engine else "palm-1" if key=="4" else "palm1"
		frame(head,.76)
		var hands = room.figure.joints[joint].global_position
		if engine: hands = Vector3(0,.50,0)
		elif hero: hands = hands.lerp(room.figure.joints["palm-1"].global_position,.43)
		frame(head,.98 if key in ["H2","H5"] else .68,hands,.22)
		await still(key+"-grip",1160)


func plates():
	for key in ["H0","H1","H2","H3","H4","H5","H6","H7","4","32"]:
		select(key)
		# Keep both editions off the first blink, particularly H1 at t = 0.
		room.at = .03125
		room.sample()
		source(key)
		var engine = key == "32"
		var span = 1.74 if key in ["H1","H3","H6"] else 1.63
		var center = Vector3(0,.46 if engine else .615,0)
		for view in [["front",0.],["quarter",.61],["side",PI/2],["back",PI]]:
			frame(view[1],1.32 if engine else span,center,.24 if engine else .085)
			await still(key+"-"+view[0],1000)
		if key.begins_with("H"):
			room.gear = -1
			room.rebuild()
			room.at = .03125
			room.sample()
			frame(.42,span)
			await still(key+"-bare",1000)
			var face = room.figure.joints.skull
			frame(.38,.83)
			var at = face.to_global(Vector3(0,room.HEAD_HEIGHT[room.actor],18))
			frame(.38,.83,at,.04)
			await still(key+"-face",960)
		if key not in CAST: continue
		select(key,2)
		var rel = room.film.release / room.film.len
		var sword = key in ["H0","4"]
		var reveal = -1.23 if sword else .25 if key == "H2" else .44
		var poses = [0., rel*.56, rel*.995, rel+.13*(1.-rel),rel+.41*(1.-rel),1.]
		for j in poses.size():
			room.at = poses[j]
			room.sample()
			frame(reveal,1.98 if not engine else 1.39,Vector3(-.09 if sword else .17,.72 if not engine else .50,0),.16)
			await still(key+"-strike"+str(j),1250)
		if key.begins_with("H"):
			select(key,7)
			room.at = .48
			room.sample()
			frame(.29 if key=="H2" else -.24,1.94,Vector3(.08,.70,0),.1)
			await still(key+"-cast",1060)
			for n in 6:
				room.suit=[n,(n+4)%6,(n+1)%6,(n+2)%6,(n+3)%6,(n+5)%6]
				room.mode=0
				room.stage.rotation.y=0.
				room.rebuild()
				room.at=.03125
				room.sample()
				frame(.43,1.87)
				await still(key+"-mix"+str(n),1080)
		select(key,1)
		for j in 4:
			room.at = (room.film.get("wind_time",0.) + room.film.travel_time * (.15+j*.23)) / room.film.len
			room.sample()
			frame(1.12,1.84,Vector3(0,.68,0),.07)
			await still(key+"-walk"+str(j),1060)
		print("PLATE ",key)
	for k in [33,34,35,38]:
		source(str(k))
		room.body.hide()
		var prop = room.Models.Sculpt.new()
		prop.weapon_preview(k)
		room.stage.add_child(prop)
		room.stage.rotation.y = 0.
		room.camera.size = 1.32
		room.camera.position = Vector3(0,0,5.)
		room.camera.rotation = Vector3.ZERO
		await still("W%d" % k,1060)
		prop.free()
		room.body.show()


func actions():
	for key in CAST:
		var engine = key == "32"
		var hero = key.begins_with("H")
		var sequence = [[0,42],[1,54],[2,78]]
		if hero: sequence.append_array([[7,39],[3,24]])
		for entry in sequence:
			var mode = entry[0]
			var count = entry[1]
			select(key,mode)
			print("STUDY_CUT ",key," ",mode," ",count)
			var angle = .64
			for i in count:
				room.at = float(i)/(count-1)
				if mode==0: room.at *= .16
				if mode==7:
					room.stage.rotation.y=0.
					room.body.rotation.y=0.
				room.sample()
				var arc = sin(room.at*PI)
				if mode == 0: angle = .18+.46*smoothstep(0.,1.,float(i)/(count-1))
				if mode == 1: angle = .64 + .47*arc
				if mode == 2: angle = .64 - (.39 if key == "H2" else .16)*arc
				var sword = mode==2 and key in ["H0","4"]
				if sword: angle = -.96-.27*arc
				if mode == 7: angle = .29 if key=="H2" else -.16
				var ext = .31*arc if mode in [1,2,7] else 0.
				var height = (1.29 if engine else 1.73) + ext
				var position = Vector3((-.09 if sword else .19)*arc if mode==2 else 0.,(.48 if engine else .624)+ext*.27,0.)
				frame(angle,height,position,.19 if engine else .087)
				room.figure.cloth.update(room.figure, (room.film.len/(count-1) if mode in [1,2] else 1./FPS), true, room.displacement)
				await process_frame


# Use the production fitting controls. Only the time sampling is scripted.
func fitting():
	room.study = true
	room.panel.show()
	for key in CAST.slice(0,4):
		select(key,2)
		room.mixing = false
		room.zoom = 1.13
		room.pitch = .12
		room.yaw = -1.53 if key=="H0" else 0.
		room.cursor = Vector2(-10,-10)
		var hold = room.film.release/room.film.len*.83
		var original
		for i in 180:
			room.at = hold*minf(1.,float(i)/32.)+(1.-hold)*maxf(0.,float(i-119)/60.)
			if i == 32:
				room.sample()
				original = room.figure.joints.grip.transform
			if i in [34,49,66,83,100]:
				var id = {34:"mix",49:"slot2",66:"slot1",83:"slot5",100:"slot3"}[i]
				room.cursor = room.buttons[id].get_center()
				room.choose(id)
				require(original.is_equal_approx(room.figure.joints.grip.transform),[key,id,"outfit"])
			if i == 119: room.cursor = Vector2(-10,-10)
			room.sample()
			room._process(0.)
			room.figure.cloth.update(room.figure,1./FPS,true)
			await process_frame
		print("FITTING ",key," ",room.suit)
	room.panel.hide()


func prepare(hero, theme, layout, defender = -1):
	m.layout = layout
	m.profile.hero = hero
	m.deck = 0
	m.opponent = 4+defender*2 if defender>=0 else {0:6,1:4,2:14,5:8}[hero]
	m.start(412,theme)
	m.sound.music("")
	m.clear_focus()
	m._process(3.)
	m.wait = 0.
	m.feedback.settle()
	m.hud.dismiss_preview()
	m.touch.position = Vector2(-200,-200)
	require(g.terrain == theme and g.mode == layout and g.heroes[0].race == hero, "starting state")
	require(g.heroes[0].w == -1 and g.heroes[1].w == -1, "start unarmed")
	# Set a repeatable mid-game board. Commands below go through the real rules.
	g.turn = 12
	g.players[0].round = 7
	g.players[1].round = 6
	g.players[0].energy = 10
	g.players[0].cap = 10
	g.players[0].hand = [33+hero,4,32,13,15]
	g.heroes[0].ap = 3
	commands.clear()


func recruit(k, side, cell):
	require(g.free_cell(cell),["occupied or blocked",cell])
	var u = g.spawn(k,side,cell)
	u.ap = Cards.CARDS[k].ap
	u.birth = g.turn-1
	return u


func frames(count):
	for i in count:
		m._process(1./FPS)
		await process_frame


func issue(action, a, z):
	var before = commands.size()
	m.command(action,a,z)
	require(commands.size()==before+1, [action,a,z,m.wait,g.last])
	print("COMMAND ",g.terrain," ",g.mode," ",action," ",a," ",z," ",m.tick," ",m.wait)


func boards():
	m.quiet = true
	for theme in [0,4,5,7,1,2,3,6]:
		for size in [1,2,0]:
			prepare([2,1,0,5,0,1,2,5][theme],theme,size)
			var hero = g.heroes[0]
			var tag = "realm%d-size%d" % [theme,size]
			await frames(6)
			await still(tag+"-open")
			var basis = m.bodies[hero.id].get_child(0).get_child(0).global_basis.get_scale()
			issue("card",0,hero.z)
			await frames(28)
			for side in 2:
				var pool = [4,32,10,5,6,42,25,50]
				var n = 0
				for point in [38,29,48,20,30,21,47,56,19,46,28,55,57]:
					var z = point if side == 0 else 80-point
					if not g.free_cell(z): continue
					var actor = recruit(pool[n],side,z)
					actor.plate = 2 if n in [0,2] else 0
					n += 1
					if n == pool.size(): break
				require(n==pool.size(),["population",tag,n])
			m.sync()
			m.clear_focus()
			await frames(7)
			var model = m.bodies[hero.id].get_child(0).get_child(0)
			require(model.global_basis.get_scale().is_equal_approx(basis), ["scale",tag])
			await still(tag)
			print("BOARD ",tag," ",g.units.size())


# An uncluttered, default-camera take complements the dense and empty ones.
# Always frame the actual projected tile, never re-scale a figure to fit.
func lineup():
	m.quiet = true
	for r in [0,2,1,5]:
		prepare(r,{0:4,1:5,2:0,5:7}[r],1)
		var hero = g.heroes[0]
		issue("card",0,hero.z)
		await frames(33)
		var tag = "H"+str(r)
		var roster = {tag:hero}
		for k in [4,32]:
			var row = [21,20,22,19,30,29] if k==4 else [57,56,58,55,48,47]
			for z in row:
				if g.free_cell(z):
					roster[str(k)] = recruit(k,0,z)
					break
		require(roster.size()==3,["clear formation",tag])
		m.sync()
		m.clear_focus()
		await frames(9)
		await still("lineup-"+tag)
		var screen = root.get_texture().get_image()
		for key in roster:
			if key!=tag and r!=0: continue
			var center = m.cam.unproject_position(m.point(roster[key].z)+Vector3.UP*.60)
			# Use an identical native pixel crop at both revisions.
			var region = Rect2i(Vector2i(center)-Vector2i(154,86), Vector2i(308,172))
			require(Rect2i(Vector2i.ZERO,screen.get_size()).encloses(region),[key,"framing"])
			require(screen.get_region(region).save_png(directory.path_join(key+"-field.png"))==OK,key)
			saves += 1
			print("LINEUP ",key," ",region)


func battle():
	# No soundtrack in this test recording. The game's own action cues remain enabled.
	m.quiet = false
	for r in [0,2,1,5]:
		var arena = {0:4,1:5,2:0,5:7}[r]
		prepare(r,arena,1)
		var hero = g.heroes[0]
		var foe_z = 41 if r == 2 else 39
		var enemy = recruit(4,1,foe_z)
		enemy.plate = 1
		var ally = recruit(4,0,47 if r == 5 else 46)
		ally.hp = 3
		recruit(10,1,52 if r != 5 else 51)
		m.sync()
		await frames(15)
		issue("card",0,hero.z)
		await frames(32)
		if r == 5:
			issue("skill",-1,38)
			await frames(31)
		else:
			issue("walk",hero.z,38)
			await frames(31)
		issue("hit",hero.z,foe_z)
		await frames(44)
		if r == 5:
			issue("hit",hero.z,foe_z)
		else:
			issue("skill",-1,{0:46,1:47,2:41}[r])
		await frames(45)
		require(commands.size()==4 and m.cues.is_empty(),["events",r])
	for k in [4,32]:
		prepare(0,4,1)
		var from = 38
		var to = 42 if k==32 else 40
		var target = recruit(9 if k==32 else 4,1,to)
		recruit(5,0,28)
		m.sync()
		await frames(12)
		issue("card",g.players[0].hand.find(k),from)
		await frames(24)
		# Begin with a veteran for the movement and attack take.
		var actor = g.units[from]
		actor.birth = g.turn-1
		actor.ap = Cards.CARDS[k].ap
		issue("walk",from,39)
		await frames(32)
		issue("hit",39,to)
		await frames(45)
		require(target.hp < Cards.CARDS[target.k].hp and commands.size()==3,["hit",k])
	# Last point of durability. The command owns breakage and recovery.
	prepare(2,0,1)
	var elf = g.heroes[0]
	recruit(4,1,41)
	m.sync()
	issue("card",0,elf.z)
	await frames(30)
	elf.dur = 1
	await frames(10)
	issue("hit",elf.z,41)
	await frames(104)
	require(elf.w==-1 and m.held.is_empty(), "spent bow")
	# Run an unmodified puzzle through the real finishing blow.
	m.strategy = m.Campaign.PUZZLE
	m.stage = 1
	m.start(412,7)
	m.sound.music("")
	m.wait = 0.
	m.haste = false
	await frames(16)
	# 隔冰的两刃 changed with the second campaign. Follow its checked solution,
	# including the choice of landing tile, without shortening any cue.
	for step in preload("res://tests/chronicle_rules.gd").PLAYS[m.stage]:
		var count = commands.size()
		m.command.callv(step)
		require(commands.size()==count+1,["puzzle move",step,g.last])
		await frames(ceili(m.wait*FPS)+4)
	await frames(166)
	require(g.winner==0, "puzzle outcome")


# Magnify the live battle without UI for a slow inspection of contact.
# Only the camera and sampling clock change: Battle still executes one order.
func details(hazards = false):
	m.quiet = true
	m.hud.hide()
	var takes = ["trap","lethal"] if hazards else ["guard","build","push","bow","launch"]
	for take in takes:
		var k = {"guard":4,"build":32,"push":164,"bow":35,"launch":32,"trap":164,"lethal":164}[take]
		var deploying = take in ["guard","build"]
		var hammer = k==164
		var siege = take=="launch"
		prepare(2 if k==35 else 0,4,1)
		var hero = g.heroes[0]
		var from = 38 if deploying or siege else hero.z
		var z = 42 if siege else 38 if hammer else 40
		var shooter = recruit(32,0,from) if siege else hero
		var target
		if not deploying:
			target = recruit(4,1,z)
			if not siege:
				shooter.w = k
				shooter.dur = 3
			if hammer: target.shield = true
			else: g.grass = [from]
			if hazards:
				g.traps[z+1] = {"k":13,"s":0}
				if take=="lethal": target.hp = 2
		m.sync()
		var duration = .74 if deploying else 1.97
		var width = 3.30 if deploying else 5.28 if hammer else 7.32 if siege else 5.92
		var focus = m.point(from).lerp(m.point(hero.z),.28) if deploying else m.point(from).lerp(m.point(z),.72 if hammer else .5)
		focus += Vector3.UP * (.72 if deploying else .6 if hammer else .94)
		var direction = Vector3(.48,.42,1.) if deploying else Vector3(.17,.31,1.)
		var states = []
		var shown = false
		var start_hp = 0 if deploying else target.hp
		var rig
		for i in 120:
			if i==12:
				if deploying:
					issue("card",g.players[0].hand.find(k),from)
					shooter = g.units[from]
				else:
					if not hammer: require(g.concealed(shooter),"fire from cover")
					m.command("hit",from,z,hammer)
					require(commands.size()==1,[k,"hit command"])
				var unit = target if hammer else shooter
				rig = m.bodies[unit.id].get_child(0).get_child(0).get_meta("sculpt")
			m._process(duration/120.)
			m.cam.fov = rad_to_deg(2.*atan(width*9./(32.*11.)))
			m.cam.position = focus + direction.normalized()*11.
			m.cam.look_at(focus,Vector3.UP)
			if i>=12:
				if is_instance_valid(rig) and rig.motion_state not in states: states.append(rig.motion_state)
				for f in m.films:
					if f.kind=="shot" and f.body.visible:
						shown = true
						require(f.body.get_child(0).material_override!=m.status_fx.veil,"visible payload")
			await process_frame
		if deploying:
			require(&"Spawn" in states and states.back()==&"Idle",[k,states])
		elif hazards:
			var last = &"Death" if take=="lethal" else &"Hit"
			require(&"Guard" in states and states.find(last)>states.find(&"Guard"),[take,states])
			require(target.z==z+1 and not target.shield and target.hp==start_hp-Cards.CARDS[13].atk,"trap after knockback")
			require(is_instance_valid(rig)==(take!="lethal"),"correct retirement")
		elif hammer:
			require(&"Guard" in states and target.hp==start_hp and not target.shield and target.z==z+1,"ward and push")
		else:
			require(shown and target.hp<start_hp,[k,"projectile released"])
		print("DETAIL ",take," ",states)


func responses():
	m.quiet = false
	for kind in ["ward","armour","heal","death"]:
		prepare(0,4,1)
		var h = g.heroes[0]
		var u = recruit(4,0 if kind=="heal" else 1,38)
		if kind=="ward": u.shield = true
		if kind=="armour": u.plate = 3
		if kind in ["heal","death"]: u.hp = 1
		if kind=="death":
			h.w = 34
			h.dur = 3
		m.sync()
		m.zoom = 1.79
		m.zoom_goal = m.zoom
		m.pan_offset = m.point(38)-m.point(40)
		m.position_view()
		var rig = m.bodies[u.id].get_child(0).get_child(0).get_meta("sculpt")
		var states = []
		var hp = u.hp
		await frames(18)
		if kind=="heal": issue("skill",-1,u.z)
		else: issue("hit",h.z,u.z)
		for i in 72:
			m._process(1./FPS)
			if is_instance_valid(rig) and rig.motion_state not in states:
				states.append(rig.motion_state)
			await process_frame
		if kind=="death":
			require(not is_instance_valid(rig) and not g.units.has(38),"fallen guard")
		elif kind=="heal":
			require(u.hp>hp and &"Heal" in states,["blessing",states])
		else:
			require(u.hp==hp and &"Guard" in states,[kind,states])
		print("STATE ",kind," ",states)


func turntable():
	for key in CAST:
		select(key)
		var engine = key=="32"
		for i in 168:
			room.at = float(i)/360.
			room.sample()
			frame(TAU*i/168.,1.43 if engine else 1.76,Vector3(0.,.51 if engine else .62,0.),.24 if engine else .09)
			room.figure.cloth.update(room.figure,1./FPS,true)
			await process_frame


func relocate(hero, z):
	require(g.free_cell(z),["finale square",z])
	g.units.erase(hero.z)
	hero.z = z
	g.units[z] = hero
	m.bodies[hero.id].position = m.point(z)


func finales():
	m.quiet = false
	for victim in [0,1,2,5]:
		var r = {0:1,1:0,2:5,5:2}[victim]
		prepare(r,{0:4,1:5,2:0,5:7}[victim],1,victim)
		var h = g.heroes[0]
		var v = g.heroes[1]
		require(v.race==victim,"finale identity")
		relocate(h,38 if r==2 else 39)
		relocate(v,40)
		h.w=33+r
		v.w=33+victim
		h.dur=2
		v.dur=2
		v.hp=1
		m.sync()
		await frames(18)
		issue("hit",h.z,v.z)
		require(g.winner==0 and not g.units.has(v.z),"defender defeated")
		# Pin the optional variation before the hold expires. No deck RNG.
		var sampled = false
		for i in 177:
			for film in m.films:
				if film.kind=="fall" and not film.has("variant"):
					film.variant = 0 if victim==0 else 1
					sampled = true
			await frames(1)
		require(sampled and m.retired.is_empty() and m.cues.is_empty(),["finale recovery",victim])
		print("FINALE ",victim)


func catalogue(before, after):
	# Compose unretouched cells from two runs of sheet.gd -- audit. The
	# atlas order differs from D.LIST; never index the pictures by card ID.
	var order = Cards.ARMY + Cards.BUILDINGS + Cards.WEAPONS + Cards.SPELLS
	const CELL = 404
	var saved = {}
	for page in ceili(order.size()/8.):
		var filename = "audit%02d.png"%page
		var left = Image.load_from_file(before.path_join(filename))
		var right = Image.load_from_file(after.path_join(filename))
		if not left or not right or left.get_size()!=Vector2i(CELL,CELL)*4 or right.get_size()!=left.get_size():
			require(false,filename)
			return
		var sheet = Image.create(CELL*6,CELL*4,false,Image.FORMAT_RGB8)
		left.convert(Image.FORMAT_RGB8)
		right.convert(Image.FORMAT_RGB8)
		sheet.fill(Color("101928"))
		for i in mini(8,order.size()-8*page):
			var k = order[page*8+i]
			require(not saved.has(k),"repeated card")
			saved[k]=page
			var start = Vector2i((i%2)*2,i/2)*CELL
			var dst = Vector2i((i%2)*3,i/2)*CELL
			for j in 3:
				var data = right if j==2 else left
				var rect = Rect2i(start+Vector2i.RIGHT*(0 if j==0 else CELL),Vector2i(CELL,CELL))
				var name0 = "%d-%s.png"%[k,["art","old","new"][j]]
				require(data.get_region(rect).save_png(directory.path_join(name0))==OK,name0)
				sheet.blit_rect(data,rect,dst+Vector2i.RIGHT*CELL*j)
				saves += 1
		require(sheet.save_png(directory.path_join(filename))==OK,filename)
		saves += 1
	require(saved.size()==Cards.LIST.size(),"full catalogue")


func run():
	var args = OS.get_cmdline_user_args()
	if args.size()==4 and args[1]=="catalogue":
		directory = args[0]
		DirAccess.make_dir_recursive_absolute(directory)
		catalogue(args[2],args[3])
		print("ATLAS_OK ",saves," images ERRORS ",errors)
		quit(1 if errors else 0)
		return
	if args.size()<2 or DisplayServer.get_name()=="headless":
		printerr("Use a graphics device and -- OUTPUT plates|boards|lineup|actions|battle|turntable|finales|fitting|responses|details|seams|traps")
		quit(1)
		return
	directory = args[0]
	DirAccess.make_dir_recursive_absolute(directory)
	if "plates" in args or "actions" in args or "turntable" in args or "fitting" in args or "seams" in args:
		room = Review.new()
		root.add_child(room)
		room.set_process(false)
		room.panel.hide()
		if "plates" in args: await plates()
		if "seams" in args: await seams()
		if "actions" in args: await actions()
		if "turntable" in args: await turntable()
		if "fitting" in args: await fitting()
		room.free()
	if "boards" in args or "lineup" in args or "battle" in args or "finales" in args or "responses" in args or "details" in args or "traps" in args:
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		m.set_process(false)
		m.quiet = true
		m.profile.volatile_mode = true
		m.haste = false
		m.animals = true
		g = m.g
		m.executed.connect(func(cmd): commands.append(cmd))
		if "boards" in args: await boards()
		if "lineup" in args: await lineup()
		if "battle" in args: await battle()
		if "finales" in args: await finales()
		if "responses" in args: await responses()
		if "details" in args: await details()
		if "traps" in args: await details(true)
		# The real shutdown drains playback threads on their own clock.
		# This is especially important when the render clock is accelerated.
		await m.finish()
	print("STUDY_OK ",saves," images ERRORS ",errors)
	quit(1 if errors else 0)
