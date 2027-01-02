extends RefCounted
## Snapshot the visible unit. Never advance the simulation to estimate expiry.
const R = preload("res://src/core/realm_event.gd")
const WIDTH = 544.
const EQUIP = 0
const BENEFIT = 1
const HARM = 2
const HEADINGS = ["装备","增益","减益"]
const WHILE_NEAR = "相邻时生效"
const GREEN = Color("87ecbc")
const CORAL = Color("ff9589")


# A status clock counts individual action phases. Its last tick is inclusive.
static func team(seat):
	return "我方" if seat==0 else "对方"


static func until(g,last):
	var remaining = maxi(0,last-g.turn)
	var seat = (g.side+remaining)%2
	var owner = team(seat)
	if remaining == 0: return owner+"行动结束"
	if remaining <= 2: return "下次"+owner+"行动结束"
	return "第 %d 轮%s行动结束"%[int((last+1)/2),owner]


static func collect(g,u,armor):
	var good = []
	var bad = []
	if not u or u.get("unseen",false) or (u.s==1 and g.concealed(u)):
		return [good,bad]
	var seal_id=u.get("enchant",0)
	if seal_id in [7,8,11,12,15] or (seal_id==9 and u.shield) or (seal_id==10 and u.birth==g.turn):
		good.append([g.Festival.F.BRANCH[seal_id],g.Festival.F.EXTRAS[seal_id],"",seal_id])
	if u.get("tempered",false) and u.w>=0:good.append(["精工","武器耐久上限 +1","",16])
	var owner = team(u.s)
	var next = "下次"+owner+"行动开始"
	var attacks = "攻击后或"+next+"失效"
	var temporary = maxi(0,armor-u.armor)
	var building = u.k in g.DB.BUILDINGS
	if u.shield:
		good.append(["圣盾","抵挡下次伤害","血契和疲劳除外"])
	if temporary:
		good.append(["临时护甲","先抵挡 %d 点伤害"%temporary,next+"时清空"])
	var seal=mini(u.get("seal_armor",0),armor-temporary)
	if armor>temporary+seal:
		good.append(["护甲","抵挡 %d 点伤害"%(armor-temporary-seal),""])
	if seal>0:good.append(["守印","护甲 %d"%seal,"抵挡伤害后消耗",1])
	if u.get("spark_turn",-1)==g.turn:
		good.append(["借势","本次行动已返还 %d 能量"%u.spark_gain,"",2])
	if u.get("spirit",false):bad.append(["临时灵兽",until(g,u.birth+2)+"消散","不可续命，不产生余魂"])
	if u.bonus:
		good.append(["狂怒战吼","攻击 +%d"%u.bonus,"持续到"+next])
	if u.boost:
		good.append(["攻击强化","下次攻击 +%d"%u.boost,"持续到"+next])
	if u.rage:
		good.append(["狂怒","下次攻击 +%d"%u.rage,""])
	if u.brand:
		good.append(["烙印","下次攻击 +%d"%u.brand,""])
	if u.w==122 and u.get("blood_bolt",-1)==g.turn:
		good.append(["血契","下次攻击 +2","持续到"+owner+"行动结束"])
	if u.steal:
		good.append(["汲取","下次攻击为英雄恢复最多 %d 点生命"%u.steal,"持续到"+next])
	if u.flank:
		good.append(["镜中伏击","下次攻击 +1，夹击改为 +3","持续到"+next])
	if u.shatter:
		good.append(["突破","下次攻击并击败目标可占位","持续到"+next])
	if u.charge:
		good.append(["冲锋","击败后免费移动 1 格","持续到"+next])
	if u.shade_end>=g.turn and u.shadow>=0:
		var text = "配合夹击"
		if g.can_return(u): text+="，可回影"
		elif g.unscouted(u.shadow,u.s): text="原格未侦察"
		elif not g.free_cell(u.shadow): text="原格被占用"
		elif u.shadow in g.traps: text="原格有陷阱，不能回影"
		elif u.id in g.realm.halted: text="踏冰中，不能回影"
		good.append(["残影",text,"最迟"+until(g,u.shade_end)+"消失"])
	if u.soul:
		var effect = {83:"替四邻友军减伤 3",84:"攻击 +2，攻击后治疗 1",87:"攻击伤害 +2",113:owner+"行动结束时英雄治疗 2",114:"攻击 +2，溅射 1",206:owner+"行动开始时可为四邻士兵授盾"}
		good.append(["余魂 ×1",effect.get(u.k,"已收集 1 份余魂"),"用后消耗"])
	if u.phantom:
		var expires = u.get("expires",u.birth+2)
		bad.append(["幻魂",until(g,expires)+"消散","可续命，不产余魂"])
	if u.slow:
		bad.append(["迟缓",next+"时行动点 −%d"%u.slow,"最低 0"])
	if u.mark>=g.turn:
		var bonus = g.mark_bonus(u)
		bad.append(["标记 %d"%bonus,"攻击或英雄技能直击 +%d，耗尽标记"%bonus,"至"+until(g,u.mark)])
	if u.curse>=g.turn:
		bad.append(["怨咒 %d"%u.curse_damage,"下次攻击后受伤 %d 并解咒"%u.curse_damage,"至"+until(g,u.curse)])
	if u.z in g.ice:
		var frost = g.ice[u.z]
		var rows = good if u.s==frost.s else bad
		rows.append([team(frost.s)+"霜地",until(g,frost.until)+"消散",""])
	if u.rest:
		bad.append(["超载休整","下次%s行动时不能攻击"%owner,""])
	elif u.exhaust and g.side==u.s:
		bad.append(["休整","不能攻击，持续到"+owner+"行动结束","仍可移动"])
	if u.salvo or g.neighbors(u,51):
		var effects=g.overload_effects(u)
		if not effects.is_empty():
			good.append(["超载强化",g.AttackEffects.summary(effects),attacks if u.salvo else WHILE_NEAR])
	if not building:
		terrain(g,u,good,bad,next,owner)
	passives(g,u,good)
	return [good,bad]


