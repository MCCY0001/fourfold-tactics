extends SceneTree
const D = preload("res://data/cards.gd")
var m
var g
var total = 0
var failed = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	total += 1
	if not ok:
		failed += 1
		print("FAIL ", label)


func reset():
	m.start(32, 0)
	g = m.g
	g.players[0].energy = 10


func play(k, z):
	g.players[0].hand = [k]
	g.players[0].energy = 10
	m.command("card", 0, z)


func advance(dt):
	var end = m.tick + dt
	while m.tick < end:
		m._process(minf(.01, end - m.tick))


func hits():
	return m.trace.filter(func(e): return e[0] == "hit").map(func(e): return [e[1], e[2]])


func prepare_spell(k):
	m.profile.hero = maxi(0,D.crest(k))
	m.deck = 4 + m.profile.hero * 2
	reset()
	if k==170:
		g.spawn(4,0,39)
		g.spawn(5,0,40)
	elif k in [172,198]:g.spawn(4,0,39).hp-=2
	elif k==176:
		g.spawn(4,0,39)
	elif k in [182,207]:g.spawn(4,1,39)
	elif k==186:
		g.spawn(4,0,39).shield=true
		g.spawn(5,0,40)
	elif k==189:g.spawn(10,0,39).exhaust=true
	elif k==191:
		g.spawn(4,1,39).mark=g.turn
		g.spawn(5,1,40)
	elif k==194:g.spawn(60,0,39)
	elif k==196:g.spawn(60,0,39)
	elif k==202:
		g.heroes[0].used=2
		g.spawn(73,0,39)
	elif k==204:
		g.spawn(4,1,39)
		g.spawn(78,0,38)
	elif k==208:g.summon_phantom(39)
	elif k==175:pass
	elif k in [15, 16, 53, 57, 59, 79, 85, 88, 100, 101, 154, 156]:
		g.spawn(4, 1, 39)
	elif k in [24, 48, 52]:
		var tower = g.spawn(10, int(k == 24), 39)
		tower.ap = 1
		tower.hp -= 2
	elif k not in [13, 14, 22, 77, 119]:
		var ally = g.spawn(4, 0, 39)
		ally.ap = 1
		ally.spent = 1
		ally.hp -= 2
	g.players[0].hand = [k]
	m.sync()


