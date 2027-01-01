extends RefCounted
## Each row is the completion of a formal match. A trial returns to that row.
const PLAN = {
	3:[
		["揭幕","pair",["supply","trial"]],
		["突围","advanced",["market","smith"]],
		["冠军决赛","final",[]]],
	5:[
		["揭幕","basic",["supply","event"]],
		["进阶","treasure",["market","trial","contract"]],
		["强敌","legend",["smith","trial","clinic"]],
		["半决赛","train",["clean","forge"]],
		["冠军决赛","final",[]]],
	8:[
		["启程","basic",["supply","event"]],
		["寻宝","treasure",["market","trial"]],
		["破阵","train",["smith","contract","trial"]],
		["守关","legend",["clinic","market"]],
		["变招","foreign",["study","trial"]],
		["合流","fusion",["market","clean","trial"]],
		["半决赛","train",["clinic","forge"]],
		["冠军决赛","final",[]]],
}
const NAMES = {"market":"珍宝商会","trial":"传承试炼","clinic":"疗养地","smith":"附魔工坊","contract":"风险契约",
	"event":"当地机遇","supply":"补给站","study":"传承修习","clean":"净化泉","forge":"重铸台","camp":"直接回营"}
const HINT = {
	3:{"pace":"快速","reward":"首胜得宝物","duration":"约 15–25 分钟"},
	5:{"pace":"标准","reward":"第 2 战得宝物","duration":"约 30–50 分钟"},
	8:{"pace":"史诗","reward":"第 2 战得宝物","duration":"约 60–90 分钟"}
}
const BONUS = {"pair":"成套牌包与核心宝物","basic":"基础祝福","advanced":"进阶祝福与宝物","treasure":"核心宝物","legend":"传奇祝福与稀有宝物","trial":"稀有传承","fusion":"合流宝物","foreign":"跨境构筑","train":"额外附魔","final":"冠军冠冕"}
const HOST = ["草中伏击者得盾","冰面守卫得盾","火口前哨得盾","魂火渡者得盾","持旗者得盾","矿轨机动队得盾","战鼓先锋得盾","月镜守卫得盾"]
const TRIAL = {3:{1:"传承试炼"},5:{2:"传承试炼",3:"遗迹试炼"},8:{2:"传承试炼",3:"遗迹试炼",5:"异境试炼",6:"精锐试炼"}}

static func bonus(r):
	if r.trial: return "trial"
	return PLAN[r.length][r.stage-1][1]

static func places(r):
	if r.stage<1 or r.stage>=r.length:return []
	var list=PLAN[r.length][r.stage-1][2].duplicate()
	for id in list.duplicate():
		if (id=="clean" and r.curses.is_empty()) or (id=="smith" and not r.cards.any(func(c):return c.mod==0)):
			list.erase(id)
			list.append("supply")
	return list

static func pressure(r):
	if r.trial:return "封印技能，6 次行动内击败对手"
	if r.stage==r.length-1:return "主场 · 第 4 轮起每两轮换位，敌方首个踏入事件格的角色获得圣盾"
	if r.length==5 and r.stage==2:return "敌方开局增设一座箭塔"
	if r.length==8 and r.stage==3:return "敌方箭塔与首位带盾先锋联防"
	if r.stage==r.length-2:return "侧翼施压 · 远程增援"
	return "保全生命，击败对方英雄"
