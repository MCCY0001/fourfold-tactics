extends "res://tests/festival_play.gd"

func check(ok,message):
	if ok:return
	printerr("FAIL ",message)
	quit(1)
	assert(ok,message)

func shot(label):
	if "shots" in OS.get_cmdline_user_args():
		root.get_texture().get_image().save_png("res://build/launch-"+label+".png")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	m.handheld=true
	h=m.hud
	for mode in [0,1,2,3,4,5]:
		m.lobby()
		await press("modes")
		if mode==5:
			await press("game5")
		else:
			h.select_mode(mode)
			if mode==4:
				await press("cup:open")
				await receive(0)
				await frame(.45)
				var point=h.buttons["cup:route:1"].get_center()
				tap(point)
				await frame(.15)
				check(m.screen=="menu" and m.profile.saga.run.choice==1,"single tap selects")
				tap(point)
			else:
				await press("begin")
		check(m.screen=="battle" and m.strategy==mode and m.intro.covered(m),"departure mode "+str(mode))
		await frame(.16)
		if mode==0:shot("sparks")
		await frame(.42)
		var screen=root.get_texture().get_image()
		check(screen.get_pixelv(screen.get_size()/2).get_luminance()<.08,"fade to black "+str(mode))
		await frame(.5)
		check(m.intro.departure!=null and not m.intro.covered(m),"board fading in "+str(mode))
		if mode==0:shot("arrival")
		await frame(.3)
		check(m.intro.departure==null and m.screen=="battle","reveal board "+str(mode))
	m.lobby()
	m.profile.reduced_motion=true
	await press("modes")
	await press("begin")
	check(m.screen=="battle" and not m.intro.departure,"reduced motion")
	print("BATTLE_TRANSITION_OK all modes")
	m.finish()
