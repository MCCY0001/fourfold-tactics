extends SceneTree
## Small legal action sequences on prepared positions. A missing prerequisite
## must prevent each match, including on a second application in the same turn.
const Path=preload("res://src/app/hero_path.gd")
const G=preload("res://src/core/battle.gd")
const D=Path.D
var g
var checks=0
var errors=0
var seen={}
var hero=0

func check(ok,desc):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",hero," ",desc)

func board(race,home=38,enemy=44):
	hero=race
	g=G.new()
	check(g.reset(3,3,884,0,0,[],false,[hero,(hero+1)%8]),"reset")
	g.obstacles=[]
	g.realm.cells.clear()
	g.units.clear()
	for i in 2:
		var a=g.heroes[i]
		a.z=home if i==0 else enemy
		g.units[a.z]=a
		a.ap=3
		g.players[i].energy=10
		g.players[i].round=7
	g.research=Path.Tracker.new(hero)

func put(k,z,side=0,hp=-1):
	var a=g.spawn(k,side,z)
	a.ap=D.CARDS[k].ap
	if hp>=0:a.hp=hp
	return a

func act(t,x=-1,y=-1,plus=false,choice=-1,stage=false):
	check(g.act(t,x,y,plus,choice,stage),[t,x,y,choice,g.last])
	if not seen.has(hero):seen[hero]={}
	seen[hero].merge(g.research.totals)

func card(k,z,plus=false,choice=-1):
	g.players[0].hand=[k]
	act("card",0,z,plus,choice)

func leon():
	board(0)
	put(4,39,0,2)
	put(4,40,1,1)
	put(4,41)
	put(4,48)
	act("walk",38,29)
	act("skill",-1,39)
	act("hit",39,40)
	board(0)
	card(4,29)
	put(4,39,1)
	put(4,30)
	act("hit",30,39)
	act("hit",38,39)
	board(0)
	put(4,30)
	act("walk",38,39)
	put(4,40,1,1)
	act("hit",39,40)
	board(0)
	put(4,39,0,1)
	act("skill",-1,39)
	board(0)
	put(4,39)
	check(g.skill_targets(0).is_empty(),"full health")
	check(g.research.totals.is_empty(),"no overheal")

func forge():
	board(1)
	act("walk",38,39)
	act("skill",-1,40)
	card(4,31)
	card(11,49)
	board(1)
	put(11,39,0,4)
	card(48,39)
	card(50,30)
	board(1)
	put(11,30)
	put(50,38+9)
	put(4,40,1,3)
	act("walk",47,48)
	put(11,57)
	put(4,49,1,2)
	act("hit",48,49,true)
	board(1)
	put(11,29)
	g.heroes[0].armor=4
	put(4,39,1)
	g.side=1
	act("hit",39,38)

	check(g.research.totals.has(7),"armour saved life")
	board(1)
	put(11,30)
	act("skill",-1,39)
	check(g.research.totals.keys()==[0],"one wall, one discovery")
	board(1)
	put(11,39,0,4)
	card(48,39)
	check(g.research.forge.hint()==-1,"wall cannot counterattack")
	board(1)
	put(11,31)
	put(47,39)
	put(4,41,1)
	act("walk",39,40)
	act("hit",40,41)
	board(1)
	put(49,39,0,2)
	put(4,40,1)
	card(48,39)
	act("hit",39,40)
	check(g.research.totals.has(4),"repaired turret fought")
	board(1)
	put(49,39)
	put(49,30)
	put(11,40,1)
	act("hit",39,40,true)
	act("end")
	act("end")
	act("hit",30,40,true)
	check(g.research.totals.has(6),"alternating guns")
	board(1)
	put(11,30)
	var tank=put(111,39)
	tank.armor=2
	put(11,40,1)
	card(48,30,false,-1)
	act("hit",39,40,false,39)
	check(tank.armor==2 and g.research.forge.links.has("临时甲增伤"),"temporary plating before permanent")
	check(48 in g.research.forge.joined,"linked card")
	check(g.research.forge.damage_gain.get("临时甲增伤",0)==2,"only realised bonus")
	board(1)
	put(112,39).armor=4
	put(111,30)
	put(11,40,1)
	put(11,31,1)
	act("hit",39,40)
	act("step",39,30)
	act("hit",30,31,false,30)
	check("转移甲增伤" in g.research.forge.links,"follow the transfer to the same attacker")
	board(1)
	put(51,30)
	put(109,39)
	put(50,48,0,1)
	put(11,40,1)
	act("hit",39,40,true)
	act("step",39,48)
	check("超载甲抢修" in g.research.forge.links,"use armour from the same swing")
	board(1)
	put(107,39)
	put(4,40,1,1)
	put(4,30,1)
	act("hit",39,40,true)
	act("step",39,48)
	check(g.research.totals[5].count==1 and g.research.totals[5].ways==["击杀后脱险"],"refine the same shot once")
	for shield in [false,true]:
		board(1)
		put(111,39).armor=2
		put(4,40,1,1).shield=shield
		act("hit",39,40,false,39)
		check(not g.research.totals.has(8),"overkill or shield")
	board(1)
	put(50,39,0,2)
	put(11,40,1,2)
	act("hit",39,40,true)
	check(g.research.totals.keys()==[9],"one salvage, no triple credit")
	board(1)
	put(51,30)
	put(107,39)
	put(4,40,1)
	put(4,41,1)
	act("hit",39,41,true)
	g.side=1
	act("hit",40,39)
	check(g.research.totals.has(10),"absorbed with heat")
	board(1)
	put(109,39).armor=1
	put(50,30,0,2)
	put(4,40,1)
	act("hit",39,40)
	act("step",39,30)
	check(g.research.totals.keys()==[11],"service suppresses repair")
	board(1)
	put(11,29)
	g.heroes[0].armor=3
	g.heroes[0].shield=true
	put(4,39,1)
	g.side=1
	act("hit",39,38)
	check(not g.research.totals,"shield isn't armour")

