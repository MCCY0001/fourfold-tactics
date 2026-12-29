extends Node3D
## Read-only turntable. Run the Windows binary with -- --figures.
const Models = preload("res://src/world/models.gd")
const Cards = preload("res://data/cards.gd")
const Heroes = preload("res://data/heroes.gd")
const Wardrobe = preload("res://data/wardrobe.gd")
const Motion = preload("res://src/world/weapon_motion.gd")
const Gait = preload("res://src/world/locomotion.gd")
const Devices = preload("res://src/world/board_devices.gd")
const HUD = preload("res://src/ui/hud.gd")
const GOLD = Color("ffd27d")
const PALE = Color("f7f1e7")
const MUTED = Color("95b2c6")
const MODE = ["待机", "行走", "攻击", "受伤", "眨眼", "后撤", "部署", "施法", "接装", "登场", "格挡"]
const DURATION = [12., 1.85, 2.4, 1.38, 1.4, 2.65, 1.85, 1.85, 1.9, 1.1, 1.38]
const HEAD_HEIGHT = [238, 214, 228, 228, 222, 233, 239, 229]
const TRAIL = Rect2(456, 803, 774, 24)
var artist = Models.new()
var camera = Camera3D.new()
var panel = Control.new()
var fade = GradientTexture2D.new()
var font = preload("res://assets/font.ttf")
var buttons = {}
var body
var model
var figure
var stage = Node3D.new()
var film
var actor = 0
var gear = -1 if OS.get_cmdline_user_args().has("--bare") else 33
var suit = 0
var mixing = false
var mode = 0
var play = true
var close_up = false
var held = false
var scrub = false
var at = 0.
var idle_loops = 0
var displacement = Vector3.ZERO
var yaw = 0.
var pitch = .13
var zoom = 1.
var speed = 1.
var cursor = Vector2(-2, -2)
var study = OS.get_cmdline_user_args().has("--study")
var subjects = [0,2,1,5,8+Cards.ARMY.find(4),8+Cards.ARMY.find(32)]
var bearing = 0.


func _ready():
	get_tree().auto_accept_quit = true
	get_window().title = "方境战纪  /  角色与动作"
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var bg = CanvasLayer.new()
	bg.layer = -1
	add_child(bg)
	var rect = ColorRect.new()
	rect.size = Vector2(1600, 900)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader = Shader.new()
	shader.code = """shader_type canvas_item;
	void fragment() {
		vec2 p=(UV-vec2(.503,.46))*vec2(1.78,1.);
		float l=1.-smoothstep(.04,.85,length(p));
		vec3 c=mix(vec3(.034,.061,.108),vec3(.165,.264,.36),l);
		vec2 q=(p-vec2(0.,.275))*vec2(1.,5.);
		float d=length(q);
		c+=vec3(.45,.58,.61)*(.34*(1.-smoothstep(.0001,.002,abs(d-.31)))+.18*(1.-smoothstep(.0001,.0015,abs(d-.32))));
		c*=1.-.74*(1.-smoothstep(.04,.27,d));
		COLOR=vec4(c,1.);
	}"""
	rect.material = ShaderMaterial.new()
	rect.material.shader = shader
	bg.add_child(rect)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sky = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_CANVAS
	sky.environment.background_canvas_max_layer = -1
	add_child(sky)
	add_child(camera)
	add_child(stage)
	var overlay = CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(panel)
	panel.size = Vector2(1600, 900)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("09132300"), Color("091323f0")])
	fade.fill_from = Vector2(.5, 0.)
	fade.fill_to = Vector2(.5, .72)
	panel.draw.connect(paint)
	rebuild()
	if OS.get_cmdline_user_args().has("--capture"):
		await get_tree().create_timer(.5).timeout
		await RenderingServer.frame_post_draw
		print("REVIEW ", get_viewport().get_texture().get_image().save_png(OS.get_environment("FOURFOLD_TACTICS_SHOT")))
		get_tree().quit()


