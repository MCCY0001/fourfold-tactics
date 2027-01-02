extends SceneTree
const R=preload("res://src/app/festival_run.gd")
const J=preload("res://src/app/journey.gd")
const P=preload("res://src/app/profile.gd")
const G=R.G
const F=R.F
var checks=0
var failed=0

func check(ok,desc):
	checks+=1
	if not ok:
		printerr("FAIL ",desc)
		failed+=1

func board(r,first=-1):
	var g = G.new()
	var foe = r.matchup
	check(g.reset(0,0,foe.seed,1,foe.realm,[],false,[r.race,foe.rival],[],first,true,[],R.config(r)),"dynamic deck")
	return g

func simulate(race,lane,length,number):
	var p=P.new()
	p.saga.heroes[race]=R.hero(p.saga,race)
	p.saga.heroes[race].xp=10
	check(R.open(p.saga,race,lane,length,0,16,number),"start")
	var r=p.saga.run
	check(R.change(p,"take",0 if lane==0 else 1),"gift")
	var rounds=[]
	var last_budget=0
	var fatigue=[]
	for n in length:
		check(R.change(p,"fight",r.choice),"go")
		var g=board(r)
		var mirror=board(r)
		var probe=g.preview_copy()
		probe.confirm_opening([])
		if probe.side==0:probe.act("end")
		var policy=G.Policy.new()
		policy.start(probe,0)
		check(policy.budget>last_budget,"increasing AI budget")
		last_budget=policy.budget
		var slots=g.opening_discards(0)
		check(g.confirm_opening(slots),"opening")
		r.journal.append(["deal",slots])
		var loops=0
		while g.winner<0 and loops<400:
			var cmd=g.choose()
			if not g.act.callv(cmd):
				check(false,[race,number,cmd,g.side])
				return {}
			r.journal.append(cmd)
			loops+=1
		check(g.winner>=0,"finite")
		if g.winner<0:return {}
		check(J.replay(mirror,r) and mirror.winner==g.winner and mirror.players==g.players and mirror.units==g.units and mirror.festival==g.festival,"replay "+str([race,number,r.stage]))
		rounds.append(g.round_number())
		fatigue.append(g.players[0].fatigue)
		check(R.settle(p,g),"settle")
		check(not R.settle(p,g),"no duplicates")
		if r.phase=="report":break
		check(R.change(p,"chest"),"open once")
		check(R.change(p,"take",lane%2),"loot")
		if r.phase=="boon":check(R.change(p,"take",1 if lane==0 else 0),"bonus")
		if r.grant=="train":
			var i=r.cards.size()-1
			check(R.change(p,"train",i,F.Enchant.offers(r,r.cards[i])[0]),"gift")
		var stops=R.S.places(r)
		stops.erase("trial")
		check(R.change(p,"branch","camp" if "camp" in stops else stops.front()),"follow road")
		if r.grant:R.change(p,"pass_grant")
		if r.branch!="camp":continue
		if r.hp<23:
			R.change(p,"heal")
			if r.grant=="train":check(R.change(p,"pass_grant"),"resolve first-rest gift")
		elif lane==1:R.change(p,"prepare",0)
		else:
			var i=r.cards.size()-2
			R.change(p,"train",i,F.Enchant.offers(r,r.cards[i])[0])
	print("RESULT ",[race,lane,length,number,r.result,r.stage,rounds,fatigue,r.cards.size(),r.signs])
	return r

func edge_cases():
	var p=P.new()
	R.open(p.saga,0,0,3,0,16,45)
	var r=p.saga.run
	R.change(p,"take")
	R.change(p,"fight")
	for n in [1,2,3,4,5,9,10,21,150]:
		r.cards=[]
		for i in n:R.give(r,4,1 if i==0 else 0)
		for first in 2:
			var g=board(r,first)
			var a=g.players[0]
			check(a.hand.size()==mini(3+first,n) and a.fatigue==0,"initial draw")
			check(g.confirm_opening(range(mini(a.hand.size(),a.pile.size()))),"mulligan")
			check(a.tags.filter(func(c):return c.get("mod")==1).size()+a.stock.filter(func(c):return c.mod==1).size()==1,"copy")
			if n<=4:
				while a.round<2:g.act("end")
				check(a.fatigue==int(n<=3+first),"fatigue")
			var ai=g.preview_copy(true)
			check(ai.players[1-g.side].tags.is_empty() and ai.players[0].stock.is_empty(),"private")
			check(not g.reset(0,1,3,1,0,[1]),"ordinary mode rejects")
	check(not R.Rules.valid([]) and not R.Rules.valid([r.cards[0],r.cards[0]]),"invalid")

func _initialize():
	edge_cases()
	var args=OS.get_cmdline_user_args()
	for race in F.ROSTER:
		for lane in 3:
			for n in ([3] if args.is_empty() else R.LENGTHS):
				for j in (1 if args.is_empty() else int(args[0])):
					simulate(race,lane,n,701+j)
	print("PASS ",checks," festival checks; failed ",failed)
	quit(int(failed>0))
