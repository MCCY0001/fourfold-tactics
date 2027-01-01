extends RefCounted
## Stable IDs also cover discontinued items already held by older runs.
## No target prompts, resource costs, forced moves or extra attacks.
const D=preload("res://data/cards.gd")
# Repeating triggers use visible counters. A capped resource never spends
# a completed counter. Other benefits are limited per turn or per fight.
const EVERY={"lion":2,"coal":4,"ghost":2,"banner":3,"scroll":3,"dust":2}
const EACH_TURN=["gear","fang","clan","howl","glass","scale","chime","lens","anchor"]
const DATA={
	"lion":["formed","每有 2 名士兵结阵入场，英雄和第 2 名士兵各获得 1 行动点","rally"],
	"vow":["hero_hit","英雄普攻造成伤害后获得圣盾","hero_shield"],
	"marshal":["formed","结阵入场的士兵获得 3 护甲","armor",3],
	"gear":["overload","超载命中后，攻击者获得圣盾","shield"],
	"kiln":["building","打出建筑后返还 2 能量","energy",2],
	"rivet":["repair","受到伤害并存活的机械或建筑恢复 3 生命","heal",3],
	"fang":["snared","在己方陷阱旁打出的野兽获得圣盾","shield"],
	"lure":["trap","打出陷阱时返还 1 能量","energy",1],
	"arrow":["ranged","远程普攻造成伤害后，攻击者获得 2 护甲","armor",2],
	"coal":["blood","血契每实际支付 4 生命，返还 1 能量","energy",1],
	"pact":["loss","友方士兵阵亡后，英雄获得圣盾","hero_shield"],
	"ember":["blood","支付血契后，英雄获得 3 护甲","guard",3],
	"clan":["far","士兵步行到离英雄至少 3 格的位置后，获得 1 行动点","ap",1],
	"howl":["melee_kill","近战击杀后，攻击者获得 2 护甲","armor",2],
	"charge":["far","移动到离英雄至少 3 格的士兵获得圣盾","shield"],
	"glass":["return","折返后获得 1 能量","energy",1],
	"veil":["skill","英雄施放技能后获得圣盾","hero_shield"],
	"crescent":["hero_hit","英雄普攻造成伤害后获得 2 行动点","hero_ap",2],
	"wake":["bank","回合结束时把剩余能量带到下回合，最多 2 点。带入的能量不能再次储存","energy",2],
	"wing":["skill","英雄施放技能后获得 2 行动点","hero_ap",2],
	"scale":["ice","士兵步行到己方霜地后获得圣盾","shield"],
	"ghost":["loss","每有 2 名真实友兵阵亡，在英雄身旁召出一只幻魂。无空格时保留进度","ghost"],
	"ferry":["loss","友方士兵阵亡后，英雄获得 4 护甲","guard",4],
	"chime":["soul","己方回合消耗余魂后获得 1 能量","energy",1],
	"banner":["soldier","每打出 3 名士兵，第 3 名额外获得 2 行动点","ap",2],
	"anchor":["hold","回合结束时，若英雄与友军结阵且没有护甲，获得 2 护甲","guard",2],
	"scroll":["play","每打出 3 张普通牌，返还 1 能量","energy",1],
	"salve":["wounded","己方回合开始时，若英雄已受伤，恢复 4 生命","hero_heal",4],
	"lens":["combo","先使用英雄技能，再打出法术，返还 1 能量","energy",1],
	"stone":["start","开战时英雄获得 3 护甲","guard",3],
	"oil":["weapon","装备武器时英雄获得 2 护甲","guard",2],
	"sand":["second","第 2 回合开始时英雄获得 2 行动点","hero_ap",2],
	"dust":["spell","每打出 2 张法术，英雄获得圣盾","hero_shield"],
	"rope":["far","移动到离英雄至少 3 格的士兵获得 3 护甲","armor",3],
	"plume":["start","开战时英雄获得 1 行动点","hero_ap",1],
	"torchpot":["siege","普攻对建筑造成伤害后，攻击者获得圣盾","shield"],
	"grove":["ranged","远程普攻造成伤害后，攻击者获得 1 行动点","ap",1],
	"sleet":["second","第 2 回合开始时英雄获得圣盾","hero_shield"],
	"cinder":["blood","支付血契后获得 1 能量","energy",1],
	"bell":["hurt","英雄受伤后恢复 2 生命","hero_heal",2],
	"castle":["formed","士兵结阵入场后，英雄获得圣盾","hero_shield"],
	"rail":["building","入场的建筑获得 4 护甲","armor",4],
	"beat":["melee","近战普攻造成伤害后，攻击者获得 1 行动点","ap",1],
	"moon":["skill","英雄施放技能后获得 3 护甲","guard",3],
	"chalice":["cursed","开战时若持有诅咒，英雄恢复 4 生命","hero_heal",4],
	"casket":["cursed","开战时若持有诅咒，获得 1 能量","energy",1],
	"censer":["cursed","开战时若持有诅咒，英雄获得圣盾","hero_shield"],
	"reverse":["cursed","开战时若持有诅咒，英雄获得 4 护甲","guard",4]
}

static func description(id):
	var text=DATA[id][1]
	if id in EVERY or id=="wake":return text+"。"
	return text+("。每回合一次。" if id in EACH_TURN else "。每战一次。")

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
