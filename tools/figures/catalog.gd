extends SceneTree
## Rebuild the audit from the actual art sheets and instantiated sockets.
## godot --headless -s tools/figures/catalog.gd [-- --check]
const D = preload("res://data/cards.gd")
const W = preload("res://data/wardrobe.gd")
const H = preload("res://data/heroes.gd")
const Story = preload("res://data/chronicle.gd")
const HUD = preload("res://src/ui/hud.gd")
const Models = preload("res://src/world/models.gd")
const Motion = preload("res://src/world/weapon_motion.gd")
const Gait = preload("res://src/world/locomotion.gd")
const Spells = preload("res://src/ui/spell_fx.gd")
const Deployment = preload("res://src/ui/deployment.gd")
const ART = Models.ExpansionArt
const CATALOGUE = "res://docs/棋子资产清单.csv"
const CLOSET = "res://docs/装扮资产清单.csv"
const REVIEW = {"重":"重点重做", "优":"局部优化", "保":"保留轮廓"}
const STUDIES = ["H0","H1","H2","H5","4","32","33","34","35","38"]
# Historical notes in audit.txt are preserved. Progress refers to production changes.
const RETOUCHED = [
	5, 6, 7, 30, 31, 42, 46, 47, 50, 55, 58, 66, 73, 76, 78, 82, 84,
	89, 91, 92, 93, 94, 95, 96, 97, 98, 107, 109, 111, 112, 113, 114, 115,
	117, 121, 124, 125, 127, 128, 129, 130, 132, 133, 134, 135, 136, 137, 138, 139,
	140, 141, 143, 145, 146, 148, 149, 150, 153, 155, 157, 158, 160, 161, 163, 165, 167, 168,
	9, 10, 11, 26, 44, 49, 63, 68, 74, 80, 102, 106, 108,
	1, 3, 17, 36, 37, 39, 104, 116, 147, 162
]
const MISSILES = ["箭","法弹","弹石","弩矢","塔箭","猎隼","短矛","兽夹"]
const FINISHES = ["底色","亮钢","鎏金","晶石","光源","肖像肤色","五官","皮革","布","木","骨","发与绒","锻钢","暖合金","肤色"]
const SEAMS = ["额冠/蓝绶/王旗披风","矿灯/背带/矿篓","嫩枝环/叶披巾/箭囊","","","樱簪/侧腰结/毛尾"]
var finish_cache = {}
var triangles_checked = 0
var model = Models.new()
var notes = {}
var records = []
var outfits = []
var errors = 0


func require(value, reason):
	if not value:
		printerr("FAIL ", reason)
		errors += 1


func picture(k, hero):
	if hero >= 0:
		return [HUD.HERO_ART.resource_path, hero]
	if k < 0 or k == D.CRYSTAL:
		return ["对局生成", -1]
	var alt = D.TALE_ART.find(k)
	var index = alt if alt >= 0 else D.FOLIO.find(k)
	var image = (HUD.TALE_SHEETS if alt >= 0 else HUD.FOLIOS)[index / 8]
	require(index >= 0 and image.get_width() > 0, ["原画", k])
	return [image.resource_path, index % 8]


func trigger(k, style, missile, figure):
	if missile == -1:
		return "近战接触 / grip" if figure and figure.joints.has("grip") else "近战接触 / 本体"
	if k in [10, 32]:
		return "board_devices.release_position / " + ("stone" if k == 32 else "bolt")
	if k in D.BUILDINGS:
		return "structures.muzzle / turret"
	if k == 148:
		return "riderAmmo"
	if figure and figure.joints.has("jaw"):
		return "skull / dragon_socket"
	if style in ["throw","falcon","gun"] or (figure and figure.weapon == 40):
		return "grip / " + style
	if style in ["bow","crossbow"]:
		return "ammo / string±1"
	return "格心前移 0.29，升高 0.62"


# Each vertex exports its own integer pigment. Interpolating three equal
# IDs keeps the face constant. The fragment shader rounds away float error.
static func finish_code(a: float, b: float, c: float) -> int:
	if not is_finite(a) or a < 0. or a >= FINISHES.size()*2:
		return -1
	var code = floori(a*.5)
	var low = code*2
	var high = low+1
	return code if a<=high and b>=low and b<=high and c>=low and c<=high else -1