func rebuild(board_model = false):
	if body != null:
		body.free()
	body = Node3D.new()
	stage.add_child(body)
	var pivot = Node3D.new()
	body.add_child(pivot)
	body.add_child(Node3D.new())
	var k = 12 if actor < 8 else (Cards.ARMY + [88])[actor - 8]
	var u = {"k": 4 if k == 88 else k, "phantom": k == 88, "s": 0, "race": actor % 8, "look": suit, "w": gear}
	model = artist.actor(u,board_model)
	pivot.add_child(model)
	figure = model.get_meta("sculpt")
	k = Models.ExpansionArt.body(u.k)
	var arm = Models.ExpansionArt.gear(gear) if actor < 8 else Motion.ARMAMENT.get(k, -1)
	if u.phantom: arm = -1
	var style = Motion.style_for(u.k, k, arm)
	var beats = Motion.timing(style, arm if u.k not in Motion.STYLES else -1)
	film = {"body": body, "k": k, "style": style, "weapon": arm, "travel": .21, "dir": Vector3.RIGHT,
		"release": beats.x, "len": beats.x + beats.y, "aim": .51, "landing": .36}
	if style == "siege":
		film.release = .31
		film.landing = .62
		film.len = film.landing + .126
	# Camera orbit lives on the stage. Aim in stage space so rotating the
	# turntable and then switching modes never changes a character's move.
	bearing = Motion.order_angle(body, stage.global_basis.x)
	if mode == 8 and gear<0: mode = 0
	if mode in [1, 5]:
		Gait.prepare(film, [Vector3.RIGHT * (-1.18 if mode == 5 else 1.18)])
	at = 0.
	idle_loops = 0
	displacement = Vector3.ZERO
	sample()


func sample():
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	body.get_child(0).rotation.y = 0.
	match mode:
		0:
			figure.idle((idle_loops + at) * 3. * 12., true)
			if figure.rig_id in [7, 61, 82]:
				Gait.wings(artist, model, at * TAU, .39)
		1, 5:
			film.initial_roll = Vector2.ZERO
			model.set_meta("walking", true)
			Gait.sample(artist, film, at)
			displacement = stage.basis * body.position
			body.position.x = 0.
		2:
			if film.style == "siege":
				Devices.fire(model, film, at * film.len)
			else:
				Motion.animate(artist, film, at * film.len)
		3, 10:
			if figure.rig_id==32:
				for joint in ["arm","stone"]:
					artist.turn(model,joint,Vector3.BACK,.094*sin(PI*at))
			else:
				figure.hurt(at, 1., mode==10)
			body.rotation.z = (.07 if mode==10 or figure.rig_id==32 else .24) * sin(at * PI)
		4:
			figure.emote(figure.lid((at - .32) * .53))
		6, 7:
			Motion.signal_order(body,bearing,mode==7,false,at,actor if mode==7 else -1)
		8:
			figure.catch_weapon(at)
		9:
			var drop = maxf(0.,1.-pow(at/.68,2.))
			body.get_child(0).position.y = drop*.52
			body.get_child(0).rotation.z = -.12*drop
			body.rotation.y = .21*sin(PI*at)
			figure.Character.land(figure,at)
	panel.queue_redraw()


func _process(delta):
	if play and not scrub:
		at += speed * delta / DURATION[mode]
		if mode == 0:
			idle_loops += floori(at)
		at = fposmod(at, 1.)
		sample()
		var duration = DURATION[mode]
		figure.cloth.update(figure, delta * speed * (film.len / duration if mode in [1, 2, 5] else 1.), true, displacement)
	if close_up:
		stage.rotation.y = yaw - 1.26 - model.rotation.y - body.get_child(0).rotation.y
		camera.size = (1.23 if actor in [3, 5, 6] else 1.08) / zoom
		camera.rotation.x = .068 - pitch
		var face_center = figure.joints.skull.to_global(Vector3(0, HEAD_HEIGHT[actor], 18))
		camera.position = face_center - Vector3.UP * .055 + camera.basis.z * 5.
		return
	stage.rotation.y = yaw - (.28 if mode == 0 else .49)
	camera.size = (3.95 if mode == 8 else 2.52 if mode == 2 else 2.26) / zoom
	camera.rotation.x = -pitch
	camera.position = Vector3(.19 if mode == 2 else 0., 1.12 if mode==8 else .54, 0) + camera.basis.z * 5.


