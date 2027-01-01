extends "res://tests/festival_scenes.gd"
## GPU test, real touch input, journal on disk. The first win and four drops
## are a controlled fixture; every inventory and combat action uses the HUD.
func require(ok,message):
	if ok:return
	printerr("FAIL ",message)
	quit(1)
	assert(ok,message)

func inspect_object(id):
	var before=m.profile.saga.duplicate(true)
	await press("cup:inspect:"+id)
	await hold(28)
	var show=h.festival_view.exhibit
	require(show.item==id and show.holder.get_child_count()==1 and show.holder.get_child(0).mesh.get_aabb().size.z>.08,"solid mesh")
	await press("inspect_front")
	var down=InputEventScreenTouch.new()
	down.pressed=true
	down.position=Vector2(441,378)
	root.push_input(down,true)
	for j in 22:
		var drag=InputEventScreenDrag.new()
		drag.position=down.position+Vector2(4,1)*j
		root.push_input(drag,true)
		await frame(.042)
	var up=InputEventScreenTouch.new()
	up.position=down.position+Vector2(84,21)
	root.push_input(up,true)
	require(show.angle.y>.8 and not show.dragging,"manual rotation")
	await hold(18)
	await press("inspect_close")
	require(show.item=="" and before==m.profile.saga,"inspect without collecting")

