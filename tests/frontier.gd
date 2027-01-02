extends SceneTree
const R=preload("res://src/app/festival_run.gd")
const D=R.DB
const G=R.G
var g
var total=0
var errors=0

func check(value,label):
	total+=1
	if not value:
		errors+=1
		printerr("FAIL ",label)

func reset(race=0):
	g=G.new()
	g.reset(0,1,203,1,0,[],false,[race,1])
	g.obstacles=[]
	g.players[0].energy=10
	g.players[0].cap=10

func card(k,z,picks=-1,paid=false):
	var p=g.players[0]
	p.hand=[k]
	p.energy=10
	var original=g.units.duplicate(true)
	g.simulate("card",0,z,paid,picks)
	check(g.units==original and p.hand==[k] and p.energy==10,["preview",k])
	check(g.act("card",0,z,paid,picks) and not p.hand,["use",k,z,picks])

func unit(k,z,s=0):
	var a=g.spawn(k,s,z)
	a.ap=D.CARDS[k].ap
	return a

func place_hero(s,z):
	var h=g.heroes[s]
	g.units.erase(h.z)
	h.z=z
	g.units[z]=h
	return h

# Independent damage oracle across every weapon, soldier and attacking building.
# Keep the defender alive so that armour, overkill and death effects cannot
# disguise a wrong bonus. No adjacent allies, extra effects or terrain buffs.
func attack_matrix():
	var count=0
	var pairs=0
	for k in D.WEAPONS+D.ARMY+D.BUILDINGS:
		var d=D.CARDS[k]
		if d.atk<=0:continue
		count+=1
		for target in [4,11,12]:
			for hurt in [false,true]:
				for bonus in [0,2,4]:
					reset(maxi(d.get("race",0),0))
					var pos=38 if d.r>1 else 39
					var h=place_hero(0,pos if k in D.WEAPONS else 19)
					var u=h if k in D.WEAPONS else unit(k,pos)
					if u==h:
						u.w=k
						u.dur=d.dur
					var v=place_hero(1,40) if target==12 else unit(target,40,1)
					v.extra_hp=20
					v.hp=g.maxhp(v)-int(hurt)
					for i in int(bonus/2):g.give_mark(v)
					var hp=v.hp
					var label=[k,target,hurt,bonus]
					pairs+=1
					if k==102 and target==12:
						check(40 not in g.strikes(u) and not g.act("hit",pos,40),["hero excluded",label])
						continue
					var damage=d.atk+bonus
					if target==11:damage+={3:9,32:d.atk,37:5,66:1,89:1,99:2,171:2,197:2}.get(k,0)
					if hurt and (k in [20,174] or (k==93 and target==4)):damage+=2
					if target==4 and (k==133 or (k==95 and not hurt)):damage+=2 if k==133 else 1
					if k==145 and bonus:damage+=1
					var preview=g.damage_preview(u,40)[40]
					var events=g.simulate("hit",pos,40)
					check(g.mark_bonus(v)==bonus and v.hp==hp,["preview changed target",label])
					var ok=g.act("hit",pos,40)
					check(ok and preview==damage and v.hp==hp-damage and g.mark_bonus(v)==0,["hit",label,ok,preview,damage,hp-v.hp])
					check(events==g.events,["different events",label])
					var slow=0
					if k in [19,28,39,135] or (target==4 and (k==181 or (k==174 and hurt))):slow=2 if k==19 and target==4 else 1
					check(v.slow==slow,["slow",label,v.slow])
	print("ATTACKS ",count," CASES ",pairs)

