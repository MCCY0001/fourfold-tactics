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
	check(all_ids.size()==76 and F.GRADES.size()==76,"pool count")
	var grades=[0,0,0,0,0]
	for id in all_ids:grades[F.GRADES[id]]+=1
	check(grades==[12,20,25,13,6],"live grades")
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
	# Only exercise the specified effects, independent of the first gift.
	r.relics.clear()
	r.signs.clear()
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

func common_items():
	check(R.Camp.rest_amount({"hp":10,"cap":30,"signs":["warm"],"curses":[]})==11,"warm rest")
	var g=start(0,["salve"])
	var h=g.heroes[0]
	var full=h.hp
	h.hp-=6
	for i in 2:F.Auto.apply(g,"wounded")
	check(h.hp==full-3,"salve heals three once")
	g=start(1,["rivet"])
	var wall=g.spawn(11,0,g.V.spaces(g,g.heroes[0].z).front())
	full=wall.hp
	g.hit(wall.z,3,true,"攻击")
	check(wall.hp==full-1,"rivet repairs two")
	g.hit(wall.z,1,true,"攻击")
	check(wall.hp==full-2,"rivet only once")

func effects():
	var g=start(0,["lion","banner","anchor","scroll","lens","stone"])
	var h=g.heroes[0]
	var ap=h.ap
	var p=g.players[0]
	check(h.armor==2 and g.festival.treasures.size()==6,"no slot limit")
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
	check(g.festival.counters.coal==3 and h.armor==2 and p.energy==1,"blood only counts payment")
	g.hit(h.z,2,true,"血契")
	check(g.festival.counters.coal==1 and p.energy==2 and h.armor==2,"carry over, one use")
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

func keyword_battle(race=3,ids=["blood","drain"]):
	var g=start(race,ids)
	g.grass.clear()
	g.realm.cells.clear()
	g.heroes[0].hp=g.maxhp(g.heroes[0])
	g.spawn(5,0,31).ap=2
	g.spawn(4,1,32)
	return g

func blood_echo():
	var g=keyword_battle()
	var h=g.heroes[0]
	g.hit(h.z,2,true,"血契")
	g.hit(h.z,3,true,"血契")
	var before=h.hp
	var sim=g.preview_copy()
	check(sim.act("hit",31,32) and sim.drained and sim.heroes[0].hp==before+2,"first payment grants drain")
	check(g.festival.v.paid==2 and not g.drained and h.hp==before,"preview preserves pending drain")
	g.units[31].steal=3
	g.units[31].bonus=3
	check(g.act("hit",31,32) and h.hp==before+3 and g.drained and not g.festival.v.paid,"use highest drain, do not heal twice")
	g=keyword_battle()
	h=g.heroes[0]
	g.hit(h.z,2,true,"血契")
	g.heal(h,1)
	g.units[31].steal=1
	check(g.act("hit",31,32) and g.drained and h.hp==g.maxhp(h),"echo beats smaller drain")
	check(g.festival.v.discount==1 and g.V.price(g,3)==2 and g.V.price(g,1)==1,"excess drain discounts next blood pact")
	g=keyword_battle()
	h=g.heroes[0]
	g.hit(h.z,2,true,"血契")
	before=h.hp
	g.units[32].hp=1
	check(g.act("hit",31,32) and h.hp==before+1 and g.festival.v.discount==0,"no drain from overkill")
	g=keyword_battle()
	h=g.heroes[0]
	g.hit(h.z,2,true,"血契")
	before=h.hp
	g.units[32].shield=true
	check(g.act("hit",31,32) and h.hp==before and not g.drained and not g.festival.v.paid,"a blocked attack spends the echo")

func shared_keywords():
	var g=keyword_battle(2,["quiver"])
	var marked=g.units[32]
	var other=g.spawn(4,1,33)
	g.give_mark(marked,4)
	check(g.act("hit",31,32) and not g.mark_bonus(marked) and g.mark_bonus(other)==4,"quiver passes whole stack")
	g=keyword_battle(2,["hunt"])
	var a=g.units[31]
	g.units[32].mark=g.turn
	check(g.act("hit",31,32) and g.steps[30][1]=="游射","hunt grants card movement")
	check(g.act("step",31,30) and a.skate and a.ap==1,"free skirmish spends the unit's use")
	g.offer_skate(a)
	check(g.steps.is_empty(),"cannot skirmish twice")
	g=keyword_battle(2,["hunt"])
	g.units[31].skate=1
	g.units[32].mark=g.turn
	check(g.act("hit",31,32) and g.steps.is_empty(),"hunt respects prior skirmish")
	for prior in [0,1,2,3]:
		g=keyword_battle(0,["redsong","transfer"])
		g.festival.curses=["abyss"]
		var h=g.heroes[0]
		var target=g.units[32]
		h.rage=prior
		target.slow=prior
		g.Hex.hurt(g,1,"abyss")
		check(h.rage==maxi(2,prior),"rage cap "+str(prior))
		check(g.act("hit",31,32) and target.slow==maxi(1,prior),"slow cap "+str(prior))
		var enemy=g.spawn(4,1,g.V.spaces(g,h.z).front())
		var preview=g.damage_preview(h,enemy.z)[enemy.z]
		check(preview==g.weapon(h).atk+maxi(2,prior) and not g.festival.v.hex.damage,"rage counted once in preview")
		check(g.act("hit",h.z,enemy.z) and h.rage==0 and g.festival.v.hex.damage==maxi(0,2-prior),"only new rage counts toward curse feat")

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
	common_items()
	effects()
	blood_echo()
	shared_keywords()
	full_battles()
	print("PASS ",checks," treasure checks, failures ",failed)
	quit(int(failed>0))