func hover(pos):
	var e=InputEventMouseMotion.new()
	e.position=pos
	e.global_position=pos
	root.push_input(e,true)
	await hold(12)

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	movie=true
	var file="res://build/items-%d.cfg"%OS.get_process_id()
	m=load("res://main.tscn").instantiate()
	m.profile.path=file
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=false
	m.profile.mix.Music=0
	m.profile.mute_unfocused=false
	m.quiet=false
	m.set_volume()
	m.handheld=true
	m.haste=true
	h=m.hud
	await press("modes")
	await press("game4")
	await press("cup:hero:2")
	await hold(19)
	await press("cup:starter:0")
	await hold(16)
	await press("cup:unpeek")
	await press("cup:archive")
	await press("cup:catalogue")
	await inspect_object("heat")
	await press("cup:more")
	await hold(19)
	await press("cup:bag:1")
	await press("cup:effect:9")
	await hold(19)
	await press("cup:back")
	seed(3502)
	await press("cup:open")
	map_fixture(4)
	await press("cup:effects")
	await hold(6)
	require(h.festival_view.page=="effects" and m.profile.saga.run.route.is_empty(),"before first route")
	await press("cup:back")
	await receive(0)
	win(19)
	await press("cup:chest")
	await receive(1)
	if m.profile.saga.run.phase=="boon":await receive(0)
	await press("cup:branch:camp")
	var r=m.profile.saga.run
	r.curses=["toll","abyss"]
	r.signs.append_array(["redguard","convert"])
	for id in ["plume","glass","salve","fang"]:require(R.acquire(r,id),"acquire "+id)
	require(not R.acquire(r,"fang") and r.slots==["plume","glass","salve"],"fourth remains in bag")
	await press("cup:worn:1")
	await frame()
	require(h.festival_view.bag==1 and h.festival_view.at==1,"open equipped relic directly")
	await press("cup:effect:3")
	await inspect_object("fang")
	await hold(26)
	await press("cup:slot:1")
	await hold(18)
	await press("cup:yes")
	await hold(28)
	r=m.profile.saga.run
	require(r.slots==["plume","fang","salve"] and "glass" in r.relics,"replacement")
	await press("cup:equip:3")
	await hold(18)
	require(m.profile.saga.run.slots==["plume","salve"],"unequip")
	await press("cup:equip:3")
	await hold(24)
	await press("cup:back")
	await press("cup:back")
	await press("cup:fight:0")
	for j in 1200:
		await frame()
		if m.intro.active:tap(m.intro.SKIP.get_center())
		elif m.story_view.panel=="duel":await press("story_next")
		elif m.opening_hand.active:
			if m.opening_hand.phase==1 and m.opening_hand.elapsed>.65:tap(m.opening_hand.ACCEPT.get_center())
		elif not m.intro.active and m.g.side==0 and m.wait<=0:break
	var g=m.g
	var belt=h.belt
	var descriptions=[]
	for pool in [belt.F.BLESSINGS,belt.F.RELICS]:
		for entry in pool.values():descriptions.append(entry[1])
	for entry in belt.F.CURSES.values():descriptions.append(entry.get_slice(" · ",1))
	for description in descriptions:
		var lines=belt.effect_lines(h,description)
		require("".join(lines)==description and lines.size()>0,"full tooltip text: "+description)
		for line in lines:
			require(h.reading.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=312,"tooltip width: "+line)
	for j in 14:m.history.add(g,m.history.unit_label(g.heroes[0]),"移动",{"name":"1 格"})
	await press("log_toggle")
	await hold(20)
	require(m.history.expanded and m.history.panel.size.y>380 and not m.history.panel.intersects(belt.strip),"expanded log stays clear")
	require(belt.visible_in(h) and g.festival.slots==["plume","salve","fang"],"battle belt")
	require(belt.strip.get_center().x==m.feedback.FOE.x and belt.strip.end.y<=108,"center below foe")
	var seal=g.festival.signs.front()
	var prior=g.festival.signs.duplicate()
	g.festival.signs.append_array(["frost","reserve","lullaby","silk","raid","mirror","join","cavalry","soul","light"])
	await hold(3)
	require(belt.overflow.size.x and not belt.overflow.intersects(m.history.panel),"overflow")
	tap(belt.overflow.get_center())
	await hold(8)
	require(belt.expanded and belt.cells.toll.position.y>110,"expanded effects")
	tap(belt.overflow.get_center())
	g.festival.signs=prior
	await hold(3)
	tap(belt.cells[seal].get_center())
	await hold(22)
	require(belt.pinned==seal and belt.slot<0,"touch blessing shows effect")
	tap(belt.cells[seal].get_center())
	m.handheld=false
	await hover(belt.cells[seal].get_center())
	require(belt.hover_id==seal and belt.slot<0,"mouse hover shows blessing")
	await hover(belt.cells.toll.get_center())
	require(belt.hover_id=="toll","curse effect")
	await hover(belt.cells.fang.get_center())
	require(belt.hover_id=="fang" and belt.slot<0,"mouse hover shows active effect without using it")
	await hover(Vector2(1467,477))
	require(belt.hover_id=="","pointer exit closes tooltip")
	m.handheld=true
	require(not g.Festival.Relics.equipped(g.festival,"glass"),"bag has no effect")
	await hold(20)
	tap(belt.box(2).get_center())
	await hold(22)
	require(not belt.INFO.intersects(m.history.panel),"detail beside log")
	require(belt.slot==2 and belt.pairs.size()>1,"choose empty cell")
	var z=belt.pairs[0][0]
	tap(m.cam.unproject_position(m.point(z)))
	await hold(18)
	require(belt.pick==belt.pairs[0] and not belt.preview.is_empty(),"preview")
	tap(belt.CANCEL.get_center())
	await hold(10)
	require(belt.slot==-1 and g.festival.uses.fang==2 and g.free_cell(z),"cancel")
	tap(belt.box(2).get_center())
	tap(m.cam.unproject_position(m.point(z)))
	await hold(18)
	require("fang" not in belt.flashes,"previews stay dark")
	tap(belt.APPLY.get_center())
	require("fang" in belt.flashes and "toll" in belt.flashes and "redguard" in belt.flashes and "abyss" not in belt.flashes,"real chain only")
	await hold(30)
	require("fang" not in belt.flashes,"pulse decays")
	require(g.festival.uses.fang==1 and g.units[z].get("spirit",false) and not g.units[z].phantom,"spirit appears")
	require(g.Festival.Relics.delay(g,"fang")==2 and not g.act("relic",2,z),"cooldown")
	tap(belt.box(2).get_center())
	await hold(30)
	require("冷却" in belt.reason,"cooldown hint")
	tap(belt.CANCEL.get_center())
	var size=g.players[0].hand.size()
	tap(belt.box(0).get_center())
	await hold(19)
	tap(belt.APPLY.get_center())
	await hold(30)
	require(g.players[0].hand.size()==size and g.festival.uses.plume==0,"swap card")
	var state=[g.units,g.players,g.festival].duplicate(true)
	m.free()
	m=load("res://main.tscn").instantiate()
	m.profile.path=file
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=false
	m.profile.read_data(m)
	m.strategy=m.Campaign.FESTIVAL
	m.profile.reduced_motion=true
	m.quiet=true
	h=m.hud
	m.begin_run()
	require([m.g.units,m.g.players,m.g.festival]==state,"restore equipped items and charges")
	require(h.belt.flashes.is_empty(),"replay stays dark")
	var copy=m.g.preview_copy()
	copy.festival.triggers.clear()
	require(copy.V.fire(copy,seal) and h.belt.flashes.is_empty(),"simulation cannot flash")
	m.g.festival.triggers.clear()
	require(m.g.V.fire(m.g,seal) and seal in h.belt.flashes,"blessing lights on trigger")
	require(not m.g.V.fire(m.g,seal),"one trigger per action")
	await hold(32)
	require(m.g.festival.uses.plume==0 and not m.g.act("relic",0,m.g.heroes[0].z),"no repeated draw on reload")
	print("FESTIVAL_EQUIPMENT_OK ",frames)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	m.finish()
