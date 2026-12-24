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
	OS.set_environment("FJ_TEST", "1")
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


func heavy():
	restart()
	var fx = m.impact
	var troop = g.spawn(5, 1, 38)
	g.events = []
	g.hit(38, 5)
	var hit = g.events.back()
	check(hit.force == 5 and hit.dmg == 3 and fx.strength(hit) > 0., "overkill after defence")
	troop = g.spawn(5, 1, 38)
	troop.shield = true
	g.hit(38, 5)
	var blocked = g.events.back()
	check(blocked.force == 3 and blocked.dmg == 3 and fx.strength(blocked) == 0., "mitigated kill")
	troop = g.spawn(5, 1, 38)
	troop.shield = true
	troop.plate = true
	troop.armor = true
	g.hit(38, 5)
	check(g.events.size() == 2 and troop.hp == 3, "fully stopped")
	var wall = g.spawn(11, 1, 39)
	g.hit(39, 8)
	check(fx.strength(g.events.back()) == 0. and wall.hp == 0, "building debris only")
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
	check(fx.shake_gain == 0 and fx.stop_until < m.tick, "small hits not summed")
	m._process(.4)
	g.events = []
	for z in [38, 39, 40]:
		g.hit(z, 6)
	g.hit(g.heroes[1].z, 5)
	m.play_events("effect", {}, 1.)
	check(
		is_equal_approx(fx.shake_gain, 1.) and is_equal_approx(fx.stop_until - m.tick, .076), "one hero beat"
	)
	check(is_equal_approx(m.wait, .386), "one hold for four targets")
	m._process(.6)
	check(m.retired.is_empty() and m.cues.is_empty() and m.films.is_empty(), "dead soldiers cleared")
	restart()
	var hero = g.heroes[0]
	hero.hp = 7
	m._process(.45)
	check(fx.warning == 0., "above threshold")
	g.events = []
	g.hit(hero.z, 1, true, "血契")
	m.play_events("effect", {}, 1.)
	m._process(.33)
	check(fx.flash_gain == 0 and fx.warning == 1., "cost updates warning only")
	hero.hp = 7
	m._process(.4)
	check(fx.warning == 0., "healed")
	g.events = []
	g.hit(hero.z, 5, true, "疲劳")
	m.play_events("end", {}, 1.)
	check(fx.shake_gain == 0. and fx.flash_gain == 0., "fatigue not a strike")
	m.strategy = 1
	restart()
	g.heroes[0].hp = 4
	m._process(.41)
	check(m.impact.warning == 0., "blitz threshold")
	g.heroes[0].hp = 3
	m._process(.41)
	check(m.impact.warning == 1., "blitz warning")
	m.strategy = 0
	restart()
	check(fx.rings.is_empty() and fx.warning == 0. and fx.stop_until < 0, "cleared on reset")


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
			var z = actor.z + (2 if k == 32 else 1)
			var foe = g.spawn(4, 1, z)
			m.sync()
			var node = m.bodies[actor.id].get_child(0)
			m.command("hit", actor.z, z)
			var f = m.films[0]
			var contact = m.tick + f.contact
			check(m.cues.any(func(c): return c.event.has("strike") and c.hold > 0.), "strike hold " + str(k))
			check(f.style != "tower" and f.kind == "swing", "motion family " + str(k))
			if k in [5, 55, 58, 1, 35, 20]:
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
					node.position.length() < .001 and absf(node.rotation.y) < .001, "back to stance " + str(k)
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
	check(paths.size() == 8 * 2 + D.SPELLS.size() + D.WEAPONS.size() + D.ARMY.size() * 3, "unique combat cues")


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


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	await closet()
	heavy()
	await weapons()
	combat_audio()
	await heavy_arc()
	print("FORGE_OK " if not errors else "FAIL forge ", checks, " ERRORS ", errors)
	quit(int(errors > 0))