func combinations():
	reset(2)
	var v=unit(4,39,1)
	v.extra_hp=10
	v.hp=g.maxhp(v)
	card(53,39)
	check(g.mark_bonus(v)==2 and v.hp==17,"first mark")
	card(53,39)
	check(g.mark_bonus(v)==4 and v.hp==16,"repeat mark retains the point of direct damage")
	card(57,39)
	check(v.hp==10 and g.mark_bonus(v)==0,"star arrow spends the entire stack")
	reset(2)
	v=unit(4,39,1)
	card(57,39)
	check(v.hp==5 and g.mark_bonus(v)==2,"unmarked star arrow sets up the next attack")
	g.give_mark(v,1)
	check(g.mark_bonus(v)==3,"arbitrary mark values")
	g.turn+=3
	check(g.mark_bonus(v)==0,"expired mark")
	g.give_mark(v,3,4)
	g.give_mark(v,2)
	check(g.mark_bonus(v)==5 and v.mark==g.turn+4,"no stale bonus or shortened extension")
	reset(2)
	v=unit(4,39,1)
	g.give_mark(v,4)
	var b=unit(4,40,1)
	card(191,39,[40])
	check(g.mark_bonus(b)==4 and not g.mark_bonus(v) and v.hp==5,"transfer full amount without spending")
	for race in [2,3,6,7]:
		reset(race)
		v=unit(4,39,1)
		v.extra_hp=9
		v.hp=g.maxhp(v)
		b=unit(4,40,1)
		g.give_mark(v,4)
		g.give_mark(b)
		var base={2:2,3:4,6:2,7:1}[race]
		var hits=g.skill_preview(0,39)
		check(hits[39]==base+4 and g.mark_bonus(v)==4,["skill preview",race])
		check(g.act("skill",-1,39) and v.hp==16-base-4 and not g.mark_bonus(v),["direct skill spends once",race])
		check(b.hp==(5 if race==6 else 7) and g.mark_bonus(b)==2,["no collateral spend",race])
		check(v.slow==(2 if race==7 else 0),["skill slow",race])
	reset(2)
	v=unit(4,39,1)
	var hunter=unit(174,38)
	v.shield=true
	g.give_mark(v,4)
	check(g.act("hit",38,39) and v.hp==7 and not v.shield and not g.mark_bonus(v),"shielded direct hit consumes mark")
	reset(2)
	v=unit(4,39,1)
	v.armor=2
	g.give_mark(v,4)
	card(16,39)
	hunter=unit(174,38)
	check(g.mark_bonus(v)==4 and v.hp==7 and g.power(hunter,v)==5,"armour loss is not a wound, normal spells leave marks")
	reset()
	var knight=unit(46,39)
	b=unit(11,38)
	b.shield=true
	check(g.power(knight)==D.CARDS[46].atk,"shielded building cannot form ranks")
	unit(4,30).shield=true
	check(g.power(knight)==D.CARDS[46].atk+1,"shielded soldier forms ranks")
	reset(3)
	var hero=g.heroes[0]
	card(64,hero.z,-1,true)
	card(64,hero.z)
	check(hero.steal==3 and hero.boost==4,"weaker contract keeps stronger drain")
	reset(7)
	v=unit(4,39,1)
	g.resolve_spell(85,39,false,-1,14)
	var expiry=v.curse
	g.apply_curse(v,1)
	check(expiry==g.turn+3 and v.curse==expiry and v.curse_damage==D.CARDS[85].curse+1,"curse keeps extended duration")

func stacking():
	reset(4)
	var orc=unit(67,39)
	var target=unit(4,40,1)
	var left=unit(68,30)
	var right=unit(68,48)
	orc.armor=1
	g.hit(39,1)
	check(orc.rage==0,"absorbed hit grants no rage")
	g.hit(39,1)
	g.hit(39,1)
	check(orc.rage==8 and left.id in g.active_structures and right.id in g.active_structures,"both totems and both wounds")
	g.heal(orc,1)
	var power=D.CARDS[67].atk+8
	check(g.damage_preview(orc,40)[40]==power and orc.rage==8,"healing and preview preserve rage")
	target.shield=true
	check(g.act("hit",39,40) and orc.rage==0 and not target.shield,"spend all rage on attack even into shield")
	reset(1)
	target=unit(4,39,1)
	card(16,39)
	card(16,39)
	check(target.slow==4,"slow sums before turn start")
	g.act("end")
	check(target.ap==0 and target.slow==0,"floor action at zero and clear slow")
	reset(7)
	target=unit(4,38,1)
	g.apply_curse(target,1)
	g.apply_curse(target,2)
	g.act("end")
	check(g.act("hit",38,37) and target.hp==D.CARDS[4].hp-3 and target.curse_damage==0,"one combined recoil")
	target.curse=g.turn-1
	target.curse_damage=7
	g.apply_curse(target,2)
	check(target.curse_damage==2,"expired damage never reactivates")


