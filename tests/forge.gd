extends SceneTree
const W = preload("res://data/wardrobe.gd")
const D = preload("res://data/cards.gd")
const Motion = preload("res://src/world/weapon_motion.gd")
const Profile = preload("res://src/app/profile.gd")
var checks = 0
var errors = 0
var m
var g


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ", label)


func restart():
	m.layout = 1
	m.deck = 3
	m.start(67, 0)
	g = m.g
	m._process(1.6)


func closet():
	var singles = 0
	var names = {}
	var artist = m.Model.new()
	for race in 8:
		for slot in W.SLOTS.size():
			var bag = W.items(race, slot)
			var ranks = {}
			var designs = {}
			var sets = []
			for id in bag:
				var item = bag[id]
				var mix = W.expand(0)
				mix[slot] = id
				check(W.valid(mix, race) and not item.story.is_empty(), "valid piece")
				check(not names.has(item.name), "distinct item " + item.name)
				names[item.name] = true
				ranks[item.rank] = true
				if item.set_id < 0:
					singles += 1
				else:
					sets.append(item.set_id)
				var tile = artist.miniature(race, slot, item)
				check(tile.multimesh.instance_count > 0, "visible tile")
				tile.free()
				artist.joints = {}
				artist.champion({"k": 12, "race": race, "w": -1, "look": mix})
				var signature = hash(artist.cubes.map(func(box): return box[0]))
				check(not designs.has(signature), "unique geometry " + str([race, slot, id]))
				designs[signature] = true
				artist.cubes.clear()
			check(sets == W.SETS and ranks.size() == D.RANKS.size(), "all sets and qualities")
		check(W.expand(3, race) == [3, 3, 3, 3, 3, 3], "theme set")
		for k in D.WEAPONS:
			var mesh = m.model.actor({"k": 12, "race": race, "w": k, "look": [3, 5, 4, 5, 3, 5], "s": 1})
			check(mesh.get_meta("parts").has("grip"), "weapon still attached")
			mesh.free()
		await process_frame
	check(singles == 96 and names.size() == 288, "catalogue counts " + str([singles, names.size()]))
	var p = Profile.new()
	p.path = "user://forge-%d.cfg" % Time.get_ticks_usec()
	p.shake = 0
	p.flash = 1
	p.outfits = [0, 1, 2, 3, [1, 2, 0, 1, 2, 1], [5, 5, 5, 5, 5, 5], [3, 5, 4, 0, 1, 2], [3, 3, 4, 4, 5, 5]]
	check(p.save(m), "save")
	var next = Profile.new()
	next.path = p.path
	next.read_data(m)
	check(next.outfits == p.outfits and next.shake == 0 and next.flash == 1, "reload old/new and settings")
	DirAccess.remove_absolute(p.path)
	check(not W.valid([3, 3, 3, 3, 3, 99]) and not W.valid(5), "no invalid suit or missing key")
	check(W.compact(W.expand([5, 5, 5, 5, 5, 5])) is Array, "singles are not a suit")


func camera_kick():
	restart()
	var fx = m.impact
	var prefs = [m.profile.shake,m.profile.reduced_motion]
	var victim = g.spawn(4,1,40)
	m.sync()
	g.events = []
	g.hit(40,1)
	m.play_events("effect",{},1.)
	var hit = g.events.back()
	var base = 0.
	for zoom in [.76,1.,1.84]:
		m.zoom = zoom
		m.profile.shake = 0
		m.position_view()
		var center = m.board_c[40]
		m.profile.shake = 2
		m.profile.reduced_motion = false
		m.position_view()
		var pixels = center.distance_to(m.board_c[40])
		check(pixels>=4. and pixels<=7.,["visible one-point camera shake",zoom,pixels])
		if base>0.: check(absf(base-pixels)<.1,"zoom-independent shake")
		base = pixels
		m.profile.reduced_motion = true
		m.position_view()
		check(m.board_c[40].is_equal_approx(center),"reduced motion disables camera shake")
	m.zoom = 1.
	m.profile.shake = prefs[0]
	m.profile.reduced_motion = prefs[1]
	var gain = fx.shake_gain
	fx.spell_impact(m.tick,1.)
	check(fx.shake_gain==gain,"spell landing cannot replace damage on the same frame")
	m.tick += .35
	fx.contact(m,{"event":hit,"time":m.tick-.021,"shake":gain,"hold":.05})
	check(fx.shake_at==m.tick and fx.offset(m.tick,2).x>4.,"late cue still shows the first impulse")
	check(fx.offset(m.tick+.04,2).x < -2. and fx.offset(m.tick+.26,2)==Vector2.ZERO,"recoil and settle")
	check(victim.hp==g.maxhp(victim)-1,"camera does not repeat damage")


