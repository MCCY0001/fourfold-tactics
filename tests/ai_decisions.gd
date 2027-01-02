extends SceneTree
const Battle = preload("res://src/core/battle.gd")
const D = preload("res://data/cards.gd")
var g = Battle.new()
var own
var them
var team
var depth
var checks = 0
var errors = 0
var context = ""


func check(test, label):
	checks += 1
	if not test:
		errors += 1
		printerr("FAIL ",context," ",team," ",depth," ",label)


func at(n):
	return 80-n if team else n


func reset(r, hand = [], energy = 0, skills = false):
	var races = [r,0] if not team else [0,r]
	g.reset(1,1,993,0,0,[],false,races,[],team)
	g.talents = skills
	g.obstacles = []
	own = g.heroes[team]
	them = g.heroes[1-team]
	own.ap = 0
	g.players[team].hand = hand.duplicate()
	g.players[team].energy = energy


func put(k, z, ap = 0, enemy = false):
	var u = g.spawn(k,1-team if enemy else team,at(z))
	u.ap = ap
	if ap: u.birth = g.turn-2
	return u


func relocate(u,z):
	g.units.erase(u.z)
	u.z = at(z)
	g.units[u.z] = u


func choose():
	var before = hash([g.units,g.players,g.traps,g.steps,g.side,g.events,g.rng.state,g.ice])
	var cmd = g.choose(depth)
	check(before==hash([g.units,g.players,g.traps,g.steps,g.side,g.events,g.rng.state,g.ice]),"pure")
	var shadow = g.preview_copy()
	shadow.rng.seed = 1328
	shadow.players[1-team].hand.fill(0)
	shadow.players[team].pile.reverse()
	shadow.players[1-team].pile.reverse()
	check(shadow.choose(depth)==cmd,"hidden cards")
	var sliced = g.Policy.new()
	sliced.start(g,depth)
	sliced.advance(0)
	check(sliced.advance()==cmd,"slicing")
	check(g.ai_stats.nodes<=(256 if depth else 64),"budget")
	return cmd


func play():
	var cmd = choose()
	check(g.act.callv(cmd),["illegal",cmd])
	return cmd


func heroes():
	for r in 8:
		context = "skill"+str(r)
		reset(r,[],2,true)
		relocate(them,38)
		match r:
			0: own.hp=5
			1:
				own.hp=1
			2,3,6: them.hp=2
			4:
				relocate(them,37)
				them.hp=4
				own.ap=1
			5:
				own.ap=1
				them.hp=1
			7:
				own.hp=1
				relocate(them,44)
				put(4,38,0,true)
		var cmd = play()
		check(cmd[0]=="skill",cmd)
		if r in [4,5] and g.winner<0: play()
		if r in [2,3,4,5,6]: check(g.winner==team,"finish")
		reset(r,[],2,true)
		if r==5: relocate(them,37)
		check(choose()[0]=="end","conserve")


func _init():
	for s in 2:
		team = s
		for d in 2:
			depth = d
			heroes()
			routes()
	print("DECISIONS_OK ",checks," checks, ERRORS ",errors)
	quit(int(errors>0))


func routes():
	context="shield transfer"
	reset(0,[186],2)
	var source=put(4,39)
	source.shield=true
	put(4,30)
	var bearer=put(140,40,1)
	put(4,41,0,true)
	check(play()[0]=="card" and bearer.shield and not source.shield,"arm the attacker")
	context="phantom placement"
	reset(7,[208],2)
	relocate(them,39)
	check(play()[2]==at(37) and g.units[at(37)].phantom,"summon in reach")
	demon_orc()
	dwarf_elf()
	dragon_spirit()
	human_fox()


