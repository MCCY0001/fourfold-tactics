extends RefCounted
## Edition three. Stable ordering matches the illustrated seal sheet.
const EXTRA={
	"thirst":"血之渴求 · 每战首次施放英雄技能额外支付 2 生命",
	"spent":"枯竭水晶 · 下一战第二段少 1 能量",
	"greed":"贪婪烙印 · 每战首次额外抽牌失去 1 生命",
	"wither":"永不愈合 · 英雄每次治疗量减少 1，最低为 0",
	"hunger":"饥饿深渊 · 每战首次耗尽能量时失去 2 生命",
	"erosion":"腐蚀铭文 · 每战首次打出附魔牌额外支付 1 生命",
	"forget":"遗忘 · 下一战起手少 1 张，至少保留 1 张",
	"crack":"断裂兵刃 · 每战首把有限耐久武器少 1 耐久，最低为 1",
	"fetters":"灵魂枷锁 · 每段打出的第三张牌多花 1 能量",
	"abyss":"深渊回声 · 每战首次施放法术后失去 1 生命",
	"lost":"迷失方向 · 下一战首次步行者少 1 行动点",
	"alone":"孤立无援 · 每轮首次部署没有相邻友军的士兵时，该兵受 1 伤",
	"tracks":"鲜血足迹 · 每段英雄首次步行超过两格时失去 1 生命",
	"lament":"亡者低语 · 每轮首名真实友兵阵亡时失去 1 生命",
	"fracture":"破碎护盾 · 每战首次获得的圣盾改成 2 护甲"
}
const TEMP=["night","weight","dusk","rust","snare","silence","spent","forget","lost"]
const BAN={
	"thorns":"荆棘密林 · 每轮首次步入草丛的我方角色受 1 伤",
	"permafrost":"永冻寒潮 · 每轮首个地面士兵步行范围减少一格",
	"offering":"鲜血供奉 · 每段首次使用英雄技能额外支付 1 生命",
	"dues":"亡魂索偿 · 每轮首名真实友兵阵亡时失去 1 生命",
	"solitary":"孤军之誓 · 无相邻友军的士兵首次受普攻时额外受 1 伤",
	"overheat":"熔炉过热 · 每段首座建筑多花 1 能量",
	"backbeat":"战鼓反噬 · 段末英雄未普攻时失去 1 生命",
	"shards":"破碎镜界 · 每段首次折返额外消耗 1 行动点"
}
const SIGNS={
	"redsong":["血咒共鸣","每段首次诅咒失血后，英雄下一击伤害 +2"],
	"convert":["痛苦转化","每段首次诅咒失血后，获得 1 能量"],
	"redguard":["鲜血铠甲","每段首次诅咒失血后，获得等量护甲，最多 3"],
	"revive":["深红复苏","每段首次诅咒失血后，下一次有效汲取额外恢复 2"],
	"favor":["黑暗眷顾","开战获得等同持续诅咒数量的护甲，最多 4"],
	"wisdom":["禁忌智慧","至少 2 项持续诅咒时，每战首次使用技能后抽一张牌"],
	"walker":["深渊行者","至少 3 项持续诅咒时，每战首名入场士兵获得圣盾和 1 行动点"],
	"crown":["万咒王冠","至少 4 项持续诅咒时，每段首次改变出牌类型返还 1 能量"],
	"water":["净水恩典","主动净化持续诅咒后恢复 4 生命"],
	"wash":["圣光洗礼","主动净化后下一战开局获得 5 护甲"],
	"reborn":["重获新生","本届首次主动净化持续诅咒后获得一次附魔"],
	"clearheart":["无垢之心","累计主动净化两项持续诅咒后，每战首次受伤减少 3"],
	"malice":["镜中恶意","持有持续诅咒时，每段首次折返对原格四邻敌人各造成 1 伤"],
	"hexmark":["追猎诅印","每段首次诅咒失血后标记最近的可见敌人"],
	"transfer":["灾厄转移","每段首个战斗诅咒触发后，下次普攻击中使敌人下次行动点减少 1"],
	"breakpin":["破咒夹击","每段首次真实夹击按持续诅咒数增伤，最多 3"]
}
const RELICS={
	"chalice":["猩红圣杯","消耗本战因诅咒损失的生命，对三格内敌人造成等量伤害，最多 6",2,2,0],
	"casket":["万咒之匣","对三格内敌人造成持续诅咒数量的伤害，最多 5。至少 3 项时额外迟缓 1",1,1,0],
	"censer":["净魂提灯","压制一项持续诅咒的战斗效果至下段末。绑定祝福同时暂停",1,1,0],
	"reverse":["逆命铜镜","本段下次诅咒失血转给三格内可见敌兵，最多 3",2,2,0]
}
# Local card identity and visual carrier. Not registered with ordinary decks.
const CARDS=[
	[16,"诅印斩击",2,"对两格内敌人造成 2 伤，每项持续诅咒再加 1，至多加 3"],
	[4,"负咒卫士",3,"2 攻 5 生命。登场获得等同持续诅咒数的护甲，至多 3"],
	[5,"禁忌学者",3,"2 攻 3 生命。若有持续诅咒，登场抽一张牌"],
	[21,"深渊祷言",1,"支付 2 生命，抽两张牌"],
	[23,"逆转命运",2,"压制一项持续诅咒的战斗效果至本段结束"],
	[11,"咒纹法阵",3,"5 生命。每段首次触发战斗诅咒时对四邻敌人各造成 1 伤"],
	[4,"断链者",4,"3 攻 5 生命。本届主动净化过持续诅咒时获得圣盾"],
	[24,"灵魂抵偿",2,"消耗一名真实友兵，为英雄恢复其当前生命，至多 5"]
]