func label(text, x, y, size = 21, color = PALE, width = -1):
	var alignment = HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	panel.draw_string_outline(font, Vector2(x, y), str(text), alignment, width, size, 1, color)
	panel.draw_string(font, Vector2(x, y), str(text), alignment, width, size, color)


func button(id, text, x, y, w, active = false):
	var box = Rect2(x, y, w, 48)
	buttons[id] = box
	var hover = box.has_point(cursor)
	var blue = Color("293f56") if hover else Color("172b40")
	panel.draw_rect(box, GOLD if active else blue)
	panel.draw_rect(box, GOLD if active or hover else Color("38536c"), false, 1.)
	label(text, x, y + 32, 21, Color("121e32") if active else PALE, w)


func clothes():
	button("mix", "整套换装" if mixing else "单件混搭", 1415, 177, 126, mixing)
	var look = Wardrobe.expand(suit,actor)
	if mixing:
		for slot in Wardrobe.SLOTS.size():
			var x = 1288 + (slot % 2) * 132
			var y = 396 + (slot / 2) * 59
			var item = Wardrobe.items(actor,slot)[look[slot]]
			button("slot%d"%slot,"",x,y,121)
			label(Wardrobe.SLOTS[slot]+"   "+str(item.id),x,y+18,14,GOLD,121)
			label(item.name,x,y+40,18,PALE,121)
	else:
		label("套装", 1288, 436, 19, MUTED)
		for i in 4:
			var selected = look.count(i) == Wardrobe.SLOTS.size()
			button("suit%d" % i, Wardrobe.collection_name(actor, i), 1288 + (i % 2) * 132, 458 + (i / 2) * 59, 121, selected)


# The fitting room has no profile. Copy permanent IDs, never the owned items
# or the displayed shape indices. Hold the same frame for A/B inspection.
func fit(id):
	var moment = at
	var loops = idle_loops
	if id.begins_with("slot"):
		var slot = int(id.substr(4))
		var options = Wardrobe.items(actor,slot).keys()
		suit = Wardrobe.expand(suit,actor)
		suit[slot] = options[(options.find(suit[slot])+1)%options.size()]
	else:
		suit = int(id.substr(4))
	rebuild()
	at = moment
	idle_loops = loops
	sample()


func reviewed_card():
	return figure.variant if figure.variant >= 0 else figure.rig_id


func modes():
	if actor<8:
		var ids = range(8)
		if study:
			if gear >= 0: ids.append(8)
			ids.append(10)
		return ids
	if study and figure.rig_id==4: return [0,9,1,2,10,3,5]
	if study and figure.rig_id==32: return [0,9,1,2,3,5]
	return [0,1,2]


func reference():
	var hero = actor<8
	var k = reviewed_card()
	var id = actor if hero else Cards.TALE_ART.find(k)
	var tale = id >= 0
	if id<0: id = Cards.FOLIO.find(k)
	var tex = HUD.HERO_ART if hero else (HUD.TALE_SHEETS if tale else HUD.FOLIOS)[id/8]
	var cell = tex.get_size()/Vector2(4,2)
	var region = Rect2(Vector2(id%4,(id%8)/4)*cell,cell).grow(-5)
	var box = Rect2(56,399,218,290)
	panel.draw_texture_rect_region(tex,box,region)
	panel.draw_rect(box,Color("927751"),false,1.)
	label("原 画",56,384,17,MUTED,218)
	for i in subjects.size():
		var key = subjects[i]
		var name0 = Heroes.ALL[key].name if key<8 else Cards.CARDS[Cards.ARMY[key-8]].n
		button("select%d" % key,name0,56+(i%2)*115,182+(i/2)*58,104,actor==key)
	for i in 3:
		button("view%d" % i,["正","侧","背"][i],1288+86*i,116,79)


