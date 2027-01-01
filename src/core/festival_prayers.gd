extends RefCounted
const DB=preload("res://data/cards.gd")
const HERO=[["join","white","light","cavalry"],["oldwall","boiler","cast","thunder"],["pathfinder","quiver","range","beast"],["still","firebrand","pyre","drain"],["surge","rage","march","raid"],["pinch","shimmer","silk","double"],["rime","blizzard","hatch","reserve"],["wick","harbor","whisper","lullaby"]]
const COMMON=["vigil","morning","craft","sprint","accord","scout","sundown","stones","rescue","bannerlight","attune","shelter","parry","truce","valor","settle"]
const REGION=["fern","floe","ash","lantern","fort","motor","canyon","ripples"]
const CAMP=["warm","sheltercamp","wild","afterglow"]
const EXTRA={
	"warm":["温暖余烬","在营地休息时，多恢复 4 点生命。"],
	"sheltercamp":["狮心庇护","在营地休息后，下一战开始时获得 3 点护甲。"],
	"wild":["野外生存","生命低于上限的三分之一时，在营地休息多恢复 5 点生命。"],
	"afterglow":["余火未熄","本届首次在营地休息时，还能为 1 张牌附魔。"],
	"join":["恒旗","士兵紧邻英雄入场，英雄获得圣盾。每行动限一次"],
	"white":["白石回响","结阵士兵入场，英雄获得 1 行动点。每行动限一次"],
	"light":["朝晖","英雄实得治疗后，下一击加 2 攻击。每行动限一次"],
	"cavalry":["骑士轮值","远离英雄的士兵步行后，英雄可免费移步。每行动限一次"],
	"oldwall":["旧垒","部署建筑，英雄获得 2 护甲。每行动限一次"],
	"boiler":["沸腾炉管","机械登场，赋予下一击 2 攻击。每行动限一次"],
	"cast":["铸壳","有护甲的友军恢复生命，该友军获得圣盾。每行动限一次"],
	"thunder":["雷锤","英雄带甲普攻后，消耗 1 护甲返 1 能量。每行动限一次"],
	"pathfinder":["踏青","野兽登场时，英雄下一击加 2 攻击。每行动限一次"],
	"quiver":["密林箭袋","布设陷阱牌时英雄获得 1 行动点。每行动限一次"],
	"range":["风梢","士兵走入草丛，获得圣盾。每行动限一次"],
	"beast":["猎群","英雄使用技能后，己方野兽下一击加 1 攻击。每行动限一次"],
	"still":["血酿","生命低于上限一半时施放法术，英雄恢复 2 生命。每行动限一次"],
	"firebrand":["炽热誓辞","主动支付生命后，英雄下一击加 2 攻击。每行动限一次"],
	"pyre":["余烬祭礼","己方真实士兵阵亡，英雄获得 2 护甲。每行动限一次"],
	"drain":["夜宴","受伤英雄击杀敌人，恢复 3 生命。每行动限一次"],
	"surge":["长驱","三格外士兵入场时获得两点行动。每行动限一次"],
	"rage":["裂谷之怒","受伤士兵步行后，下一击加 2 攻击。每行动限一次"],
	"march":["行阵","士兵击杀时，所有相邻友军可多行动一步。每行动限一次"],
	"raid":["夺城","英雄血量低于敌方时装上武器，立刻获得圣盾。每行动限一次"],
	"pinch":["两翼齐鸣","真实夹击后返还 1 能量。每行动限一次"],
	"shimmer":["月痕","主动折返后为折返者赋予圣盾。每行动限一次"],
	"silk":["轻绡","步行留下有效残影后，英雄获得 1 护甲。每行动限一次"],
	"double":["连刃","英雄本次行动第二次普攻后，恢复 2 生命。每行动限一次"],
	"rime":["千里雪","回合开始英雄站在己方霜地上，获得圣盾。每行动限一次"],
	"blizzard":["雪崩","将敌人推入己方霜地，英雄获得 1 行动点。每行动限一次"],
	"hatch":["破壳","至少保留 1 能量部署龙族士兵时，该兵获得圣盾。每行动限一次"],
	"reserve":["冬藏","结束时余能至少 3，下次己方行动英雄多 2 行动点。每行动限一次"],
	"wick":["不灭灯芯","幻魂出现时，英雄获得 1 护甲。每行动限一次"],
	"harbor":["靠岸","幻魂步行后延长一轮寿命。每行动限一次"],
	"whisper":["幽语","己方真实士兵阵亡，英雄下一击加 2 攻击。每行动限一次"],
	"lullaby":["暮钟谣","英雄施放技能后，场上幻魂各获 1 行动点。每行动限一次"],
	"vigil":["孤城","回合开始己方仅有英雄时，英雄下一击加 1 攻击。每行动限一次"],
	"morning":["晨露","回合开始英雄受伤且在友方建筑旁，恢复 2 生命。每行动限一次"],
	"craft":["磨刀","部署武器时若英雄没有护甲，获得 1 护甲。每行动限一次"],
	"sprint":["先遣","消耗所有能量部署的士兵可免费移步。每行动限一次"],
	"accord":["同盟","异族士兵登场时获得圣盾。每行动限一次"],
	"scout":["斥候","英雄步行至敌方英雄两格内，下一击加 1 攻击。每行动限一次"],
	"sundown":["宿营","结束时英雄生命不超过 10 且能量用尽，恢复 2 生命。每行动限一次"],
	"stones":["垒石","费用至少 4 的牌打出后，英雄获得 3 护甲。每行动限一次"],
	"rescue":["照应","士兵入场时英雄生命不超过 12，恢复英雄 1 点。每行动限一次"],
	"bannerlight":["随行","士兵步行回到英雄相邻格，英雄恢复 1 生命。每行动限一次"],
	"attune":["共鸣","使用宝物后，英雄获得 1 行动点。每行动限一次"],
	"shelter":["护送","治疗士兵时，英雄获得圣盾。每行动限一次"],
	"parry":["格挡","未装备武器的英雄普攻后获得 2 护甲。每行动限一次"],
	"truce":["守势","英雄结束时尚未攻击且有护甲，转化 1 护甲为圣盾。每行动限一次"],
	"valor":["英勇","用技能时能量刚好用尽，恢复 1 能量。每行动限一次"],
	"settle":["镇守","己方在事件格部署士兵，四邻友军各得 1 护甲。每行动限一次"],
	"fern":["林下","从草丛发起普攻后，存活攻击者可免费移步。每行动限一次"],
	"floe":["浮冰","步入己方霜地后恢复移动者 2 生命。每行动限一次"],
	"ash":["祭坛旧盟","回合结束时英雄站在事件格，获得 3 护甲。每行动限一次"],
	"lantern":["暮渡","治疗站在事件格上的友军，英雄恢复 1 行动点。每行动限一次"],
	"fort":["城防","进入事件格且与友军结阵，获得圣盾。每行动限一次"],
	"motor":["轮轴","使用宝物时若英雄相邻有建筑，返还 1 能量。每行动限一次"],
	"canyon":["回声","站在事件格的单位发起普攻后，下次攻击加 2。每行动限一次"],
	"ripples":["水纹","友军从事件格折返或经镜门旅行后，英雄恢复 2 生命。每行动限一次"]
}

