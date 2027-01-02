extends RefCounted
## Stable IDs also cover discontinued items already held by older runs.
## No target prompts, resource costs, forced moves or extra attacks.
const D=preload("res://data/cards.gd")
# Repeating triggers use visible counters. A capped resource never spends
# a completed counter. Other benefits are limited per turn or per fight.
const EVERY={"lion":2,"coal":4,"ghost":2,"banner":3,"scroll":3,"dust":2}
const EACH_TURN=["gear","fang","clan","howl","glass","scale","chime","lens","anchor"]
const DATA={
	"lion":["formed","每有 2 名士兵结阵入场，英雄和第 2 名士兵各获得 1 个行动点。","rally"],
	"vow":["hero_hit","每战首次用英雄攻击造成伤害时，英雄获得圣盾。","hero_shield"],
	"marshal":["formed","每战首名结阵入场的士兵获得 3 点护甲。","armor",3],
	"gear":["overload","每个行动阶段首次超载击伤敌人，攻击者获得圣盾。","shield"],
	"kiln":["building","每战首张建筑牌返还 2 点能量。","energy",2],
	"rivet":["repair","每战首个受伤后存活的己方机械或建筑恢复 2 点生命。","heal",2],
	"fang":["snared","每个行动阶段首只在己方陷阱旁入场的野兽获得圣盾。","shield"],
	"lure":["trap","每战首张陷阱牌返还 1 点能量。","energy",1],
	"arrow":["ranged","每战首次远程攻击敌人并造成伤害时，攻击者获得 2 点护甲。","armor",2],
	"coal":["blood","血契每消耗 4 点生命，获得 1 点能量。","energy",1],
	"pact":["loss","每战首名友方士兵阵亡时，英雄获得圣盾。","hero_shield"],
	"ember":["blood","每战首次血契，英雄获得护甲 2。","guard",2],
	"clan":["far","每个行动阶段首名走到距英雄 3 格或更远的士兵获得 1 个行动点。","ap",1],
	"howl":["melee_kill","每个行动阶段首次近战击败敌人，攻击者获得护甲 2。","armor",2],
	"charge":["far","每战首名走到距英雄至少 3 格处的士兵获得圣盾。","shield"],
	"glass":["return","每个行动阶段首次回影，获得 1 点能量。","energy",1],
	"veil":["skill","每战首次使用英雄技能，获得圣盾。","hero_shield"],
	"crescent":["hero_hit","每战英雄首次攻击敌人并造成伤害时，获得 2 个行动点。","hero_ap",2],
	"wake":["bank","己方行动结束时最多保留 2 点能量，只能留到下次己方行动。","energy",2],
	"wing":["skill","每战首次使用英雄技能时，英雄获得 2 个行动点。","hero_ap",2],
	"scale":["ice","每个行动阶段首名走上己方霜地的士兵获得圣盾。","shield"],
	"ghost":["loss","每阵亡 2 名己方士兵，在英雄旁召唤一只幻魂。召唤物不计，无空位保留进度。","ghost"],
	"ferry":["loss","每战首名友方士兵阵亡时，英雄获得 4 点护甲。","guard",4],
	"chime":["soul","每次己方行动首次消耗余魂，获得 1 点能量。","energy",1],
	"banner":["soldier","每打出 3 名士兵，第 3 名获得 2 个行动点。","ap",2],
	"anchor":["hold","己方行动结束时，结阵且无护甲的英雄获得护甲 2。","guard",2],
	"scroll":["play","每打出 3 张普通牌，返还 1 点能量。","energy",1],
	"salve":["wounded","己方行动开始时，受伤的英雄恢复 3 点生命。每战一次。","hero_heal",3],
	"lens":["combo","每个行动阶段使用英雄技能后，首张法术牌返还 1 点能量。","energy",1],
	"stone":["start","开战时，英雄获得护甲 2。","guard",2],
	"oil":["weapon","每战首次装备武器时，英雄获得 2 点护甲。","guard",2],
	"sand":["second","第 2 次己方行动开始时，英雄获得 2 个行动点。","hero_ap",2],
	"dust":["spell","每打出 2 张法术牌，英雄获得圣盾。","hero_shield"],
	"rope":["far","每战首名走到距英雄至少 3 格处的士兵获得 3 点护甲。","armor",3],
	"plume":["start","开战时，英雄获得 1 个行动点。","hero_ap",1],
	"torchpot":["siege","每战首次攻击建筑并造成伤害时，攻击者获得圣盾。","shield"],
	"grove":["ranged","每战首次远程攻击敌人并造成伤害时，攻击者获得 1 个行动点。","ap",1],
	"sleet":["second","第 2 次己方行动开始时，英雄获得圣盾。","hero_shield"],
	"cinder":["blood","每战首次支付血契时，获得 1 点能量。","energy",1],
	"bell":["hurt","每战英雄首次受伤后，恢复 2 点生命。","hero_heal",2],
	"castle":["formed","每战首名士兵结阵入场时，英雄获得圣盾。","hero_shield"],
	"rail":["building","每战打出的第一座建筑获得 4 点护甲。","armor",4],
	"beat":["melee","每战首次近战攻击敌人并造成伤害时，攻击者获得 1 个行动点。","ap",1],
	"moon":["skill","每战首次使用英雄技能时，英雄获得 3 点护甲。","guard",3],
	"chalice":["cursed","开战时若有代价或禁制，英雄恢复 4 点生命。","hero_heal",4],
	"casket":["cursed","开战时若有代价或禁制，获得 1 点能量。","energy",1],
	"censer":["cursed","开战时若有代价或禁制，英雄获得圣盾。","hero_shield"],
	"reverse":["cursed","开战时若有代价或禁制，英雄获得 4 点护甲。","guard",4]
}