func spells():
	var gpu = DisplayServer.get_name() != "headless"
	for fast in [false, true]:
		m.haste = fast
		m.animals = true
		var seen = {}
		for k in D.SPELLS:
			prepare_spell(k)
			var tag = D.CARDS[k].n
			var p = g.players[0]
			m.pick_card(0)
			m.drag_position = m.board_c[39]
			m.dragging = true
			m.deployment.update(m, m.drag_position)
			var prop = m.deployment.ghost.get_child(0)
			var mm = prop.multimesh
			var count = mm.instance_count
			check(count > 7 and prop.transform.is_finite(), "sculpt " + tag)
			if gpu:
				var matrices = []
				for j in count:
					matrices.append(mm.get_instance_transform(j))
				seen[hash(matrices)] = true
			check(39 in m.aim and p.hand == [k] and p.energy == 10, "drag " + tag)
			var choice = 40 if k in [71, 75] else g.auto_choices(k,39) if k in g.Frontier.EXACT else -1
			var expected = g.preview_copy()
			check(expected.act("card", 0, 39, false, choice), "preview " + tag)
			m.command("card", 0, 39, false, choice)
			check(not m.deployment.ghost and p.hand.is_empty(), "drop " + tag)
			var spell = m.films.filter(func(f): return f.kind == "spell")
			var blink = m.films.filter(func(f): return f.kind == "blink")
			if k in [13, 14, 175]:
				check(m.mechanisms[39].multimesh.instance_count == count, "mechanism " + tag)
			else:
				check(spell.size() >= 1 and spell[0].body.multimesh.instance_count == count, "matching cast " + tag)
			var span = m.SpellFX.duration(k, 2) * (.46 if fast else 1.)
			if k in m.SpellFX.FLYING:
				var gestures = m.films.filter(func(f): return f.kind == "cast")
				check(gestures.size() == 1 and is_equal_approx(gestures[0].release * gestures[0].len, span * m.SpellFX.LAUNCH), "gesture meets release " + tag)
				check(span >= (.5 if fast else 1.1), "readable flight " + tag)
			if k in m.SpellFX.TELEPORT:
				check(blink.size() == 1 and is_equal_approx(blink[0].len, span), "transit follows spell " + tag)
				advance(span * .54)
				check(blink.size() == 1 and not blink[0].body.visible, "disappear " + tag)
				advance(span * .46 + .01)
				check(blink[0].body.visible and blink[0].body.position == blink[0].end, "reappear " + tag)
			else:
				if k == 100:
					var sling = spell[0].body
					advance(span * .17)
					check(sling.multimesh.visible_instance_count == -1, "cord and stone wind up together")
					span *= .83
				advance(span - .008)
				check(hits().is_empty(), "no early damage " + tag)
				if k == 100:
					var flight = spell[0]
					var rock = flight.body.to_global(m.SpellFX.Models.STONE)
					check(flight.body.multimesh.visible_instance_count == m.SpellFX.Models.ROCK_COUNT, "only the rock flies")
					check(rock.distance_to(flight.end) < .17, "sling stone reaches its target")
				if k in m.SpellFX.FLYING:
					check(g.units.has(39) and not g.pending_magic.is_empty(), "in flight " + tag)
				advance(.016)
				if k == 202:
					var transit = m.films.filter(func(f): return f.kind == "blink")
					var travel = m.SpellFX.duration(71) * (.46 if fast else 1.)
					check(blink.is_empty() and transit.size() == 1 and is_equal_approx(transit[0].len, travel), "blink starts on blade impact")
			check(m.deployment.pulses.any(func(f): return f.k == k), "effect " + tag)
			check(g.units == expected.units and g.ice == expected.ice and g.traps == expected.traps, "resolution " + tag)
			if k == 43:
				check(m.bodies[g.units[39].id].has_node("Ward"), "shield shell")
			if k in [15, 16, 24]:
				check(m.films.any(func(f): return f.kind == "fragments"), "3D shatter " + tag)
				check(m.impact.shake_at > 0. and m.impact.offset(m.tick, 0) == Vector2.ZERO, "shake option")
			if k == 24 and not fast:
				advance(.8)
				check(m.retired.size() == 1 and m.wait == 0., "demolition continues without blocking input")
				advance(.66)
				check(m.films.size()==1 and m.films[0].has("ruin") and m.wait==0. and m.retired.is_empty(), "only dust remains after demolition")
				advance(.68)
			else:
				advance(1.26)
			check(m.films.is_empty() and m.cues.is_empty() and g.pending_magic.is_empty(), "cleanup " + tag)
			await process_frame
		if gpu:
			check(seen.size() == D.SPELLS.size(), "distinct silhouettes")
	prepare_spell(15)
	m.command("card", 0, 39)
	advance(.12)
	reset()
	advance(1.)
	check(m.films.is_empty() and g.pending_magic.is_empty() and hits().is_empty(), "cancel cast on restart")
	check(m.SpellFX.duration(16, 3) > m.SpellFX.duration(16, 1), "distance changes flight time")


