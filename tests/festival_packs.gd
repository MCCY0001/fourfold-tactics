extends "res://tests/festival_equipment.gd"
## Exercise the reward screen and both kinds of contract in a live edition.

func capture(label):
	await hold(15)
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/"+label+".png")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	var pair="pair" in OS.get_cmdline_user_args()
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	m.handheld=true
	h=m.hud
	await press("modes")
	await press("game4")
	await press("cup:hero:3")
	await press("cup:len:3" if pair else "cup:len:5")
	seed(3592)
	await press("cup:open")
	if not pair:map_fixture(75)
	await receive(0)
	win(17)
	await press("cup:chest")
	await hold(54)
	var v=h.festival_view
	var stage=v.stage
	var before=m.profile.saga.duplicate(true)
	var seq=stage.schedule(before.run)
	await capture("pack-pair" if pair else "pack-all")
	m.handheld=false
	m.dragging=true
	for index in seq.size():
		var entry=seq[index]
		m.drag_position=h.buttons["cup:pack_card:%d:%d"%[entry[0],entry[1]]].get_center()
		await frame()
		require(stage.pack_hover==index,"individual hover "+str(index))
		if index==3:await capture("pack-treasure" if pair else "pack-hover")
	m.drag_position=Vector2(1580,844)
	await frame()
	require(stage.pack_hover==-1,"hide on pointer exit")
	m.dragging=false
	m.handheld=true
	var e=InputEventScreenTouch.new()
	e.position=h.buttons["cup:pack_card:0:1"].get_center()
	e.pressed=true
	root.push_input(e,true)
	await frame()
	require(stage.pack_hover==1,"preview on touch")
	e.pressed=false
	root.push_input(e,true)
	await frame()
	require(stage.pack_hover==-1 and stage.selected==-1 and h.buttons.has("cup:deck") and not h.buttons.has("cup:dismiss"),"no modal on release")
	require(before==m.profile.saga,"preview is read only")
	require(not h.buttons.has("cup:bench"),"single deck has no reserve toggle")
	await press("cup:take:0")
	await frame()
	var run_after=m.profile.saga.run
	var gained=run_after.cards.slice(before.run.cards.size())
	require(gained.map(func(c):return c.k)==before.run.offers[0] and R.active(run_after)==run_after.cards,"single tap takes pack into deck")
	if pair:
		require(R.F.HERO[run_after.race][1] in run_after.relics,"paired treasure collected")
	else:
		if run_after.phase=="boon":await receive(0)
		await press("cup:branch:event")
		await capture("pack-contract")
		require(v.page=="event" and v.fullscreen(m.profile.saga.run) and h.buttons.has("cup:deck") and h.buttons.has("cup:leave"),"contract retains festival header")
		await press("cup:event:0")
		await capture("pack-sign")
		await press("cup:cancel")
		await press("cup:pact_kind:0")
		await capture("pack-deeper")
		require(h.buttons.has("cup:deck") and h.buttons.has("cup:pact_check"),"forbidden contract stays in festival")
		await press("cup:pact_kind:-1")
		await press("prev")
		await press("cup:event_tab")
		await press("cup:event:0")
		await press("cup:yes")
		await frame()
		require(m.profile.saga.run.event and "scar" in m.profile.saga.run.curses and v.page=="","confirm and return to map")
		await press("cup:curses")
		await capture("pack-curse")
		require(v.bag==1 and v.at==0,"opening curses focuses the first curse")
		var inventory=m.profile.saga.duplicate(true)
		await press("cup:item:0:0")
		await hold(24)
		await capture("pack-bag")
		m.handheld=false
		m.dragging=true
		m.drag_position=Vector2(282,631)
		await capture("pack-keyword")
		require(not h.buttons.has("lookup_血契"),"item glossary is read only")
		m.dragging=false
		m.handheld=true
		require(v.bag==0 and v.at==0 and m.profile.saga==inventory,"switching to treasure only changes the preview")
		await check_inline("blood")
	print("FESTIVAL_PACKS_OK ",seq.size())
	m.finish()
