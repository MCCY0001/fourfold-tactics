extends SceneTree
## Geometric and event contracts. See study.gd for the corresponding GPU plates and films.
const D = preload("res://data/cards.gd")
const W = preload("res://data/wardrobe.gd")
const Review = preload("res://src/ui/figure_review.gd")
const Models = preload("res://src/world/models.gd")
const Gait = preload("res://src/world/locomotion.gd")
const Motion = preload("res://src/world/weapon_motion.gd")
const Subjects = preload("res://src/world/character_motion.gd")
const Devices = preload("res://src/world/board_devices.gd")
const Spell = preload("res://src/ui/spell_fx.gd")
var errors = 0
var checks = 0
var m
var g
var room
var worst_slide = 0.
var worst_floor = 0.
var worst_knee = 1.
var worst_arm = 1.
var worst_grip = 0.
var longest_step = []
var longest_reach = []
var collision_cache = {}
var clearance_poses = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func expect(ok, detail):
	checks += 1
	if not ok:
		errors += 1
		if errors<12: printerr("FAIL ",detail)


func mesh_count(f):
	var count = 0
	for part in f.find_children("*","MeshInstance3D",true,false):
		if part.visible:
			count += part.mesh.surface_get_array_len(0)/3
	return count


func identities():
	for k in D.ARMY:
		var unit = {"k":k,"s":0,"w":-1}
		var actor = room.artist.actor(unit,true)
		var f = actor.get_meta("sculpt")
		expect(f.study==(k in Subjects.SUBJECTS),[k,"no donor leakage"])
		if f.study:
			var close = room.artist.actor(unit,false)
			var original = close.get_meta("sculpt")
			var count = mesh_count(f)
			var full = mesh_count(original)
			print("GEOMETRY ",k," close ",full," board ",count)
			expect(count<full*.65,[k,"working distance budget"])
			expect(f.basis.is_equal_approx(original.basis),[k,"world basis"])
			for joint in original.joints:
				if joint=="skull":
					var neck = Vector3(0.,f.FRAME[f.race][1]+26.,0.)
					var a = f.joints.skull.transform
					var b = original.joints.skull.transform
					expect((a*neck).distance_to(b*neck)<.002,"same neck socket")
					expect(absf(a.basis.z.angle_to(b.basis.z)-.148)<.001,"board gaze")
					continue
				expect(joint in f.joints and f.joints[joint].transform.is_equal_approx(original.joints[joint].transform),[k,"field pose",joint])
			if k == 4:
				expect(f.standing.visible and f.leg_parts.size() == 6, "baked stance")
				var xf = Transform3D(Basis.IDENTITY, Vector3.UP * .035)
				for side in ["leg1","leg-1"]:
					f.pose(side, xf)
					expect(not f.standing.visible and f.leg_parts.all(func(p):return p.visible),"articulate both knees")
					expect(mesh_count(f)==count,"same geometry when stepping")
				f.pose("leg1",Transform3D.IDENTITY)
				expect(not f.standing.visible,"one boot in flight")
				f.pose("leg-1",Transform3D.IDENTITY)
				expect(f.standing.visible and f.leg_parts.all(func(p):return not p.visible),"feet settled")
				f.collapse(.28)
				expect(not f.standing.visible and mesh_count(f)==count,"separate on collapse")
			close.free()
		actor.free()
	var phantom = room.artist.actor({"k":4,"s":1,"w":-1,"phantom":true},true)
	expect(not phantom.get_meta("sculpt").study,"phantom is a different creature")
	phantom.free()
	for r in 8:
		for n in 6:
			var look = [n,(n+4)%6,(n+1)%6,(n+2)%6,(n+3)%6,(n+5)%6]
			expect(W.valid(look,r) and W.expand(W.compact(look),r)==look,[r,look,"IDs remain permanent"])
			var mesh = room.artist.actor({"k":12,"race":r,"w":-1,"look":look,"s":n%2})
			var actor = mesh.get_meta("sculpt")
			expect(actor.study==(r in Subjects.HEROES) and not actor.joints.has("grip"),[r,"empty hands"])
			for slot in 6:
				var prefix = "%d%d."%[slot,W.shapes(r,look)[slot]]
				var bank = actor.library("h%d"%r)
				var keys = bank.keys().filter(func(key): return key.begins_with(prefix))
				expect(not keys.is_empty(),[r,"slot",slot])
				for key in keys:
					var label = key.get_slice(".",1)
					expect(actor.joints[label].get_children().any(func(part):return part.mesh==bank[key]),[r,key])
			mesh.free()


func rig(r,gear,mode):
	room.actor = r
	room.gear = gear
	room.mode = mode
	room.rebuild()
	room.play = false
	return room.figure