func heavy():
	restart()
	var fx = m.impact
	for style in ["","sword","hammer"]:
		var previous = 0.
		for level in range(1,7):
			var hold = fx.hit_pause(level,style,false)
			check(hold > previous and fx.hit_pause(level,style,true) <= .034,["scaled pause",style,level])
			previous = hold
	for damage in [1,2,3,4,5,6,10]:
		restart()
		g.events = []
		g.hit(g.heroes[0].z,damage,false,"地火")
		m.play_events("effect",{},.5)
		check(is_equal_approx(fx.stop_until-m.tick,fx.HIT_STOP[mini(6,damage)]*.5),["terrain stop",damage])
		check(is_equal_approx(fx.shake_gain,fx.KICK[mini(6,damage)]),["terrain shake",damage])
	for k in [4,11,12]:
		var prior = 0.
		for amount in range(1,11):
			var event = {"t":"hit","unit":{"k":k},"dmg":amount}
			var gain = fx.strength(event)
			check(gain>prior if amount<=6 else gain==prior,["six shake levels",k,amount])
			prior = gain
	restart()
	var troop = g.spawn(5, 1, 38)
	g.events = []
	g.hit(38, 5)
	var hit = g.events.back()
	check(troop.hp == -2 and hit.dead and g.displayed_amount(hit)==5 and hit.force == 5 and hit.dmg == 3 and fx.strength(hit) > 0., "overkill after defence")
	troop = g.spawn(5, 1, 38)
	troop.armor = 2
	g.hit(38, 5)
	var blocked = g.events.back()
	check(troop.hp == 0 and blocked.dead and blocked.force == 3 and blocked.dmg == 3 and fx.tier(blocked)==3 and fx.strength(blocked) < fx.strength(hit), "mitigated kill")
	troop = g.spawn(5, 1, 38)
	troop.shield = true
	troop.plate = 2
	troop.armor = 2
	g.hit(38, 5)
	check(g.events.size() == 2 and troop.hp == 3 and not troop.shield, "fully stopped")
	check(troop.plate == 2 and troop.armor == 2, "shield preserves armor")
	var wall = g.spawn(11, 1, 39)
	g.hit(39, 8)
	check(fx.tier(g.events.back()) == mini(6,g.events.back().dmg) and wall.hp == 0, "building impact")
	restart()
	var drainer=g.heroes[0]
	drainer.hp=20
	drainer.ap=2
	drainer.boost=4
	drainer.steal=6
	var victim=g.spawn(5,1,38)
	check(g.act("hit",37,38) and victim.hp==-2 and drainer.hp==23, "drain capped at actual loss")
	check(38 not in g.units and g.events.filter(func(ev):return ev.t=="hit" and ev.dead).size()==1,"one death")
	for side in 2:
		restart()
		var hero = g.heroes[side]
		g.events = []
		g.hit(hero.z, 5)
		m.play_events("effect", {}, 1.)
		check(fx.shake_gain > fx.strength(hit) and fx.stop_until > m.tick, "hero stop " + str(side))
		check((fx.flash_gain > 0.) == (side == 0), "only our hero flashes")
		check(
			(
				fx.offset(m.tick, 0) == Vector2.ZERO
				and fx.offset(m.tick, 2).length() > fx.offset(m.tick, 1).length()
			),
			"shake intensity"
		)
		m._process(.4)
		check(fx.offset(m.tick, 2) == Vector2.ZERO, "steady")
		restart()
		g.spawn(4, side, 38)
		m.sync()
		g.events = []
		g.hit(38, 5)
		m.play_events("effect", {}, 1.)
		check(fx.shake_gain > 0. and fx.flash_gain == 0., "troop shake " + str(side))
	restart()
	for z in [38, 39, 40]:
		g.spawn(4, 1, z)
	m.sync()
	g.events = []
	for z in [38, 39, 40]:
		g.hit(z, 2)
	m.play_events("effect", {}, 1.)
	check(fx.shake_gain > 0 and is_equal_approx(fx.stop_until - m.tick,fx.HIT_STOP[2]), "small hits not summed")
	m._process(.4)
	g.events = []
	for z in [38, 39, 40]:
		g.hit(z, 6)
	g.hit(g.heroes[1].z, 5)
	m.play_events("effect", {}, 1.)
	check(
		is_equal_approx(fx.shake_gain, .90*fx.KICK[6]) and is_equal_approx(fx.stop_until - m.tick, fx.HIT_STOP[6]), "strongest simultaneous hit"
	)
	check(is_equal_approx(m.wait, .310+fx.HIT_STOP[6]), "one hold for four targets")
	m._process(.6)
	check(m.retired.size() == 3 and m.wait == 0., "group still falling after input resumes")
	m._process(.65)
	check(m.retired.is_empty() and m.cues.is_empty() and m.films.is_empty(), "dead soldiers cleared")
	restart()
	var hero = g.heroes[0]
	hero.hp = 8
	m._process(.45)
	check(fx.warning == 0., "above threshold")
	g.events = []
	g.hit(hero.z, 1, true, "血契")
	m.play_events("effect", {}, 1.)
	m._process(.33)
	check(fx.flash_gain == 0 and fx.warning == 1., "cost updates warning only")
	hero.hp = 8
	m._process(.4)
	check(fx.warning == 0., "healed")
	g.events = []
	g.hit(hero.z, 5, true, "疲劳")
	m.play_events("end", {}, 1.)
	check(fx.shake_gain > 0. and fx.flash_gain == 0. and fx.stop_until > m.tick, "fatigue damage without edge flash")
	m.strategy = 1
	restart()
	g.heroes[0].hp = 8
	m._process(.41)
	check(m.impact.warning == 0., "blitz threshold")
	g.heroes[0].hp = 7
	m._process(.41)
	check(m.impact.warning == 1., "blitz warning")
	m.strategy = 0
	restart()
	check(fx.rings.is_empty() and fx.warning == 0. and fx.stop_until < 0, "cleared on reset")


