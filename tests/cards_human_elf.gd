extends "res://tests/cards_neutral.gd"


func cases():
	check_batch(137)
	fresh()
	var flag=g.spawn(142,0,40)
	var a=g.spawn(137,0,39)
	var b=g.spawn(138,0,38)
	var c=g.spawn(143,0,30)
	a.ap=2
	b.ap=2
	expect(play(144,38,[39,30]) and a.boost==2 and b.boost==2 and c.boost==2,"mobilize three")
	expect(g.act("walk",39,48) and flag.proc and a.plate==2,"count from starting tile")
	expect(g.act("walk",30,31) and c.shield and c.plate==0,"charge follows allies")
	expect(g.act("walk",48,49) and a.plate==2,"once only")
	fresh()
	g.traps[39]={"k":13,"s":1}
	var scout=g.spawn(89,0,38)
	scout.ap=2
	var heavy=g.spawn(143,0,29)
	expect(g.act("walk",38,39) and scout.hp==0 and g.act("walk",29,30) and heavy.shield,"remember fallen first mover")
	fresh(2)
	var eye = g.spawn(145,0,39)
	var foe=g.spawn(4,1,40)
	expect(g.power(eye,foe)==1,"plain falcon")
	foe.mark=g.turn
	expect(g.power(eye,foe)==4,"marked falcon")
	fresh(2)
	var cat=g.spawn(151,0,38)
	cat.ap=2
	foe=g.spawn(4,1,39)
	g.traps[47]={"s":0,"k":13}
	expect(play(152,46,38),"wolf king")
	expect(g.act("hit",38,39,false,47) and foe.hp==0 and 47 not in g.traps,"trap spent once for seven")
	g.spawn(149,0,40)
	g.hit(40,3)
	expect(g.traps[40].k==14,"snare on death")