func inspect_hands(f, label):
	var j = f.joints
	for side in [1,-1]:
		var suffix = str(side)
		var upper = j["upper"+suffix]
		var lower = j["lower"+suffix]
		var palm = j["palm"+suffix]
		var frame = f.FRAME[f.race]
		expect((upper.transform*(Vector3.UP*60.)).distance_to(lower.position)<.002,[label,"elbow"])
		var pivot = Vector3(0,10,0) if f.relaxed[side] else Vector3(-5,-5,-14)
		expect((lower.transform*(Vector3.UP*60.)).distance_to(palm.transform*pivot)<.002,[label,"wrist"])
		var span = maxf(upper.basis.y.length()*60./frame[2],lower.basis.y.length()*60./frame[3])
		if span>worst_arm:
			worst_arm = span
			longest_reach = [label,side]
		if j.has("pauldron"+suffix):
			var pin = Vector3((frame[0]-14.)*side,frame[1]+9.,0.)
			var offset = j["pauldron"+suffix].transform*pin-j.torso.transform*pin
			expect(offset.length()<7.6,[label,"shoulder buckle",offset])
	if j.has("grip"):
		var drift = j.grip.position.distance_to(j.palm1.position)
		if f.weapon in f.HEAVY:
			drift = maxf(drift,(j.grip.transform*(Vector3.DOWN*f.support)).distance_to(j["palm-1"].position))
		if f.weapon in f.TWIN:
			drift = maxf(drift,j.second.position.distance_to(j["palm-1"].position))
		if f.weapon==20:
			# The near stock pin is a cylinder centred on (-33, y, -5).
			drift = maxf(drift,(j.grip.transform*Vector3(-33,7,-5)).distance_to(j["palm-1"].position))
		if j.has("shield"):
			drift = maxf(drift,(j.shield.transform*(Vector3.FORWARD*21.)).distance_to(j["palm-1"].position))
		worst_grip = maxf(worst_grip,drift)
		expect(drift<.002,[label,"grip",drift])


func posing():
	for r in Subjects.HEROES:
		var bare = {"k":12,"s":0,"w":-1,"race":r,"look":0}
		var a = room.artist.actor(bare,true)
		var b = room.artist.actor(bare)
		var board = a.get_meta("sculpt")
		var close = b.get_meta("sculpt")
		var hand = board.joints.palm1.get_child(0)
		var wrist = board.joints.palm1.transform
		board.curl_fingers(1,1.)
		expect(hand.get_blend_shape_value(0)>.99,"board fist")
		close.idle(2.,true)
		board.idle(2.,true)
		expect(hand.get_blend_shape_value(0)==0.,"board hand relaxes")
		expect(close.joints.palm1.get_child(0).get_blend_shape_value(0)>.07,"close idle fingers")
		expect(not wrist.is_equal_approx(board.joints.palm1.transform),"board idle wrist")
		a.free()
		b.free()
		var first = rig(r,33+r,0)
		var second = room.artist.actor({"k":12,"s":1,"w":33+r,"race":r,"look":0})
		var other = second.get_meta("sculpt")
		expect(other.expression.mesh==first.expression.mesh,"shared face resource")
		first.emote(.0,.0,1.)
		other.emote(1.)
		expect(first.expression.get_blend_shape_value(2)>.99 and other.expression.get_blend_shape_value(2)==0.,"private face")
		second.free()
		for gear in [-1]+D.WEAPONS:
			for mode in [1,2,6,7]:
				var f = rig(r,gear,mode)
				for i in 49:
					room.at = i/48.
					room.sample()
					inspect_hands(f,[r,gear,mode,i])
				expect(not f.hitting and not f.wincing,[r,"recovery"])
				if mode==7:
					room.at = .42
					room.sample()
					var turn = room.body.global_transform
					room.at = 1.
					room.sample()
					room.sample()
					room.at = .42
					room.sample()
					expect(room.body.global_transform.is_equal_approx(turn),[r,"idempotent cast"])
		var f = rig(r,33+r,8)
		for t in [.11, .45, f.CATCH, .83, 1.]:
			room.at = t
			room.sample()
			if t>=f.CATCH: inspect_hands(f,[r,"equip",t])
		f.hurt(.25,1.)
		f.cast(.5,true,false,0.,r)
		expect(f.expression.get_blend_shape_value(3)>.97,[r,"wound wins"])
		f.hurt(1.,1.)
		f.cast(1.)
		expect(f.motion_state==&"Idle" and not f.hitting,"cast recovery")
	for mode in [0,1,2,9,10]:
		var f = rig(8+D.ARMY.find(4),-1,mode)
		for i in 25:
			room.at = i/24.
			room.sample()
			inspect_hands(f,[4,mode,i])