func cases():
	reset()
	var a=unit(169,39)
	check(g.damage_after_defence(a,2)==2,"no guard on friendly turn")
	g.side=1
	check(g.damage_after_defence(a,2,true)==1 and g.damage_after_defence(a,2)==2,"lone guard")
	reset()
	a=unit(4,38)
	var b=unit(5,39)
	g.players[0].hand=[170]
	g.realm.halted[b.id]=true
	check(not g.act("card",0,38,false,[39]) and a.z==38 and b.z==39 and g.players[0].energy==10,"blocked swap atomic")
	g.realm.halted.clear()
	var points=a.ap
	card(170,38,[39])
	check(a.z==39 and b.z==38 and a.ap==points,"swap")
	card(171,37)
	var tower=unit(10,40,1)
	check(g.power(g.heroes[0],tower)==g.C[171].atk+2,"hook")
	a.hp-=3
	card(172,39)
	check(a.hp==g.maxhp(a)-1 and not g.strikes(a),"stop attacking")
	card(173,29,[38])
	check(b.plate==1,"cover")
	reset()
	a=unit(174,38)
	b=unit(4,40,1)
	b.hp-=1
	check(g.act("hit",38,40) and b.hp==3 and b.slow==1,"hunt a hurt soldier")
	card(175,28)
	card(177,29)
	check(g.units[29].armor==1,"hound")
	var e=unit(4,19,1)
	g.move_to(e,28,[28])
	check(e.slow==2 and e.hp==6 and 28 not in g.traps,"tripwire")
	reset()
	a=unit(4,39)
	card(176,39,[38])
	check(a.z==38,"guide")
	reset()
	a=unit(178,38)
	b=unit(4,39,1)
	unit(29,31)
	check(g.act("hit",38,39,true) and b.z==40 and b.hp==g.maxhp(b)-g.C[178].atk-1,"push next to monument")
	reset()
	a=unit(179,38)
	tower=unit(10,39)
	tower.hp-=3
	check(not g.act("end",-1,-1,false,[["repair38",37]]) and g.side==0,"no illegal repair")
	check(g.act("end",-1,-1,false,[["repair38",39]]) and tower.hp==g.maxhp(tower)-1,"cart")
	reset()
	a=unit(4,39)
	unit(180,29)
	check(g.act("walk",39,40) and a.plate==2,"beacon")
	card(181,37)
	b=unit(4,38,1)
	check(g.power(g.heroes[0],b)==g.C[181].atk+1,"intercept")
	b.shield=true
	b.armor=3
	card(182,38)
	check(not b.shield and b.armor==3 and b.hp==7,"shield only")
	card(182,38)
	check(b.armor==0 and b.hp==6,"armor before damage")
	reset()
	a=unit(183,38)
	unit(4,39,1)
	unit(4,40,1)
	check(39 not in g.strikes(a) and 40 in g.strikes(a),"crossbow range")
	reset()
	a=unit(184,38)
	a.hp=2
	unit(4,39,1)
	check(g.act("hit",38,39) and g.steps and g.act("step",38,29),"wounded messenger")
	reset()
	a=unit(4,40)
	card(185,38,[40,39])
	check(g.formed(a),"assemble")
	a.shield=true
	card(186,39,[38])
	check(not a.shield and g.units[38].shield,"transfer one shield")
	reset()
	a=unit(4,29)
	card(187,38)
	check(g.act("walk",38,39) and g.act("step",29,38) and a.z==38,"follow")
	reset(1)
	a=unit(109,39)
	a.hp-=2
	card(188,38,[39,38])
	check(a.hp==g.maxhp(a),"precision repair")
	a.exhaust=true
	card(189,39)
	check(a.plate==3,"exhausted armor")
	reset(1)
	a=unit(109,39)
	a.armor=1
	unit(190,38)
	g.Frontier.dawn(g)
	check(g.act("step",39,40) and a.armor==0 and a.plate==2 and not g.steps,"switch rail")
	reset(2)
	a=unit(4,38,1)
	b=unit(4,39,1)
	a.mark=g.turn+2
	card(191,38,[39])
	check(a.hp==5 and a.mark<g.turn and b.mark>=g.turn,"pass mark")
	reset(2)
	a=unit(192,38)
	b=unit(4,29)
	unit(4,39,1)
	check(g.act("hit",38,39) and g.act("step",38,47) and g.act("step",29,38) and b.z==38,"skate relay")
	reset(2)
	card(175,38)
	card(193,39,[38,40])
	check(38 not in g.traps and g.traps[40].k==175,"move own trap")
	reset(3)
	a=unit(60,39)
	var hp=g.heroes[0].hp
	g.players[0].hand=[194]
	check(not g.act("card",0,38,true,[39]) and g.heroes[0].hp==hp,"no charge for incomplete pair")
	card(194,38,[39,40],true)
	check(a.z==40 and g.heroes[0].hp==hp-1,"blood movement")
	card(196,40)
	check(40 not in g.units,"sacrifice")
	reset(3)
	g.heroes[0].hp=8
	a=unit(195,38)
	unit(4,39,1)
	check(g.act("hit",38,39) and g.heroes[0].hp==8+mini(3,g.C[195].atk),"low health drain")
	reset(4)
	a=unit(197,38)
	b=unit(4,30)
	b.birth=g.turn-1
	unit(11,39,1).hp=1
	check(g.act("hit",38,39) and g.act("step",30,39),"breach")
	b.hp=2
	b.rage=1
	card(198,39)
	check(b.hp==5,"rage heal")
	reset(4)
	a=unit(199,40)
	b=unit(66,39)
	unit(4,41,1)
	check(g.act("hit",40,41) and g.act("step",39,30) and g.far(b),"advance to raid")
	reset(5)
	unit(200,29)
	a=unit(153,38)
	a.hp-=2
	check(g.act("walk",38,39) and g.act("return",39,38) and a.hp==g.maxhp(a),"return by lamp")
	reset(5)
	a=unit(201,38)
	b=unit(73,40)
	unit(4,39,1)
	check(g.act("hit",38,39) and g.act("step",40,31),"flanking partner")
	unit(73,29)
	check(not g.targets(202,0),"two hits required")
	g.heroes[0].used=2
	card(202,29,[30])
	check(g.heroes[0].z==30 and g.heroes[0].used==2,"retreat")
	reset(6)
	a=unit(203,38)
	g.freeze_ground(38,0)
	check(g.act("walk",38,39) and 39 in g.ice,"extend frost")
	b=unit(4,40,1)
	card(204,40,[39])
	check(b.z==41,"crosswind")
	unit(205,38)
	g.players[0].energy=3
	check(g.act("end",-1,-1,false,[["nest38",39]]) and a.plate==2,"nest")
	reset(6)
	unit(205,38)
	unit(205,40)
	a=unit(165,39)
	unit(165,41)
	g.players[0].energy=3
	check(not g.act("end",-1,-1,false,[["nest38",41]]),"each guard checks its own range")
	check(not g.act("end",-1,-1,false,[["nest38",39],["nest38",39]]),"no duplicate source")
	check(g.act("end",-1,-1,false,[["nest38",39],["nest40",39]]) and a.plate==4,"guards may protect same ally")
	reset(2)
	var archer=place_hero(0,37)
	archer.w=2
	archer.dur=3
	archer.ap=2
	unit(56,28)
	unit(56,55)
	unit(4,38,1)
	unit(4,47,1)
	check(g.act("hit",37,38) and g.act("step",37,46) and archer.ap==1 and not g.steps,"first free step")
	check(g.act("hit",46,47) and g.act("step",46,37) and archer.ap==0 and archer.skate==2,"second attack grants fresh skirmish")
	check(not g.steps and not g.act("step",37,46) and archer.used==2,"movement does not grant another attack or step")
	reset(2)
	var quarry=unit(4,39,1)
	card(57,39)
	check(g.act("step",37,46),"first shooting star")
	card(57,39)
	check(g.act("step",46,37) and quarry.hp==1 and g.heroes[0].skate==2,"second shooting star offers a fresh step")
	reset(7)
	a=unit(206,38)
	b=unit(4,39)
	a.soul=true
	g.Frontier.dawn(g)
	check(g.act("step",38,39) and not a.soul and b.shield,"soul")
	a=unit(4,40,1)
	card(207,40)
	var curse=a.curse
	card(207,40)
	check(curse==a.curse and a.slow==1,"keep curse")
	card(208,28)
	check(g.units[28].phantom and not g.units[28].shield,"summon without shield")
	card(208,28)
	check(g.units[28].shield and not g.targets(208,0),"do not summon if shielded phantom present")

