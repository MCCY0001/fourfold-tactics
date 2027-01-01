extends SceneTree
## Verify the actual card in battle, independently of its inherited rig.
## Optional graphical run with -- <output-directory> also records a contact sheet.
const D = preload("res://data/cards.gd")
const Realm = preload("res://src/core/realm_event.gd")
const Marks = preload("res://src/ui/realm_marks.gd")
const SHOTS = {
	0:[5,55,58,114,148], 1:[8,28,80,82,87,112,120,161,167,168,205],
	2:[32,49,106,107,108,178], 3:[102,174,183], 4:[10], 5:[145,146], 6:[93,192], 7:[150]
}
const MISSILES = ["箭","法术","炮弹或弹石","弩矢","塔箭","猎隼","短矛","捕兽夹"]
var m
var h
var g
var checks = 0
var failures = 0
var folder = ""
var sheet
var log_file
var row = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	call_deferred("run")


func expect(ok,label):
	checks += 1
	if not ok:
		failures += 1
		if failures <= 16: printerr("FAIL ", label)


func fresh(theme = 4):
	m.start(978,theme)
	m.clear_focus()
	m._process(3.)
	m.wait = 0.
	g.obstacles = []
	m.haste = false


func advance(dt):
	m.tick += dt
	m.advance_visuals()
	m.wait = maxf(0.,m.wait-dt)
	m.update_ground(dt)


func capture(col, side):
	if folder.is_empty(): return
	h.queue_redraw()
	await RenderingServer.frame_post_draw
	var im = root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	var p = m.board_c[40]
	var start = Vector2i(p) - Vector2i(100 + side*40,172)
	sheet.blit_rect(im,Rect2i(start,Vector2i(240,217)),Vector2i(col*240,row%8*217))


