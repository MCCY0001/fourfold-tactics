extends "res://tests/festival_items.gd"

func state(id,signs=[]):
	var g=position(id,true)
	var v=g.festival.v
	v.graves=[5,6]
	g.festival.signs=signs
	var a=g.units[39]
	a.exhaust=false
	a.used=0
	a.ap=2
	for z in [39,37,58]:
		g.units[z].hp-=int(g.units[z].hp>1)
		g.units[z].ap=2
		g.units[z].home=[g.turn,z+9]
		g.units[z].printed={"k":g.units[z].k,"id":90+z,"mod":0}
	g.units[58].home=[g.turn,57]
	g.units[58].shadow=32
	g.units[58].shade_end=g.turn+2
	g.units[58].birth=g.turn-1
	g.units[37].birth=g.turn-1
	g.units[37].shield=true
	g.spawn(4,0,57).ap=2
	g.spawn(4,0,49).ap=2
	if id in ["ghost","rope"]:g.units.erase(49)
	g.spawn(4,1,59).hp=4
	g.spawn(4,1,36)
	g.spawn(4,1,50).hp=2
	g.units[48].hp-=1
	return g

func play(g,z=-1,n=-2,slot=0):
	var id=g.festival.slots[slot]
	for pair in A.options(g,id):
		if (z<0 or z==pair[0]) and (n==-2 or n==pair[1][0]):
			return g.act("relic",slot,pair[0],false,pair[1])
	return false

func put(g,k,z):
	var p=g.players[0]
	p.hand=[k]
	p.tags=[{"k":k,"id":409,"mod":0}]
	p.energy=10
	return g.act("card",0,z,false,g.auto_choices(k,z))

func items():
	var count=0
	for id in A.T.DATA:
		var g=state(id)
		var before=snapshot(g)
		var options=A.options(g,id)
		if not options:
			check(false,"no action "+id)
			continue
		var pair=options.front()
		var copy=g.preview_copy()
		check(not g.act("relic",0,-1,false,pair[1]) and snapshot(g)==before,"invalid free "+id)
		check(copy.act("relic",0,pair[0],false,pair[1]) and snapshot(g)==before,"preview "+id)
		check(play(g) and snapshot(g)==snapshot(copy),"commit "+id)
		check(g.festival.uses[id]==A.T.DATA[id][2]-1 and not A.options(g,id),"once "+id)
		count+=1
	print("ACTIVE_V2 ",count)

func chains():
	var g=state("vow",["white"])
	check(play(g,40,41) and g.V.at(g,"white")==40 and not g.heroes[0].shield,"vow triggers white before swing")
	check(put(g,4,38) and g.V.at(g,"white")==-1,"flag used once")
	g=state("kiln",["cast","oldwall"])
	check(play(g,48) and g.players[0].tags.back().has("plan"),"blueprint")
	var p=g.players[0]
	p.energy=9
	check(g.act("card",p.hand.size()-1,48) and g.units[48].rebuilt and g.festival.v.uses.has("oldwall"),"rebuild")
	var count=p.hand.size()
	g.hit(48,99,true)
	check(p.hand.size()==count,"no blueprint recursion")
	g=state("gear",["heat"])
	g.festival.charges.gear=0
	g.heal(g.units[48],4)
	check(g.festival.charges.gear==2,"actual repair twice")
	g=state("lure",["beast"])
	check(play(g,42,41) and g.units.values().any(func(a):return a.has("spirit")),"trap chain")
	g=state("ember",["blood"])
	check(play(g,58) and g.festival.v.paid==2 and g.heroes[0].hp==10,"real payment")
	check(g.act("hit",58,59) and g.heroes[0].hp>10 and not g.festival.v.paid,"recover")
	g=state("glass",["mirror","shimmer"])
	var a=g.units[39]
	a.returning=g.RETURN_NOW
	check(play(g,39) and a.z==30 and a.shadow==39 and not g.festival.v.uses.has("mirror"),"swap is not return")
	check(g.act("return",30) and a.z==39 and a.shadow==30 and a.mirror==g.turn,"true return")
	g=state("chime",["soul","wick","lullaby"])
	g.apply_curse(g.units[31],1)
	var total=g.units.size()
	check(play(g,39,31) and g.units.size()==total+1 and g.festival.v.has("apparition"),"soul chain")
	g=state("scroll")
	check(play(g,37) and not g.units.has(37) and g.players[0].tags.back().id==127,"physical recall")
	check(g.act("card",g.players[0].hand.size()-1,38) and g.units[38].printed.id==127 and not A.options(g,"scroll"),"physical redeploy")
	g=state("plume")
	g.players[0].pile.clear()
	g.players[0].stock.clear()
	check(not play(g) and g.festival.uses.plume==1,"no card to fetch")
	g=state("fang",["attune","accord","motor"])
	g.players[0].energy=0
	check(play(g) and g.players[0].energy==0 and g.festival.v.affinity==2 and g.festival.v.uses.has("motor"),"empty slot chain")
	g=state("fang",["attune"])
	g.festival.slots=["fang","gear","coal"]
	g.festival.curses.append("seal")
	g.festival.v.empty=false
	g.players[0].energy=0
	check(not play(g),"seal is not empty")
	g=state("gear",["rime","hatch"])
	g.freeze_ground(64,0)
	g.V.spread(g)
	check(g.festival.v.seeded and put(g,161,64) and not g.ice.has(64),"ice deploy")
	g=state("gear",["surge","drum"])
	g.units.erase(48)
	check(put(g,4,43) and g.steps.size()>0,"third ring deployment")

func rescue():
	var g=state("gear",["rescue"])
	g.festival.v.swap_top=true
	var p=g.players[0]
	var top={"k":4,"id":77,"mod":1}
	var hand={"k":5,"id":41,"mod":2}
	p.tags=[hand]
	p.hand=[5]
	p.stock=[top]
	p.pile=[4]
	g.side=1
	g.heroes[0].hp=12
	g.V.harm(g,g.heroes[0],1,"普攻")
	g.side=0
	g.V.rescue(g)
	check(g.festival.v.responses.size()==1 and g.V.Answers.resolve(g,0,0),"rescue choice")
	check(p.tags==[top] and p.hand==[4] and p.stock==[hand] and p.pile==[5],"swap top preserves enchantments")
	g.festival.v.rescue=true
	p.stock=[]
	p.pile=[]
	g.V.rescue(g)
	check(not g.festival.v.responses,"no swap with empty draw pile")

func _initialize():
	rescue()
	items()
	chains()
	print("VOWS_OK " if not failed else "FAIL ",checks," failed ",failed)
	quit(int(failed>0))
