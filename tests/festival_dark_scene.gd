extends "res://tests/festival_equipment.gd"
## A fixed victory opens the real chest. Only the clock and battle result are staged.
func snapshot(label):
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/dark-"+label+".png")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	movie=true
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.profile.mix.Music=0
	m.profile.mute_unfocused=false
	m.quiet=false
	m.set_volume()
	h=m.hud
	await press("modes")
	await press("game4")
	await press("cup:hero:3")
	await press("cup:len:5")
	var args=OS.get_cmdline_user_args()
	seed(int(args[3]) if args.size()>3 else 3592)
	await press("cup:open")
	map_fixture(4)
	await receive(0)
	win(16)
	await hold(25)
	await press("cup:chest")
	await receive(0,false)
	if m.profile.saga.run.phase=="boon":await receive(0,false)
	var r=m.profile.saga.run
	require(r.dark and not r.dark.open,"first hidden layer")
	print("SEALED ",r.dark)
	require(m.intro.interlude and m.intro.covered(m),"ordinary chest fades into sealed chest")
	var rev=m.profile.saga.rev
	await frame(m.intro.BLACK_AT+.04,19)
	snapshot("black")
	var image=root.get_texture().get_image()
	require(image.get_pixelv(image.get_size()/2).get_luminance()<.05,"black midpoint")
	tap(h.buttons["cup:unlock"].get_center())
	require(m.profile.saga.rev==rev and not r.dark.open,"no tap through curtain")
	await hold(26)
	snapshot("sealed")
	var offers=r.dark.list.duplicate(true)
	var before=m.profile.saga.rev
	m.profile.reduced_motion="reduced" in args
	await press("cup:unlock:0" if "direct" in args else "cup:unlock")
	await hold(13)
	snapshot("charge")
	require(not h.buttons.has("cup:unlock"),"only one unlock")
	if m.profile.reduced_motion:
		require(h.buttons.has("cup:shadow:1") and not h.buttons.has("cup:fastshadow"),"reduced motion reveals instantly")
	else:
		require(not h.buttons.has("cup:fastshadow") and not h.buttons.has("cup:shadow:1"),"no skip or trade during opening")
	await hold(6)
	snapshot("crack")
	await hold(7)
	snapshot("open")
	await hold(12)
	snapshot("rise")
	require(not h.buttons.has("cup:fastshadow"),"no skip during flight")
	await hold(28)
	snapshot("offers")
	require(h.festival_view.stage.gilt.active==3,"all three treasures float")
	require(h.buttons["cup:refuse"].get_center().x==800,"decline in center")
	m.handheld=false
	m.dragging=true
	m.drag_position=Vector2(1392,669)
	await hold(8)
	snapshot("keyword")
	m.dragging=false
	m.handheld=true
	var token=m.profile.saga.rev
	require(token==before+1 and m.profile.saga.run.dark.list==offers and h.buttons.has("cup:shadow:1"),"opening preserves the three saved offers")
	await press("cup:shadow:1")
	await press("cup:shadow:1")
	await hold(22)
	snapshot("confirm")
	await press("cup:cancel")
	require(m.profile.saga.rev==token and not m.profile.saga.run.curses,"no price for inspecting")
	await press("cup:shadow_confirm:1")
	await press("cup:yes")
	await hold(46)
	r=m.profile.saga.run
	require(r.curses.size()==1 and r.contracts.size()==1 and m.profile.saga.rev==token+1,"one exchange")
	await press("cup:branch:camp")
	await hold(20)
	var items=R.F.inventory(r)
	var picked=offers[1]
	var key=picked.id if picked.id in R.F.SIGNS else picked.cost
	require(items[key].cost==picked.cost and items[key].gain and items[key].loss,"combined item")
	var index=items.keys().find(key)
	await press("cup:effects"+(":"+str(index) if index>0 else ""))
	await hold(24)
	snapshot("paired")
	await check_inline(r.curses[0])
	await press("cup:back")
	await frame()
	require(h.festival_view.page=="fire","curse inspection stays at camp")
	await press("cup:spring")
	await hold(30)
	snapshot("spring")
	if R.F.Hex.unlocked(r,r.curses[0]):
		await press("cup:clean:0")
		await press("cup:yes")
		await hold(56)
		if picked.id in R.F.SIGNS:require(not R.F.inventory(m.profile.saga.run)[key].cost,"purifying keeps treasure without cost")
		require(not m.profile.saga.run.curses and m.profile.saga.run.activity=="clean","cleansed")
	else:require(not h.buttons.has("cup:clean:0"),"abyss lock")
	print("DARK_SCENE_OK ",frames)
	m.finish()