func inspect_actor(k,side):
	fresh()
	var prior = failures
	g.side = side
	m.haste = side == 1
	var base = 4 if k == 88 else k
	var u = g.spawn(base,side,40)
	if k == 88:
		u.phantom = true
		u.hp = 2
	u.ap = 3
	var z = 40 + (1 if side == 0 else -1)*mini(2,maxi(1,g.C[base].r))
	var target = g.spawn(4,1-side,z)
	target.hp = 80
	m.sync()
	var body = m.bodies[u.id]
	var mesh = body.get_child(0).get_child(0)
	var rig = mesh.get_meta("sculpt") if mesh.has_meta("sculpt") else null
	expect(mesh.get_meta("card_id") == base,[k,"source"])
	if k in D.ARMY or k == 88:
		expect(rig and (rig.variant if rig.variant >= 0 else rig.rig_id) == k,[k,"identity"])
	if not folder.is_empty():
		m.zoom = 1.54
		m.pan_offset = m.point(40)-m.view_target
		m.position_view()
		h.visible = false
		body.rotation.y = 2.62
		await capture(0,side)
		body.rotation.y = 0.
		await capture(1,side)
	var mode = "work"
	var joints = rig.joints if rig else {}
	var socket = "无攻击动作"
	var sound = "非攻击建筑，检查工作循环"
	var attachment = "无独立背挂或弹药"
	if "spares" in joints: attachment = "备用短矛"
	elif "riderAmmo" in joints: attachment = "骑射箭矢"
	elif "ammo" in joints: attachment = "弓弩弹药"
	elif not rig: attachment = "固定器械"

	var actual = -1
	var expected = -1
	for id in SHOTS:
		if k in SHOTS[id]: expected = id
	if not g.C[base].atk:
		expect(g.strikes(u).is_empty() or g.C[base].r == 0,[k,"passive"])
		for i in 3:
			var power = float(i)*.5
			if k == 25: m.Devices.flow(mesh,power,power)
			else: m.Structures.cycle(mesh,power,power)
			await capture(i+2,side)
	else:
		m.command("hit",40,z)
		m.clear_focus()
		var swings = m.films.filter(func(f): return f.kind=="swing")
		var shots = m.films.filter(func(f): return f.kind=="shot")
		expect(swings.size() == 1,[k,side,"one attack"])
		if swings.is_empty(): return
		var f = swings[0]
		mode = f.style
		var release = m.cues.filter(func(task): return task.event.t=="release_audio")
		var impact = m.cues.filter(func(task): return task.event.t=="impact" and task.event.has("strike"))
		expect(release.size()==1 and impact.size()==1,[k,side,"single audio and impact"])
		if release.size()==1 and impact.size()==1:
			var cue = release[0]
			expect(cue.event.k==base and cue.event.ranged==f.ranged,[k,side,"attack cue identity"])
			expect(is_equal_approx(cue.time,m.tick+f.release*(1. if f.ranged else .58)),[k,side,"release time"])
			expect(is_equal_approx(impact[0].time,m.tick+f.contact) and impact[0].event.z==z,[k,side,"contact time"])
			sound = "卡 %d 发声 %.3fs 命中 %.3fs"%[cue.event.k,cue.time-m.tick,impact[0].time-m.tick]
		socket = "握点" if "grip" in joints else "本体近战"
		if f.ranged and not shots.is_empty():
			expect(f.muzzle.is_finite() and shots[0].start.is_equal_approx(f.muzzle),[k,side,"projectile origin"])
			socket = "发射位置 "+str(f.muzzle)
		if k==93: expect("spares" in joints,"spare spears")
		if k in [5,55,58,114]: expect("ammo" in joints and "string1" in joints,[k,"archer gear"])
		actual = -1 if shots.is_empty() else shots[0].type
		expect(actual == expected and shots.size() <= 1,[k,side,"flight",actual,expected])
		expect(f.ranged == (expected >= 0),[k,side,"range"])
		var armed = k in [93,145,150]
		if k in [93,150]: expect(rig.basis.x.z>0. and f.style=="throw",[k,"visible throwing shoulder"])
		if k in [91,109,111,130]: expect(f.style == "ram",[k,"ram"])
		if k in [93,145,146,150]:
			expect(not rig.joints.has("ammo") and not rig.joints.has("string1"),[k,"bow leftovers"])
		var bolt = mesh.get_meta("parts").bolt[1][0][0] if k==102 else -1
		var start = m.tick
		advance(f.release*.55)
		var loaded = rig.joints.grip.global_position if armed else Vector3.ZERO
		await capture(2,side)
		advance(start + f.release - .001 - m.tick)
		if armed:
			expect(rig.joints.grip.visible and loaded.distance_to(rig.joints.grip.global_position)>.05,[k,"draw back"])
			expect(rig.joints.grip.global_position.distance_to(f.muzzle)<.02,[k,"hand socket"])
		if k in [94,96,125,134,146,153,155,157,158,160,163]:
			expect(joints.palm1.position.distance_to(joints.grip.position)<.01,[k,side,"main palm"])
			for prop in ["second","tool"]:
				if joints.has(prop):
					expect(joints["palm-1"].position.distance_to(joints[prop].position)<.01,[k,side,prop])
			if k in [146,160,163]:
				var handle = Vector3(-22,0,16) if k==146 else Vector3(0,83,0)
				expect(joints["palm-1"].position.distance_to(joints.grip.transform*handle)<.01,[k,side,"support"])
			if k in [134,146]:
				var pin = Vector3(0,27,-31) if k==146 else Vector3(0,16,-32)
				var landmark = Vector3(19,229,55) if k==146 else Vector3(6,202,69)
				expect((joints.grip.transform*pin).distance_to(joints.skull.transform*landmark)<.1,[k,side,"face contact"])
			if k==158:
				expect(joints.lamp.position.distance_to(joints.palm1.position)<.01,[k,side,"lantern bail"])
			if k==96:
				expect(rig.rig_id==73 and joints.has("leg1") and joints.has("leg-1"),"two-legged courier")
		if k in [82,97,161,165,167,168]:
			var hinge = rig.dragon_socket(Vector3(0,-15,8))
			expect((joints.skull.transform*hinge).distance_to(joints.jaw.transform*hinge)<.01,[k,side,"jaw hinge"])
			expect(not joints.jaw.basis.is_equal_approx(joints.skull.basis),[k,side,"open jaw"])
			if not shots.is_empty():
				var mouth = rig.dragon_socket(Vector3(0,-34,72 if k==165 else 99))
				expect(joints.skull.to_global(mouth).distance_to(f.muzzle)<.025,[k,side,"breath socket"])
		if k == 135:
			var rope = joints.loop.get_child(0)
			expect(rope.mesh.get_blend_shape_count()==2 and rope.get_blend_shape_value(0)+rope.get_blend_shape_value(1)>.95,[k,side,"flexing loop"])
			var knot = Vector3(-69,261,56)
			expect((joints.grip.transform * knot).distance_to(joints.loop.transform * knot)<.01,[k,side,"rope knot"])
		if k == 89:
			var shaft = joints.grip.transform
			expect(joints["palm-1"].position.distance_to(shaft * Vector3(0,108,0)) < .01,[k,side,"forward grip"])
		if k in SHOTS[0]:
			var mounted = k == 148
			var load = joints.riderAmmo if mounted else joints.ammo
			var cord = joints.riderCord1 if mounted else joints.string1
			var palm = joints.riderHand1 if mounted else joints["palm-1"]
			var tail = Vector3.ZERO if mounted else Vector3(-63,0,0)
			var tip = Vector3(0,0,193) if mounted else Vector3(114,0,0)
			var knot = cord.transform * Vector3.UP
			expect(load.visible and knot.distance_to(load.transform*tail)<.01,[k,side,"nock"])
			expect(palm.position.distance_to(knot)<.01,[k,side,"release hand"])
			expect(shots[0].body.get_child(0).mesh==load.get_child(0).mesh,[k,side,"arrow mesh"])
			expect(load.to_global(tip).distance_to(f.muzzle)<.01,[k,side,"tip handoff"])
			if mounted:
				expect(joints.grip.position.x < -65.,[k,side,"horse clearance"])
			else:
				var rest = joints.grip.transform*Vector3(0,24,12)
				var axis = load.basis.x.normalized()
				expect((rest-knot).cross(axis).length()<.02,[k,side,"arrow rest"])
		if expected >= 0 and not shots.is_empty():
			expect(not shots[0].body.visible and h.visible_life(target)==80,[k,"before launch"])
		await capture(3,side)
		# Skip across the release frame on the fast side, like a slow render.
		advance(.1 if side==1 and armed else .002)
		if armed: expect(not rig.joints.grip.visible,[k,"no double prop"])
		if bolt>=0 and DisplayServer.get_name()!="headless": expect(mesh.multimesh.get_instance_transform(bolt).basis.x.length()<.001,"bolt launched")
		if k == 148: expect(not rig.joints.riderAmmo.visible,"mounted release")
		if expected >= 0 and not shots.is_empty():
			expect(shots[0].body.visible and h.visible_life(target)==80,[k,"in flight"])
			if armed:
				expect(shots[0].body.get_child(0).mesh==rig.joints.grip.get_child(0).mesh,[k,"same projectile mesh"])
			advance((f.contact-f.release)*.24)
		await capture(4,side)
		advance(m.wait + .1)
		expect(m.cues.is_empty() and m.films.is_empty(),[k,side,"recover"])
		if k==135:
			var rope = joints.loop.get_child(0)
			expect(is_zero_approx(rope.get_blend_shape_value(0)+rope.get_blend_shape_value(1)),[k,side,"rope settled"])
		if k in [155,157]:
			expect(not f.reverse and body.get_meta("left_first",false),[k,side,"alternate next hand"])
			var mirrored = f.duplicate()
			mirrored.reverse = true
			m.Motion.animate(m.model,mirrored,f.release)
			var offhand = joints.second if k==155 else joints.tool
			expect(joints["palm-1"].position.distance_to(offhand.position)<.01 and offhand.position.z>90.,[k,side,"left attack"])
			m.Motion.animate(m.model,mirrored,f.len)
			expect(joints.grip.transform.is_equal_approx(rig.rest) and offhand.transform.is_equal_approx(rig.free),[k,side,"paired recovery"])
		if armed: expect(rig.joints.grip.visible,[k,"reloaded"])
		if bolt>=0 and DisplayServer.get_name()!="headless": expect(mesh.multimesh.get_instance_transform(bolt).basis.x.length()>.1,"bolt reloaded")
	if log_file:
		log_file.store_csv_line(PackedStringArray([str(row+1),str(k),"幻魂" if k==88 else D.CARDS[k].n,"我方" if side==0 else "对方",mode,attachment,socket,MISSILES[actual] if actual>=0 else "无投射",sound,"OK" if failures==prior else "FAIL"]))
	row += 1
	if sheet and (row%8==0 or row==2*(D.ARMY.size()+D.BUILDINGS.size()+1)):
		sheet.save_png(folder+"/units-%02d.png"%ceili(row/8.))
		sheet.fill(Color("101829"))


