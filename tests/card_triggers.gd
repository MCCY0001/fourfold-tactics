extends "res://tests/frontier.gd"


# Resolve every playable card from both seats. Include wounded allies, a
# marked target, machines, buildings, a demon, a fox and a push partner.
func fixture(k,s):
	var race = maxi(0,D.crest(k))
	g = G.new()
	g.reset(0,1,8923+k,1,0,[],false,[race,race],[],s)
	g.obstacles = []
	g.units.clear()
	for seat in 2:
		var h = g.heroes[seat]
		h.z = 37 if seat==s else 43
		g.units[h.z] = h
	var p = g.players[s]
	p.energy = 10
	p.hand = [k]
	var soldier = unit(4,38,s)
	soldier.hp -= 1
	soldier.ap -= 1
	soldier.spent = 1
	soldier.shield = true
	unit(60,29,s)
	unit(153,46,s)
	if k not in [176,208]:
		unit(50,28,s).exhaust = k==189
	unit(11,47,s).hp -= 1
	unit(78,30,s)
	g.give_mark(unit(4,39,1-s),4)
	unit(4,40,1-s)
	if k!=204: unit(11,48,1-s)
	if k==202: g.heroes[s].used = 2


func snapshot(board):
	return [board.units,board.players,board.ice,board.traps,board.steps,board.winner,
		board.fallen,board.paid,board.drained,board.turn,board.pending_magic]


func check_target(k,s,z):
	var picks = g.blink_cells(g.units[z])[0] if k in [71,75] else g.auto_choices(k,z)
	var plus = picks.size()==2 if k==194 else s==1 and k in [59,60,64,121,122]
	var before = snapshot(g).duplicate(true)
	var predicted = g.simulate("card",0,z,plus,picks)
	check(snapshot(g)==before and not predicted.is_empty(),["preview",k,s])
	var instant = g.preview_copy()
	check(instant.act("card",0,z,plus,picks),["immediate",k,s,picks])
	check(predicted==instant.events,["predicted events",k,s])
	check(g.act("card",0,z,plus,picks,true),["staged",k,s,picks])
	g.finish_magic()
	check(snapshot(g)==snapshot(instant),["different resolution",k,s])
	check(g.players[s].hand.is_empty() and g.players[s].energy==10-D.CARDS[k].c,["cost",k,s])
	var settled = snapshot(g).duplicate(true)
	g.finish_magic()
	check(snapshot(g)==settled,["second resolution",k,s])


func play_matrix():
	var played = [0,0]
	var cases = 0
	for k in D.LIST:
		for s in 2:
			fixture(k,s)
			var targets = g.card_targets(s,0)
			check(not targets.is_empty(),["no target",k,s])
			if targets.is_empty(): continue
			for z in targets:
				fixture(k,s)
				check_target(k,s,z)
				cases+=1
			played[s]+=1
	check(played==[208,208],["playable card count",played])
	print("Cards by seat ",played,", first targets ",cases)


func combined_triggers():
	for order in [[41,144],[144,41]]:
		reset(0)
		var ally = unit(4,38)
		var enemy = unit(4,39,1)
		for k in order: card(k,38)
		var damage = D.CARDS[4].atk+3
		check(g.power(ally,enemy)==damage,["formation and mobilization",order])
		check(g.act("hit",38,39) and enemy.hp==g.maxhp(enemy)-damage,["actual damage",order])
		check(ally.boost==0 and not ally.has("attack_bonuses"),"attack consumes both buffs")
	reset(5)
	var fox = unit(73,38)
	var target = unit(4,39,1)
	var partner = unit(4,40)
	partner.hp -= 3
	unit(74,29)
	unit(74,47)
	check(g.power(fox,target)==D.CARDS[73].atk+4,"two flags plus flanking attacker")
	check(g.act("hit",38,39) and partner.hp==g.maxhp(partner)-1,"both flags heal")
	reset(5)
	fox = unit(73,28)
	target = unit(4,39,1)
	unit(4,40)
	unit(74,47)
	card(75,28,38)
	check(g.power(fox,target)==D.CARDS[73].atk+2+1+3,"flank, flag and ambush stack")
	reset(6)
	target = unit(4,39,1)
	unit(81,31)
	unit(81,49)
	g.freeze_ground(40,0)
	g.push(target,38)
	check(target.hp==g.maxhp(target)-4 and g.units[31].proc and g.units[49].proc,"two frost altars")
	reset(6)
	target = unit(4,39,1)
	target.hp = 1
	unit(81,31)
	unit(81,49)
	g.freeze_ground(40,0)
	g.push(target,38)
	check(target.hp<=0 and g.units[31].proc and g.units[49].proc,"first arrival spends both triggers even if lethal")
	reset(3)
	var soldier = unit(4,38)
	unit(4,39,1)
	unit(62,29)
	unit(62,47)
	g.heroes[0].hp -= 6
	check(g.act("hit",38,39) and g.units[29].proc and g.units[47].proc,"both first-hit altars spend their trigger")
	check(g.heroes[0].hp==g.maxhp(g.heroes[0])-6+mini(2,D.CARDS[soldier.k].atk),"drain limited by actual loss")


func eligibility():
	reset(4)
	var machine = unit(50,38)
	machine.hp-=1
	card(172,38)
	for k in [41,52,64,65]:
		g.heroes[0].race = D.crest(k)
		check(38 not in g.targets(k,0),["cannot buff bandaged attacker",k])
	g.heroes[0].race = 4
	check(38 not in g.skill_targets(0),"war cry requires an attacker")
	reset(0)
	var human = unit(4,38)
	human.hp-=1
	card(172,38)
	check(38 not in g.targets(144,0),"cannot mobilize bandaged soldier")
	reset(0)
	var wall = unit(42,39)
	unit(31,41)
	unit(11,40)
	g.festival = {"signs":["fort"],"v":{"field":{"fort":[40,999,1]}}}
	g.side = 1
	check(g.formed(wall) and g.damage_after_defence(wall,2)==1,"fort counts for guard")
	check(g.power(g.units[41])==D.CARDS[31].atk+2,"fort counts for attack")


func _init():
	play_matrix()
	combined_triggers()
	eligibility()
	print("CARD_TRIGGERS_OK ",total," ERRORS ",errors)
	quit(int(errors>0))