static func terrain(g,u,good,bad,next,owner):
	if not g.grass.is_empty() and (u.z in g.grass or u.get("revealed",false)):
		if g.concealed(u):
			good.append(["隐身","敌方不可见，仍受群伤","离草、被侦察或出击解除"])
		elif u.get("revealed",false):
			bad.append(["显形","入草不隐身",next+"时解除"])
		else:
			bad.append(["被侦察","敌方全队可锁定","最后一名侦察者离开或阵亡后解除"])
	if u.id in g.realm.halted:
		bad.append(["踏冰","不能移动或瞬移","持续到"+team(g.side)+"行动结束"])
	if u.z in g.realm.forecast or u.z in g.sprouts:
		var entry = [R.FORECAST[g.terrain],R.SHORT[g.terrain],"下轮生效"]
		(bad if g.terrain in [R.ICE,R.FIRE] else good).append(entry)
	if u.z not in g.realm.cells:
		return
	var left = "离格或换位解除"
	match g.terrain:
		R.FLAG:
			if u.id not in g.realm.used:
				good.append(["王旗","护甲后每轮首次减伤 1","离格失效"])
			else:
				good.append(["王旗","本轮已减伤","下轮重置"])
		R.DRUM:
			if g.drum_ready(u):
				good.append(["战鼓","本格每轮首击 +1","离格失效"])
			else:
				good.append(["战鼓","本格本轮已触发","下轮重置"])
		R.FIRE:
			bad.append(["地火",owner+"行动结束时受伤 1",left])
		R.RAIL,R.MIRROR:
			var portal = g.terrain==R.MIRROR
			if (u.s if portal else u.id) not in g.realm.used:
				var effect = "传送，每方每轮 1 次" if portal else "每轮可滑行 1 格"
				if not g.free_cell(g.realm.exit_at(g.terrain,u.z)): effect="出口被占，暂不可用"
				good.append(["月镜" if portal else "矿轨",effect,left])
			else:
				good.append(["月镜" if portal else "矿轨","本轮已传送" if portal else "本轮已滑行","下轮重置"])