func check_ui():
	fresh()
	expect(m.focused==-1 and m.focus_path.is_empty(),"neutral")
	for hurt in [false,true]:
		var blue = h.heart_fill(h.BLUE,hurt)
		var red = h.heart_fill(h.RED,hurt)
		expect(blue.b>blue.r+.4 and red.r>red.b+.25, "team tint")
	var points=h.Energy.octagon(Vector2.ZERO,16.)
	expect(points.size()==8,"eight crystal edges")
	for i in 8:
		expect(points[i].is_equal_approx(-points[(i+4)%8]),"centred cost surface")
		expect(is_equal_approx(points[i].distance_to(points[(i+1)%8]),points[0].distance_to(points[1])),"equal cut edges")
	var liquids = m.feedback.art.liquids
	for i in 5:
		var own = liquids[0].gradient.colors[i]
		var enemy = liquids[1].gradient.colors[i]
		expect(own.b>own.r and enemy.r>enemy.b,"life globe matches heart")
	expect(h.heart_radius(g.heroes[1],15.)==h.heart_radius(g.heroes[0],15.) and h.heart_radius(g.heroes[0],15.)>18.,"both heroes crowned")
	var u=g.spawn(4,0,40)
	m.sync()
	for spec in h.H.ALL:
		var fit = h.rules.fit(spec.desc,Vector2(253,64),19)
		expect(h.rules.lines(spec.desc,253,fit).size()*(fit+5)<=64,"skill fits "+spec.skill)
	var effects=h.UnitEffects
	expect(effects.layout(h.inspect_effects(u)).is_empty() and h.life_text(u)=="生命 7 / 7","full life in preview")
	u.shield=true
	expect(str(h.inspect_effects(u)).contains("圣盾"),"shield details")
	u.shield=false
	expect(effects.layout(h.inspect_effects(u)).is_empty(),"expired status")
	var many=[[[D.CARDS[2].n,"连攻","耐久 2/6",2]],[],[]]
	for i in 16: many[1+i%2].append(["状态","效果","时机"])
	var frame=Rect2(0,0,1600,900)
	expect(h.hover_top(0,400.)>=94. and h.hover_top(900.,400.)+400.<=558.,"edge rows keep HUD clearance")
	for zoom in [.76,1.,1.84]:
		m.zoom=zoom
		m.position_view()
		for subject in [u,g.heroes[0],g.heroes[1]]:
			var width0 = 368. if subject==g.heroes[0] or subject==g.heroes[1] else 276.+2.*h.rules.FRAME_PAD
			var panel=Rect2(-width0*.5,-284,width0,568)
			var at=m.board_c[subject.z]
			for groups in [[[],[],[]],[[],[["圣盾","挡伤","消耗"]],[]],many]:
				var columns=effects.layout(groups)
				expect(columns.size()==groups.filter(func(group):return not group.is_empty()).size(),"no empty status boxes")
				if groups==many: expect(columns.map(func(col):return col.kind)==[0,1,2],"equipment buffs debuffs")
				var width=408. if not columns else effects.WIDTH
				var notes=h.rules.note_stack(46,width,19)
				var view=h.hover_layout(subject,panel,columns,notes)
				var areas=[view.card]
				expect(view.card.position.y>=94. and view.card.end.y<559.,"clear both life globes")
				expect(view.scale<=.72 and view.card.size.x>=220. and view.card.size.y<panel.size.y,"small card")
				for idx in columns.size():
					areas.append(Rect2((view.origin+Vector2.DOWN*columns[idx].top)*view.scale,Vector2(width,columns[idx].height)*view.scale))
				areas.append(Rect2(view.notes*view.scale,Vector2(width,notes.height)*view.scale))
				for i in areas.size():
					expect(not areas[i].intersects(Rect2(752,0,96,82)) and not areas[i].intersects(Rect2(737,568,126,126)),"clear portrait globes")
					expect(frame.encloses(areas[i]) and not areas[i].has_point(at),["hover",zoom,subject.z,areas[i]])
					for j in i: expect(not areas[i].intersects(areas[j]),"all panels visible")
	expect("回合" not in str([D.KEYWORDS,D.TIMINGS.values(),D.RETURN_CARDS,D.PHANTOM_RULE]),"action terminology in notes")
	for k in D.LIST:
		expect("回合" not in D.mechanic(k),[k,"action terminology"])
		expect(D.mechanic(k).is_empty()==(k in [0,4,5,35]),[k,"exceptions only"])
		expect(D.mechanic(k).find(D.CARDS[k].story)<0,[k,"no story"])
	expect(D.mechanic(93).contains("受伤的士兵") and D.mechanic(32).contains("2 至 4"),"target limits")
	var hero = g.heroes[0]
	hero.w=2
	hero.dur=6
	hero.ap=3
	var foe=g.spawn(4,1,39)
	foe.hp=30
	m.sync()
	m.select_unit(37)
	m.command("walk",37,38)
	advance(m.wait+.1)
	expect(m.focused==38 and 39 in m.marks,"walk preserves strike")
	m.command("hit",38,39)
	advance(m.wait+.1)
	expect(m.focused==38 and 39 in m.marks,"twin strike")
	m.command("hit",38,39)
	advance(m.wait+.1)
	expect(m.focused==-1 and hero.ap==0,"spent unit released")


