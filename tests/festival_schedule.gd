extends SceneTree
## Schedule invariants use synthetic outcomes. Combat and journal tests are separate.
const R=preload("res://src/app/festival_run.gd")
const P=preload("res://src/app/profile.gd")
const Stage=preload("res://src/ui/festival_stage.gd")
var total=0
var failures=0

func check(ok,msg):
	total+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func settle(p,win,hp=22,retreat=false):
	var r=p.saga.run
	var foe=r.matchup
	var g=R.G.new()
	var cfg=R.config(r)
	var preview=R.S.upcoming(r)
	var merit=R.base_merit(r,preview)
	var before=r.coins
	check(g.reset(0,0,foe.seed,1,foe.realm,[],false,[r.race,foe.rival],[],0,true,[],cfg),"reset")
	check(g.heroes[1].hp==R.Rules.enemy_hp(R.tier(r)) and g.heroes[1].armor==R.Rules.enemy_armor(R.tier(r)),"map stats")
	check(g.festival.difficulty==1+r.diff*2+r.fights.size(),"strength")
	check(cfg.tower==g.units.values().any(func(u):return u.k==10),"tower")
	if r.trial:check(cfg.limit==6 and not g.skill_access[0],"restriction")
	if cfg.final:
		check(foe.realm==r.host,"host")
		check(g.festival.final,"home advantage")
	g.winner=0 if win else 1
	g.heroes[0].hp=hp
	check(R.settle(p,g,retreat) and not R.settle(p,g),"one settlement")
	if win and not retreat:
		check(preview==R.S.bonus(r) and r.coins-before==merit,"map reward matches settlement")

func loot(p):
	var r=p.saga.run
	var saved=r.offers.duplicate(true)
	check(not R.change(p,"take",1) and R.change(p,"chest"),"locked until reveal")
	check(not R.change(p,"chest") and saved==r.offers,"fixed")
	var seq=Stage.schedule(r)
	var last=-1.
	for cue in seq:
		check(cue[4]>last and cue[3] in range(5),"stagger and rank")
		last=cue[4]
	check(R.change(p,"take",0),"receive cards")
	if r.phase=="boon":
		check(r.offers.size()==3 and r.offers[0]!=r.offers[1],"bonus options")
		check(R.change(p,"take",0),"receive boon")
	check(r.phase=="camp" and not R.change(p,"take",0),"no repeat")
	if r.grant=="train":
		var index=r.cards.find_custom(func(c):return c.mod==0)
		check(index>=0 and R.change(p,"train",index,R.F.Enchant.offers(r,r.cards[index])[0]) and not r.activity,"independent gift")

func play(length,extras,race,number):
	var p=P.new()
	check(R.open(p.saga,race,0,length,1,16,number),"start")
	var r=p.saga.run
	check(r.initial.size()==10 and R.change(p,"take",0),"start ten")
	var trials=0
	for n in range(1,length+1):
		if n==length:check(r.route.size()==1 and r.route[0].realm==r.host,"final")
		else:check(r.route.all(func(a):return a.realm!=r.host and a.realm not in r.visited),"unique")
		check(R.change(p,"fight",r.choice),"formal")
		settle(p,true)
		if n==length:break
		loot(p)
		if n==(1 if length==3 else 2):
			var rewards=r.relics+r.signs
			check(rewards.size()>=2 and rewards.any(func(id):return R.Rewards.sources(R.Rewards.ids(r),id).size()>0),"compatible item")
		var available="trial" in R.S.places(r)
		check(("trial" in r.atlas.stops[n-1])==(n in R.S.TRIAL[length]),"windows")
		if extras and available:
			trials+=1
			var route=r.route.duplicate(true)
			var cart=r.cart.duplicate()
			var coins=r.coins
			check(R.change(p,"fight",2),"trial")
			settle(p,true)
			loot(p)
			check(r.stage==n and r.route==route and r.cart==cart and r.activity=="" and r.coins==coins+6,"return to origin")
		else:
			var stops=R.S.places(r)
			stops.erase("trial")
			check(R.change(p,"branch","camp" if "camp" in stops else stops.front()),"follow connected stop")
			if r.grant:check(R.change(p,"pass_grant"),"skip stop gift")
		check(not R.change(p,"branch","market") and not R.change(p,"fight",2),"one branch")
		if r.branch=="camp":
			check(R.change(p,"heal") and r.hp==30 and not R.change(p,"prepare",0),"one activity")
		else:check(not R.change(p,"heal"),"trial is not a camp")
		if r.grant:check(R.change(p,"pass_grant"),"decline rest enchantment")
	check(r.phase=="report" and r.stage==length and r.result=="夺冠","champion")
	check(trials<=R.S.TRIAL[length].size() and (extras or trials==0),"trial count")
	check(r.fights.size()==length+trials and p.cups==1 and p.year==17,"once")
	check(R.valid(p.saga) and r.visited.size()==length,"persistent")
	check(R.change(p,"again") and p.saga.run.is_empty() and p.saga.history.size()==1,"archive")
	return r

func failure(hp,retreat):
	var p=P.new()
	R.open(p.saga,5,0,3,0,16,3)
	var r=p.saga.run
	R.change(p,"take")
	R.change(p,"fight")
	settle(p,true,18)
	loot(p)
	check(R.change(p,"fight",2),"enter trial")
	settle(p,false,hp,retreat)
	check(r.hp==hp and r.coins==4 and r.fights.size()==2,"trial damage")
	check(r.phase==("camp" if hp else "report") and p.year==(16 if hp else 17),"failure type")
	if hp:
		check(not R.change(p,"fight",2) and R.change(p,"fight") and R.tier(r)==3,"stronger after retreat")

func _initialize():
	for length in R.LENGTHS:
		for race in 8:
			for extras in [false,true]:
				var a=play(length,extras,race,539)
				check(a==play(length,extras,race,539),"repeatable")
				var b=play(length,extras,race,971)
				check(a.cards!=b.cards or a.visited!=b.visited,"different seed")
	failure(0,false)
	failure(7,false)
	failure(7,true)
	print("PASS ",total," schedule checks, failures ",failures)
	quit(int(failures>0))
