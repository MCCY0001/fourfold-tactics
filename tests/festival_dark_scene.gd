extends "res://tests/festival_equipment.gd"
## A fixed victory opens the real chest. Only the clock and battle result are staged.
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
	await hold(26)
	await press("cup:unlock")
	await hold(66)
	var token=m.profile.saga.rev
	await press("cup:shadow:1")
	await press("cup:shadow:1")
	await hold(22)
	await press("cup:cancel")
	require(m.profile.saga.rev==token and not m.profile.saga.run.curses,"no price for inspecting")
	await press("cup:shadow_confirm:1")
	await press("cup:yes")
	await hold(46)
	r=m.profile.saga.run
	require(r.curses.size()==1 and r.contracts.size()==1 and m.profile.saga.rev==token+1,"one exchange")
	await press("cup:branch:camp")
	await hold(20)
	await press("cup:curses")
	await hold(24)
	await inspect_object(r.curses[0])
	await press("cup:back")
	await frame()
	require(h.festival_view.page=="fire","curse inspection stays at camp")
	await press("cup:spring")
	await hold(30)
	if R.F.Hex.unlocked(r,r.curses[0]):
		await press("cup:clean:0")
		await press("cup:yes")
		await hold(56)
		require(not m.profile.saga.run.curses and m.profile.saga.run.activity=="clean","cleansed")
	else:require(not h.buttons.has("cup:clean:0"),"abyss lock")
	print("DARK_SCENE_OK ",frames)
	m.finish()