func draw_impacts():
	# Playback tests advance the clock without necessarily painting the last
	# frames. Exercise subpixel fades through the actual CanvasItem renderer.
	reset()
	m.animals = true
	for age in [0., .02, .42, .83, .96, .995, .99999]:
		for k in D.SPELLS:
			m.deployment.pulses.append({
				"k": k, "z": 39, "cells": [39], "side": 0,
				"color": m.deployment.tint(k), "time": m.tick - age * m.SpellFX.PULSE_TIME, "speed": 1.
			})
		m.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		m.deployment.pulses.clear()


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.quiet = true
	m.set_process(false)
	m.profile.hero = 6
	m.deck = 16
	m.layout = 1
	m.opponent = 10
	check(D.FOLIO.size() == D.LIST.size(), "size")
	var icons = {}
	for k in D.LIST:
		check(D.FOLIO.count(k) == 1, "unique art " + str(k))
		var spec = D.insignia(k)
		icons[str(k)] = spec
		check(
			spec.size() == 5 and (k not in D.SPELLS or (spec[0] == "" and spec[2] == str(D.CARDS[k].r))),
			"stat " + str(k)
		)
	if "--badges" in OS.get_cmdline_user_args():
		print("BADGES ", JSON.stringify(icons))
	check(D.insignia(1)[1] == "∞" and D.insignia(32)[2] == "2–4", "range")
	check(D.insignia(11)[2] == "" and D.insignia(13)[4] == "3" and D.insignia(21)[4] == "5", "edge")
	check(D.CARDS[16].desc.begins_with("3 格") and D.CARDS[23].desc.begins_with("2 格"), "wording")
	var shapes = {}
	for k in D.WEAPONS:
		m.model.held_item(k, .41)
		shapes[hash(m.model.cubes)] = 1
		m.model.cubes.clear()
		m.model.joints = {}
	check(shapes.size() == D.WEAPONS.size(), "weapon variation")
	for k in D.ARMY + D.BUILDINGS:
		for side in 2:
			var o = m.model.actor({"k": k, "s": side, "w": -1})
			check(o.multimesh.instance_count >= 6, "shape " + str(k))
			o.free()
	for race in 8:
		m.profile.hero = race
		m.deck = 4 + 2 * race
		for style in 3:
			m.profile.outfits[race] = style
			reset()
			var h = g.heroes[0]
			for w in [0, 1, 2, 3, 17, 18, 19, 20, 33 + race]:
				play(w, h.z)
				var mesh = m.bodies[h.id].get_child(0).get_child(0)
				check(h.w == w and mesh.get_meta("parts").has("grip"), "equipped " + str([race, style, w]))
				advance(.86)
		await process_frame
	m.profile.hero = 6
	m.deck = 16
	for fast in [false, true]:
		m.haste = fast
		var rate = .46 if fast else 1.
		reset()
		var h = g.heroes[0]
		play(3, h.z)
		advance(.86)
		var wall = g.spawn(11, 1, 38)
		m.sync()
		m.command("hit", h.z, 38)
		check(
			m.bodies[h.id].get_meta("weapon") == 3 and h.w == -1 and hits().is_empty(), "last swing equipped"
		)
		advance(m.Motion.timing("axe", 3).x * rate + .002)
		check(hits().size() == 1 and m.bodies[h.id].get_meta("weapon") == 3, "strike")
		advance(.7)
		check(m.bodies[h.id].get_meta("weapon") == -1 and wall.hp == 0 and not m.bodies.has(wall.id), "break")
		reset()
		var cat = g.spawn(32, 0, 38)
		cat.ap = 2
		var close = g.spawn(4, 1, 39)
		var far = g.spawn(4, 1, 41)
		m.sync()
		check(39 not in g.strikes(cat) and 41 in g.strikes(cat), "min range")
		m.command("hit", 38, 41)
		advance(m.films[0].release + .055 * rate)
		check(
			(
				hits().is_empty()
				and m.hud.visible_life(far) == 7
				and m.films.any(func(f): return f.kind == "shot" and f.body.visible)
			),
			"in flight"
		)
		advance(.9)
		check(hits() == [[41, 3]] and far.hp == 4 and close.hp == 7, "projectile impact")
		check(not m.bodies[cat.id].get_child(0).get_child(0).has_meta("firing"), "catapult ready")
		reset()
		play(13, 38)
		check(m.films.any(func(f): return f.kind == "set_trap"), "spring mechanism deployed")
		advance(m.SpellFX.TRAP_OPEN * rate + .01)
		check(
			m.mechanisms.has(38) and is_equal_approx(m.mechanisms[38].scale.x, m.spacing.x * .92), "trap open"
		)
		reset()
		var foe = g.spawn(4, 1, 38)
		foe.hp = 8
		m.sync()
		play(77, 39)
		advance(m.wait + .02)
		play(13, 39)
		advance(m.wait + .01)
		play(79, 38)
		advance(m.SpellFX.duration(79) * rate + .018)
		check(hits() == [[38, 2]] and m.hud.visible_life(foe) == 6, "wind hit")
		advance(.8)
		check(
			(
				foe.hp == 3
				and foe.z == 39
				and hits() == [[38, 2], [39, 3]]
				and 39 not in m.mechanisms
				and m.retired.is_empty()
			),
			"trap"
		)
		print("COMBO ", fast, " ", m.trace)
		reset()
		foe = g.spawn(4, 1, 38)
		g.spawn(11, 1, 39)
		m.sync()
		play(79, 38)
		advance(m.SpellFX.duration(79) * rate + .018)
		check(foe.z == 38 and hits() == [[38, 2]], "blocked")
		reset()
		play(14, 38)
		advance(m.wait + .01)
		m.command("walk", 37, 38)
		advance(.68)
		check(38 in m.mechanisms and 38 in g.traps and hits().is_empty(), "friendly trap")
		reset()
		foe = g.spawn(4, 1, 38)
		m.sync()
		play(14, 39)
		advance(m.wait + .01)
		play(79, 38)
		m.haste = not fast
		advance((m.SpellFX.duration(79) + .8) * rate)
		check(foe.ap == 0 and hits() == [[38, 2], [39, 1]] and m.films.is_empty(), "vine and speed")
		reset()
		check(
			m.held.is_empty() and m.cues.is_empty() and m.mechanisms.is_empty() and m.debris.is_empty(),
			"clean"
		)
		await process_frame
	await spells()
	if DisplayServer.get_name() != "headless":
		await draw_impacts()
	print("STAGING ", total, " ERRORS ", failed)
	quit(int(failed > 0))
