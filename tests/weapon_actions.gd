extends SceneTree
## Exercise the actual player channels as well as the animation and cue clocks.
const D = preload("res://data/cards.gd")
const STYLES = {
	"sword":[0,33], "bow":[1,35,147,162], "twin":[2,38,159], "axe":[3,37],
	"lance":[17,39,104,171,181], "scythe":[18,36,116], "hammer":[19,34,99,164],
	"crossbow":[20,122], "cast":[40]
}
var m
var g
var checks = 0
var errors = 0
var cases = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
	call_deferred("run")


func check(ok, label):
	checks += 1
	if not ok:
		errors += 1
		if errors <= 12:
			printerr("FAIL ", label)


func advance(dt):
	m.tick += dt
	m.advance_visuals()
	m.wait = maxf(0., m.wait - dt)


func rig(hero):
	return m.bodies[hero.id].get_child(0).get_child(0).get_meta("sculpt")


func equip(hero, k):
	var p = g.players[hero.s]
	p.hand = [k]
	p.energy = 10
	m.sound.reset()
	m.command("card", 0, hero.z)
	var key = "weapon_%d_equip" % k
	advance(.82 * m.Model.Sculpt.CATCH * m.shot_speed - .002)
	check(not m.sound.last_fx.has(key), [k, "no early catch"])
	advance(.004)
	check(m.sound.last_fx.has(key) and hero.w == k, [k, "equip sound at catch"])
	advance(m.wait + .1)


func attack(hero, z):
	hero.ap = 3
	hero.used = 0
	m.sound.reset()
	m.command("hit", hero.z, z)
	return m.films.filter(func(f): return f.kind == "swing")[0]


func exercise(hero, z, k):
	equip(hero, k)
	var permanent = hero.dur < 0
	if not permanent:
		hero.dur = 1
	var f = attack(hero, z)
	var actor = rig(hero)
	var name0 = "weapon_%d_" % k
	var audio = m.cues.filter(func(c): return c.event.t == "weapon_audio")
	var impact = m.cues.filter(func(c): return c.event.has("strike"))[0]
	var snaps = m.cues.filter(func(c): return c.event.t == "break")
	var heard = m.sound.last_fx
	check(k in STYLES[f.style] and f.weapon_id == k, [k, "weapon motion"])
	var projectile = f.style in ["bow", "crossbow", "cast"]
	check(f.ranged == projectile and impact.event.weapon == k, [k, "actual weapon"])
	check(m.films.any(func(v): return v.kind == "shot") == projectile, [k, "flight type"])
	check(audio.size() == 2 and audio[0].time < audio[1].time and audio[1].time < impact.time, [k, "attack order"])
	check(is_equal_approx(impact.time, f.at + f.contact) and impact.event.weapon_id == k, [k, "impact item"])
	check(snaps.is_empty() == permanent and (hero.w == k if permanent else hero.w == -1), [k, "rule wear"])
	advance(audio[0].time - m.tick - .001)
	check(heard.is_empty(), [k, "no sound before windup"])
	advance(.002)
	check(heard.has(name0 + "wind") and heard.size() == 1, [k, "windup"])
	advance(audio[1].time - m.tick - .002)
	var shot
	if projectile:
		shot = m.films.filter(func(v): return v.kind == "shot")[0]
		check(is_equal_approx(shot.at, audio[1].time) and not shot.body.visible, [k, "ready"])
		if f.style != "cast":
			check(actor.joints.ammo.visible, [k, "nocked"])
	elif f.style == "axe":
		check(actor.joints.grip.position.y > actor.rest.origin.y, [k, "axe raised"])
	check(not heard.has(name0 + "release"), [k, "no early release"])
	advance(.004)
	check(heard.has(name0 + "release") and heard.size() == 2, [k, "release"])
	if shot:
		check(shot.body.visible and (f.style == "cast" or not actor.joints.ammo.visible), [k, "flight"])
	advance(impact.time - m.tick - .001)
	check(not heard.has(name0 + "contact"), [k, "no early impact"])
	advance(.002)
	check(heard.has(name0 + "contact") and heard.size() == 3, [k, "contact only", heard.keys()])
	check(rig(hero) == actor and actor.joints.has("grip"), [k, "last armed pose"])
	if permanent:
		advance(m.wait + .1)
		check(hero.w == k and rig(hero) == actor and not heard.has("fracture"), [k, "permanent"])
		return
	check(snaps[0].time > impact.time, [k, "break after contact"])
	advance(m.wait + .1)
	check(heard.has("fracture") and not rig(hero).joints.has("grip"), [k, "unarmed"])
	f = attack(hero, z)
	advance(m.wait + .1)
	check(f.style == "bash" and f.weapon_id == -1, [k, "original pose"])
	check(heard.keys() == ["swing", "chop"], [k, "original sound", heard.keys()])


func long_hook(side):
	m.start(368, 4)
	g.side = side
	var hero = g.heroes[side]
	hero.race = D.crest(116)
	var z = hero.z + (2 if side == 0 else -2)
	g.spawn(4, 1-side, z)
	m.sync()
	equip(hero, 116)
	var f = attack(hero, z)
	check(not f.ranged and is_equal_approx(f.contact, f.release), "long scythe hits with the blade")
	advance(f.contact + .001)
	check(f.body.get_child(0).position.dot(f.dir) > .7 and m.sound.last_fx.has("weapon_116_contact"), "long hook extension")
	advance(m.wait + .1)
	check(f.body.get_child(0).position.is_zero_approx(), "long hook returns")


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.sound.set_process(false)
	if m.sound.channels.is_empty():
		for i in 8:
			m.sound.channels.append(m.sound.player())
	m.layout = 1
	m.quiet = false
	g = m.g
	for side in 2:
		long_hook(side)
		for race in 8:
			for fast in [false, true]:
				m.start(630, 4)
				g.side = side
				m.haste = fast
				var hero = g.heroes[side]
				hero.race = race
				var z = hero.z + (1 if side == 0 else -1)
				g.spawn(4, 1-side, z).hp = 1000
				m.bodies[hero.id].set_meta("weapon", -99)
				m.sync()
				for k in D.WEAPONS:
					if D.allowed(k, race):
						exercise(hero, z, k)
						cases += 1
				await process_frame
	m.quiet = true
	m.sound.reset()
	for phase in m.sound.STAGES:
		m.sound.weapon(1, phase, 1.)
	check(m.sound.last_fx.is_empty(), "quiet weapon")
	print("WEAPON_ACTIONS_OK ", checks, " loadouts ", cases, " ERRORS ", errors)
	# Let the dummy mixer release the last samples before shutdown.
	m.sound.release_audio()
	var until = Time.get_ticks_msec() + 260
	while Time.get_ticks_msec() < until:
		await process_frame
	m.finish()