func pigments(mesh, seen):
	if not mesh in finish_cache:
		var ids = {}
		for part in mesh.get_surface_count():
			var arrays = mesh.surface_get_arrays(part)
			var uv = arrays[Mesh.ARRAY_TEX_UV2]
			var index = arrays[Mesh.ARRAY_INDEX]
			if uv == null or mesh.surface_get_primitive_type(part) != Mesh.PRIMITIVE_TRIANGLES:
				require(false,[mesh.resource_path,part,"缺少棋子材质或三角面"])
				continue
			var count = index.size() if index!=null else uv.size()
			if count%3 != 0:
				require(false,[mesh.resource_path,part,"三角面不完整"])
				continue
			for i in range(0,count,3):
				var a = uv[index[i] if index!=null else i].y
				var b = uv[index[i+1] if index!=null else i+1].y
				var c = uv[index[i+2] if index!=null else i+2].y
				var code = finish_code(a,b,c)
				if code < 0:
					require(false,[mesh.resource_path,part,i,"面内材质不一致或遮蔽越界",a,b,c])
					break
				triangles_checked+=1
				ids[code] = true
		finish_cache[mesh] = ids
	seen.merge(finish_cache[mesh])


func check_finishes():
	# The entry orbs use orb.gdshader and do not carry a sculpt material ID.
	var seen = {}
	for file in DirAccess.get_files_at("res://assets/sculpts"):
		if not file.ends_with(".res") or file=="orbs.res":
			continue
		var pack = load("res://assets/sculpts/"+file)
		var layers = [pack]
		if pack.has_meta("board"): layers.append(pack.get_meta("board"))
		for layer in layers:
			for item in layer.get_item_list():
				pigments(layer.get_item_mesh(item),seen)
	print("SCULPT_MATERIALS ",finish_cache.size()," meshes, ",triangles_checked," triangles, ",seen.size()," finishes")


func materials(seen):
	var ids = seen.keys()
	ids.sort()
	return "、".join(ids.map(func(i):return FINISHES[i]))


func audio(style, beats, ranged):
	var action = {"style":style,"release":beats.x,"ranged":ranged}
	var sounds = Motion.weapon_beats(action)
	return "wind %.3fs · release %.3fs · contact %s" % [sounds[0][1],sounds[1][1],"抵达" if ranged else "%.3fs"%beats.x]


func troop_audio(beats, ranged):
	var release = Motion.troop_release(beats.x,ranged)
	return "release %.3fs · contact %s"%[release,"抵达" if ranged else "%.3fs"%beats.x]