func human_fox():
	context = "HA"
	reset(0)
	var u = put(137,41,2)
	put(4,33)
	check(play()[2]==at(42) and at(44) in g.strikes(u),"form then attack at reach two")
	reset(0)
	u=put(137,42,1)
	put(11,33)
	check(choose()[0]!="hit" and g.strikes(u).is_empty(),"building is not a partner")
	context = "HB"
	reset(0,[139],2)
	u=put(140,38)
	u.hp-=2
	put(44,39)
	check(play()[0]=="card" and u.shield,"medic in sanctuary")
	reset(0,[139],2)
	u=put(140,38)
	put(44,39)
	var other=put(42,37)
	other.hp=2
	play()
	check(other.hp==4 and not u.shield,"heal the wounded")
	context = "HC"
	reset(0)
	u=put(143,43,2)
	put(142,32)
	var ally=put(4,41,1)
	check(play()[1]==at(41) and ally.plate==2,"first shield order")
	check(play()[1]==at(43) and u.shield,"rider moves second")
	reset(0)
	them.hp=1
	put(143,43,2)
	put(4,41,1)
	check(play()[1]==at(43) and g.winner==team,"lethal before order")
	context="FA"
	reset(5)
	u=put(153,40,1)
	put(4,41,0,true)
	u.shadow=at(37)
	u.shade_end=g.turn
	u.returning=1
	u.used=1
	check(play()[0]=="return","retreat into shadow")
	reset(5)
	u=put(153,40,1)
	u.shadow=at(37)
	u.shade_end=g.turn
	u.returning=1
	u.used=1
	g.traps[at(37)]={"k":13,"s":1-team}
	check(choose()[0]!="return","blocked shadow")
	context="FB"
	reset(5)
	u=put(155,39,2)
	put(4,41,0,true)
	ally=put(4,42)
	play()
	check(play()[0]=="hit" and ally.rage==2,"flank buffs the opposite ally")
	reset(5,[156],5)
	ally=put(4,38)
	other=put(4,39,0,true)
	ally.shadow=at(40)
	ally.shade_end=g.turn
	play()
	check(other.hp==4,"hunt excludes shadows")
	context="FC"
	reset(5)
	relocate(them,37)
	own.ap=1
	own.used=1
	own.w=159
	own.dur=2
	u=put(157,38,1)
	check(play()[1]==own.z and g.power(u,them)==3,"second attack first")
	reset(5)
	own.used=1
	u=put(157,43,1)
	play()
	check(them.hp==29,"one attack has no bonus")


func dragon_spirit():
	context="LA"
	reset(6,[77],2)
	relocate(them,39)
	own.ap=1
	own.w=162
	own.dur=2
	check(play()[0]=="card" and them.z in g.ice and g.power(own,them)==5,"freeze before shooting")
	reset(6,[77],2)
	own.ap=1
	own.w=162
	own.dur=2
	relocate(them,39)
	them.hp=3
	check(play()[0]=="hit" and g.winner==team,"take lethal")
	context="LB"
	reset(6)
	var a=put(163,39,1)
	var v=put(4,40,0,true)
	g.traps[at(41)]={"s":team,"k":13}
	check(play()[0]=="hit" and v.z==at(41) and v.hp<5,"push into trap")
	reset(6)
	relocate(them,37)
	own.ap=1
	own.w=164
	own.dur=2
	put(4,38)
	check(play()[0]=="hit" and them.hp==26 and them.z==at(37),"unit is no wall")
	context="LC"
	reset(6,[4],2)
	a=put(165,38)
	put(166,39)
	check(play()[0]=="end" and a.armor==1 and a.shield,"keep two energy")
	reset(6,[79],2)
	relocate(them,38)
	them.hp=2
	put(165,39)
	put(166,40)
	check(play()[0]=="card" and g.winner==team,"win over ward")
	context="SA"
	for ghost in [false,true]:
		reset(7)
		a=put(84,43,1)
		v=put(4,42)
		v.phantom=ghost
		g.hit(v.z,v.hp,true)
		check(a.soul!=ghost,"soul source")
		check(play()[0]=="hit" and not a.soul and them.hp==(28 if ghost else 26),"spend once")
	context="SB"
	reset(7,[115],2)
	v=put(4,38,0,true)
	check(play()[0]=="card" and v.curse>=g.turn,"curse armed unit")
	reset(7,[115],2,true)
	own.hp=2
	v=put(4,38,0,true)
	check(play()[0]=="skill" and v.slow>0,"stop lethal")
	context="SC"
	for lethal in [false,true]:
		reset(7)
		put(118,42)
		a=put(4,43,1)
		a.phantom=true
		a.hp=2
		if lethal: them.hp=2
		else: relocate(them,36+8-9)
		if lethal:
			check(play()[0]=="hit" and g.winner==team,"finish before expiry")
		else:
			check(play()[0]=="end" and a.expires>0 and a.z in g.units,"hold at sign")
			reset(7)
			a=put(4,40,1)
			a.phantom=true
			check(choose()[0]=="walk","advance without sign")