func directional_hits():
	var fx = m.impact
	var sparks = fx.WeaponFX
	for level in range(1,7):
		check(sparks.spark_count(level)>sparks.spark_count(level-1),"denser spray with damage")
		for i in sparks.spark_count(level):
			var start = sparks.fragment(i, 0., level)
			var tip = sparks.fragment(i, .5, level)
			check(start.x < 0. and tip.x > absf(tip.y), ["forward spray",level,i])
			check(sparks.fragment(i,.5,0).x < 0., "guard sparks stay on the near face")
	for z in [39,41,31,49,29]:
		restart()
		g.obstacles = []
		var unit = g.spawn(5 if z==29 else 4,0,z)
		unit.ap = 2
		unit.rage = 9 if z==41 else 0
		var victim = g.spawn(4,1,40)
		m.sync()
		# The lethal case leaves the live-body table at contact.
		var rig = m.bodies[victim.id].get_child(0)
		m.command("hit",z,40)
		var contact = m.films[0].contact
		m._process(contact - .01)
		check(fx.contacts.is_empty(), ["no sparks in flight",z])
		m._process(.02)
		check(fx.contacts.size()==1, ["single directional impact",z])
		if not fx.contacts.is_empty():
			var flash = fx.contacts[0]
			var aim = m.board_c[z].direction_to(m.board_c[40])
			check(sparks.axis(m.cam,flash).dot(aim)>.99, ["camera projected spray",z])
			check(flash.level==(6 if z==41 else 2), ["damage tier",z])
			check(rig.position.normalized().dot(flash.dir)>.99,["recoil follows spray",z])
		m._process(.6)
		check(fx.contacts.is_empty(),"sparks retired")
	for guard in [false,true]:
		restart()
		g.spawn(4,1,39).shield = guard
		g.spawn(5,1,30)
		g.players[0].hand = [15]
		g.players[0].energy = 10
		m.sync()
		m.command("card",0,39)
		check(not g.pending_magic.is_empty() and fx.contacts.is_empty(),"wait for projectile")
		m._process(m.SpellFX.duration(15, g.dist(g.heroes[0].z,39)) + .02)
		check(fx.contacts.size()==2, "one primary and one splash")
		check(fx.contacts.any(func(c):return c.dir==Vector3.RIGHT and (c.level==0)==guard), "fireball respects shield")
		check(fx.contacts.any(func(c):return c.dir==Vector3.FORWARD and c.level==1), "splash travels from impact cell")
	for reduced in [false,true]:
		restart()
		m.profile.reduced_motion = reduced
		g.spawn(4,1,38).armor = 9
		g.heroes[0].ap = 2
		m.sync()
		m.command("hit",37,38)
		m._process(.6)
		check(fx.contacts.is_empty() if reduced else fx.contacts.size()==1 and fx.contacts[0].level==0, "armour deflection and reduced motion")
	m.profile.reduced_motion = false


