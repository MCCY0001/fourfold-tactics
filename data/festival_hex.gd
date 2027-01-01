extends RefCounted
## Edition three. Stable ordering matches the illustrated seal sheet.
const EXTRA={
	"thirst":"血之渴求 · 每战首次使用英雄技能，多花 2 点生命。",
	"spent":"枯竭水晶 · 下一战第 2 回合少 1 点能量。",
	"greed":"贪婪烙印 · 每战首次额外抽牌时，英雄失去 1 点生命。",
	"wither":"永不愈合 · 英雄每次少恢复 1 点生命，最低为 0。",
	"hunger":"饥饿深渊 · 每战首次用光能量时，英雄失去 2 点生命。",
	"erosion":"腐蚀铭文 · 每战首次打出附魔牌，多花 1 点生命。",
	"forget":"遗忘 · 下一战起手少抽 1 张牌，至少保留 1 张。",
	"crack":"断裂兵刃 · 每战首把有耐久的武器少 1 点耐久，至少保留 1 点。",
	"fetters":"灵魂枷锁 · 每回合打出的第 3 张牌多花 1 点能量。",
	"abyss":"深渊回声 · 每战首次打出法术时，英雄失去 1 点生命。",
	"lost":"迷失方向 · 下一战，首个步行的友军移动后少 1 个行动点。",
	"alone":"孤立无援 · 每轮首名入场时身旁没有友军的士兵受到 1 点伤害。",
	"tracks":"鲜血足迹 · 英雄一次走 3 格或更远时，失去 1 点生命。每回合一次。",
	"lament":"亡者低语 · 每轮首名友方士兵阵亡时，英雄失去 1 点生命。召唤物不计。",
	"fracture":"破碎护盾 · 每战己方获得的第一个圣盾改为 2 点护甲。"
}
const TEMP=["night","weight","dusk","rust","snare","silence","spent","forget","lost"]
const BAN={
	"thorns":"荆棘密林 · 每轮首个走进草丛的友军受到 1 点伤害。",
	"permafrost":"永冻寒潮 · 每轮首个步行的地面士兵少走 1 格，至少能走 1 格。",
	"offering":"鲜血供奉 · 每回合首次使用英雄技能，多花 1 点生命。",
	"dues":"亡魂索偿 · 每轮首名友方士兵阵亡时，英雄失去 1 点生命。召唤物不计。",
	"solitary":"孤军之誓 · 士兵首次在身旁没有友军时受到普攻，多受 1 点伤害。",
	"overheat":"熔炉过热 · 每回合打出的第一张建筑牌多花 1 点能量。",
	"backbeat":"战鼓反噬 · 回合结束时，英雄若没普攻，失去 1 点生命。",
	"shards":"破碎镜界 · 每回合首次折返多花 1 个行动点。"
}
const SIGNS={
	"redsong":["血咒共鸣","每回合首次因诅咒失去生命时，英雄下次普攻多造成 2 点伤害。"],
	"convert":["痛苦转化","每回合首次因诅咒失去生命时，获得 1 点能量。"],
	"redguard":["鲜血铠甲","每回合首次因诅咒失去生命时，获得等量护甲，最多 3 点。"],
	"revive":["深红复苏","每回合首次因诅咒失去生命后，下次汲取多恢复 2 点生命。"],
	"favor":["黑暗眷顾","开战时，每有 1 个持续诅咒，英雄获得 1 点护甲，最多 4 点。"],
	"wisdom":["禁忌智慧","有至少 2 个持续诅咒时，每战首次使用英雄技能可抽 1 张牌。"],
	"walker":["深渊行者","有至少 3 个持续诅咒时，每战首名入场的士兵获得圣盾和 1 个行动点。"],
	"crown":["万咒王冠","有至少 4 个持续诅咒时，每回合首次打出与上一张类型不同的牌，返还 1 点能量。"],
	"water":["净水恩典","每净化 1 个持续诅咒，英雄恢复 4 点生命。"],
	"wash":["圣光洗礼","主动净化后，下一战开始时英雄获得 5 点护甲。"],
	"reborn":["重获新生","本届首次净化持续诅咒时，可为 1 张牌附魔。"],
	"clearheart":["无垢之心","主动净化 2 个持续诅咒后，英雄每战首次受到的伤害减少 3 点。"],
	"malice":["镜中恶意","有持续诅咒时，每回合首次折返对原地四周的敌人各造成 1 点伤害。"],
	"hexmark":["追猎诅印","每回合首次因诅咒失去生命时，标记最近的可见敌人。"],
	"transfer":["灾厄转移","每回合首次触发战斗诅咒后，友军下次普攻打伤的目标下回合少 1 个行动点。"],
	"breakpin":["破咒夹击","每回合首次与士兵夹击时，每个持续诅咒使这次攻击多造成 1 点伤害，最多 3 点。"]
}
const RELICS={
	"chalice":["猩红圣杯","消耗本战因诅咒损失的生命，对三格内敌人造成等量伤害，最多 6",2,2,0],
	"casket":["万咒之匣","对三格内敌人造成持续诅咒数量的伤害，最多 5。至少 3 项时额外迟缓 1",1,1,0],
	"censer":["净魂提灯","压制一项持续诅咒的战斗效果至下段末。绑定宝物同时暂停",1,1,0],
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
	"lament":"亡者低语 · 每战首名友方士兵阵亡时，英雄失去 2 点生命。召唤物不计。",
	"debt":"欠账 · 除决赛外，每次获胜少拿 2 战勋。",
	"erosion":"腐蚀铭文 · 每战首次打出契约指定的附魔牌，多花 1 点生命。",
	"snare":"无声王冠 · 下一战首回合无法使用英雄技能。"
}

static func text(id,terms,standard):
	return SPECIAL[id] if id in terms and id in SPECIAL else standard[id]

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