static func passives(g,u,good):
	var unit = u.k not in g.DB.BUILDINGS
	if unit and g.neighbors(u,26):
		good.append([g.C[26].n,"攻击 +1，不叠加",WHILE_NEAR])
	if unit and g.nearest(u.z,u.s,1,"lamp"):
		good.append([g.C[83].n,"耗 1 余魂减伤 3","离开范围失效"])
	if unit and g.neighbors(u,56):
		good.append(["游射","攻击后可免费移动 1 格",WHILE_NEAR])
	var flags = g.flank_flags(u) if unit else 0
	if flags:
		good.append(["夹击支援","夹击伤害 +%d，对侧友军治疗 %d"%[flags,flags],WHILE_NEAR])
	if u.k in g.DB.ARMY and g.neighbors(u,68):
		good.append(["战痕图腾","受伤后每座给予狂怒 1",WHILE_NEAR])
	if unit and g.neighbors(u,63):
		var cap=3 if g.paid and u.s==g.side else 1
		good.append(["汲取支援","汲取上限至少 %d"%cap,WHILE_NEAR])
	if unit and g.adj(u.z).any(func(n):return n in g.units and g.units[n].s==u.s and g.units[n].k==62 and not g.units[n].proc):
		good.append(["汲取光环","汲取上限至少 2","相邻时每个行动阶段首次生效"])
	if u.k==157 and g.heroes[u.s].used>=2 and not g.heroes[u.s].get("unseen",false):
		good.append(["接应","英雄两击后攻击 +2","英雄行动点重置时解除"])
	if u.k==148 and g.adj(u.z).any(func(n):return n in g.units and g.units[n].s!=u.s and g.units[n].k in g.DB.ARMY):
		good.append(["近身作战","攻击伤害 +1","四邻有敌兵"])
	if unit and g.neighbors(u,72):
		good.append(["月镜台","移动留影，下次"+team(u.s)+"行动时可回影",WHILE_NEAR])
	if unit and g.neighbors(u,44) and not u.blessed:
		good.append(["治疗赐盾","每个行动阶段首疗获圣盾",WHILE_NEAR])
	if g.side!=u.s:
		var reduction = g.guard_amount(u)
		if reduction:
			var status = "本次已触发" if u.guard else "生命值伤害 −%d"%reduction
			good.append(["坚守 %d"%reduction,status,"每次敌方行动限一次"])
	if g.formed(u):
		if u.k in [31,138] or u.w==33:
			good.append(["结阵","攻击伤害 +3" if u.w==33 else "攻击伤害 +2",WHILE_NEAR])
		if u.k==137:
			good.append(["结阵","射程升至 2 格",WHILE_NEAR])
	if u.k==47 and g.beside(u,true):
		good.append(["协作","攻击伤害 +1","四邻有己方建筑"])
	if u.k==140 and u.shield:
		good.append(["圣盾强化","攻击伤害 +2","圣盾消失时解除"])
	if u.k==46 and g.adj(u.z).any(func(n):return n in g.units and g.units[n].s==u.s and g.units[n].shield):
		good.append(["圣盾协同","攻击伤害 +1","四邻有圣盾友军"])
	if u.k==30 and u.hp<=3:
		good.append(["背水 3","攻击伤害 +3","生命超过 3 时解除"])
	if u.k==132 and u.hp<=4:
		good.append(["背水 4","攻击伤害 +1","生命超过 4 时解除"])
	if u.w==36 and u.hp*2<=g.maxhp(u):
		good.append([g.C[36].n,"攻击伤害 +3","生命过半或换装解除"])
	if u.k in [133,134,135] and not g.heroes[u.s].get("unseen",false) and g.far(u):
		var effect = {133:"攻击士兵时伤害 +2",134:team(u.s)+"行动结束时四邻兽人临甲 +1",135:"命中后目标下次行动点 −1"}
		good.append(["远袭",effect[u.k],"须距己方英雄至少 3 格"])


# Each nonempty section owns a separate frame, in equipment / buff / debuff order.
# Keep values and expiry aligned even when the inspected unit has many conditions.
static func layout(groups):
	var sections = []
	var count = 0
	var fixed = 0.
	for kind in groups.size():
		var rows = groups[kind]
		if rows.is_empty(): continue
		fixed += 60.
		if kind==EQUIP:
			fixed += 87.
		else:
			count += rows.size()
		sections.append({"kind":kind,"entries":rows})
	var stride = minf(36.,floorf((842.-fixed)/maxi(1,count)))
	var top = 0.
	for section in sections:
		section.top = top
		section.stride = stride
		section.height = 50.+(87. if section.kind==EQUIP else stride*section.entries.size())
		top += section.height+10.
	return sections


static func height(sections):
	return 0. if sections.is_empty() else sections.back().top+sections.back().height


static func phrase(row):
	return row[1] if row[2].is_empty() else row[1]+"，"+row[2]


static func draw(h,sections,origin):
	for section in sections:
		var kind = section.kind
		var hue = [h.GOLD,GREEN,CORAL][kind]
		var x = origin.x
		var y = origin.y+section.top
		var rect = Rect2(x,y,WIDTH,section.height)
		h.draw_texture_rect(h.shadow_map,rect.grow(16.),false,Color("050d19ab"))
		h.box(rect,Color("0e2035"),h.EDGE)
		h.jewel(Vector2(x+22,y+23),6.,hue)
		h.txt(HEADINGS[kind],x+39,y+30,21,hue)
		y+=40.
		for row in section.entries:
			if kind==EQUIP:
				var icon = Rect2(x+19,y+6,57,67)
				h.art(row[3],icon)
				h.draw_rect(icon,h.GOLD,false,1.5)
				h.txt(row[0],x+91,y+21,21,hue)
				h.txt(row[2],x+254,y+21,18,h.CREAM)
				if not row[1].is_empty():
					h.paragraph(row[1],x+91,y+51,WIDTH-112,18,h.CREAM,2)
				continue
			# Name and sentence flow together. No column or fixed indent.
			var text = phrase(row)
			var indent = ceilf(h.bold.get_string_size(row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)+13.
			var pad=32 if row.size()>3 else 0
			var width = WIDTH-38.-indent-pad
			var size = 19
			while size>15 and h.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
				size-=1
			var baseline = y+section.stride*.5+6.
			if pad:
				h.Enchant.rune(h,row[3],Vector2(x+32,baseline-7),13)
			h.txt(row[0],x+19+pad,baseline,19,h.Enchant.tint(row[3]) if pad else hue)
			h.txt(text,x+19+indent+pad,baseline,size,h.CREAM,width)
			y+=section.stride