func recoil_and_ward():
	for fast in [false,true]:
		m.haste = fast
		restart()
		var hero = g.heroes[0]
		var victim = g.spawn(4,1,38)
		victim.extra_hp = 60
		victim.hp = g.maxhp(victim)
		m.sync()
		var body = m.bodies[victim.id]
		var rig = body.get_child(0)
		var prior = 0.
		for amount in [1,2,3,4,5,6,10]:
			hero.ap = 2
			hero.used = 0
			hero.spent = 0
			hero.rage = amount - 1
			var hp = victim.hp
			m.command("hit",hero.z,38)
			var hit = m.cues.filter(func(c):return c.event.t=="hit")[0]
			m._process(hit.time - m.tick + hit.hold)
			var peak = rig.position.x / m.spacing.x
			check(peak>prior if amount<=6 else is_equal_approx(peak,prior),["recoil grows to six",amount,peak])
			check(peak<=.201 and body.position==m.point(38) and g.units[38]==victim and victim.z==38, "slide is visual only")
			check(victim.hp==hp-amount,"one damage event")
			prior = peak
			m._process(.115 * m.shot_speed)
			check(rig.position.x < 0. and rig.position.x > -.04*m.spacing.x, "small rebound")
			m._process(.5)
			check(rig.position.is_zero_approx() and body.rotation.is_zero_approx(),"no accumulated drift")
		restart()
		hero = g.heroes[0]
		hero.ap = 2
		hero.w = 164
		hero.dur = 3
		victim = g.spawn(4,1,38)
		m.sync()
		m.command("hit",hero.z,38,true)
		m._process(m.films[0].contact+.005)
		check(victim.z==39 and not m.films.any(func(f):return f.has("kick")), "real push owns movement")
		m._process(.8)
		check(m.bodies[victim.id].position.is_equal_approx(m.point(39)),"push ends on new tile")
	m.haste = false
	for reduced in [false,true]:
		restart()
		m.profile.reduced_motion = reduced
		var victim = g.spawn(4,1,38)
		victim.shield = true
		m.sync()
		m._process(.01)
		var body = m.bodies[victim.id]
		var bubble = body.get_node("Ward")
		g.heroes[0].ap = 2
		m.command("hit",37,38)
		m._process(m.films[0].contact-.005)
		check(bubble.get_parent()==body and bubble.visible,"ward survives windup")
		m._process(.01)
		check(not victim.shield and victim.hp==g.maxhp(victim) and body.get_child(0).position.is_zero_approx(),"ward absorbs at contact")
		if reduced:
			check(bubble.is_queued_for_deletion() and not m.films.any(func(f):return f.kind=="ward_pop"), "reduced motion skips burst")
			continue
		check(bubble.get_parent()==m.world and bubble.visible and bubble.material_override!=m.status_fx.material,"independent pop")
		check(bubble.material_override.get_shader_parameter("puncture").x<0.,"tear starts on struck side")
		victim.shield = true
		m._process(.12)
		var new_ward = body.get_node("Ward")
		check(bubble.material_override.get_shader_parameter("rupture")>0. and new_ward!=bubble,"new shield independent")
		m._process(.5)
		check(bubble.is_queued_for_deletion() and new_ward.visible and body.has_node("Ward"),"only spent shield retired")
	m.profile.reduced_motion = false