static func permanent(id):
	return id!="ban" and id not in TEMP and id not in BAN

static func count(ids):
	return ids.filter(permanent).size()

static func allowed(r,id):
	if id in r.curses or id=="ban" or id in BAN:return false
	if not permanent(id):return r.curses.filter(func(key):return key in TEMP).size()<2
	return count(r.curses)<5 and (id!="scar" or (r.cap>8 and "oath" not in r.signs))

static func duration(id):
	return "方境禁制" if id in BAN or id=="ban" else "持续 · 可净化" if permanent(id) else "下一战"

static func unlocked(r,id):
	return id!="ban" and id not in BAN and r.get("locks",{}).get(id,0)<=r.stage

const SPECIAL={
	"lament":"亡者低语 · 每战首名己方真实士兵阵亡时英雄失去 2 生命",
	"debt":"欠账 · 每次非决赛胜利少得 2 战勋",
	"erosion":"腐蚀铭文 · 每战首次打出契约附魔牌时额外支付 1 生命",
	"snare":"无声王冠 · 下战首个己方行动禁用英雄技能"
}

static func text(id,terms,standard):
	var info=SPECIAL[id] if id in terms and id in SPECIAL else standard[id]
	return info+("  #"+str(terms[id]) if id=="erosion" and id in terms else "")

# Only accepting the optional legacy activates this rule. Declining has no effect.
const LINEAGE=[
	"净化过持续诅咒后，每战首名结阵入场的士兵获得圣盾",
	"每段首次因诅咒失血，英雄四邻的机械各获得 1 护甲",
	"每段首次触发诅咒，标记最近的可见敌人",
	"每段首次因诅咒失血后，下一次有效汲取额外恢复 1 生命",
	"每段首次因诅咒失血时，受伤的真实友兵进入狂怒",
	"持有持续诅咒时，每段首次折返在原格四邻造成 1 伤",
	"每段首次触发诅咒，最近的可见敌人脚下结霜",
	"每段首次触发诅咒，一名无魂渡者获得余魂，否则使最近的可见敌人受到怨咒 1"
]