func dwarf_elf():
	context="tower coverage"
	reset(1,[10],4)
	relocate(them,41)
	var tower=play()
	check(tower[0]=="card" and g.dist(tower[2],them.z)<=3,"place tower in firing range")
	reset(1,[188],2)
	var gun=put(10,38)
	gun.hp-=2
	check(play()[0]=="card" and gun.hp==6,"restore damaged tower")
	context="DA"
	reset(1,[105],1)
	var a=put(106,38)
	a.hp-=2
	var v=put(47,46)
	v.hp-=1
	check(play()[0]=="card" and a.hp==9 and g.beside(a,true),"heal fort and shelter")
	reset(1,[11],2)
	g.obstacles=[at(27),at(45)]
	check(choose()[2]!=at(37),"leave an exit")
	context="DB"
	for worth in [false,true]:
		reset(1)
		a=put(49,42,1)
		them.hp=4 if worth else 2
		check(play()[0]=="hit" and g.winner==team and a.rest==worth,"only overload when needed")
	context="DC"
	reset(1,[109],2)
	a=put(111,38,1)
	v=put(4,39,0,true)
	v.hp=6
	check(play()[0]=="card" and a.armor==2,"arm the engine")
	check(play()[0]=="hit" and v.hp==0 and a.armor==0,"spend armor")
	reset(1)
	a=put(111,38,1)
	a.armor=2
	a.hp=2
	put(4,39,0,true)
	check(play()[0]=="hit" and a.armor==2,"keep armor against counter")
	context="EA"
	reset(2,[53],1)
	a=put(145,38,1)
	v=put(4,39,0,true)
	check(play()[0]=="card" and v.mark>=g.turn and g.power(a,v)==4,"mark then falcon")
	check(play()[0]=="hit" and v.hp==3,"marked target")
	reset(2,[53],2,true)
	relocate(them,39)
	them.mark=g.turn
	them.hp=4
	check(play()[0]=="skill" and g.winner==team,"marked skill finish")
	context="EB"
	for trapped in [false,true]:
		reset(2)
		a=put(55,39,1)
		v=put(4,41,0,true)
		g.obstacles=[at(30),at(48),at(40)]
		if trapped: g.traps[at(38)]={"s":1-team,"k":13}
		check(play()[0]=="hit","fire")
		if trapped: check(choose()[0]!="step","avoid trap")
		else: check(play()[0]=="step" and a.z==at(38) and a.skate==1,"retreat once")
	context="EC"
	reset(2,[152],6)
	a=put(151,38,1)
	g.traps[at(37)]={"s":team,"k":13}
	v=put(4,39,0,true)
	v.hp=g.C[151].atk+4
	check(play()[0]=="card" and a.boost==2,"boost before dismantling")
	check(play()[0]=="hit" and v.hp==0 and g.traps.is_empty(),"trap consumed")
	reset(2)
	own.hp=1
	a=put(151,38,1)
	g.traps[at(37)]={"s":team,"k":13}
	v=put(4,39,0,true)
	v.hp=g.C[151].atk+1
	put(4,27,0,true)
	check(play()[0]=="hit" and at(37) in g.traps,"protect hero")


func demon_orc():
	context="MA"
	for lethal in [false,true]:
		reset(3,[59],2)
		relocate(them,37)
		own.hp=3
		them.hp=3 if lethal else 7
		check(play()[0]=="card" and g.paid==lethal and own.hp==(1 if lethal else 3) and (g.winner==team)==lethal,"blood risk")
	context="MB"
	for full in [false,true]:
		reset(3)
		var a=put(123,39,1)
		var v=put(4,40,0,true)
		put(124,41)
		if not full: own.hp-=2
		check(play()[0]=="hit" and g.drained!=full,"real healing")
		check(play()[0]=="end" and v.hp==(6 if full else 4),"wing end")
	context="MC"
	reset(3,[127],5)
	var guard=put(125,38)
	var victim=put(4,39,0,true)
	check(play()[0]=="card" and guard.hp==0 and victim.hp==1,"death plus sacrifice")
	reset(3,[127],5)
	guard=put(125,38)
	put(98,37)
	check(play()[0]=="card" and guard.hp>0,"no sacrifice without target")
	context="OA"
	reset(4,[129],2)
	var ram=put(130,46,1)
	ram.hp-=2
	var wall=put(106,47,0,true)
	wall.hp=6
	check(play()[0]=="card" and wall.hp==4,"soften wall")
	check(play()[0]=="hit" and wall.hp==0,"finish wall")
	check(play()[0]=="step" and ram.hp==7 and ram.z==wall.z,"capture and heal")
	reset(4)
	own.hp=2
	ram=put(130,37,1)
	wall=put(11,38,0,true)
	wall.hp=2
	put(4,27,0,true)
	play()
	check(choose()[0]!="step","hold defensive line")
	context="OB"
	for protected_unit in [false,true]:
		reset(4,[131],1)
		var a=put(132,39,1)
		a.hp=5
		a.shield=protected_unit
		var v=put(4,40,0,true)
		if protected_unit: check(play()[0]=="hit" and v.hp==4 and a.shield,"do not waste shield")
		else: check(play()[0]=="card" and a.hp==4 and a.rage==4 and g.power(a,v)==8,"rage stacks with threshold bonus")
	context="OC"
	reset(4)
	var horn=put(134,38,1)
	var ally=put(133,40)
	check(play()[0]=="walk" and g.far(horn),"reach three")
	check(play()[0]=="end" and ally.plate==1,"support far orc")
	reset(4)
	own.ap=1
	horn=put(134,39)
	put(133,40)
	check(choose()[2]!=at(37),"avoid cancelling bonus")
