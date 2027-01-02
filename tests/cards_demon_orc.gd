extends "res://tests/cards_neutral.gd"


func cases():
	check_batch(121)
	fresh(3)
	var hero = g.heroes[0]
	hero.hp=3
	expect(not play(122,hero.z,-1,true) and hero.hp==3,"cannot pay last life")
	fresh(3)
	var leech = g.spawn(123,0,29)
	leech.ap=2
	var foe = g.spawn(4,1,30)
	expect(g.act("hit",29,30) and not g.drained,"full hp")
	g.heroes[0].hp-=1
	expect(g.act("hit",29,30) and g.drained,"real drain")
	expect(play(124,39),"wing")
	var before=foe.hp
	g.finish_turn()
	expect(foe.hp==before-2,"drain before wing")
	fresh(3)
	var pawn=g.spawn(125,0,29)
	pawn.shield=true
	g.spawn(4,1,20).hp=2
	expect(not play(127,28,[29]) and pawn.hp==4,"pair required")
	expect(play(127,28,[29,20]) and 29 not in g.units and 20 not in g.units,"sacrifice resolves before blast")
	fresh(4)
	var rider = g.spawn(135,0,38)
	expect(g.act("walk",38,41) and rider.ap==1 and g.act("hit",41,42)==false,"three steps leave one action")
	foe=g.spawn(4,1,42)
	expect(g.act("hit",41,42) and foe.slow==1,"slow at distance")
	fresh(4)
	var guard=g.spawn(132,0,38)
	guard.armor=1
	expect(play(131,38) and guard.rage==0 and guard.hp==8,"actual wound")
	expect(play(131,38) and guard.rage==4 and guard.hp==7,"wound and spell each grant rage")
	fresh(4)
	var orc = g.spawn(132,0,39)
	orc.ap = 2
	g.spawn(125,1,40).hp=1
	expect(g.act("hit",39,40) and orc.rage==2,"fresh rage survives retaliation")
	fresh(4)
	var cart = g.spawn(130,0,39)
	cart.charge=1
	cart.hp=3
	cart.ap=2
	g.spawn(11,1,40).hp=1
	expect(g.act("hit",39,40) and g.act("step",39,40) and cart.hp==5,"advance once, repair")
	fresh(3)
	g.spawn(125,0,29)
	expect(g.auto_choices(128,28).is_empty(),"avoid empty sacrifice")