func weapons():
	for quick in [false, true]:
		m.haste = quick
		var rate = .46 if quick else 1.
		for k in D.WEAPONS + D.ARMY:
			restart()
			var hero = k in D.WEAPONS
			var actor = g.heroes[0] if hero else g.spawn(k, 0, 38)
			if hero:
				actor.w = k
				actor.dur = 2
			actor.ap = 3
			var z = actor.z + (2 if k in [32,183] else 1)
			var foe = g.spawn(4, 1, z)
			m.sync()
			var node = m.bodies[actor.id].get_child(0)
			m.command("hit", actor.z, z)
			var f = m.films[0]
			var contact = m.tick + f.contact
			check(m.cues.any(func(c): return c.event.has("strike") and c.hold > 0.), "strike hold " + str(k))
			check(f.style != "tower" and f.kind == "swing", "motion family " + str(k))
			if k in [93,145]:
				var projectile = m.films[1]
				check(projectile.type == (6 if k==93 else 5), "javelin and falcon")
			elif k in [5, 55, 58, 1, 35, 20]:
				var shot = m.films[1]
				check(
					shot.type == (3 if k == 20 else 0) and (shot.arc < .08) == (k == 20), "flight " + str(k)
				)
				check(node.get_child(0).get_meta("parts").has("string"), "bowstring")
				m._process(f.release + .015 * rate)
				check(shot.body.visible and m.hud.visible_life(foe) == 7, "in flight " + str(k))
			elif k == 37:
				m._process(f.release + .003 * rate)
				var at = node.transform
				m._process(.026 * rate)
				check(at.is_equal_approx(node.transform) and m.impact.stop_until > m.tick, "axe hold")
			else:
				m._process(f.release * .7)
			if contact > m.tick:
				m._process(contact - m.tick + .001)
			check(m.impact.contacts.any(func(c): return c.tint == f.tint), "weapon particles " + str(k))
			m._process(1.)
			check(m.films.is_empty() and m.cues.is_empty() and m.wait == 0, "recover " + str(k))
			if is_instance_valid(node) and not node.get_parent().is_queued_for_deletion():
				check(
					node.position.length() < .001 and node.get_child(0).global_basis.x.normalized().dot(f.dir) > .97, "guard facing opponent " + str(k)
				)
			await process_frame