func opening_variety(r,row):
	var cards=R.Rewards.ids(r)
	var recommended=R.Rewards.linked(cards,row.gift+row.core)
	var common=r.offers.duplicate()
	var trios={}
	for n in 32:
		r.seed=2048+n
		var trio=R.bonuses(r,"gift")
		check(trio==R.bonuses(r,"gift"),["reproducible gifts",row.id])
		check(R.Rewards.unique(trio).size()==3 and trio.any(func(id):return id in recommended),["linked gift",row.id])
		check(trio.any(func(id):return id in R.F.EXCLUSIVE[r.race]) and trio.any(func(id):return id in R.F.UNIVERSAL),["mixed pool",row.id])
		common=R.Rewards.hits(common,trio)
		trio.sort()
		trios[str(trio)]=true
	check(not common and trios.size()>=12,["no fixed item or trio",row.id])

func rewards():
	var used={}
	for race in 8:
		for lane in 3:
			var row=R.F.path(race,lane)
			var counts=D.preset(D.ROUTES[race][lane],race).counts.duplicate()
			for k in D.LIST:
				if counts[k]:used[k]=true
			for k in row.swap:counts[k]-=1
			for k in row.pivot:counts[k]+=1
			check(D.valid(counts) and D.compatible(counts,race),["pivot",row.id])
			for length in R.LENGTHS:
				var book=R.fresh()
				book.heroes[race]=R.hero(book,race)
				book.heroes[race].xp=12
				check(R.open(book,race,lane,length,0,16,183+lane),"start")
				var r=book.run
				var cards=R.Rewards.ids(r)
				check(r.initial==row.initial and cards.size()==10 and r.offers.any(func(id):return R.Rewards.sources(cards,id).size()>0),["gift",row.id])
				if length==5:opening_variety(r.duplicate(true),row)
				R.add_sign(r,r.offers[0])
				r.stage=1
				R.offers(r)
				check(r.offers[0].size()==3 and r.offers[1].size()==2 and r.offers[2].size() in [1,2],["three packs",row.id])
				if length==3:
					var saved=r.duplicate(true)
					check(r.paired.size()==3 and R.Rewards.unique(r.paired).size()==3,"three different items")
					check(R.Rewards.hits(R.Rewards.sources(cards+r.offers[0],r.paired[0]),r.offers[0]).size()>0,["direct synergy",row.id])
					check(R.bonuses(saved,"pair")==r.paired,"pair restored")
					for id in R.F.pool(race):R.add_sign(saved,id)
					R.offers(saved)
					check(saved.paired.count("edition")==1 and saved.paired.count("supply")==2,"depleted paired pool")
					check("edition" in R.bonuses(saved,"core"),"depleted regular pool")
	check(not R.Rewards.eligible([149,150],"lure") and R.Rewards.eligible([175],"lure"),"trap card required")
	check(not R.Rewards.eligible([4],"trail") and R.Rewards.eligible([16],"trail"),"aimed spell required")
	check(used.size()==202 and used.has(102),"preset coverage including 城垛重弩")
	for k in range(169,209):check(k in used,["new card in preset",k])
	check(not R.Rewards.eligible([73,155],"mirror") and R.Rewards.eligible([73,155,71],"mirror"),"removed sources")

func _init():
	stacking()
	cases()
	attack_matrix()
	combinations()
	rewards()
	print("FRONTIER_OK ",total," ERRORS ",errors)
	quit(int(errors>0))