static func support(g,u,kind):
	for z in g.adj(u.z):
		var v=g.units.get(z)
		if v and v.s==0:
			if kind==0:v.armor+=1
			elif v.k not in DB.BUILDINGS:v.ap+=1

static func rally_ghosts(g):
	for u in g.units.values():
		if u.s==0 and u.phantom:u.ap+=1

static func boost_pack(g):
	for u in g.units.values():
		if u.s==0 and u.k in DB.ARMY and DB.unit_type(u.k)=="野兽":u.boost+=1

static func pulse(g,kind,actor=null,k=-1):
	if g.festival.has("v"):return
	var f=g.festival
	if f.is_empty() or g.winner>=0 or f.get("legacy",false):return
	var h=g.heroes[0]
	var p=g.players[0]
	var u=actor if actor else h
	if u.hp<=0 and kind!="loss":return
	var army=u.k in DB.ARMY
	var near=g.dist(h.z,u.z)==1
	var hurt=u.hp<g.maxhp(u)
	match kind:
		"deploy":
			if near and g.Festival.fire(g,0,"join"):
				h.shield=true
			if g.formed(u) and g.Festival.fire(g,0,"white"):
				h.ap+=1
			if u.k in g.MACHINES and g.Festival.fire(g,0,"boiler"):
				u.boost+=2
			if DB.unit_type(u.k)=="野兽" and g.Festival.fire(g,0,"pathfinder"):
				h.boost+=2
			if g.far(u) and g.Festival.fire(g,0,"surge"):
				u.ap+=2
			if DB.CARDS[u.k].race==6 and p.energy>0 and g.Festival.fire(g,0,"hatch"):
				u.shield=true
			if p.energy==0 and g.Festival.fire(g,0,"sprint"):
				g.offer_walk(u)
			if DB.CARDS[u.k].race>=0 and DB.CARDS[u.k].race!=h.race and g.Festival.fire(g,0,"accord"):
				u.shield=true
			if h.hp<=12 and g.Festival.fire(g,0,"rescue"):
				g.heal(h,1)
			if u.z in g.realm.cells and g.Festival.fire(g,0,"settle"):
				support(g,u,0)
		"heal":
			if u==h and g.Festival.fire(g,0,"light"):
				h.boost+=2
			if u.armor>0 and g.Festival.fire(g,0,"cast"):
				u.shield=true
			if army and g.Festival.fire(g,0,"shelter"):
				h.shield=true
			if u.z in g.realm.cells and g.Festival.fire(g,0,"lantern"):
				h.ap+=1
		"walk":
			if army and g.far(u) and g.Festival.fire(g,0,"cavalry"):
				g.offer_walk(h)
			if army and u.z in g.grass and g.Festival.fire(g,0,"range"):
				u.shield=true
			if army and hurt and g.Festival.fire(g,0,"rage"):
				u.boost+=2
			if u.shade_end>=g.turn and g.Festival.fire(g,0,"silk"):
				h.armor+=1
			if u.phantom and not u.has("extended") and g.Festival.fire(g,0,"harbor"):
				u.expires=u.get("expires",u.birth+2)+2
				u.extended=true
			if u==h and g.dist(h.z,g.heroes[1].z)<=2 and g.Festival.fire(g,0,"scout"):
				h.boost+=1
			if army and near and h.hp<g.maxhp(h) and g.Festival.fire(g,0,"bannerlight"):
				g.heal(h,1)
			if hurt and u.z in g.ice and g.ice[u.z].s==0 and g.Festival.fire(g,0,"floe"):
				g.heal(u,2)
			if u.z in g.realm.cells and g.formed(u) and g.Festival.fire(g,0,"fort"):
				u.shield=true
		"play":
			if k in DB.BUILDINGS and g.Festival.fire(g,0,"oldwall"):
				h.armor+=2
			if k in [13,14] and g.Festival.fire(g,0,"quiver"):
				h.ap+=1
			if k in DB.SPELLS and h.hp*2<g.maxhp(h) and g.Festival.fire(g,0,"still"):
				g.heal(h,2)
			if k in DB.WEAPONS and h.hp<g.heroes[1].hp and g.Festival.fire(g,0,"raid"):
				h.shield=true
			if k in DB.WEAPONS and not h.armor and g.Festival.fire(g,0,"craft"):
				h.armor+=1
			if DB.CARDS[k].c>=4 and g.Festival.fire(g,0,"stones"):
				h.armor+=3
		"strike":
			if u==h and h.armor>0 and p.energy<10 and g.Festival.fire(g,0,"thunder"):
				g.Festival.spend_armor(h,1)
				p.energy+=1
			if u==h and u.used>=2 and hurt and g.Festival.fire(g,0,"double"):
				g.heal(h,2)
			if u==h and h.w<0 and g.Festival.fire(g,0,"parry"):
				h.armor+=2
			if u.z in g.grass and g.Festival.fire(g,0,"fern"):
				g.offer_walk(u)
			if u.z in g.realm.cells and g.Festival.fire(g,0,"canyon"):
				u.boost+=2
		"skill":
			if g.units.values().any(func(a):return a.s==0 and a.k in DB.ARMY and DB.unit_type(a.k)=="野兽") and g.Festival.fire(g,0,"beast"):
				boost_pack(g)
			if g.units.values().any(func(a):return a.s==0 and a.phantom) and g.Festival.fire(g,0,"lullaby"):
				rally_ghosts(g)
			if p.energy==0 and g.Festival.fire(g,0,"valor"):
				p.energy+=1
		"blood":
			if g.Festival.fire(g,0,"firebrand"):
				h.boost+=2
		"loss":
			if g.Festival.fire(g,0,"pyre"):
				h.armor+=2
			if g.Festival.fire(g,0,"whisper"):
				h.boost+=2
		"kill":
			if u==h and h.hp<g.maxhp(h) and g.Festival.fire(g,0,"drain"):
				g.heal(h,3)
			if army and g.Festival.fire(g,0,"march"):
				support(g,u,1)
		"flank":
			if p.energy<10 and g.Festival.fire(g,0,"pinch"):
				p.energy+=1
		"return":
			if g.Festival.fire(g,0,"shimmer"):
				u.shield=true
		"begin":
			if h.z in g.ice and g.ice[h.z].s==0 and g.Festival.fire(g,0,"rime"):
				h.shield=true
			if not g.units.values().any(func(a):return a.s==0 and a.k!=12) and g.Festival.fire(g,0,"vigil"):
				h.boost+=1
			if hurt and g.beside(h,true) and g.Festival.fire(g,0,"morning"):
				g.heal(h,2)
		"push":
			if u.z in g.ice and g.ice[u.z].s==0 and g.Festival.fire(g,0,"blizzard"):
				h.ap+=1
		"end":
			if p.energy>=3 and g.Festival.fire(g,0,"reserve"):
				f.winter=true
			if h.hp<=10 and p.energy==0 and g.Festival.fire(g,0,"sundown"):
				g.heal(h,2)
			if not h.used and h.armor>0 and not h.shield and g.Festival.fire(g,0,"truce"):
				g.Festival.spend_armor(h,1)
				h.shield=true
			if h.z in g.realm.cells and g.Festival.fire(g,0,"ash"):
				h.armor+=3
		"ghost":
			if g.Festival.fire(g,0,"wick"):
				h.armor+=1
		"relic":
			if g.Festival.fire(g,0,"attune"):
				h.ap+=1
			if g.beside(h,true) and p.energy<10 and g.Festival.fire(g,0,"motor"):
				p.energy+=1
		"warp":
			if h.hp<g.maxhp(h) and g.Festival.fire(g,0,"ripples"):
				g.heal(h,2)
	p.cap=maxi(p.cap,p.energy)