func combat_audio():
	var paths = {}
	for bank in m.sound.BANKS:
		for id in m.sound.BANKS[bank]:
			var name0 = bank + str(id)
			var clip = m.sound.clips.get(name0)
			check(clip is AudioStreamOggVorbis and clip.get_length() > .08 and not clip.loop, name0)
			if clip:
				paths[clip.resource_path] = true
	check(paths.size() == 8 * 2 + 24, "spell and hero sounds")
	var phases={}
	for id in D.WEAPONS:
		for phase in m.sound.STAGES:
			var sample=m.sound.weapon_clips[id][phase]
			check(sample.data.size()==m.sound.SLOT_BYTES and sample.get_length()==.5,[id,phase])
			phases[hash(sample.data)]=true
	check(phases.size()==D.WEAPONS.size()*4,"distinct equipment, windup, release and contact")
	var signatures = {}
	for k in D.ARMY + D.BUILDINGS:
		for action in ["deploy","select","move" if k in D.ARMY else "work","attack","idle","loss"]:
			var clip = m.sound.unit_bank.resolve(k,action)
			check(clip is AudioStreamWAV and clip.get_length()>.25 and clip.loop_mode==AudioStreamWAV.LOOP_DISABLED, [k,action])
			if clip:
				signatures[hash(clip.data)]=true
	check(signatures.size()==6*(D.ARMY.size()+D.BUILDINGS.size()),"all unit cues have distinct waveforms")
	for theme in 8:
		var sound = m.sound.unit_bank.resolve(theme,"realm")
		check(sound and sound.get_length()>.8 and hash(sound.data) not in signatures,"unique objective effect")
		if sound: signatures[hash(sound.data)] = true
	for race in 8:
		check(not m.sound.clips.has("emptyHand"+str(race)), "no empty-hand announcement")
		for key in ["fullHand","empty"]:
			var clip = m.sound.clips[key + str(race)]
			check(clip.get_length() > .65 and not clip.loop, key + str(race))


func heavy_arc():
	for race in 8:
		m.profile.hero = race
		for k in [19, 34]:
			restart()
			var unit = g.heroes[0]
			unit.w = k
			unit.dur = 2
			g.spawn(4, 1, 38)
			m.sync()
			m.command("hit", 37, 38)
			var f = m.films[0]
			var figure = f.body.get_child(0).get_child(0).get_meta("sculpt")
			var top = Motion.animate(m.model, f, f.release * .57, true)
			var low = Motion.animate(m.model, f, f.release, true)
			check(top.y > low.y + .32 and low.x > top.x + .62, "overhead to target " + str([race,k]))
			for at in [.42, .56, .8, 1., 1.23]:
				Motion.animate(m.model, f, at * f.release)
				var shaft = figure.joints.grip.transform
				var hand = figure.joints["palm-1"].position
				check(hand.distance_to(shaft * (Vector3.DOWN * figure.support)) < .001, "brace follows hammer")
			m._process(1.7)
			await process_frame


func check_catch():
	m.haste = false
	for k in D.WEAPONS:
		m.profile.hero = (D.crest(k) if D.crest(k) >= 0 else k % 8)
		restart()
		var h = g.heroes[0]
		var p = g.players[0]
		p.hand = [k]
		p.energy = 10
		h.w = 2 if k != 2 else 1
		h.dur = 3
		m.sync()
		var pivot = m.bodies[h.id].get_child(0)
		pivot.rotation.y = -.45
		var old = pivot.get_child(0).get_meta("sculpt")
		var hand = old.joints.palm1.global_position
		m.pick_card(0)
		m.deployment.update(m, m.board_c[h.z])
		var preview = m.deployment.ghost.get_child(0).joints.grip.global_transform
		m.command("card", 0, h.z)
		pivot = m.bodies[h.id].get_child(0)
		var rig = pivot.get_child(0).get_meta("sculpt")
		var grip = rig.joints.grip
		check(preview.is_equal_approx(grip.global_transform), "drag to release " + str(k))
		check(grip.global_position.y > hand.y + .86, "drop begins overhead " + str(k))
		check(hand.distance_to(rig.joints.palm1.global_position) < .001, "wrist continuity " + str(k))
		m._process(.82 * rig.CATCH + .001)
		check(grip.position.distance_to(rig.joints.palm1.position) < .001, "catch " + str(k))
		if k in rig.HEAVY:
			var brace = grip.transform * (Vector3.DOWN * rig.support)
			check(brace.distance_to(rig.joints["palm-1"].position) < .001, "second palm " + str(k))
		m._process(.53)
		check(not rig.hitting and is_equal_approx(pivot.rotation.y, -.45), "equip recovery")
		await process_frame