func fitting():
	for race in 8:
		room.choose("select"+str(race))
		room.choose("mode2")
		room.at = .43
		room.play = false
		room.sample()
		var prior = room.figure.joints.grip.transform
		room.choose("mix")
		for slot in 6:
			var owned = W.items(race,slot).keys()
			var seen = {}
			for id in owned:
				var worn = W.expand(room.suit,race)
				seen[worn[slot]] = true
				room.choose("slot"+str(slot))
				expect(is_equal_approx(room.at,.43) and not room.play,"hold fitting frame")
				expect(prior.is_equal_approx(room.figure.joints.grip.transform),[race,slot,id,"same grip"])
				var current = W.expand(room.suit,race)
				current[slot] = worn[slot]
				expect(current==worn,"other slots untouched")
			expect(seen.size()==owned.size() and seen.size()==6,[race,slot,"permanent IDs"])
		room.choose("mix")
		room.choose("suit3")
		expect(room.suit==3 and is_equal_approx(room.at,.43),"back to complete outfit")
	room.choose("select0")
	expect(room.suit==0 and room.gear==33,"outfit reset")


# Offline diagnostics only. Use neutral triangles at their live joint
# transforms. These tests cannot see deformed bangs, cloth or blink shapes.
func collision_data(mesh):
	if collision_cache.has(mesh): return collision_cache[mesh]
	var faces = mesh.get_faces()
	var surface = TriangleMesh.new()
	expect(not faces.is_empty() and surface.create_from_faces(faces),"collision mesh")
	var edges = PackedVector3Array()
	var seen = {}
	for i in range(0,faces.size(),3):
		for j in 3:
			var a = faces[i+j]
			var b = faces[i+(j+1)%3]
			if a==b: continue
			if not seen.has(a): seen[a]={}
			if b in seen[a] or (b in seen and a in seen[b]): continue
			seen[a][b]=true
			edges.append(a)
			edges.append(b)
	var entry = {"surface":surface, "lines":edges, "bounds":mesh.get_aabb()}
	collision_cache[mesh]=entry
	return entry


# A back item may meet the coat through a pole socket or wing hinge.
# Check actual neutral triangles at the current pose, in both directions.
func mating_edges(a, b, relative):
	if not (relative*a.bounds).intersects(b.bounds): return false
	var lines = relative*a.lines
	for i in range(0,lines.size(),2):
		if b.bounds.intersects_segment(lines[i],lines[i+1])==null: continue
		if not b.surface.intersect_segment(lines[i],lines[i+1]).is_empty(): return true
	return false


func touches_joint(f, first, second):
	var from = f.joints.get(first)
	var to = f.joints.get(second)
	if not from or not to: return false
	for left in from.get_children():
		for right in to.get_children():
			var a = collision_data(left.mesh)
			var b = collision_data(right.mesh)
			var relative = (to.transform*right.transform).affine_inverse()*(from.transform*left.transform)
			if mating_edges(a,b,relative) or mating_edges(b,a,relative.affine_inverse()):
				return true
	return false


func back_items():
	var total = 0
	for race in Subjects.HEROES:
		room.actor = race
		room.gear = 33+race
		room.mode = 2
		for id in W.items(race,5):
			if id == 0: continue
			room.suit = [0,0,0,0,0,id]
			for field in [false,true]:
				room.rebuild(field)
				var f = room.figure
				var item = f.joints.get("carry",f.joints.get("cape"))
				expect(item and touches_joint(f,item.name,"torso"),[race,id,field,"back attachment"])
				if f.joints.has("carry") and f.joints.has("cape"):
					expect(touches_joint(f,"cape","carry"),[race,id,"cloth to frame"])
				if race==5:
					expect(touches_joint(f,"tail","skirt"),[race,id,"tail root"])
				room.at = room.film.release/room.film.len
				room.sample()
				expect(item and item.transform.is_equal_approx(f.joints.torso.transform),[race,id,"load follows shoulders"])
				for part in ["carry","cape","tail"]:
					expect(not touches_joint(f,part,"skull"),[race,id,part,"head clearance at release"])
				total += 1
	room.suit = 0
	collision_cache.clear()
	expect(total==40,"twenty alternate backs at both distances")
	print("BACK_ITEMS ",total," assemblies")


func test_clearance(f, label):
	var head = f.joints.skull
	var skull = head.transform.affine_inverse()
	for id in ["grip","second","shield","ammo","string1","string-1","palm1","palm-1"]:
		var moving = f.joints.get(id)
		if not moving or not moving.visible: continue
		var relative = skull*moving.transform
		for part in moving.get_children():
			if not part.visible: continue
			var source = collision_data(part.mesh)
			var bounds = relative*source.bounds
			for piece in head.get_children():
				var target = collision_data(piece.mesh)
				if not bounds.intersects(target.bounds): continue
				var lines = relative*source.lines
				for i in range(0,lines.size(),2):
					if target.bounds.intersects_segment(lines[i],lines[i+1])==null: continue
					var hit = target.surface.intersect_segment(lines[i],lines[i+1])
					if not hit.is_empty():
						expect(false,[label,id,"head clearance",hit.position])
						return
	clearance_poses += 1


