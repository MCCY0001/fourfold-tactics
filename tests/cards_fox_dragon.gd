extends "res://tests/cards_neutral.gd"


func cases():
	check_batch(153)
	fresh(5)
	var walker = g.spawn(153,0,38)
	walker.ap = 3
	expect(g.act("walk",38,39) and g.can_return(walker),"latest shadow")
	var foe=g.spawn(4,1,29)
	expect(play(154,29,38) and foe.hp==2 and not g.can_return(walker),"consume one shadow")
	g.act("end")
	g.act("end")
	expect(not g.can_return(walker),"cannot use consumed shadow later")
	fresh(5)
	g.spawn(155,0,38)
	g.spawn(4,1,39)
	expect(g.hunt_damage(39)==3,"unflanked")
	g.spawn(11,0,40)
	expect(g.hunt_damage(39)==3,"stone wall cannot flank")
	g.units.erase(40)
	g.spawn(4,0,40)
	expect(g.hunt_damage(39)==6,"opposing positions")
	fresh(5)
	var hero=g.heroes[0]
	hero.ap=3
	foe=g.spawn(4,1,38)
	g.spawn(157,0,39)
	expect(g.act("hit",37,38) and play(159,37) and hero.used==1,"keep count when equipping")
	expect(g.power(hero,foe)==4 and g.act("hit",37,38) and g.strikes(hero).is_empty(),"second hit only")
	fresh(5)
	walker=g.spawn(153,0,38)
	g.spawn(72,0,29)
	expect(play(71,38,39) and g.can_return(walker),"blink plus mirror")
	g.act("end")
	g.act("end")
	expect(g.can_return(walker),"mirror extends the return window")
	fresh(6)
	var hammer=g.heroes[0]
	hammer.w=164
	foe=g.spawn(4,1,38)
	g.spawn(11,1,39)
	expect(g.power(hammer,foe)==4,"wall card is not terrain")
	g.units.erase(39)
	g.obstacles=[39]
	expect(g.power(hammer,foe)==6,"rock bonus")
	for energy in [1,2,4]:
		fresh(6)
		g.players[0].energy=energy
		var a=g.spawn(165,0,39)
		var b=g.spawn(165,0,40)
		b.hp=1
		g.spawn(166,0,31)
		g.spawn(166,0,30)
		g.spawn(167,0,41)
		g.spawn(167,0,32)
		var target=g.spawn(4,1,42)
		g.finish_turn()
		expect(a.armor==0 and b.armor==2*int(energy>=2),"both cubs protect lowest")
		expect(g.units[32].shield==(energy>=2) and a.shield==(energy>=2) and not b.shield,"each nest picks its local highest")
		expect(target.hp==(3 if energy>=2 else 7) and g.players[0].energy==energy,"two lightning strikes, no charge")
	fresh(6)
	g.players[0].energy=2
	g.spawn(167,0,41)
	g.spawn(167,0,39)
	g.spawn(4,1,40).hp=2
	var second=g.spawn(4,1,42)
	g.finish_turn()
	expect(40 not in g.units and second.hp==5,"resolve by cell and retarget after first kill")
