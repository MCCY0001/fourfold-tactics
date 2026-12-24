extends SceneTree

var game
var count = 0
var failures = 0


func _initialize():
	OS.set_environment("FJ_TEST", "1")
	call_deferred("run")


func expect(ok, label):
	count += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1


func finger(p, pressed, index = 0, aborted = false):
	var event = InputEventScreenTouch.new()
	event.index = index
	event.position = p
	event.pressed = pressed
	event.canceled = aborted
	root.push_input(event, true)


func tap(p):
	finger(p, true)
	finger(p, false)


func drag(p):
	var motion = InputEventScreenDrag.new()
	motion.position = p
	motion.index = 0
	root.push_input(motion, true)


func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.handheld = true
	game.quiet = true
	game.set_process(false)
	await process_frame
	var hud = game.hud
	hud.buttons = {"modes": Rect2(110, 320, 360, 62)}
	tap(Vector2(232, 360))
	expect(hud.section == "modes", "touch main menu")
	game.system_back()
	expect(hud.section == "home", "Android menu back")
	game.layout = 1
	game.profile.hero = 0
	game.deck = 4
	game.start(123, 0)
	game.wait = 0
	var p = game.g.players[0]
	p.hand = [9, 4, 0]
	p.energy = 10
	hud.buttons = {}
	var card = hud.card_rect(0).get_center()
	tap(card)
	expect(game.chosen == 0 and 38 in game.aim, "tap card")
	tap(card)
	expect(game.chosen == -1, "tap again cancels")
	tap(card)
	game.system_back()
	expect(game.chosen == -1 and not game.confirm, "back cancels")
	finger(card, true)
	finger(game.board_c[38], true, 1)
	finger(game.board_c[38], false, 1)
	expect(game.chosen == 0 and p.energy == 10 and not game.g.units.has(38), "second finger ignored")
	drag(game.board_c[38])
	expect(game.dragging, "drag")
	finger(game.board_c[38], false, 0, true)
	expect(not game.dragging and p.energy == 10 and not game.g.units.has(38), "interrupted touch")
	finger(card, true)
	drag(game.board_c[38])
	finger(game.board_c[38], false)
	expect(game.g.units.has(38) and p.energy == 7 and p.hand.size() == 2, "single drag summon")
	game._process(.6)
	tap(hud.card_rect(1).get_center())
	tap(game.board_c[37])
	expect(game.g.heroes[0].w == 0 and p.energy == 4, "equip")
	game._process(.6)
	tap(game.board_c[37])
	tap(game.board_c[28])
	expect(game.g.heroes[0].z == 28, "move")
	game._process(.65)
	game.book = true
	game.system_back()
	expect(not game.book and not game.confirm, "close gallery")
	game.system_back()
	expect(game.confirm, "confirm leaving")
	game.system_back()
	expect(not game.confirm and game.screen == "battle", "resume")
	hud.buttons = {"next": Rect2(1270, 765, 304, 106)}
	tap(Vector2(1340, 820))
	expect(game.g.side == 1, "end turn")
	print("TOUCH ", count, " ERRORS ", failures)
	quit(int(failures > 0))