func clearance():
	var before = clearance_poses
	for actor in Subjects.HEROES+[8+D.ARMY.find(4)]:
		room.actor=actor
		room.suit=0
		for field in [false,true]:
			for gear in ([33+actor,-1] if actor<8 else [-1]):
				room.gear=gear
				var actions = [0,1,2,3,6,7,8,10] if actor<8 else [0,1,2,3,9,10]
				for action in actions:
					if actor<8 and gear<0 and action not in [0,1,2,6,7]: continue
					room.mode = action
					room.rebuild(field)
					var steps = 48 if action==0 else 96
					for i in steps+1:
						room.at=i/float(steps)
						room.sample()
						if action==8 and room.at<room.figure.CATCH: continue
						test_clearance(room.figure,[actor,field,gear,action,i])
	collision_cache.clear()
	print("CLEARANCE ",clearance_poses-before," poses")


# Off-class equipment must clear the head, not merely hit the palm marker.
# Include the returning hook below the beard and the opposite twin-blade lead.
func alternate_equipment():
	var probes = [
		[2,0,0,.38], [1,1,2,.51], [2,2,2,.48], [0,3,2,.25],
		[1,17,0,.28], [1,18,2,35./48.], [2,19,2,.66], [2,20,2,.57],
		[1,33,0,.52], [2,34,7,.52], [1,35,2,.53], [1,36,2,.36],
		[5,37,2,.23], [1,38,2,.58], [2,39,6,.42], [5,40,2,.3],
		[2,99,1,.55], [1,104,2,.63], [5,116,0,.4], [1,122,7,.42],
		[0,147,2,.46], [2,159,2,.5], [1,162,2,.48], [2,164,2,.56], [0,171,2,.44], [1,181,2,.44],
	]
	var before = clearance_poses
	var covered = {}
	room.suit = 0
	for probe in probes:
		room.actor = probe[0]
		room.gear = probe[1]
		room.mode = probe[2]
		covered[room.gear] = true
		for board in [false,true]:
			room.rebuild(board)
			var f = room.figure
			if f.weapon in f.TWIN:
				room.film.reverse = true
			room.at = probe[3]
			room.sample()
			inspect_hands(f,probe)
			test_clearance(f,probe)
	expect(clearance_poses-before==probes.size()*2,"all weapon and face probes")
	expect(covered.size()==D.WEAPONS.size() and D.WEAPONS.all(func(k):return covered.has(k)),"every weapon")
	for r in Subjects.HEROES:
		for id in [20,122]:
			var f = rig(r,id,8)
			room.at = f.CATCH
			room.sample()
			var preview = Models.Sculpt.new()
			preview.weapon_preview(id,r)
			expect(preview.joints.grip.transform.is_equal_approx(f.joints.grip.transform),[r,id,"crossbow catch"])
			inspect_hands(f,[r,id,"crossbow catch"])
			(preview as Node3D).free()
	print("ALTERNATE_EQUIPMENT ",clearance_poses-before," poses, ",covered.size()," weapons")
	collision_cache.clear()