func check_follow_through():
	m.haste = false
	for race in [0, 5]:
		m.profile.hero = race
		restart()
		var h = g.heroes[0]
		h.w = 33 + race
		h.dur = 3
		h.ap = 3
		g.spawn(4, 1, 30)
		m.sync()
		var piece = m.bodies[h.id].get_child(0).get_child(0)
		var rig = piece.get_meta("sculpt")
		var cloth = rig.cloth
		m._process(.02)
		m.command("walk", 37, 39)
		var lag = 0.
		while m.wait > 0.:
			m._process(1. / 45.)
			lag = maxf(lag, cloth.bends[2].distance_to(cloth.bends[0]))
		check(not cloth.paints.is_empty() and lag > .045, "tail / cloak trails movement")
		var peak = 0.
		m.command("hit", 39, 30)
		while m.wait > 0.:
			m._process(1. / 45.)
			peak = maxf(peak, cloth.bends[2].distance_to(cloth.bends[0]))
		check(peak > .055, "tail / cloak follows the attack")
		var forward = piece.global_basis.x.normalized()
		check(forward.dot(Vector3.FORWARD) > .96, "still facing north")
		h.ap = 1
		h.used = 0
		m.command("hit", 39, 30)
		m._process(.01)
		check(forward.dot(piece.global_basis.x.normalized()) > .99, "no snap before repeated attack")
		m._process(2.)
		await process_frame


func check_weapon_break():
	for i in D.WEAPONS.size():
		var weapon = D.WEAPONS[i]
		var side = i % 2
		m.haste = i >= 8
		restart()
		g.side = side
		var hero = g.heroes[side]
		hero.race = i % 8
		hero.w = weapon
		hero.dur = 1
		hero.ap = 1
		var target = hero.z + (1 if side == 0 else -1)
		g.spawn(4, 1 - side, target)
		m.sync()
		m.command("hit", hero.z, target)
		var snaps = m.cues.filter(func(c): return c.event.t == "break")
		check(snaps.size() == 1 and hero.w == -1, "last durability " + str(weapon))
		if snaps.is_empty():
			continue
		var snap = snaps[0]
		var swing = snap.event.swing
		check(snap.time > m.tick + swing.contact and m.held.has(hero.id), "break after contact")
		if weapon in [17, 18, 36, 39]:
			var old = swing.body.get_child(0).get_child(0).get_meta("sculpt")
			var tips = []
			for phase in [.5, .8, 1., 1.26]:
				Motion.animate(m.model, swing, swing.release * phase)
				var grip = old.joints.grip
				var brace = grip.transform * (Vector3.DOWN * old.support)
				check(brace.distance_to(old.joints["palm-1"].position) < .001, "fixed rear hand")
				tips.append(grip.to_global(old.weapon_tip()))
			if weapon in [17, 39]:
				check((tips[2] - tips[0]).dot(swing.dir) > .43 and (tips[2] - tips[3]).dot(swing.dir) > .05, "thrust and retract")
			else:
				check(absf(tips[2].z - tips[0].z) > .65 and tips[3].y < tips[2].y, "hook follows through")
		var rate = .46 if m.haste else 1.
		m._process(snap.time - m.tick + .12 * rate)
		var body = m.bodies[hero.id]
		var rig = body.get_child(0).get_child(0).get_meta("sculpt")
		var reaction = m.films.filter(func(f): return f.kind == "disarm")[0]
		check(reaction.parts.size() == m.WeaponBreak.PIECES * (2 if m.Model.ExpansionArt.gear(weapon) in rig.TWIN else 1), "shards")
		check(rig.relaxed[1] and rig.relaxed[-1] and rig.hitting and not rig.joints.has("grip"), "release")
		m._process(.48 * rate)
		var first = rig.joints.skull.rotation.y
		check(rig.joints.palm1.position.y > rig.joints["palm-1"].position.y, "raise first palm")
		m._process(.61 * rate)
		check(first * rig.joints.skull.rotation.y < -.1 and rig.joints.palm1.position.y < rig.joints["palm-1"].position.y, "turn to other palm")
		# Don't let the AI take its next action during the final sample.
		g.side = 0
		m._process(m.wait + .01)
		check(not rig.hitting and reaction.parts.is_empty() and m.held.is_empty(), "clean recovery")
		check(body.get_child(0).get_child(0).global_basis.x.normalized().dot(swing.dir) > .97, "preserve heading")
		await process_frame


