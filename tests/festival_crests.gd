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
	await press("modes")
	await press("game4")
	await press("cup:hero:5")
	await press("cup:open")
	var stage=h.festival_view.stage
	for j in 148:await frame(1./30.)
	assert(stage.gilt.active==3)
	await press("cup:peek:0:0")
	for j in 132:await frame(1./30.)
	assert(stage.gilt.active==1)
	await press("cup:dismiss")
	for j in 64:await frame(1./30.)
	await press("cup:peek:1:0")
	await press("cup:take:1")
	for j in 25:await frame(1./30.)
	assert(stage.gilt.active==0 and m.profile.saga.run.phase=="road")
	print("FESTIVAL_CRESTS_OK ",frames)
	m.finish()