func route(r,side,layout):
	var soldier = r<0
	var unit = {"k":4 if soldier else 12,"s":side,"race":r,"w":-1 if soldier else 33+r,"look":0}
	var actor = room.artist.actor(unit,true)
	var body = Node3D.new()
	var pivot = Node3D.new()
	body.add_child(pivot)
	body.add_child(Node3D.new())
	pivot.add_child(actor)
	root.add_child(body)
	var f = actor.get_meta("sculpt")
	pivot.scale = Vector3.ONE*[.94,1.13,1.19][layout]
	var distance = 1. if layout==0 else 9./7.
	var film = {"body":body}
	var targets = [Vector3.RIGHT*distance,Vector3(1,0,-1)*distance,Vector3(2,0,-2)*distance]
	Gait.prepare(film,targets)
	var positions = {}
	for j in 241:
		var u = j/240.
		Gait.sample(room.artist,film,(film.wind_time+film.travel_time*u)/film.len)
		for s in [-1,1]:
			var id = str(s)
			var x = -s*f.FRAME[f.race][4]
			var leg = f.joints["shin"+id]
			var foot = f.joints["leg"+id]
			var knee = Subjects.knee_socket(f,s)
			var ankle = Vector3(-s*f.ankle_socket(),24,0)
			var hip = Vector3(x*.68,86.+f.HIP_LIFT[f.race],0.)
			expect((f.joints["thigh"+id].transform*hip).distance_to(hip)<10.01,"hip stays inside coat")
			expect((leg.transform*ankle).distance_to(foot.transform*ankle)<.003,[r,"ankle"])
			expect((leg.transform*knee).distance_to(f.joints["thigh"+id].transform*knee)<.003,[r,"knee"])
			var length = (leg.transform*knee-leg.transform*ankle).length()/(knee-ankle).length()
			if length>worst_knee:
				worst_knee=length
				longest_step = [r,side,layout,u,s,leg.transform*ankle]
			var sole = foot.to_global(Vector3(ankle.x,0.,0.))
			var parameter = body.position.distance_to(film.segments[mini(2,floori(u*3))].start)
			var offset = film.segments[mini(2,floori(u*3))].offset
			var cycle = (parameter+offset)/film.contacts.step
			if absf(cycle-roundf(cycle))<Subjects.STANCE-.012 and (int(roundf(cycle))%2==1)==(s==1):
				worst_floor = maxf(worst_floor,absf(sole.y))
				if positions.has(s):
					worst_slide = maxf(worst_slide,positions[s].distance_to(sole))
				positions[s] = sole
			else:
				positions.erase(s)
	Gait.sample(room.artist,film,1.)
	expect(body.position.is_equal_approx(targets.back()) and pivot.position.is_zero_approx(),"final tile")
	body.free()


func start(r=2,layout=1,realm=0):
	m.layout = layout
	m.profile.hero = r
	m.deck = 0
	m.opponent = 4
	m.start(412,realm)
	m._process(2.)
	m.wait = 0.
	m.clear_focus()
	g.obstacles = []
	g.grass = []
	g.heroes[0].ap = 3
	return g.heroes[0]


func model(u):
	return m.bodies[u.id].get_child(0).get_child(0)


func scale_contract():
	for size in 3:
		var h = start(0,size)
		var target = h.z+1
		var actor = model(h)
		var start_basis = actor.global_basis
		var figure = actor.get_meta("sculpt")
		expect(not figure.joints.has("grip"),"unarmed start")
		var reference = D.FIGURE_SCALE[12]*m.board_scale()
		expect(is_equal_approx(reference,actor.global_basis.x.length()),"fixed hero scale")
		for i in 2:
			var shoe = figure.joints["leg"+str(i*2-1)]
			expect(absf(shoe.global_position.y - m.point(h.z).y)<.0001,"ground plane")
		var adjacent = g.spawn(4,0,target)
		m.sync()
		expect(actor.global_basis.is_equal_approx(start_basis),"neighbour")
		for point in [40,41,38,31,39,49,50,28,29,30,32,33,47,48,51,56,57,58,59,60]:
			if g.free_cell(point): g.spawn(32 if point%2 else 10,point%2,point)
		m.sync()
		m.zoom = 1.47
		m.pan_offset = Vector3(1.,0.,-.6)
		m.position_view()
		expect(actor.global_basis.is_equal_approx(start_basis),"density / camera")
		g.hit(adjacent.z,20,true)
		m.play_events("effect",{},1.)
		m._process(.8)
		expect(actor.global_basis.is_equal_approx(start_basis) and not g.units.has(target),"loss / scale")
		await process_frame


func borrowed_bows():
	var rack = Models.Sculpt.library("weapons")
	for k in [58,114,12]:
		var unit = {"k":k,"s":0,"w":147 if k==12 else -1,"race":2,"look":0}
		var actor = room.artist.actor(unit,true)
		var f = actor.get_meta("sculpt")
		expect(f.joints.ammo.get_child(0).mesh==rack["w1.ammo"],[k,"original arrow"])
		expect(f.joints.string1.get_child(0).mesh==rack["w1.string"],[k,"original string"])
		actor.free()
	for k in [35,147]:
		var prop = Models.Sculpt.new()
		prop.weapon_preview(k)
		var prefix = "w35." if k==35 else "w1."
		expect(prop.joints.ammo.get_child(0).mesh==rack[prefix+"ammo"],[k,"preview arrow"])
		expect(prop.joints.string1.get_child(0).mesh==rack[prefix+"string"],[k,"preview string"])
		prop.queue_free()