func check_finales():
	var fx = m.impact
	check(fx.FALL > 3.6, "leave room for the final gesture")
	for race in 8:
		for side in 2:
			for variant in (3 if race in [0, 4] else 1):
				m.haste = side == 1
				m.profile.hero = race if side == 0 else (race + 1) % 8
				m.opponent = 4 + race * 2
				restart()
				var u = g.heroes[side]
				check(u.race == race, "defender race")
				u.w = (33 + race) if race not in [0, 4] else [[19, 35][side], -1, 2][variant]
				u.dur = 3
				m.sync()
				var body = m.bodies[u.id]
				var pivot = body.get_child(0)
				var rig = pivot.get_child(0).get_meta("sculpt")
				g.events = []
				g.hit(u.z, 30, true)
				m.play_events("effect", {}, .46 if m.haste else 1.)
				var f = m.films.filter(func(film): return film.kind == "fall")[0]
				f.variant = variant
				check(m.wait > fx.FREEZE + fx.FALL, "finish before results")
				m._process(fx.FREEZE * .9)
				check(not f.has("paint"), "hit stop")
				m._process(.1 * fx.FREEZE + .4 * fx.FALL)
				check(pivot.transform.is_finite() and body in m.retired, "mid-gesture")
				var hand = rig.joints.palm1.position
				if race in [0, 4]:
					check(f.loose.size() == [1, 0, 2][variant], "only real equipment drops")
					check(rig.relaxed[1] and rig.relaxed[-1], "unclasp")
					if variant == 0:
						check(pivot.position.y < -.13, "knees lower torso")
					else:
						check(hand.y < 95., "arms go slack")
				m._process(.4 * fx.FALL)
				for drop in f.loose:
					var prop = drop[0]
					check(prop.transform.is_finite() and prop.position.distance_to(drop[1].origin) > .33, "released object")
					var bounds = prop.transform * prop.get_child(0).get_child(0).get_aabb()
					check(absf(bounds.position.y - .012) < .002, "land on board")
				check(f.landed and m.wait > 0. and not body.is_queued_for_deletion(), "contact before fade")
				m._process(.2 * fx.FALL + .02)
				check(m.retired.is_empty() and m.wait > 0., "pause after exit")
				m._process(m.wait + .02)
				check(m.wait == 0., "results unlocked")
				await process_frame


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	await closet()
	camera_kick()
	heavy()
	directional_hits()
	recoil_and_ward()
	await weapons()
	combat_audio()
	await heavy_arc()
	await check_catch()
	await check_follow_through()
	await check_weapon_break()
	await check_finales()
	print("FORGE_OK " if not errors else "FAIL forge ", checks, " ERRORS ", errors)
	quit(int(errors > 0))
