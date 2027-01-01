extends SceneTree
const Battle = preload("res://src/core/battle.gd")
var checks = 0
var failed = 0


func check(ok, message):
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL ", message)


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func play_to_result(id, size, starter):
	var g = Battle.new()
	var race = (id+size)%8
	g.reset(0, 1, 1321+id*3+size, size, id, [], false, [race, (race+3)%8], [], starter)
	for step in 500:
		if g.winner >= 0:
			break
		var action = g.choose()
		if not g.act.callv(action):
			check(false, ["illegal AI action",id,size,starter,action])
			return
	check(g.winner >= 0, ["match finished",id,size,starter])


func scenery(id):
	for depth in [4.5,22.5/7.]:
		var surface=load("res://assets/realms/%d-%d.res"%[id,roundi(depth*100.)])
		var shadow=surface.get_meta("sky_depth")
		check(shadow is Image and shadow.get_size()==Vector2i(1024,1024),"shadow map")
		var intrusions=0
		for p in surface.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y>.044 and absf(p.x)<4.49 and absf(p.z)<depth-.01:
				intrusions+=1
		check(not intrusions,["raised scenery inside playable area",id,depth,intrusions])


func run():
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = true
	m.profile.volatile_mode = true
	m.hud.go("setup")
	check(Battle.THEMES.size() == 8, "eight realms in the shuffle")
	m.profile.hero = 0
	m.deck = 4
	m.opponent = 4 # A stale same-race fixture would be impossible in random matchmaking.
	for batch in 4:
		var picked = []
		for i in Battle.THEMES.size():
			var match_up = m.journey.loadout(m,0,-1)
			var next = match_up.realm
			check(next != m.previous and next not in picked, "shuffle without repetition")
			check(match_up.rival != 0 and match_up.foe != 4, "unseeded duel always draws a rival")
			picked.append(next)
			m.previous = next
	for id in Battle.THEMES.size():
		scenery(id)
		var fixture = m.journey.loadout(m,42,id)
		check(fixture.realm == id and fixture.foe == 4, "seeded captures keep their arena and rival")
		for size in Battle.SIZES.size():
			for starter in 2:
				play_to_result(id, size, starter)
			var g = Battle.new()
			g.reset(0, 1, 42, size, id)
			var passable = [g.heroes[0].z]
			var todo = passable.duplicate()
			while not todo.is_empty():
				for n in Battle.adj(todo.pop_back()):
					if g.inside(n) and n not in g.obstacles and n not in passable:
						passable.append(n)
						todo.append(n)
			var dims = Battle.SIZES[size]
			check(passable.size()+g.obstacles.size() == dims.x*dims.y and g.heroes[1].z in passable, "connected tiles")
			for z in g.obstacles:
				check(g.inside(z) and (80-z) in g.obstacles and z not in g.units, "symmetric legal obstacle")
			for t in 12:
				g.act("end")
				if id != Battle.FOREST:
					check(g.grass.is_empty() and g.sprouts.is_empty() and g.forest_message == "", "ordinary realm")
	m.strategy = 1
	m.cycle = [2]
	check(m.next_terrain() == 2, "blitz uses the same shuffle")
	m.strategy = 2
	m.cycle = [1,4]
	var visited = []
	for j in Battle.Campaign.PAGES.size():
		m.stage = j
		var arena = m.next_terrain()
		check(arena not in visited and arena == Battle.Campaign.PAGES[j].realm,"unique historical battlefield")
		visited.append(arena)
	check(visited.size()==Battle.THEMES.size() and m.cycle==[1,4],"campaign cannot spend the free-play shuffle")
	m.strategy = 0
	check(m.next_terrain() == 4, "duel resumes the shuffle after a chapter")
	print("REALMS_OK ", checks, " ERRORS ", failed)
	quit(int(failed > 0))
