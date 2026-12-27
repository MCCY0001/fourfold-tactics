extends SceneTree
const Battle = preload("res://src/core/battle.gd")
const R = Battle.Realm
var count = 0
var failures = 0


func check(ok, info):
	count += 1
	if not ok:
		failures += 1
		if failures < 15:
			printerr("FAIL ", info)


func timing():
	for theme in range(1,8):
		for layout in 3:
			var variants = {}
			for number in range(1,17):
				var mirror
				for first in 2:
					var g = Battle.new()
					g.reset(0,1,number,layout,theme,[],layout==2,[],[],first)
					var planned = []
					var previous = []
					var record = []
					for cycle in range(1,9):
						var fx = g.realm
						var state = fx.state().duplicate(true)
						record.append([fx.cells,fx.forecast,fx.message])
						if cycle < 3:
							check(fx.message.is_empty() and fx.forecast.is_empty() and fx.cells.is_empty(),"silent start")
						elif cycle % 2 == 1:
							planned = fx.forecast.duplicate()
							if cycle == 3:
								variants[planned[0]] = true
							check(fx.message == R.FORECAST[theme] and fx.cells == previous and planned.size()==2, "forecast")
							for z in planned:
								check(z not in previous and 80-z in planned and g.inside(z) and z not in g.obstacles and int(z/9)!=4, [theme,layout,z])
								if theme == R.RAIL:
									var dst = fx.exit_at(theme,z)
									check(g.inside(dst) and dst not in g.obstacles and g.dist(z,dst)==1 and fx.exit_at(theme,80-z)==80-dst,"paired short track")
								if theme == R.ICE:
									check(fx.detour(g,z),"detour")
						else:
							check(fx.cells == planned and fx.forecast.is_empty() and fx.message == R.TITLES[theme],"locked forecast")
							previous = fx.cells.duplicate()
						var sample = g.preview_copy()
						sample.realm.used[-1] = true
						check(fx.state()==state, "preview isolated")
						var rng = g.rng.state
						for half in 2:
							check(g.round_number()==cycle and g.side==(first+half)%2,"shared round")
							check(g.act("end") and sample.act("end"),"advance")
							check(fx.cells==sample.realm.cells and fx.forecast==sample.realm.forecast and g.rng.state==rng,"independent of shuffle")
							if half==0:
								check(fx.message=="" and fx.cells==previous, "second player sees same field")
					if first==0: mirror = record
					else: check(record==mirror,"starter symmetry")
			check(variants.size()>=2,[theme,layout,"layout diversity"])


func place(g,u,z):
	g.units.erase(u.z)
	u.z = z
	g.units[z] = u