func beats():
	var marks = []
	match mode:
		1,5:
			if film.has("wind_time"): marks = [[film.wind_time/film.len,"起步"],[film.arrival/film.len,"落脚"]]
		2:
			var flight = film.style in ["bow","siege","crossbow"]
			marks = [[film.release/film.len,"释放" if flight else "接触"]]
		7: marks = [[.42,"出手"]]
		8: marks = [[figure.CATCH,"接住"]]
		9: marks = [[.68,"落地"]]
	for beat in marks:
		var x = TRAIL.position.x + beat[0]*TRAIL.size.x
		panel.draw_line(Vector2(x,802),Vector2(x,828),GOLD,1.6)
		label(beat[1],x-45,790,17,GOLD,90)


func paint():
	buttons.clear()
	if close_up or zoom > 1.08:
		panel.draw_texture_rect(fade, Rect2(0, 622, 1600, 278), false)
	var hero = actor < 8
	var k = reviewed_card()
	var title = Heroes.ALL[actor].name if hero else ("幻魂" if k == 88 else Cards.CARDS[k].n)
	var subtitle = Heroes.ALL[actor].race + "   /   " + Heroes.ALL[actor].role if hero else ""
	label("方 境 战 纪", 56, 61, 26, GOLD)
	label("角色与动作", 56, 100, 20, MUTED)
	var index = [subjects.find(actor)+1,subjects.size()] if study else [actor+1,9+Cards.ARMY.size()]
	label("%02d   /   %02d" % index, 1348, 62, 21, MUTED, 190)
	label(title, 500, 74, 43, PALE, 600)
	label(Heroes.ALL[actor].skill if study and mode==7 else subtitle, 500, 115, 21, GOLD, 600)
	button("prev", "‹", 520, 37, 56)
	button("next", "›", 1024, 37, 56)
	button("study","查看全部角色" if study else "六个样板与原画",56,116,218,study)
	if study:
		reference()
	else:
		label("英雄", 56, 200, 21, GOLD)
		for i in 8:
			button("select%d" % i, Heroes.ALL[i].name, 56 + (i % 2) * 122, 221 + (i / 2) * 59, 112, actor == i)
		label("士兵", 56, 507, 21, GOLD)
		for i in ceili((Cards.ARMY.size()+1)/5.):
			button("group%d" % i, "%02d – %02d" % [5*i+1, mini(5*i+5,Cards.ARMY.size()+1)], 30 + (i % 3)*96, 520 + (i / 3)*55, 91, actor >= 8 + i*5 and actor < 13 + i*5)
	label("模型检查", 1288, 200, 21, GOLD)
	if hero:
		label("主手武器", 1288, 251, 19, MUTED)
		button("gear-", "‹", 1288, 271, 45)
		label(Cards.CARDS[gear].n if gear >= 0 else "空手", 1336, 304, 23, PALE, 157)
		button("gear+", "›", 1496, 271, 45)
		button("original", "职业武器", 1288, 334, 125, gear == actor + 33)
		button("bare", "空手", 1423, 334, 118, gear == -1)
		clothes()
	elif not study:
		var start = (actor - 8) / 5 * 5
		for i in 5:
			var id = start + i
			if id > Cards.ARMY.size(): break
			button("select%d" % (id + 8), Cards.CARDS[Cards.ARMY[id]].n if id < Cards.ARMY.size() else "幻魂", 1288, 226 + i * 59, 251, actor == id + 8)
	if hero:
		button("close", "返回全身" if close_up else "面部特写", 1288, 579, 251, close_up)
	button("reset", "复位视角", 1288, 639, 251)
	var actions = modes()
	var spacing = 96 if study else 111 if hero else 148
	for i in actions.size():
		var key = actions[i]
		button("mode%d" % key, MODE[key], 806 - actions.size() * spacing / 2 + i * spacing, 701, spacing - 10, key == mode)
	button("play", "暂停" if play else "播放", 287, 791, 133, not play)
	panel.draw_rect(Rect2(TRAIL.position + Vector2(0,10), Vector2(TRAIL.size.x,4)), Color("41536b"))
	panel.draw_rect(Rect2(TRAIL.position + Vector2(0,10), Vector2(TRAIL.size.x * at,4)), GOLD)
	if study: beats()
	panel.draw_circle(TRAIL.position + Vector2(TRAIL.size.x * at,12), 9, GOLD)
	button("slow", "慢放", 1278, 791, 132, speed < 1.)
	label("拖动旋转    ·    滚轮缩放    ·    左右键换角色    ·    空格暂停    ·    逗号与句号逐帧查看", 240, 875, 18, MUTED, 1120)