func add_record(k, hero = -1, phantom = false):
	var key = "H%d" % hero if hero >= 0 else ("幻魂" if phantom else str(k))
	var kind = "英雄" if hero >= 0 else D.type_line(k, phantom)
	var d = H.ALL[hero] if hero >= 0 else D.IN_PLAY[k]
	var title = d.name if hero >= 0 else ("幻魂" if phantom else d.n)
	var art = picture(-1 if phantom else k, hero)
	var civ = Story.LAND[hero] if hero >= 0 else ("暮钟诸渡" if phantom else Story.LAND[d.lore.land] if d.has("lore") else "八邦共用")
	var role = d.role if hero >= 0 else ("临时召唤" if phantom else D.PURPOSE[k] if k in D.LIST else "后手补能")
	var story = H.STORIES[hero] if hero >= 0 else ("黄昏挽歌、薄暮引魂者或渡口夜潮" if phantom else d.story)
	var desc = d.skill + " · " + d.desc if hero >= 0 else (D.PHANTOM_RULE if phantom else D.rule_text(k))
	var base = 88 if phantom else ART.body(k)
	var group = "术式实体"
	var path = "src/world/spell_models.gd"
	var producer = path
	var size = "法术时间线"
	var at = "效果中心"
	var pace = ""
	var timeline = ""
	var source = ""
	var target = "目标格"
	var joints = []
	var shader = "hero_block"
	var props = 0
	var board = 0
	var surface = {}
	var face = "无独立面部"
	var loadout = ""
	var sound = ""
	var test = "工厂实例化 / 图鉴对照" if key in notes else "工厂实例化"
	var entity
	if hero >= 0 or k in D.ARMY or phantom:
		var tag = key.to_lower() if hero >= 0 else ("v" if k in ART.TROOPS and not phantom else "u") + str(88 if phantom else k)
		path = "assets/sculpts/" + tag + ".res"
		producer = "tools/figures/" + ("expansion" if k in ART.TROOPS else "field" if k in Models.Sculpt.TROOPS and not phantom else "roster") + ".mjs"
		if k in [96,155,157,158,160]: producer += " + foxes.mjs"
		var gear = 33 + hero if hero >= 0 else -1
		entity = model.actor({"k": k, "phantom": phantom, "s": 0, "race": hero, "w": gear, "look": 0})
		var f = entity.get_meta("sculpt")
		if f.joints.has("jaw"): producer = "tools/figures/drakes.mjs"
		group = "FRAME %d" % f.race if f.race >= 0 else "刚性 %d" % base
		pace = "%.3f 秒/格" % Gait.seconds_per_tile(entity)
		at = "脚底或投影中心 +Z→+X"
		size = str(D.FIGURE_SCALE[88 if phantom else k])
		var w = Motion.ARMAMENT.get(base, gear)
		var style = Motion.style_for(k, 4 if phantom else base, w)
		var missile = Motion.missile(k, style, D.CARDS[gear].r if hero>=0 else 1 if phantom else d.r)
		var beats = Motion.strike_beats(k,style,w)
		var rest = "抵达后 0.126s" if style=="siege" else "%.3fs"%beats.y
		timeline = "登场/待机/转身/移动/%s %.3fs/收势 %s/受击/退场" % [style, beats.x,rest]
		if hero >= 0:
			timeline += " · 空手/装备/部署/%s/终局" % d.skill
			face = "skull · Blink Focus Strike Hurt LookLeft LookRight"
			loadout = "开局空手 · 图示 %d · 六槽"%gear
			sound = audio(style,beats,missile>=0)
			if f.study: loadout += " · "+SEAMS[hero]
		else:
			sound = "deploy · move · "+troop_audio(beats,missile>=0)+" · loss"
			if f.joints.has("skull"): face = "skull"
			if f.joints.has("grip"): loadout = "随兵固定道具"
		if k in D.ARMY or phantom:
			test += " / 双方路径与朝向"
		if f.study and k in [4,32] and not phantom:
			var tabletop = model.actor({"k":k,"s":0,"w":-1},true)
			for part in tabletop.find_children("*","MeshInstance3D",true,false):
				if part.visible: board += part.mesh.surface_get_array_len(0)/3
			tabletop.free()
		source = trigger(k, style, missile, f)
		if missile >= 0: source += " · " + MISSILES[missile]
		target = "目标格 +Y 0.46" if missile >= 0 else "目标格 · 接触事件"
		joints = f.joints.keys()
		shader = "sculpt"
		require(f.rig_id == base and not joints.is_empty() and ResourceLoader.exists("res://" + path), ["绑定", key])
		if hero<0 and f.joints.has("ammo"):
			path += " + weapons.res/w%d 弦与箭"%f.ammunition(f.weapon,-1)
	elif k in D.WEAPONS:
		var w = ART.gear(k)
		group = "武器 %d" % w
		path = "assets/sculpts/" + ("rack" if k in ART.WEAPONS else "weapons") + ".res"
		producer = "tools/figures/" + ("expansion" if k in ART.WEAPONS else "roster") + ".mjs"
		size = "握柄 ×0.004"
		at = "掌心原点 · 柄沿 Y"
		var style = Motion.family(12, w)
		var beats = Motion.timing(style, w)
		var f = model.actor({"k":12,"race":maxi(d.race,0),"s":0,"look":0,"w":k})
		entity = f.get_meta("sculpt")
		source = "palm1→grip"
		if w in entity.HEAVY: source += " · palm-1 沿柄下移 %d" % entity.support
		elif w in entity.TWIN: source += " · palm-1→second"
		elif w in entity.BOW: source += " · palm-1→弦心"
		elif w == 20: source += " · palm-1→弩托"
		var missile = Motion.missile(12, style, d.r)
		sound = "equip 0.443s · "+audio(style,beats,missile>=0)
		loadout = "示例持有者 "+H.ALL[maxi(d.race,0)].name
		if k in ART.WEAPONS and w in [1,35,20]:
			path += " + weapons.res/w%d 弦与箭"%entity.ammunition(w,k)
		target = trigger(k, style, missile, entity)
		timeline = "接装 0.443s/%s %.3fs/收势 %.3fs/" % [style, beats.x, beats.y]
		timeline += "永久" if d.dur < 0 else "耗尽后碎裂"
		joints = entity.joints.keys().filter(func(label): return label in ["grip","second","ammo","string1","string-1"])
		for label in joints:
			var prop = entity.joints[label].get_child(0).mesh
			props += prop.surface_get_array_len(0)/3
			pigments(prop,surface)
		require("grip" in joints, ["武器", k])
		f.free()
		entity = null
		shader = "sculpt"
	else:
		entity = Deployment.new().miniature(self, k)
		props = entity.multimesh.instance_count
		require(props > 0, ["空实体", k])
		if entity.has_meta("parts"):
			joints = entity.get_meta("parts").keys()
		if k in D.BUILDINGS:
			at = "基座中心 · " + ("+X" if Models.Structures.firing_axis(k) else "+Z")
			path = "src/world/" + ("board_devices" if k in [10,25] else "structures") + ".gd"
			producer = path
			group = "建筑 %d" % base
			size = str(D.FIGURE_SCALE[k])
			timeline = "部署/待机/运作/受击/崩解"
			sound = "deploy · work · loss"
			test += " / 双方路径与朝向"
			if d.atk:
				var style = Motion.style_for(k,base,-1)
				var shot = Motion.missile(k,style,d.r)
				source = trigger(k,style,shot,null)
				var beats = Motion.strike_beats(k,style,-1)
				timeline += " · %s %.3fs/收势 %.3fs" % [style,beats.x,beats.y]
				target = "目标格 +Y 0.46"
				sound += " · "+troop_audio(beats,shot>=0)
			else:
				source = "建筑脉冲"
				target = "自身或规则指定格"
		elif k in [13,14]:
			group = "显式陷阱"
			path = "src/world/" + ("board_devices" if k == 13 else "structures") + ".gd"
			producer = path
			at = "格心 Z−0.16"
			size = "格距 ×0.92"
			timeline = "布设 0.224s/公开待命/触发 0.274s/移除"
			source = "jaw±1"
			sound = "落点 / 公开触发"
		elif k == D.CRYSTAL:
			timeline = "生成手牌/补能/回收"
			target = "能量槽"
			source = "手牌"
		else:
			var mode = "瞬移" if k in Spells.TELEPORT else "投射" if k in Spells.FLYING else "落点"
			timeline = "%s %.3f–%.3fs/回收" % [mode,Spells.duration(k),Spells.duration(k,d.r)]
			source = "spell_fx.transit" if k in Spells.TELEPORT else "spell_fx.summon"
			sound = "magic · cast%d"%k
			if k in Spells.FLYING:
				target = "目标格 +Y 0.62"
				source += " · 样板掌心或武器，飞行始于 23.7%"
	if entity:
		if shader == "sculpt":
			for part in entity.find_children("*", "MeshInstance3D", true, false):
				if part.visible:
					props += part.mesh.surface_get_array_len(0) / 3
					pigments(part.mesh,surface)
		entity.free()
	joints.sort()
	var check = notes.get(key, ["生成对象", "无独立组牌位"])
	var status = "样板待确认" if key in STUDIES else "沿用"
	if hero > 0 or (hero < 0 and k in RETOUCHED):
		status = "二轮局修 · 见角色精修审查"
	if key in STUDIES:
		producer = "tools/figures/atelier.mjs + roster.mjs"
		test += " / 样板实拍与动作"
	elif k in ART.TROOPS and not phantom:
		loadout += " · 基础动作 %d"%base
	var pigments_text = materials(surface) if shader=="sculpt" else "实例色与倒角"
	if not board: board = props
	records.append([key,title,kind,civ,role,story,desc,art[0],str(art[1]),path,producer,group,size,at,
		" ".join(joints),pace,timeline,source,target,shader,str(props),"三角形" if shader == "sculpt" else "实例块",
		check[0],check[1],status,"项目原画与原创几何 · 未指定开源许可，见 README",test,
		pigments_text,str(board),face,loadout,sound])