func landings():
	# Sample the end of the production frame. Idle runs after advance_visuals.
	for fast in [false,true]:
		m.haste = fast
		for k in [4,32]:
			var hero = start(0)
			var origin = hero.z
			g.players[0].energy = 10
			g.players[0].hand = [k]
			var z = g.targets(k,0)[0]
			m.command("card",0,z)
			var f = model(g.units[z]).get_meta("sculpt")
			var film = m.films.filter(func(item): return item.kind=="deploy")[0]
			for t in [.38,.82]:
				m._process(film.at + film.len * t - m.tick)
				expect(f.motion_state==&"Spawn",[k,fast,t,"deploy survived idle"])
				if k==4:
					var y = (f.joints.torso.transform*Vector3(0,98,0)).y
					expect(y>99. if t<.5 else y<87.,[fast,t,y,"brace"])
					if t>.5:
						expect(not f.standing.visible,"knees take the weight")
						for s in [-1,1]:
							var ankle = Vector3(-s*f.ankle_socket(),24.,0.)
							var leg = f.joints["leg"+str(s)]
							expect(leg.transform.is_equal_approx(Transform3D.IDENTITY),"planted boot")
							expect((f.joints["shin"+str(s)].transform*ankle).distance_to(ankle)<.002,"fixed ankle")
					inspect_hands(f,"deploy")
				else:
					expect(absf(f.joints.arm.rotation.x)>.09,[fast,t,"throwing arm"])
			m._process(.35)
			expect(f.motion_state==&"Idle" and film not in m.films,[k,fast,"deploy settled"])
			if k==4: expect(f.standing.visible,"legs at rest")
			expect(g.units[z].k==k and g.heroes[0].z==origin,"deployment preserved")
			await process_frame
	m.haste = false


func turning_stride():
	# A short first step on a right-angle path can rotate the thigh by
	# less than a milliradian. Check both ends in sculpt space, including
	# the first few frames after the turn into the route.
	for item in [[0,1],[2,2],[1,0],[5,1],[-1,2]]:
		var r = item[0]
		var u = start(maxi(0,r),item[1])
		if r < 0:
			u = g.spawn(4,0,u.z+1)
			u.birth = g.turn-1
			u.ap = D.CARDS[4].ap
			m.sync()
		var f = model(u).get_meta("sculpt")
		var target = u.z+10
		var path = g.routes(u).get(target,[])
		expect(path==[u.z+1,target],[r,"two orthogonal steps",path])
		m.command("walk",u.z,target)
		var gap = 0.
		var stretch = 0.
		for i in 135:
			m._process(1./90.)
			for s in [-1,1]:
				var id = str(s)
				var knee = Subjects.knee_socket(f,s)
				var ankle = Vector3(-s*f.ankle_socket(),24.,0.)
				var shin = f.joints["shin"+id].transform
				gap = maxf(gap,(shin*knee).distance_to(f.joints["thigh"+id].transform*knee))
				gap = maxf(gap,(shin*ankle).distance_to(f.joints["leg"+id].transform*ankle))
				stretch = maxf(stretch,absf((shin*knee).distance_to(shin*ankle)/knee.distance_to(ankle)-1.))
		expect(gap<.003 and stretch<.025,[r,"knee and ankle",gap,stretch])
		expect(u.z==target and m.bodies[u.id].position.is_equal_approx(m.point(target)),[r,"corner arrival"])
		await process_frame


func healing_to_walk():
	# Accept a move on the first legal tick after a blessing. Its first
	# stride owns the shoulders even if the recovery pulse has time left.
	for fast in [false,true]:
		var h = start(0)
		m.haste = fast
		g.players[0].energy = 10
		g.players[0].round = 7
		var u = g.spawn(4,0,h.z+1)
		u.ap = 3
		u.birth = g.turn-1
		u.hp -= 2
		m.sync()
		var piece = model(u)
		var f = piece.get_meta("sculpt")
		m.command("skill",-1,u.z)
		expect(m.wait>0. and u.hp==g.maxhp(u),"blessing accepted")
		m._process(m.wait)
		expect(m.wait<=0. and f.motion_state==&"Heal","healing tail")
		var z = u.z+9
		m.command("walk",u.z,z)
		expect(u.z==z and piece.has_meta("walking"),"immediate move")
		m._process(.0125)
		expect(f.reaction==Vector2.ZERO and f.motion_state!=&"Heal",[fast,"stride priority",f.motion_state,f.reaction])
		m._process(1.)
		expect(f.motion_state==&"Idle" and not piece.has_meta("walking"),"stride settled")
		await process_frame
	m.haste=false