func choose(id):
	if id == "study":
		study = not study
		if study and actor not in subjects:
			actor = 0
			gear = 33
			suit = 0
		mode = 0
		rebuild()
	elif id.begins_with("view"):
		close_up = false
		zoom = 1.23
		pitch = .085
		yaw = (.28 if mode == 0 else .49) - PI*.5 - model.rotation.y - body.get_child(0).rotation.y - body.rotation.y + int(id.substr(4))*PI*.5
	elif id == "reset":
		yaw = 0.
		pitch = .13
		zoom = 1.
	elif id == "close" and actor < 8:
		close_up = not close_up
		zoom = 1.
	elif id == "play":
		play = not play
	elif id == "slow":
		speed = .32 if speed == 1. else 1.
	elif id == "mix" and actor < 8:
		mixing = not mixing
	elif actor < 8 and (id.begins_with("slot") or id.begins_with("suit")):
		fit(id)
	else:
		if id == "prev" or id == "next" or id.begins_with("select") or id.begins_with("group"):
			var keep_bare = actor < 8 and gear < 0
			if id.begins_with("select"):
				actor = int(id.substr(6))
			elif id.begins_with("group"):
				actor = 8 + int(id.substr(5)) * 5
			elif study:
				actor = subjects[posmod(subjects.find(actor)+(1 if id=="next" else -1),subjects.size())]
			else:
				actor = posmod(actor + (1 if id == "next" else -1), 9+Cards.ARMY.size())
			if actor >= 8:
				close_up = false
				if mode > 2:
					mode = 0
			elif mode == 9:
				mode = 0
			gear = 33 + actor if actor < 8 and not keep_bare else -1
			suit = 0
		elif id.begins_with("mode"):
			mode = int(id.substr(4))
			play = true
		elif id == "original":
			gear = 33 + actor
		elif id == "bare":
			gear = -1
		elif id.begins_with("gear"):
			var weapons = [-1] + Cards.WEAPONS
			gear = weapons[posmod(weapons.find(gear) + (1 if id == "gear+" else -1), weapons.size())]
		rebuild()
	panel.queue_redraw()


func _input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT: choose("prev")
			KEY_RIGHT: choose("next")
			KEY_SPACE: choose("play")
			KEY_COMMA, KEY_PERIOD:
				play = false
				at = clampf(at+(-1. if e.keycode==KEY_COMMA else 1.)/(30.*DURATION[mode]),0.,1.)
				sample()
			KEY_ESCAPE: get_tree().quit()
	if e is InputEventMouseMotion:
		cursor = e.position
		if held:
			yaw += e.relative.x * .009
			pitch = clampf(pitch + e.relative.y * .006, -.54, 1.24)
		panel.queue_redraw()
	if e is InputEventMouseButton:
		cursor = e.position
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else .894), .7, 3.)
		if e.button_index == MOUSE_BUTTON_LEFT:
			held = false
			scrub = false
			if e.pressed:
				for id in buttons:
					if buttons[id].has_point(e.position):
						choose(id)
						return
				scrub = TRAIL.grow(10.).has_point(cursor)
				held = not scrub
				if scrub:
					play = false
	if scrub:
		at = clampf((cursor.x - TRAIL.position.x) / TRAIL.size.x, .0, 1.)
		sample()