func retouched_item(r, slot, item):
	match slot:
		1: return (r in [1,2] and item > 0) or (r in [3,4,6,7] and item == 0) or r == 5
		2: return (r == 5 and item > 0) or (r == 3 and item == 0)
		3: return r == 5
		4: return (r in [3,5] and item > 0) or (r == 2 and item in [2,5])
		5: return r in [3,4,6,7]
	return false


func export_rows(file, rows):
	var verify = "--check" in OS.get_cmdline_user_args()
	var stream = FileAccess.open(file, FileAccess.READ if verify else FileAccess.WRITE)
	if not stream:
		require(false, file)
		return
	for row in rows:
		var fields = PackedStringArray(row)
		if verify:
			require(stream.get_csv_line() == fields, [file,row[0],"清单已变化"])
		else:
			stream.store_csv_line(fields)
	if verify: require(stream.get_position() == stream.get_length(), "冗余行 " + file)
	stream.close()


func _initialize():
	if "--check" in OS.get_cmdline_user_args(): check_finishes()
	for line in FileAccess.get_file_as_string("res://tools/figures/audit.txt").split("\n",false):
		var columns = line.trim_suffix("\r").split(" ", true, 2)
		require(not notes.has(columns[0]), "重复 " + columns[0])
		notes[columns[0]] = [REVIEW[columns[1]],columns[2]]
	records.append(["编号","名称","类别","故乡","身份或能力","设定","规则","实际原画","图集格0–7","模型","编辑入口","动作绑定",
		"固定尺度","原点与轴","实例挂点","移动时长","动作和常速关键点","握持或发射","接触位置或发射件","着色","数量","单位",
		"原版评估","原版观察与建议","制作进度","来源许可","验证范围","材质与着色","棋盘档数量","面部通道","装备说明","常速音效或事件"])
	outfits.append(["英雄","种族索引","部位","槽位","永久ID","名称","套装","故事","布色","饰边","资源","子网格","状态"])
	for r in H.ALL.size():
		add_record(12, r)
		var parts = Models.Sculpt.library("h%d" % r)
		for slot in W.SLOTS.size():
			for item in W.items(r,slot).values():
				var prefix = "%d%d." % [slot,item.shape]
				var matches = parts.keys().filter(func(label): return label.begins_with(prefix))
				matches.sort()
				require(not matches.is_empty(), [r, prefix])
				var progress = "兼容沿用"
				if "H%d" % r in STUDIES:
					if item.id == 0: progress = "本色样板"
					elif slot == 5: progress = "背饰样板"
				if retouched_item(r,slot,item.id):
					progress = "二轮局修"
				outfits.append([H.ALL[r].name, str(r), W.SLOTS[slot], str(slot), str(item.id), item.name,
					W.collection_name(r,item.set_id), item.story, item.cloth, item.trim,"assets/sculpts/h%d.res" % r,
					" ".join(matches),progress])
	for k in D.LIST:
		require(notes.has(str(k)), ["缺原版评估",k])
		add_record(k)
	add_record(4, -1, true)
	add_record(D.CRYSTAL)
	require(notes.size()==176 and records.size()==179 and outfits.size()==289,"清单行数")
	if errors == 0:
		export_rows(CATALOGUE,records)
		export_rows(CLOSET,outfits)
	print("CATALOG_OK ",records.size()-1," identities, ",outfits.size()-1," items, ERRORS ",errors)
	quit(1 if errors else 0)