func rules(s,race):
	for theme in range(1,8):
		var g = Battle.new()
		g.reset(0,1,17,0,theme,[],false,[race,race],[],s)
		for i in 6: g.act("end")
		var u = g.heroes[s]
		var foe = g.heroes[1-s]
		var fx = g.realm
		var host = fx.cells[s] if theme in [R.RAIL,R.MIRROR] else (30 if s==0 else 50)
		var delta = 1 if s==0 else -1
		if theme not in [R.RAIL,R.MIRROR]: fx.cells = [30,50]
		place(g,u,host)
		u.ap = 5
		u.w = 1
		u.dur = 8
		match theme:
			R.ICE:
				place(g,u,host-delta)
				check(host in g.routes(u) and g.routes(u).get(host+delta,[]).find(host)==-1,"no through path")
				check(g.act("walk",u.z,host) and g.routes(u).is_empty() and u.ap==4 and g.ice.is_empty(),"halt, no frost")
				g.offer_walk(u)
				check(g.steps.is_empty() and g.targets(22,s).is_empty() and g.blink_cells(u).is_empty(),"no free step")
				place(g,foe,host+delta)
				check(g.act("hit",host,foe.z),"can still hit")
				g.act("end")
				g.act("end")
				check(not g.routes(u).is_empty(),"halt expires")
				var flyer = g.spawn(7,s,80-host-delta)
				flyer.ap=3
				check(g.act("walk",flyer.z,80-host) and not g.routes(flyer).is_empty(),"flight")
			R.FIRE:
				place(g,foe,80-host)
				var before = u.hp
				g.act("end")
				check(u.hp==before-1 and foe.hp==before,"burn owner")
				foe.hp=1
				g.act("end")
				check(g.winner==s and g.side==1-s,"lethal fire")
			R.SOUL:
				place(g,u,host-delta)
				u.hp-=2
				g.act("walk",u.z,host)
				check(u.hp==g.health_cap-1 and host in fx.used and g.events.back().source=="魂火","one heal")
				g.act("end")
				g.act("end")
				fx.collect(g,u)
				check(u.hp==g.health_cap-1 and host in fx.used,"not refreshed during preview")
				place(g,u,fx.forecast[0])
				g.act("end")
				g.act("end")
				check(u.hp==g.health_cap and u.z in fx.used,"heal pre-positioned")
			R.FLAG:
				check(g.damage_after_defence(u,3)==2 and fx.used.is_empty(),"preview free")
				var before = u.hp
				g.hit(host,2)
				g.hit(host,2)
				check(u.hp==before-3,"single reduction")
				g.act("end")
				check(g.damage_after_defence(u,3)==3,"same full round")
				g.act("end")
				check(g.damage_after_defence(u,3)==2,"flag refreshed")
			R.DRUM:
				place(g,foe,host+delta)
				var dmg = g.power(u,foe)
				var hp = foe.hp
				check(g.act("hit",host,foe.z) and hp-foe.hp==dmg and g.power(u,foe)==dmg-1,"drum once")
				g.act("end")
				g.act("end")
				check(g.power(u,foe)==dmg,"drum refreshed")
			R.RAIL,R.MIRROR:
				var dst = fx.exit_at(theme,host)
				var blocker = g.spawn(4,1-s,dst)
				check(fx.destination(g,u)<0 and not g.act("travel",host,dst),"occupied exit")
				g.units.erase(blocker.z)
				check(not g.act("travel",host,host) and not g.act("travel",host,-1),"reject stale input")
				var probe = g.preview_copy()
				check(probe.act("travel",host,dst) and u.z==host and fx.used.is_empty(),"copy")
				var ap = u.ap
				var before_action = u.acted_turn
				check(g.act("travel",host,dst) and u.z==dst and u.ap==ap,"optional free move")
				check(u.acted_turn==before_action and not g.human_moved,"no first-action proc")
				place(g,u,host)
				check(fx.destination(g,u)<0,"no loop")
				g.act("end")
				check(not g.act("travel",host,dst),"no enemy action")
				g.act("end")
				check(fx.destination(g,u)==dst,"next round")
				g.traps[dst]={"k":14,"s":1-s}
				check(g.act("travel",host,dst) and dst not in g.traps and u.ap==0,"exit trap")
		g.reset(0,1,53,1,0)
		check(g.realm.cells.is_empty() and g.realm.used.is_empty() and g.realm.message.is_empty(),"clear next game")


func interactions():
	var g=Battle.new()
	g.reset(0,1,42,0,R.FIRE)
	var hero=g.heroes[0]
	place(g,hero,30)
	g.realm.cells=[30,50]
	hero.hp=1
	hero.used=1
	hero.ap=1
	g.players[0].hand.clear()
	var chosen=g.choose()
	check(chosen[0]=="walk" and chosen[2] not in g.realm.cells,"AI escapes fire after attacking")
	g.reset(0,1,44,0,R.SOUL)
	for i in 5: g.act("end")
	hero=g.heroes[0]
	var z=g.realm.forecast[0]
	place(g,hero,z)
	for n in g.adj(z):
		if g.free_cell(n):
			g.spawn(44,0,n)
			break
	hero.hp-=3
	hero.blessed=true
	g.act("end")
	check(hero.shield and hero.blessed,"new turn resets protection before soul fire")
	hero.shield=false
	g.heal(hero,1)
	check(not hero.shield,"no double protection")
	for theme in [R.MIRROR,R.RAIL]:
		g.reset(0,1,1,0,theme)
		hero=g.heroes[0]
		var start=29 if theme==R.MIRROR else 30
		g.realm.cells=[start,80-start]
		place(g,hero,start)
		g.players[0].hand.clear()
		hero.ap=0
		check(g.choose()[0]=="travel","AI takes free movement")


func _initialize():
	interactions()
	timing()
	for s in 2:
		for race in 8:
			rules(s,race)
	print("REALM_EVENTS_OK ",count," ERRORS ",failures)
	quit(int(failures>0))
