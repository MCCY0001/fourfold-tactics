extends "res://tests/festival_runs.gd"

func eligible(r,id):
	if id not in F.SIGNS:return
	check(id in F.pool(r.race) or id in F.CONTRACT,"wrong class or retired: "+str([r.race,id]))

func sources():
	var all_ids=F.UNIVERSAL+F.CONTRACT
	for race in 8:
		all_ids+=F.EXCLUSIVE[race]
		check(F.EXCLUSIVE[race].size()==6 and F.HERO[race][0] in F.EXCLUSIVE[race] and F.HERO[race][1] in F.EXCLUSIVE[race],"hero pool")
		for n in 32:
			var p=P.new()
			R.open(p.saga,race,0,8,0,16,400+n)
			var r=p.saga.run
			for id in r.offers:eligible(r,id)
			R.change(p,"take",0)
			r.fights=[{"realm":r.route[0].realm,"win":true}]
			r.stage=1
			r.visited=[r.route[0].realm]
			R.next_camp(r)
			for id in r.market+[r.trophy]:eligible(r,id)
			for kind in ["basic","pair","treasure","advanced","legend","fusion","trial"]:
				var choices=R.bonuses(r,kind)
				check(choices==R.bonuses(r.duplicate(true),kind) and choices.size()==3,"stable "+kind)
				for id in choices:
					eligible(r,id)
					check(choices.count(id)==1 and id not in F.treasures(r),"fresh "+id)
			if r.dark:
				for entry in r.dark.list:eligible(r,entry.id)
			r.branch="contract"
			for kind in [0,3,5]:
				for option in R.Contracts.variants(r,kind):eligible(r,option[0])
	check(all_ids.size()==76,"pool count")
	for id in all_ids:
		check(all_ids.count(id)==1 and id in F.SIGNS and F.SIGNS[id][1]!="","unique "+id)
	for id in F.RELICS:check(id in F.Auto.DATA and F.SIGNS[id][1]==F.Auto.description(id),"automatic "+id)
	for entry in F.SIGNS.values():
		plain_text(entry[1])
	for entry in F.CURSES.values()+F.Hex.SPECIAL.values():
		plain_text(entry.get_slice(" · ",1))

func plain_text(text):
	check(text.ends_with("。") and not ["**","。。","本段","每段","下段","实伤","实付"].any(func(word):return word in text),"plain effect text "+text)

func start(race,ids):
	var p=P.new()
	R.open(p.saga,race,0,5,0,16,901)
	R.change(p,"take",0)
	var r=p.saga.run
	for id in ids:R.add_sign(r,id)
	R.start_fight(r,0)
	var g=board(r,0)
	g.confirm_opening([])
	check(not r.slots and not g.festival.slots and not g.act("relic",0,0),"no manual use")
	g.obstacles=[]
	return g

func routes():
	var map={"path":[0],"stops":[["market","camp"],["clinic","supply"]],"links":[[[0,1]],[[0],[1]],[[0],[0]],[[0,1]]]}
	check(R.S.Map.reachable(map,["camp"]),"future camp")
	check(not R.S.Map.reachable(map,["camp"],0),"cannot visit camp opposite market")
	map.path.append(0)
	check(not R.S.Map.reachable(map,["camp"]) and R.S.Map.reachable(map,["clinic"]),"no camp on disconnected branch")

func effects():
	var g=start(0,["lion","banner","anchor","scroll","lens","stone"])
	var h=g.heroes[0]
	var ap=h.ap
	var p=g.players[0]
	check(h.armor==3 and g.festival.treasures.size()==6,"no slot limit")
	var z=g.adj(h.z)[0]
	for i in 3:
		var u=g.spawn(4,0,z)
		var before=u.ap
		g.Festival.deployed(g,0,{"id":200+i,"k":4,"mod":0},z,false)
		check(u.ap-before==[0,1,2][i],"formation and march")
		g.units.erase(z)
	check(g.festival.counters.lion==1 and h.ap==ap+1 and p.energy==2,"threshold and carry")
	var sim=g.preview_copy()
	sim.Festival.F.Auto.apply(sim,"formed",sim.heroes[0])
	check(g.festival.counters.lion==1 and sim.festival.counters.lion==0,"preview isolation")
	g=start(3,["coal","ember"])
	p=g.players[0]
	h=g.heroes[0]
	g.hit(h.z,3,true,"血契")
	check(g.festival.counters.coal==3 and h.armor==3 and p.energy==1,"blood only counts payment")
	g.hit(h.z,2,true,"血契")
	check(g.festival.counters.coal==1 and p.energy==2 and h.armor==3,"carry over, one use")
	g=start(6,["wake","attune"])
	p=g.players[0]
	check(p.energy==3,"opening advance")
	g.V.finish(g)
	check(g.festival.counters.wake==2,"storage cap")
	p.round=2
	p.energy=2
	F.Auto.begin(g)
	check(p.energy==3,"repay advance and release")
	F.Auto.finish(g)
	check(g.festival.counters.wake==1,"cannot store twice")
	g=start(6,["scale"])
	h=g.heroes[0]
	z=g.V.spaces(g,h.z).front()
	var walker=g.spawn(4,0,z)
	g.freeze_ground(z,0)
	g.V.terrain(g,walker,h.z,[z])
	check(walker.shield and not h.shield,"frost scale shields the moving soldier")
	g=start(5,["glass"])
	h=g.heroes[0]
	g.V.returned(g,h,h.z)
	g.V.returned(g,h,h.z)
	check(g.players[0].energy==2,"one refund on return per turn")
	g=start(7,["ghost"])
	for i in 2:
		z=g.V.spaces(g,g.heroes[0].z).front()
		g.spawn(4,0,z)
		g.hit(z,99,true,"测试")
	check(g.units.values().any(func(a):return a.phantom),"two losses summon one phantom")

func full_battles():
	for race in F.ROSTER:
		var profile=P.new()
		R.open(profile.saga,race,0,5,0,16,4901+race)
		var r=profile.saga.run
		R.change(profile,"take",0)
		for id in F.EXCLUSIVE[race]+["scroll","banner","anchor","attune","dust","lens","stone","casket","censer"]:
			R.add_sign(r,id)
		r.curses=["toll","seal"]
		R.start_fight(r,0)
		for first in 2:
			r.journal=[["deal",[]]]
			var g=board(r,first)
			var copy=board(r,first)
			g.confirm_opening([])
			while g.winner<0 and r.journal.size()<400:
				var action=g.choose()
				if action[0]=="relic" or not g.act.callv(action):
					check(false,["unexpected command",race,first,action])
					break
				r.journal.append(action)
			check(g.winner>=0 and not g.festival.slots and "stone" in g.festival.used_treasures,"full battle "+str([race,first]))
			check(J.replay(copy,r) and copy.festival==g.festival and copy.units==g.units and copy.players==g.players and copy.winner==g.winner,"replay counters "+str([race,first]))

func _initialize():
	sources()
	routes()
	effects()
	full_battles()
	print("PASS ",checks," treasure checks, failures ",failed)
	quit(int(failed>0))
