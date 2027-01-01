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
	r.stage=1
	r.visited=[0]
	r.atlas=R.S.Map.generate({"seed":46,"length":8},R.S.PLAN)
	r.atlas.path.append(0)
	R.next_camp(r)
	check(R.change(m.profile,"branch","camp"),"enter connected camp")
	await frame("route")
	await frame("camp")
	check(not h.buttons.has("cup:rest"),"no rest menu")
	await press("cup:heal")
	await frame("heal_confirm")
	await press("cup:yes")
	await frame("heal")
	check(m.profile.saga.run.hp==22 and m.profile.saga.run.activity=="heal","rest spent")
	await frame()
	check(not h.buttons.has("cup:enchant") and not h.buttons.has("cup:plan"),"only one main choice")
	await press("cup:deck")
	await frame("workshop")
	await press("cup:back")
	await press("cup:back")
	m._process(m.intro.FADE_END)
	await frame()
	check(not h.buttons.has("cup:fire") and not h.buttons.has("cup:cart"),"no shortcuts")
	r=m.profile.saga.run
	r.stage=2
	r.visited.append(r.route[0].realm)
	r.atlas.path.append(0)
	R.next_camp(r)
	await press("cup:branch:market")
	await frame()
	m._process(m.intro.FADE_END)
	await frame("shop")
	await press("cup:stock:0")
	await frame("price")
	await press("cup:buy:0")
	await frame("buy")
	await press("cup:shelf")
	await press("cup:stock:3")
	await press("cup:recast")
	await press("cup:recycle")
	await press("cup:yes")
	await frame()
	check(m.profile.saga.run.cart[3]==null,"one recast")
	await press("cup:back")
	m._process(m.intro.FADE_END)
	m.profile.reduced_motion=true
	r=m.profile.saga.run
	r.stage=3
	r.visited.append(r.route[0].realm)
	r.atlas.path.append(0)
	R.next_camp(r)
	r.grant=""
	await press("cup:branch:camp")
	await frame("reduced")
	await press("cup:plan")
	await frame("plan")
	var down=InputEventScreenTouch.new()
	down.pressed=true
	down.position=h.buttons["cup:card:2"].get_center()
	root.push_input(down,true)
	var drag=InputEventScreenDrag.new()
	drag.position=Vector2(1300,465)
	root.push_input(drag,true)
	await frame("drag")
	var up=InputEventScreenTouch.new()
	up.position=drag.position
	root.push_input(up,true)
	await press("cup:prepare")
	await press("cup:yes")
	await frame("armor")
	check(m.profile.saga.run.prepared==r.cards[2].id and m.profile.saga.run.armor==5,"drag to prepare")
	m.free()
	print("HERO_CAMP_TOUCH errors ",fails)
	quit(int(fails>0))
