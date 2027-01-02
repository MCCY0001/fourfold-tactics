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
	await finish_fade()
	await hold(10)
	require(not h.buttons.has("cup:skip") and not h.buttons.has("cup:take:0"),"no skip or claim during reveal")
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/pack-opening.png")
	await hold(24)
	require(not h.buttons.has("cup:skip"),"no skip during flight")
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/pack-flight.png")
	await hold(30)
	var v=h.festival_view
	var stage=v.stage
	var before=m.profile.saga.duplicate(true)
	var seq=stage.schedule(before.run)
	await capture("pack-pair" if pair else "pack-all")
	require(h.buttons["cup:progress"].get_center().x==800,"progress panel centered")
	await press("cup:progress")
	await capture("pack-map")
	require(stage.peeking and stage.showing_map and not h.buttons.has("cup:take:0") and not h.buttons.has("cup:chest"),"read-only route")
	await press("prev")
	await press("cup:settings")
	await capture("pack-settings")
	require(h.section=="settings" and h.buttons.has("abandon_festival") and h.buttons.has("festival_home"),"shared settings")
	await press("prev")
	await frame()
	require(h.buttons.has("cup:take:0") and before==m.profile.saga,"map and settings return to same offers")
	m.handheld=false
	m.dragging=true
	for index in seq.size():
		var entry=seq[index]
		m.drag_position=h.buttons["cup:pack_card:%d:%d"%[entry[0],entry[1]]].get_center()
		await frame()
		require(stage.pack_hover==index,"individual hover "+str(index))
		if index==3:
			await capture("pack-treasure" if pair else "pack-hover")
			if not pair:
				var card=stage.loot_scene.objects[index]
				var rest=m.drag_position
				for corner in [-1,1]:
					m.drag_position=rest+Vector2(81,104)*corner
					await capture("pack-left" if corner<0 else "pack-right")
					require(stage.pack_hover==index and card.rotation.x*corner<-.08 and card.rotation.y*corner<-.12,"nearest corner tilts forward")
				m.profile.reduced_motion=true
				await frame()
				require(stage.loot_scene.anim[index]==Vector3.ZERO,"no tilt with reduced motion")
				m.profile.reduced_motion=false
	m.drag_position=Vector2(1580,844)
	await hold(22)
	require(stage.pack_hover==-1,"hide on pointer exit")
	require(stage.loot_scene.anim.all(func(p):return p.z<.05),"hover settles after exit")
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
		require(before.run.paired[0] in R.F.treasures(run_after),"paired treasure collected")
	else:
		if run_after.phase=="boon":
			require(stage.schedule(run_after)[0][4]<stage.Chest.RELEASE,"boon launches from the open chest")
			await hold(24)
			await capture("pack-boon")
			await receive(0)
		await press("cup:branch:event")
		await capture("pack-contract")
		require(v.page=="event" and v.fullscreen(m.profile.saga.run) and h.buttons.has("cup:deck") and h.buttons.has("cup:settings"),"contract retains festival header")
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
		var idx=R.F.inventory(m.profile.saga.run).keys().find("oath")
		await press("cup:effects:"+str(idx))
		await capture("pack-curse")
		require(v.at==idx and not h.buttons.has("cup:curses"),"oath shows as one treasure")
		var inventory=m.profile.saga.duplicate(true)
		await press("cup:item:0")
		await hold(24)
		await capture("pack-bag")
		m.handheld=false
		m.dragging=true
		m.drag_position=Vector2(188,674)
		await capture("pack-keyword")
		require(not h.buttons.has("lookup_汲取"),"item glossary is read only")
		m.dragging=false
		m.handheld=true
		require(v.at==0 and m.profile.saga==inventory,"switching to treasure only changes the preview")
		await check_inline("blood")
		await press("cup:back")
		await frame()
		var run=m.profile.saga.run
		m.handheld=false
		m.dragging=true
		m.drag_position=h.buttons["cup:effects"].get_center()
		await capture("pack-strip-hover")
		require(v.page=="" and m.profile.saga==inventory,"hover leaves map and inventory intact")
		m.dragging=false
		m.handheld=true
		run.signs=R.F.UNIVERSAL+R.F.CONTRACT
		await capture("pack-strip-full")
		require(h.buttons.has("cup:effects:14") and not h.buttons.has("cup:effects:15"),"rail overflow")
		await press("cup:effects:14")
		await frame()
		require(v.at==14 and h.buttons.has("cup:item:14"),"overflow opens first hidden treasure")
	print("FESTIVAL_PACKS_OK ",seq.size())
	m.finish()