func ward_push():
	# The hit is anchored to the original cell even though the defender has
	# already moved. Unknown cover behind a defender forbids the push.
	for terrain in ["open","cover","trap","lethal"]:
		var cover = terrain=="cover"
		var trap = terrain in ["trap","lethal"]
		for fast in [false,true]:
			var hero = start(0)
			m.haste = fast
			hero.w = 164
			hero.dur = 3
			var z = hero.z+1
			var u = g.spawn(4,1,z)
			if terrain=="lethal": u.hp = 2
			if trap: g.traps[z+1] = {"k":13,"s":0}
			var hp = u.hp
			u.shield = true
			if cover: g.grass = [z+1]
			m.sync()
			var f = model(u).get_meta("sculpt")
			if not fast: m._process(.01)
			m.command("hit",hero.z,z,true)
			expect(not u.shield and u.z==z+int(not cover),"ward and legal push")
			expect(u.hp==(hp-D.CARDS[13].atk if trap else hp),["trap after ward",u.hp,hp])
			expect(g.units.has(u.z)==(terrain!="lethal"),"death determined by rule")
			var strikes = m.cues.filter(func(c): return c.event.has("strike"))
			expect(strikes.size()==1 and strikes[0].event.z==z,"original impact cell")
			if strikes.is_empty(): continue
			expect(strikes[0].event.blocked_by==u.id,"ward follows defender")
			m._process(strikes[0].time-m.tick-.001)
			var body = m.bodies[u.id]
			expect(body.has_node("Ward") and not body.get_node("Ward").is_queued_for_deletion(),"shell through windup")
			expect(f.reaction==Vector2.ZERO,"push cannot fire block early")
			m._process(.002)
			var shell = body.get_node_or_null("Ward")
			expect(shell==null or shell.is_queued_for_deletion(),"shell spent at contact")
			var reacted = false
			var death = false
			var triggered = false
			for i in 112:
				m._process(.0125)
				if not triggered and f.motion_state==&"Guard": reacted = true
				if f.motion_state==&"Death": death = true
				if not triggered and m.trace.any(func(event): return event[0]=="trigger"):
					triggered = true
					expect(reacted,"block before the trap")
			expect(triggered==trap and reacted,[terrain,fast,"public ward"])
			expect(death==(terrain=="lethal"),[terrain,fast,"correct retirement"])
			if not death:
				expect(f.motion_state==&"Idle" and f.reaction==Vector2.ZERO,"push settled")
			else:
				expect(not m.bodies.has(u.id), "fallen guard no longer occupies the board")
				m._process(.55)
			await process_frame
			expect(is_instance_valid(body)==(terrain!="lethal"),"victim lifetime")
	m.haste = false


func responses():
	# The unit is present in all three setups. Check the real rule result,
	# the publicly visible reaction, and its expiry on the presentation clock.
	for kind in ["armour","ward","ward-fast","heal","private"]:
		var h = start(0)
		m.haste = kind=="ward-fast"
		var z = h.z+1 if kind!="private" else 40
		var u = g.spawn(4,1,z)
		if kind in ["armour","private"]: u.plate=3
		if kind.begins_with("ward"): u.shield=true
		if kind=="heal": u.hp-=2
		if kind=="private": g.grass=[z]
		m.sync()
		var f = model(u).get_meta("sculpt")
		var hp = u.hp
		var seen = []
		if kind.begins_with("ward"):
			if m.haste:
				m._process(.01)
				expect(m.bodies[u.id].has_node("Ward"),"existing ward")
			m.command("hit",h.z,z)
			expect(not u.shield,"ward spent")
			expect(f.reaction==Vector2.ZERO,"no block before contact")
		else:
			g.events.clear()
			if kind=="heal":
				expect(g.heal(u,1),"actual healing")
			else:
				g.hit(z,1)
				expect(u.plate==2,"plate absorbed hit")
			m.play_events("effect",{},1.)
		for frame in 112:
			m._process(.0125)
			if f.motion_state not in seen: seen.append(f.motion_state)
		expect(u.hp==hp+int(kind=="heal"),[kind,"resolved health"])
		expect(f.motion_state==&"Idle" and f.reaction==Vector2.ZERO,[kind,"settled"])
		if kind=="private":
			expect(seen==[&"Idle"] and not m.bodies[u.id].visible and m.floats.is_empty(),[kind,seen])
		else:
			expect((&"Heal" if kind=="heal" else &"Guard") in seen,[kind,seen])
		inspect_hands(f,kind)
		await process_frame
		if kind.begins_with("ward"):
			expect(not m.bodies[u.id].has_node("Ward"),"spent ward cleared")
	m.haste=false


