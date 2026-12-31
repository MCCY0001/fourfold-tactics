extends "res://tests/hero_road_touch.gd"
const R=preload("res://src/app/festival_run.gd")

func run():
	OS.set_environment("FOURFOLD_TACTICS_TEST","1")
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.profile.volatile_mode=true
	m.quiet=true
	m.handheld=true
	h=m.hud
	await press("modes")
	await press("game4")
	await press("cup:hero:6")
	await press("cup:len:8")
	await press("cup:open")
	for i in 4: await frame()
	await frame("gift")
	await press("cup:peek:0:0")
	await press("cup:take:0")
	await frame()
	await frame("map")
	var r=m.profile.saga.run
	r.hp=14
	r.coins=20
	r.stage=2
	r.visited=[0,1]
	R.next_camp(r)
	r.branch="market"
	await frame("route")
	await press("cup:fire")
	await frame("camp")
	await press("cup:rest")
	await frame("rest")
	await press("cup:heal")
	await frame("heal_confirm")
	await press("cup:yes")
	await frame("heal")
	check(m.profile.saga.run.hp==22 and m.profile.saga.run.rest==0,"rest spent")
	await frame()
	await press("cup:armor")
	await press("cup:yes")
	await frame("armor")
	check(m.profile.saga.run.armor==5 and m.profile.saga.run.coins==18,"armor spent")
	await frame()
	await press("cup:deck")
	await frame("workshop")
	await press("cup:train:1")
	await press("cup:yes")
	await frame("train")
	await frame()
	await press("cup:back")
	await press("cup:store")
	await frame("shop")
	await press("cup:stock:0")
	await frame("price")
	await press("cup:buy:0")
	await frame("buy")
	await frame()
	await press("cup:back")
	m.profile.reduced_motion=true
	await press("cup:fire")
	await press("cup:heal")
	await press("cup:yes")
	await frame("reduced")
	check(m.profile.saga.run.hp==30,"reduced motion")
	m.free()
	print("HERO_CAMP_TOUCH errors ",fails)
	quit(int(fails>0))
