extends "res://tests/festival_play.gd"
## Capture actual rendered blessing surfaces under the same clock as the menu.
func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	movie=true
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.profile.mix.Music=0
	m.profile.mute_unfocused=false
	m.set_volume()
	h=m.hud
	await press("book")
	await press("tab_book_5")
	var groups=h.library.treasure_groups
	var seen={}
	for group in groups.slice(1):
		for id in group:
			assert(not seen.has(id) and id in h.festival_view.stage.Gilt.IDS)
			seen[id]=true
	assert(seen.keys()==groups[0] and seen.size()==76)
	# Exercise every detail through the real reused sprite, including switches
	# between two items of the same grade and reduced-motion rendering.
	var shelf=h.festival_view.stage
	var reduce=m.profile.reduced_motion
	var counts=[0,0,0,0,0]
	for i in groups[0].size():
		var item=groups[0][i]
		var rank=shelf.rank(item)
		counts[rank]+=1
		h.library.detail=i
		m.profile.reduced_motion=i%2==0
		await frame(.03)
		var expected=Color(h.D.TINT[rank])
		assert(shelf.gilt.active==1)
		var shader=shelf.gilt.sprites[0].material
		assert(shader.get_shader_parameter("grade")==float(rank))
		assert(shader.get_shader_parameter("motion")==float(not m.profile.reduced_motion and m.profile.flash>0))
		assert(shader.get_shader_parameter("light_color").is_equal_approx(expected),"treasure glow must match the displayed rarity")
		if "shots" in OS.get_cmdline_user_args() and item in ["still","pyre","scroll","torch","banner"]:
			root.get_texture().get_image().save_png("res://build/treasure-"+item+".png")
	print("TREASURE_COLORS ",counts)
	m.profile.reduced_motion=reduce
	h.library.detail=-1
	await frame(.6)
	h.library.atlas.scroll(h,630)
	await frame()
	assert(h.buttons.has("treasure_pick_21") and not h.buttons.has("treasure_pick_0"))
	await press("treasure_group_6")
	await press("treasure_pick_4")
	assert(groups[h.library.treasure_filter][h.library.treasure_index]=="coal")
	await press("book_origin")
	await press("modes")
	await press("game4")
	await press("cup:hero:5")
	await press("cup:open")
	var stage=h.festival_view.stage
	for j in 148:await frame(1./30.)
	assert(stage.gilt.active==3)
	await press("cup:peek:0:0")
	for j in 132:await frame(1./30.)
	assert(stage.gilt.active==3 and stage.selected==0 and not h.buttons.has("cup:details:0"))
	assert(m.profile.saga.run.phase=="gift")
	for j in 64:await frame(1./30.)
	await press("cup:peek:1:0")
	var revision=m.profile.saga.rev
	var item=m.profile.saga.run.offers[1]
	await frame(.1,3)
	assert(stage.selected==1 and m.profile.saga.rev==revision)
	var pos=h.buttons["cup:peek:1:0"].get_center()
	tap(pos)
	tap(pos)
	# The shuffled opening offer may be a blessing or a relic.
	var run_state=m.profile.saga.run
	assert(m.profile.saga.rev==revision+1)
	if item in m.journey.Run.F.RELICS:
		assert(run_state.relics==[item] and run_state.signs.is_empty())
	else:
		assert(item in m.journey.Run.F.BLESSINGS)
		assert(run_state.signs==[item] and run_state.relics.is_empty())
	print("FESTIVAL_GIFT ",item," ",run_state.signs," ",run_state.relics)
	for j in 25:await frame(1./30.)
	assert(stage.gilt.active==0 and m.profile.saga.run.phase=="road")
	print("FESTIVAL_CRESTS_OK ",frames)
	m.finish()