static func description(id):
	return DATA[id][1]

static func apply(g,event,u=null,amount=1):
	var f=g.festival
	if not f.has("treasures") or g.winner>=0 or (event=="soul" and g.side):return
	var h=g.heroes[0]
	var p=g.players[0]
	if h.hp<=0:return
	for id in f.treasures:
		var rule=DATA[id]
		if rule[0]!=event:continue
		var units=1
		var remain=0
		if id in EVERY:
			var progress=f.counters.get(id,0)+amount
			f.counters[id]=mini(progress,EVERY[id])
			if progress<EVERY[id]:continue
			units=progress/EVERY[id]
			remain=progress%EVERY[id]
		elif id in f.used_treasures and (id not in EACH_TURN or f.used_treasures[id]==g.turn):continue
		var target=h if rule[2] in ["guard","hero_heal","hero_shield","hero_ap","energy","ghost"] else u
		if not target or target.hp<=0:continue
		if rule[2] in ["shield","hero_shield"] and target.shield:continue
		if rule[2] in ["heal","hero_heal"] and target.hp>=g.maxhp(target):continue
		if rule[2]=="energy" and p.energy>=10:continue
		# Mark before healing, since healing can trigger other effects.
		if id=="ghost" and not g.V.spaces(g,h.z):continue
		if id in EVERY:
			f.counters[id]=remain
		else:f.used_treasures[id]=g.turn
		match rule[2]:
			"rally":
				h.ap+=1
				target.ap+=1
			"ghost":g.V.ghost(g,h.z)
			"guard","armor":target.armor+=rule[3]
			"ap","hero_ap":target.ap+=rule[3]
			"shield","hero_shield":target.shield=true
			"heal","hero_heal":g.heal(target,rule[3])
			"energy":p.energy=mini(10,p.energy+rule[3]*units)
		g.Festival.note(g,0,g.Festival.F.SIGNS[id][0],id)
		var race=g.V.origin(id)
		if race>=0 and race!=h.race and g.V.fire(g,"accord",true):f.v.affinity=race

static func begin(g):
	var f=g.festival
	if not f.has("treasures"):return
	var p=g.players[0]
	if p.round==1:
		if g.V.fire(g,"attune",true):p.energy=mini(10,p.energy+2)
		apply(g,"start")
		if f.curses:apply(g,"cursed")
		if "silence" in f.curses:p.energy=maxi(0,p.energy-1)
		if "seal" in f.curses:
			g.heroes[1].armor+=3
			g.Hex.trigger(g,"seal",true)
		if "toll" in f.curses:
			g.heroes[0].ap=maxi(0,g.heroes[0].ap-1)
			g.Hex.trigger(g,"toll",true)
	elif p.round==2:
		if g.V.has(g,"attune"):p.energy=maxi(0,p.energy-1)
		apply(g,"second")
	if "wake" in f.treasures:
		var n=mini(10-p.energy,f.counters.get("wake",0))
		f.counters.wake=0
		f.banked=n
		if n>0:
			p.energy+=n
			g.Festival.note(g,0,g.Festival.F.SIGNS.wake[0],"wake")
	apply(g,"wounded")

static func finish(g):
	var f=g.festival
	if not f.has("treasures"):return
	if "wake" in f.treasures:
		f.counters.wake=clampi(g.players[0].energy-f.get("banked",0),0,2)
	if g.heroes[0].armor==0 and g.formed(g.heroes[0]):apply(g,"hold")

static func deploy(g,u):
	if not g.festival.has("treasures"):return
	if u.k in D.BUILDINGS:
		apply(g,"building",u)
		return
	if not g.V.friend(u):return
	if g.V.fire(g,"motor",true):u.ap+=1
	apply(g,"soldier",u)
	if g.formed(u):apply(g,"formed",u)
	if D.unit_type(u.k)=="野兽" and g.adj(u.z).any(func(z):return z in g.traps and not g.traps[z].s):apply(g,"snared",u)

static func attack(g,u,w,distance,armed):
	if u.s or not g.festival.has("treasures"):return
	if armed:apply(g,"overload",u)
	if distance==1 and w.hp<=0:apply(g,"melee_kill",u)
	if u.k==12:apply(g,"hero_hit",u)
	if w.k in D.BUILDINGS:apply(g,"siege",u)
	apply(g,"melee" if distance==1 else "ranged",u)