func projectile(siege, side, fast):
	start()
	g.side = side
	m.haste = fast
	var actor = g.spawn(32,side,40) if siege else g.heroes[side]
	if not siege:
		actor.race = 2
		actor.w = 35
		actor.dur = 3
	actor.ap = 3
	var z = actor.z+(2 if side==0 else -2)
	var foe = g.spawn(4,1-side,z)
	m.sync()
	var hp = foe.hp
	var f = model(actor).get_meta("sculpt")
	var load = f.joints.stone if siege else f.joints.ammo
	var finish = load.get_child(0).material_override
	if side==0 and fast:
		g.grass = [actor.z]
		m._process(.01)
		expect(g.concealed(actor) and load.get_child(0).material_override!=finish,"concealed before release")
	m.command("hit",actor.z,z)
	var swing = m.films.filter(func(film):return film.kind=="swing")[0]
	var shot = m.films.filter(func(film):return film.kind=="shot")[0]
	expect(shot.body.get_child(0).mesh==load.get_child(0).mesh,"airborne geometry")
	expect(shot.body.get_child(0).material_override==finish,"projectile uses unveiled finish")
	m._process(swing.release-.00001)
	var anchor = Vector3(0.,264.5,-107.5) if siege else Vector3(114.,0.,0.)
	expect(load.to_global(anchor).distance_to(shot.start)<.004,[side,"launch",shot.start,load.to_global(anchor)])
	if siege:
		expect(not f.joints.winch.transform.is_equal_approx(Transform3D.IDENTITY),"winch")
	else:
		var knot = f.joints.string1.transform*Vector3.UP
		expect(knot.distance_to(f.joints["palm-1"].position)<.01,"string hand")
		expect(knot.distance_to(load.transform*Vector3(-63.,0.,0.))<.01,"nock")
		var rest = f.joints.grip.transform*Vector3(0,24,12)
		expect((rest-knot).cross(load.basis.x).length()<.01,"shaft above knuckles")
		expect(load.global_basis.x.normalized().dot(swing.dir)>.99,"aim")
	expect(m.hud.visible_life(foe)==hp and not shot.body.visible,"pre-contact life")
	m._process(.00002)
	expect(shot.body.visible and shot.body.get_child(0).to_global(anchor).distance_to(shot.start)<.003,"release handoff")
	if not siege: expect(not load.visible,"single arrow")
	m._process(shot.len+1.)
	expect(foe.hp<hp and m.trace.filter(func(e):return e[0]=="hit").size()==1,"one impact")
	expect(shot.body.is_queued_for_deletion(),"payload retirement")
	g.side = 0
	await process_frame
	expect(not is_instance_valid(shot.body),"payload freed")


func spell_and_exit():
	m.haste = false
	var hero = start()
	hero.w = 35
	hero.dur = 2
	g.players[0].energy = 10
	g.spawn(4,1,40)
	m.sync()
	m.command("skill",-1,40)
	var film = m.films.filter(func(item):return item.kind=="spell")[0]
	expect(film.has("order") and film.k==57,"forest arrow")
	m._process(film.len*Spell.LAUNCH)
	var f = model(hero).get_meta("sculpt")
	var at = f.joints.grip.to_global(Vector3(0,24,12))
	expect(film.start.distance_to(at)<.005,["magic anchor",film.start,at])
	var old = m.bodies[hero.id]
	start(0)
	await process_frame
	expect(not is_instance_valid(old) and not is_instance_valid(film.body),"cancel frees caster and orb")
	expect(m.cues.is_empty() and m.films.is_empty() and m.held.is_empty(),"cancel discards contacts")
	var fresh = model(g.heroes[0]).get_meta("sculpt")
	expect(fresh.weapon==-1 and not fresh.joints.has("ammo"),"no inherited equipment")
	var hidden = g.heroes[1]
	g.grass=[hidden.z]
	g.side=1
	m.bodies[hidden.id].hide()
	expect(m.show_order(hidden.z-1,true,1.,0,.6).is_empty(),"no hidden caster")
	expect(not m.films.any(func(item):return item.kind=="cast"),"no private gesture")
	g.side=0


func run():
	room = Review.new()
	root.add_child(room)
	room.set_process(false)
	room.study = true
	identities()
	borrowed_bows()
	posing()
	alternate_equipment()
	back_items()
	fitting()
	if "--clearance" in OS.get_cmdline_user_args(): clearance()
	for r in Subjects.HEROES+[-1]:
		for side in 2:
			for size in 3: route(r,side,size)
	print("MOTION arm ",worst_arm," ",longest_reach," leg ",worst_knee," ",longest_step)
	print("CONTACT floor ",worst_floor," slide ",worst_slide," grip ",worst_grip)
	expect(worst_slide<.0001 and worst_floor<.0001,"support contact")
	expect(worst_arm<1.035 and worst_knee<1.025,"limb extension")
	room.free()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	g = m.g
	await scale_contract()
	await landings()
	await turning_stride()
	await ward_push()
	await healing_to_walk()
	await responses()
	for side in 2:
		for flag in [true,false]:
			await projectile(true,side,flag)
			await projectile(false,side,flag)
	await spell_and_exit()
	# Use the same mixer drain as a normal exit, including during fixed-FPS runs.
	await m.finish()
	print("FIGURE_STUDY_OK ",checks," ERRORS ",errors)
	if errors: quit(1)
