extends "res://tests/festival_scenes.gd"
## GPU test, real touch input, journal on disk. The first win and four drops
## are a controlled fixture; every inventory and combat action uses the HUD.
func require(ok,message):
	if ok:return
	printerr("FAIL ",message)
	quit(1)
	assert(ok,message)

func check_inline(id):
	var v=h.festival_view
	await frame()
	var before=[v.page,v.at,m.profile.saga.duplicate(true)]
	var pos=Vector2(1280,392) if v.page=="catalogue" else Vector2(282,414)
	require(not h.buttons.has("cup:inspect:"+id),"no model link "+id)
	tap(pos)
	await frame()
	require(before==[v.page,v.at,m.profile.saga] and h.buttons.has("cup:effect:0" if v.page=="catalogue" else "cup:back"),"artwork stays inline "+id)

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
	# The dummy audio device runs on wall time while this test advances in large steps.
	if AudioServer.get_driver_name()=="Dummy":m.profile.mix.Voice=0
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
	await check_inline("heat")
	await press("cup:more")
	await hold(19)
	require(not h.buttons.has("cup:bag:1"),"one catalogue")
	await press("cup:effect:21")
	await hold(19)
	await press("cup:back")
	await frame()
	require(h.festival_view.page=="archive","catalogue returns to the archive")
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
	r.potions=1
	r.curses=["toll","abyss"]
	r.signs.append_array(["redguard","convert"])
	r.contracts.append([r.stage,"暗层","痛苦转化","abyss",1,"convert"])
	for id in ["plume","glass","salve","fang","stone","anchor","banner","bell","dust","sand","rope","oil","lens","rail"]:
		if id not in r.relics:require(R.acquire(r,id),"acquire "+id)
	require(not R.acquire(r,"fang") and r.slots.is_empty() and not R.change(m.profile,"equip",0),"no equipment limit or manual loadout")
	await press("cup:effects")
	await frame()
	require(not h.buttons.has("cup:curses") and h.buttons.has("cup:item:7"),"one grid")
	var first=h.buttons["cup:effects"]
	require(first.position.y>=h.buttons["cup:deck"].end.y and not first.intersects(h.buttons["cup:effects:1"]),"independent targets under status bar")
	var entries=R.F.inventory(r)
	var index=entries.keys().find("convert")
	require("abyss" not in entries and entries.convert.cost=="abyss","one icon for both effects")
	await press("cup:item:"+str(index))
	await check_inline("convert")
	await press("cup:items_next")
	await press("cup:item:14")
	await check_inline(entries.keys()[14])
	await press("cup:effects:"+str(index))
	await frame()
	require(h.festival_view.at==index,"direct selection of paired item")
	await press("cup:effects:14")
	await frame()
	require(h.festival_view.at==14 and h.buttons.has("cup:item:14"),"direct selection across pages")
	await press("cup:back")
	await press("cup:back")
	await press("cup:fight:0")
	for j in 1200:
		await frame()
		if m.intro.active:require(not h.buttons.has("skip_intro"),"no entrance shortcut")
		elif m.story_view.panel=="duel":await press("story_next")
		elif m.opening_hand.active:
			if m.opening_hand.phase==1 and m.opening_hand.elapsed>.65:tap(m.opening_hand.ACCEPT.get_center())
		elif not m.intro.active and m.g.side==0 and m.wait<=0:break
	var g=m.g
	var belt=h.belt
	var descriptions=[]
	for entry in belt.F.SIGNS.values():descriptions.append(entry[1])
	for entry in belt.F.CURSES.values():descriptions.append(entry.get_slice(" · ",1))
	for entry in belt.F.Hex.SPECIAL.values():descriptions.append(entry.get_slice(" · ",1))
	require(h.rules.effect_text("血契、汲取 2 与折返。")=="**血契**、**汲取 2** 与**折返**。","card terms and values in treasure descriptions")
	require(h.rules.effect_text("远袭、余能 2 与回影。")=="**远袭**、**余能 2** 与**回影**。","current terms in treasure descriptions")
	require(h.rules.effect_text("治疗 2，标记 2。")=="**治疗 2**，**标记 2**。","numeric healing and marking in festival rules")
	for description in descriptions:
		var lines=h.rules.lines(h.rules.effect_text(description),312,20)
		var full=""
		for row in lines:
			for span in row:
				full+=span[0]
				var font=h.rules.emphasis if span[1] else h.rules.body
				if span[1]:require(not belt.F.DB.meaning(belt.F.DB.term_key(span[3])).is_empty(),"unknown keyword "+span[3])
				require(span[2]+font.get_string_size(span[0],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x<=312,"tooltip width: "+description)
		require(full==description and lines.size()>0,"full tooltip text: "+description)
	for j in 14:m.history.add(g,m.history.unit_label(g.heroes[0]),"移动",{"name":"1 格"})
	await press("log_toggle")
	await hold(20)
	require(m.history.expanded and m.history.panel.size.y>380 and not m.history.panel.intersects(belt.strip),"expanded log stays clear")
	require(belt.visible_in(h) and g.festival.slots.is_empty() and belt.actives==["flask"] and "fang" in belt.items,"battle belt")
	require(not belt.strip.intersects(h.goal_rect) and belt.strip.position.y>h.mode_rect.end.y,"rail clear of goal and mode")
	require("abyss" not in belt.items and belt.items.convert.cost=="abyss","one battle icon for gain and price")
	var flask=belt.cells.flask
	require(belt.overflow.has_area() and belt.cells.size()<=8 and flask.size.x>=54,"fold long inventories")
	var seal=g.festival.signs.front()
	var prior=g.festival.signs.duplicate()
	g.festival.signs.append_array(["frost","reserve","lullaby","silk","raid","mirror","join","cavalry","soul","light"])
	await hold(3)
	require(belt.overflow.size.x>0 and not belt.overflow.intersects(m.history.panel),"overflow")
	tap(belt.overflow.get_center())
	await hold(8)
	require(belt.expanded and belt.cells.toll.position.y>h.goal_rect.end.y and belt.cells.flask==flask,"expanded effects and fixed potion")
	tap(belt.overflow.get_center())
	g.festival.signs=prior
	await hold(3)
	tap(belt.overflow.get_center())
	await hold(3)
	require(belt.expanded and belt.cells.size()==belt.items.size()+1,"every item available when open")
	tap(belt.cells[seal].get_center())
	await hold(22)
	require(belt.pinned==seal and not belt.drinking,"touch treasure shows effect")
	tap(belt.cells[seal].get_center())
	m.handheld=false
	await hover(belt.cells[seal].get_center())
	require(belt.hover_id==seal and not belt.drinking,"mouse hover shows treasure")
	await hover(belt.cells.toll.get_center())
	require(belt.hover_id=="toll","curse effect")
	await hover(belt.cells.fang.get_center())
	require(belt.hover_id=="fang" and not belt.drinking,"mouse hover shows passive effect")
	await hover(Vector2(1467,477))
	require(belt.hover_id=="","pointer exit closes tooltip")
	m.handheld=true
	require("stone" in g.festival.used_treasures and "plume" in g.festival.used_treasures,"opening triggers")
	tap(belt.cells.fang.get_center())
	await hold(10)
	require(belt.pinned=="fang" and not belt.drinking and not g.act("relic",0,39),"no manual activation")
	var hp=g.heroes[0].hp
	tap(belt.cells.flask.get_center())
	await hold(6)
	require(belt.drinking and belt.preview and g.festival.potions==1,"potion keeps separate confirmation")
	tap(belt.APPLY.get_center())
	await hold(26)
	require(not belt.drinking and not g.festival.potions and g.heroes[0].hp>hp,"only potion is consumed")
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
	require([m.g.units,m.g.players,m.g.festival]==state,"restore automatic effects and counters")
	require(h.belt.flashes.is_empty(),"replay stays dark")
	var copy=m.g.preview_copy()
	copy.festival.triggers.clear()
	require(copy.V.fire(copy,seal) and h.belt.flashes.is_empty(),"simulation cannot flash")
	m.g.festival.triggers.clear()
	require(m.g.V.fire(m.g,seal) and seal in h.belt.flashes,"treasure lights on trigger")
	belt=h.belt
	belt.flashes[seal]=[m.tick]
	require(belt.radiance(seal,m.tick)==0. and belt.radiance(seal,m.tick+.25)>.99,"gradual trigger")
	var tail=belt.radiance(seal,m.tick+.7)
	belt.flash(seal)
	require(tail>0. and tail<1. and belt.radiance(seal,m.tick+.7)==tail,"retrigger preserves glow")
	require(belt.radiance(seal,m.tick+1.2)==0.,"clean fade")
	require(not m.g.V.fire(m.g,seal),"one trigger per action")
	await hold(32)
	require("plume" in m.g.festival.used_treasures and not m.g.act("relic",0,m.g.heroes[0].z),"no repeated draw on reload")
	print("FESTIVAL_EQUIPMENT_OK ",frames)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	m.finish()