func forest():
	board(2)
	put(4,42,1,3).mark=g.turn
	act("skill",-1,42,false,-1,true)
	check(g.research.totals.is_empty(),"staged cast")
	g.finish_magic()
	seen[2].merge(g.research.totals)
	board(2)
	put(55,30)
	put(4,39,1)
	act("hit",38,39)
	act("walk",30,31)
	act("hit",31,39)
	act("skill",-1,39)
	board(2)
	put(149,30)
	put(4,39,1)
	act("hit",38,39)
	act("hit",30,39)
	act("walk",30,31)
	board(2)
	g.traps[39]={"s":0,"k":13}
	put(4,40,1)
	g.side=1
	act("walk",40,39)
	board(2)
	put(4,41,1).mark=g.turn
	put(4,40,1)
	act("skill",-1,40)
	check(4 not in g.research.totals,"mark on different target")

func ember():
	board(3)
	put(4,39,1,4)
	put(4,30)
	g.heroes[0].hp=8
	act("hit",30,39)
	act("skill",-1,39)
	card(60,29,true)
	card(21,38)
	put(4,47,1)
	act("hit",38,47)
	board(3)
	put(4,39,1)
	put(4,30)
	act("skill",-1,39)
	act("hit",30,39)

func orc():
	board(4,38,39)
	g.heroes[0].w=37
	g.heroes[0].dur=3
	act("skill",-1,38)
	act("hit",38,39)
	board(4)
	put(67,29).rage=2
	put(4,31,1,2)
	put(4,32)
	act("skill",-1,29)
	act("walk",29,30)
	act("hit",30,31)
	board(4)
	put(4,41)
	put(4,42,1,3)
	put(4,43)
	act("hit",43,42)
	act("hit",41,42)

func fox():
	board(5)
	g.heroes[0].w=38
	g.heroes[0].dur=4
	put(4,42,1)
	put(4,43)
	act("skill",-1,41)
	act("hit",41,42)
	act("hit",41,42)
	board(5)
	put(76,29)
	put(4,31,1)
	put(4,32)
	act("hit",32,31)
	act("walk",29,30)
	act("hit",30,31)
	act("return",30,29)
	board(5)
	put(4,39,1)
	card(71,38,false,29)
	card(154,39,false,38)

func thunder(weapon=false,other=false):
	board(6)
	put(167,43)
	put(4,40,1)
	put(165,30)
	if other:put(4,34,1)
	if weapon:
		put(163,39)
		act("hit",39,40,true)
	else:card(79,40)
	act("end")
	check((9 in g.research.totals)!=other,"wing target "+str([weapon,other,g.research.totals]))

