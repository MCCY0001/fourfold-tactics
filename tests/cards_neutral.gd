extends SceneTree
const D = preload("res://data/cards.gd")
const G = preload("res://src/core/battle.gd")
var failed = 0
var checks = 0
var g = G.new()


func expect(condition, label):
	checks += 1
	if not condition:
		printerr("FAIL ", label)
		failed += 1


func fresh(race = 0):
	g.reset(0,1,432,1,0,[],false,[race,1])
	g.obstacles = []
	g.players[0].energy = 10


func play(k,z,choice = -1,enhanced = false):
	g.players[0].hand = [k]
	g.players[0].energy = 10
	return g.act("card",0,z,enhanced,choice)


func check_batch(first):
	for k in range(first,first+16):
		fresh(maxi(0,D.crest(k)))
		var p = g.players[0]
		p.hand = [k]
		g.spawn(4,0,38).ap = 2
		g.spawn(4,1,39)
		var cells = g.targets(k,0)
		expect(not cells.is_empty(),["targets",k])
		if cells.is_empty(): continue
		var dest = cells[0]
		var picks = g.auto_choices(k,dest)
		var snapshot = g.units.duplicate(true)
		expect(not g.act("card",0,dest,false,[99]) and p.energy==10 and p.hand==[k] and snapshot==g.units,["invalid",k])
		var preview = g.preview_copy()
		expect(preview.act("card",0,dest,false,picks),["preview",k])
		expect(g.act("card",0,dest,false,picks,true),["staged",k])
		g.finish_magic()
		expect(g.units==preview.units and p.energy==10-D.CARDS[k].c and p.hand.is_empty(),["resolved",k])


func cases():
	check_batch(89)
	for k in [47,105,109,139]:
		fresh(D.crest(k))
		var unit = g.spawn(11 if k in [47,105] else 50,0,39)
		unit.hp = 1
		expect(not play(k,38,[]) and g.players[0].energy==10,["mandatory choice", k])
		expect(play(k,38,[39]),["resolve required target", k])
	for k in [119,144]:
		fresh(D.crest(k))
		g.spawn(4,0,39).ap = 2
		expect(not play(k,-1,[]),["primary required",k])
		expect(play(k, g.targets(k,0)[0], []),["additional targets optional",k])
	fresh()
	expect(play(96,38,[]) and g.steps.is_empty(),"hero excluded")
	fresh()
	var courier_ally = g.spawn(4,0,39)
	g.traps[40]={"s":1,"k":13}
	var hp = courier_ally.hp
	expect(40 in g.shift_targets(96,38,39) and 40 in g.traps and 38 not in g.units,"preview leaves trap intact")
	expect(play(96,38,[39]) and g.act("step",39,40) and courier_ally.hp<hp,"free movement triggers trap")
	fresh()
	expect(D.CARDS[96].hp==2 and D.describes(91,"被消灭时") and D.describes(99,"攻击建筑时"), "printed stats and search")
	var tower = g.spawn(102,0,40)
	tower.ap = 2
	g.spawn(51,0,31)
	var target = g.spawn(11,1,41)
	target.hp = 10
	expect(43 not in g.strikes(tower), "hero protected")
	expect(g.act("hit",40,41,true) and tower.armor==2,"first overload")
	expect(not g.act("hit",40,41,true) and tower.ap==1,"second overload rejected")
	expect(g.act("hit",40,41) and target.hp==4,"ordinary after overload")
	g.act("end")
	g.act("end")
	expect(tower.exhaust and g.strikes(tower).is_empty(),"rest")
	fresh()
	var friend = g.spawn(4,0,38)
	var foe = g.spawn(4,1,39)
	expect(not play(100,43) and play(103,39) and friend.hp==D.CARDS[4].hp-4 and foe.hp==D.CARDS[4].hp-4,"rockfall")
	fresh()
	var a = g.spawn(91,0,38)
	var b = g.spawn(50,0,39)
	g.hit(a.z,2)
	expect(b.armor==1,"rivets")
	expect(play(96,38,39) and g.act("step",39,40) and b.acted_turn==-1,"free move")
	expect(g.players[1].hand.has(D.CRYSTAL) and D.CRYSTAL==D.CARDS.size() and D.CRYSTAL not in D.LIST,"crystal slot")


func _init():
	cases()
	print("PASS ",checks," checks, errors ",failed)
	quit(1 if failed else 0)