func check_crowns():
	fresh(0)
	expect(h.BADGE_ART.get_size().y>=h.CROWN_ART.end.y,"crown strip exported")
	var foe=g.heroes[1]
	foe.w=2
	foe.dur=1
	foe.armor=2
	g.grass=[foe.z]
	var scout = g.spawn(4,0,foe.z-2)
	scout.ap = 2
	m.sync()
	for phase in ["hidden","scouted","hidden-again"]:
		if phase!="hidden":
			var dst = foe.z-1 if phase=="scouted" else foe.z-2
			m.command("walk",scout.z,dst)
			expect(scout.z==dst,phase+" scout moves")
			advance(m.wait+.05)
		m._process(.35)
		var revealed=phase=="scouted"
		expect(m.bodies[foe.id].visible==revealed and (h.equipped(1).w>=0)==revealed,phase+" weapon and body")
		expect((h.subject_at(m.board_c[foe.z]).get("id")==foe.id)==revealed,phase+" inspect")
		if folder.is_empty(): continue
		h.queue_redraw()
		await RenderingServer.frame_post_draw
		expect(h.gear.anchors.has(foe.id)==revealed and h.gear.rects.has(foe.id)==revealed,phase+" no orphan crown or weapon")
		if revealed:
			var ally=h.gear.anchors[g.heroes[0].id]
			var enemy=h.gear.anchors[foe.id]
			expect(is_equal_approx(ally[1],enemy[1]),"same crown for symmetric heroes")
		root.get_texture().get_image().save_png(folder+"/"+phase+".png")