func dragon():
	thunder()
	thunder(true)
	thunder(false,true)
	board(6)
	put(4,39,1)
	put(4,41,1)
	card(77,40)
	card(79,39)
	act("skill",-1,40)
	board(6)
	put(4,40,1)
	card(77,39)
	act("walk",38,39)
	act("hit",39,40)
	board(6)
	put(78,39)
	g.freeze_ground(39,0)
	put(4,40,1)
	g.side=1
	act("hit",40,39)

	board(6)
	g.freeze_ground(39,0)
	put(4,40,1)
	g.side=1
	act("walk",40,39)
	check(3 in g.research.totals,"ice actually drained AP")

func ghost():
	board(7)
	card(84,29)
	put(4,39,1)
	act("skill",-1,39)
	act("hit",38,39)
	board(7)
	put(4,39,1,2)
	act("hit",38,39)
	act("skill",-1,39)
	board(7)
	put(4,39,1)
	put(84,29)
	act("hit",38,39)
	act("walk",29,30)
	act("hit",30,39)
	board(7)
	put(84,29)
	put(4,39,0,1)
	put(4,40,1)
	g.side=1
	act("hit",40,39)
	act("end")
	card(84,47)
	card(88,40)
	act("step",-1,39)
	board(7)
	var phantom=put(4,39)
	phantom.phantom=true
	put(4,40,1,1)
	act("hit",39,40)
	board(7)
	put(4,39,1)
	card(85,39)
	g.side=1
	act("hit",39,38)
	board(7)
	put(84,29)
	put(4,39,0,1).phantom=true
	put(4,40,1)
	g.side=1
	act("hit",40,39)
	check(3 not in g.research.totals,"phantom produces no soul")

func catalog():
	for race in 8:
		hero=race
		var rows=Path.T.BOOK[race]
		check(rows.size()==12,"12 tactics")
		for i in 12:
			check(i in seen[race],"missing "+str(i)+" "+rows[i][0])
			var tr=Path.Tracker.new(race)
			var facts={}
			for key in tr.rules[i]:facts[key]=true
			for key in facts.keys():
				var miss=facts.duplicate()
				miss.erase(key)
				tr.record(miss,"近似")
				check(i not in tr.totals,[i,key])
			tr.record(facts,"甲")
			tr.record(facts,"甲")
			tr.record(facts,"乙")
			check(tr.totals[i].count==3 and tr.totals[i].ways.size()==2 and tr.learned.count(i)==1,[i,"dedup"])

func notices():
	var tr=Path.Tracker.new(3)
	var pair={"price":true,"skill":true,"damage":true}
	tr.record(pair,"血契")
	tr.record(pair,"血契")
	check(tr.learned==[0,1] and tr.notice_id()==0,"first of two discoveries")
	check(tr.notice_alpha()==0.,"starts transparent")
	tr.advance_notice(.11)
	check(tr.notice_alpha()>0. and tr.notice_alpha()<1.,"fade in")
	tr.advance_notice(1.)
	check(tr.notice_alpha()==1.,"legible")
	tr.advance_notice(tr.NOTICE_TIME-1.30)
	check(tr.notice_alpha()>0. and tr.notice_alpha()<1.,"fade out")
	tr.advance_notice(.21)
	check(tr.notice_id()==1 and tr.learned==[0,1],"second notice preserves recap")
	tr.advance_notice(tr.NOTICE_TIME)
	tr.record(pair,"血契")
	check(tr.notice_id()==-1,"no repeat")
	tr=Path.Tracker.new(3,{0:{},1:{}})
	tr.record(pair,"血契")
	check(tr.notice_id()==-1,"previous save stays quiet")
	tr.record({"hero_heal":true},"恢复")
	tr.skip_notices()
	tr.record({"paid_before":true,"hero_strike":true},"英雄攻击")
	check(tr.notice_id()==4 and tr.learned==[3,4],"resume skips only history")

func _init():
	notices()
	leon()
	forge()
	forest()
	ember()
	orc()
	fox()
	dragon()
	ghost()
	catalog()
	print("HERO_TACTICS_OK ",checks," ERRORS ",errors)
	quit(int(errors>0))