func check_points():
	for scene in 8:
		fresh(scene)
		m.animals=true
		var hero=g.heroes[0]
		var props=m.rim.props
		if scene==0: g.sprouts=[38]
		else: g.realm.forecast=[38]
		advance(.02)
		expect(props.tiles[38].key==1 and Marks.charge(m,38).is_empty(),[scene,"forecast"])
		g.sprouts=[]
		g.realm.forecast=[]
		if scene==0: g.grass=[38]
		else: g.realm.cells=[38]
		advance(.56)
		hero.ap=3
		m.command("walk",37,38)
		advance(.01)
		expect(Marks.charge(m,38).is_empty(),[scene,"no charge in transit"])
		advance(m.wait+.05)
		var ready=scene in [Realm.DRUM,Realm.FLAG,Realm.FIRE]
		expect(Marks.charge(m,38).is_empty()!=ready,[scene,"landed"])
		if scene==Realm.DRUM:
			expect(Marks.charge(m,38)==[7,"+1"],"drum value")
			m.command("walk",38,37)
			advance(m.wait+.01)
			expect(Marks.charge(m,38).is_empty() and g.realm.used.is_empty(),"leave without spending")
		if scene==Realm.FLAG:
			g.events.clear()
			g.hit(38,1)
			m.play_events("arrival",{},1.)
			advance(.05)
			expect(Marks.charge(m,38).is_empty() and hero.hp==g.health_cap,"flag on hit")
		g.grass=[]
		g.realm.cells=[]
		advance(.01)
		expect(props.tiles.is_empty() and props.fading.size()==1,[scene,"retire"])
		advance(.6)
		expect(props.fading.is_empty(),[scene,"free retired"])


func run():
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.layout=1
	m.quiet=true
	h=m.hud
	g=m.g
	if DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty():
		folder=OS.get_cmdline_user_args()[0]
		sheet=Image.create(1200,1736,false,Image.FORMAT_RGB8)
		log_file=FileAccess.open(folder+"/units.csv",FileAccess.WRITE)
		log_file.store_line("序号,卡号,单位,阵营,动作,背挂或弹药,握点或发射口,投射类型,攻击音效事件,检查")
	check_ui()
	await check_crowns()
	check_points()
	for k in D.ARMY+D.BUILDINGS+[88]:
		for side in 2:
			await inspect_actor(k,side)
			await process_frame
	expect(row==2*(D.ARMY.size()+D.BUILDINGS.size()+1),"all units in both seats")
	if log_file: log_file.close()
	print("READABILITY_OK ",checks," actors ",row," ERRORS ",failures)
	m.finish()
