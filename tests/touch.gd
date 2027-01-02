extends SceneTree

var game
var count = 0
var failures = 0


func _initialize():
	OS.set_environment("FOURFOLD_TACTICS_TEST", "1")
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


func drag(p, index = 0):
	var motion = InputEventScreenDrag.new()
	motion.position = p
	motion.index = index
	root.push_input(motion, true)


func inspect(pos):
	finger(pos, true)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(game.touch.is_holding(), "hold recognized")
	finger(pos, false)


func inspect_library(hud):
	var library = hud.library
	for filter in [hud.gallery_filter,hud.deck_filter]:
		filter.reset()
		filter.search("士兵")
		expect(filter.cards(4).size()==99 and filter.cards(4).all(func(k):return hud.D.type_line(k).begins_with("士兵 · ")),"soldier filters")
		filter.reset()
	expect(hud.D.TERM_GROUPS.size() == 6, "card, combat and festival terms")
	var visible_words = []
	for row in hud.D.TERM_GROUPS.values():
		visible_words.append_array(row)
	expect(visible_words.size() == library.matches.size() and visible_words.size() == 66, "one primary group per word")
	expect(hud.D.TERM_GROUPS["方境大典"]==hud.D.FESTIVAL_TERMS.keys(), "festival group has just four glossary entries")
	expect(library.EXAMPLES.size()==visible_words.size(), "one example per glossary entry")
	for reference in hud.rules.HERO_SKILLS.keys() + hud.rules.TACTIC_CARDS.keys():
		expect(reference not in visible_words and library.meaning(reference).is_empty(), "no dictionary entry for "+reference)
		expect(not hud.rules.note_text(reference,reference).is_empty(), "tactic reference still has hover text: "+reference)
	expect(library.word_groups["圣盾"] == "状态效果" and library.word_groups["残影"] == "特殊机制", "state and special mechanics")
	expect("维修" not in visible_words and "治疗" in visible_words, "one recovery term")
	expect("即可触发夹击" in library.EXAMPLES["夹击"] and "同时" not in library.EXAMPLES["汲取"],"concrete examples")
	var own_loss = hud.D.LIST.filter(func(k):return hud.D.describes(k,"遗志"))
	expect(own_loss.size()==3 and 92 not in own_loss, "own destruction only")
	expect("遗志" not in visible_words and "献祭" in visible_words and "调位" in visible_words, "aliases are not duplicate entries")
	expect(library.related["首次行动时"] == [142,143], "no invented action bonuses")
	expect("行动时" not in visible_words and "首次行动时" in visible_words, "one visible first action term")
	expect(88 in library.related["己方回合结束时"], "phantom expires at end")
	expect(library.related["被消灭时"].has(91) and library.related["被消灭时"].has(92) and library.related["被消灭时"].size() >= 6, "destruction and soul collectors")
	expect("幻魂" in visible_words and "野兽" in visible_words, "tactic units have definitions as well as unit links")
	for word in library.matches:
		var cards = library.related[word]
		expect(word in visible_words and library.meaning(word) != "", "dictionary entry: " + word)
		for k in cards:
			var label = hud.D.note_label(k,word)
			var amount = hud.D.normalize_term(label).get_slice(" ",1)
			var expected = library.meaning(word)
			if amount.is_valid_int(): expected = expected.replace("X",amount)
			expect(hud.rules.note_text(word,label)==expected, "tooltip matches dictionary: "+label)
		library.select("word_" + word)
		var seen = library.visible_examples()
		while library.select("next_examples"):
			seen.append_array(library.visible_examples())
		if library.word_groups[word] not in ["战斗用语","方境大典"]:
			expect(not cards.is_empty(), "card term has examples: " + word)
		expect(seen == cards, "all related cards reachable: " + word)
		var sample = library.EXAMPLES[word]
		expect(hud.bold.get_string_size(sample, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x <= 785, "example fits: " + word)
		expect(hud.rules.lines(library.meaning(word), 785, 28).size() <= 3, "definition fits: " + word)
	hud.activate("book")
	expect(game.book and library.page==library.HOME and hud.active_filter()==null, "open illustrated contents")
	hud.gallery_filter.costs = [2, 3]
	game.group = 2
	game.entry = 79
	var pos = Vector2(210, 120)
	var box = Rect2(100, 80, 230, 80)
	hud.buttons = {"tab_book_1": box}
	tap(pos)
	expect(hud.active_filter() == library.search, "touch opens dictionary")
	var lookups = {"治疗：3":[43,48,110,160,198], "治疗3":[43,48,110,160,198], "治疗 3":[43,48,110,160,198], "标记2":[53,54,57,58,146], "首次行动时":[142,143], "行动时":[142,143], "远袭":[133,134,135,136,199], "攻城5":[37], "攻击建筑时":[3,37,66,89,99,171,197], "追猎 2":[20,93,174], "背水":[30,132,184],
		"坚守 2":[78,106], "接应":[157,160,202], "余能 2":[165,166,167], "折返":[71,72,76,153,200]}
	for label in lookups:
		library.search.text=label
		library.search.text_changed.emit(label)
		var cards=library.examples().duplicate()
		cards.sort()
		expect(cards==lookups[label], "exact examples for "+label)
		if label in ["攻城5","追猎 2","标记2","治疗：3"]:
			var title = library.term_label()
			expect(title == hud.D.note_label(cards[0],library.term), "numbered dictionary title: "+label)
			expect(hud.D.meaning(library.term,title) == hud.rules.note_text(library.term,title), "numbered lookup matches hover: "+label)
	for word in hud.D.NUMBERED:
		var title="治疗：X" if word=="治疗" else word+" X"
		for query in [word,word+"X",title]:
			library.search.text=query
			library.filter_terms()
			expect(library.term==word and library.term_label()==title and hud.D.term_title(word)==title,"generic title "+query)
			expect("X" in library.meaning(word) and library.examples()==library.related[word],"generic examples "+query)
	var printed={"攻城 5":37, "汲取 2":64, "汲取 3":64, "余能 3":205, "治疗：3":198, "标记 2":57}
	for label in printed:
		var previous = library.search.text
		expect(library.select("lookup_"+label+"#8") and library.term_label()==label, "open exact printed keyword: "+label)
		expect(library.examples().has(printed[label]), "source card remains visible: "+label)
		expect(not library.back() and library.search.text==previous, "restore search after numbered keyword")
	for pair in [["幻魂","余魂"],["回影","残影"]]:
		library.search.text=pair[0]
		library.search.text_changed.emit(pair[0])
		expect(library.select("lookup_"+pair[1]) and library.term==pair[1], "related glossary entry")
		expect(not library.back() and library.term==pair[0] and library.search.text==pair[0], "restore paired entry")
	library.search.text = "攻击"
	library.search.text_changed.emit(library.search.text)
	expect(library.term=="攻击" and library.meaning("攻击")==hud.D.meaning("攻击"),"one attack term")
	library.search.text = "回影"
	library.search.text_changed.emit(library.search.text)
	expect(library.term == "回影" and library.examples().size() == 5 and 153 in library.examples() and 75 not in library.examples(), "return action and its cards")
	for alias in ["亡语","遗志"]:
		library.search.text=alias
		library.search.text_changed.emit(alias)
		expect(library.term=="被消灭时" and library.examples().size()==3 and 92 not in library.examples(),"self-only examples")
	library.search.text = "留影"
	library.search.text_changed.emit(library.search.text)
	expect(library.term == "残影" and 75 in library.examples() and 153 in library.examples() and 154 not in library.examples(), "leave alias")
	hud.buttons = {"example_72": box}
	tap(pos)
	expect(library.detail == 72, "open related card")
	game.system_back()
	expect(game.book and library.detail == -1 and library.term == "残影" and library.search.text == "留影", "return to word")
	library.search.text = "不存在"
	library.search.text_changed.emit(library.search.text)
	expect(library.term.is_empty() and library.examples().is_empty(), "no dictionary results")
	hud.buttons = {"clear_terms": box}
	tap(pos)
	expect(library.matches.size() == visible_words.size(), "clearing shows all terms")
	library.select("word_攻击时")
	expect(library.examples().size() > library.PAGE_SIZE, "multi-page trigger")
	hud.buttons = {"next_examples": box}
	tap(pos)
	var next_card = library.visible_examples()[0]
	library.select("example_" + str(next_card))
	game.system_back()
	expect(game.book and library.offset == library.PAGE_SIZE and library.visible_examples()[0] == next_card, "retain page")
	library.search.text = "护甲 2"
	library.search.text_changed.emit(library.search.text)
	expect(library.matches == ["护甲"] and library.examples().size() >= 2 and library.examples().all(func(k): return "**护甲 2**" in game.DB.CARDS[k].desc), "numeric lookup")
	library.search.text = "人族"
	library.search.text_changed.emit(library.search.text)
	expect("圣盾" not in library.matches and "结阵" not in library.matches, "skills are independent of race")
	library.search.text = "幻魂"
	library.search.text_changed.emit(library.search.text)
	hud.buttons = {"lookup_unit": box}
	tap(pos)
	expect(library.page == library.UNITS and library.tribe == "幽魂", "summoned phantom")
	game.system_back()
	expect(game.book and library.page == library.TERMS and library.search.text == "幻魂", "back to query")
	library.search.reset()
	game.system_back()
	hud.buttons = {"tab_book_2": box}
	tap(pos)
	hud.buttons = {"tribe_机械": box}
	tap(pos)
	expect(library.page == library.UNITS and library.tribe == "机械", "unit list")
	for tribe in game.DB.TRIBES:
		library.select("tribe_" + tribe)
		var displayed = library.visible_units()
		while library.select("next_units"):
			var page = library.visible_units()
			expect(page.size() <= library.UNITS_PER_PAGE, "unit page fits")
			library.select("example_" + str(page[0]))
			library.back()
			expect(library.visible_units() == page, "unit detail preserves page")
			displayed.append_array(page)
		expect(displayed == game.DB.TRIBES[tribe] + game.DB.UNIT_LINKS.get(tribe,[]), "all category cards reachable")
	library.select("tribe_机械")
	hud.buttons = {"example_50": box}
	tap(pos)
	expect(library.detail == 50, "inspect unit")
	game.system_back()
	expect(game.book and library.tribe == "机械" and library.detail == -1, "back to units")
	game.system_back()
	hud.buttons = {"tab_book_3": box}
	tap(pos)
	expect(library.page == library.BASICS and hud.active_filter() == null, "no keyboard in guide")
	hud.buttons = {"lesson_5": box}
	tap(pos)
	expect(library.lesson == 5, "select a lesson")
	game.system_back()
	hud.buttons = {"tab_book_0": box}
	tap(pos)
	expect(game.group == 2 and game.entry == 79 and hud.gallery_filter.costs == [2, 3], "preserve gallery")
	game.group = 0
	hud.gallery_filter.reset()
	game.entry = 0
	game.system_back()
	expect(game.book and library.page==library.HOME,"return to contents")
	game.system_back()
	expect(not game.book and hud.section == "home", "return to home")


func keyboard_back(hud):
	game.lobby()
	hud.edit_deck(-1)
	game.page_fade.advance(game,game.page_fade.END)
	var name_field = hud.input
	var search = hud.deck_filter
	name_field.text = "北门"
	name_field.grab_focus()
	game.track_mobile_keyboard(name_field, false)
	expect(name_field.has_focus(), "hardware keyboard or delayed opening keeps focus")
	game.track_mobile_keyboard(name_field, true)
	game.track_mobile_keyboard(name_field, true)
	expect(name_field.has_focus() and game.keyboard_owner == name_field, "visible keyboard keeps its editor")
	# A return from the OS hides the keyboard before the game gets Back.
	game._process(.01)
	expect(not name_field.has_focus() and game.keyboard_owner == null, "hiding the keyboard finishes only the edit")
	expect(hud.section == "editor" and hud.modal == "" and name_field.text == "北门", "preserve draft after keyboard dismissal")
	game.system_back()
	expect(hud.modal == "discard", "next Back reaches the unsaved changes prompt")
	game.system_back()
	expect(hud.modal == "" and name_field.text == "北门", "cancel returns to the renamed draft")

	name_field.grab_focus()
	game.track_mobile_keyboard(name_field, true)
	search.show()
	search.costs = [2]
	search.text = "弓"
	search.search(search.text)
	search.grab_focus()
	game.track_mobile_keyboard(search, true)
	game.track_mobile_keyboard(search, true)
	game.track_mobile_keyboard(search, false)
	expect(search.has_focus(), "old keyboard closing cannot blur a new field")
	game.track_mobile_keyboard(search, true)
	game.keyboard_switch_until -= game.KEYBOARD_SWITCH_MS + 1
	game.track_mobile_keyboard(search, false)
	expect(not search.has_focus() and search.text == "弓" and search.costs == [2], "keep search criteria when the keyboard closes")
	search.grab_focus()
	game.track_mobile_keyboard(search, true)
	name_field.grab_focus()
	for h in [448, 376, 0, 390, 448]:
		game.track_mobile_keyboard(name_field, h > 0)
	expect(name_field.has_focus() and name_field.text == "北门", "a transient zero height during reverse handoff keeps focus")
	name_field.release_focus()
	game.track_mobile_keyboard(null, false)
	expect(game.keyboard_switch_until == 0, "ending editing clears the previous handoff")
	search.grab_focus()
	game.track_mobile_keyboard(search, true)
	search.release_focus()
	game.track_mobile_keyboard(null, false)
	name_field.grab_focus()
	game.track_mobile_keyboard(name_field, false)
	expect(name_field.has_focus(), "explicit completion leaves no pending dismissal")
	# Switching fields must not queue a hide behind the other field's show.
	var close_requests = []
	name_field.focus_exited.connect(func(): close_requests.append(name_field.virtual_keyboard_enabled), CONNECT_ONE_SHOT)
	search.focus_exited.connect(func(): close_requests.append(search.virtual_keyboard_enabled), CONNECT_ONE_SHOT)
	tap(search.get_rect().get_center())
	expect(search.has_focus() and name_field.virtual_keyboard_enabled, "switch to search and restore name keyboard policy")
	tap(name_field.get_rect().get_center())
	expect(name_field.has_focus() and search.virtual_keyboard_enabled, "switch back to name and restore search keyboard policy")
	expect(close_requests == [false, false], "no late keyboard hide in either direction")
	expect(name_field.text == "北门" and search.text == "弓" and hud.draft.is_empty(), "switching edits neither text nor cards")
	name_field.release_focus()
	search.reset()
	search.hide()
	hud.go("home")


func inspect_lists(hud):
	game.lobby()
	hud.go("editor")
	hud.draft.clear()
	var pos = Vector2(120, 315)
	hud.buttons = {"inspect_6": Rect2(63,251,130,181)}
	inspect(pos)
	expect(hud.draft.is_empty() and hud.modal=="","hold does not open or add")
	tap(pos)
	expect(hud.last_pick==6 and hud.modal=="inspect" and hud.draft.is_empty(),"tap opens detail only")
	game.system_back()
	expect(hud.modal=="" and hud.section=="editor" and hud.input.visible,"system back restores editor")
	hud.buttons = {"add6": Rect2(63, 251, 130, 181)}
	inspect(pos)
	expect(hud.draft.is_empty(), "holding a library card cannot add it")
	tap(pos)
	expect(hud.draft == [6], "tap adds once")
	hud.buttons = {"cut0": Rect2(1128, 211, 92, 96)}
	pos = hud.buttons.cut0.get_center()
	inspect(pos)
	expect(hud.draft == [6], "holding a slot cannot remove it")
	tap(pos)
	expect(hud.draft.is_empty(), "tap removes once")
	hud.go("home")
	game.book = true
	game.entry = 0
	hud.buttons = {"item6": Rect2(54,207,151,188)}
	pos = hud.buttons.item6.get_center()
	inspect(pos)
	expect(game.entry == 0, "gallery hold does not replace selection")
	tap(pos)
	expect(game.entry == 6, "gallery tap selects")
	game.book = false
	game.profile.hero=0
	game.deck=4
	game.opponent=7
	game.start(67, 0, true, 1)
	for s in 2:
		var p=game.g.players[s]
		var cards=p.hand+p.pile
		var active=game.DB.DECKS[[4,7][s]]
		expect(game.DB.LIST.all(func(k):return cards.count(k)==active.counts[k]),"current list applies to both sides")
	for at in [-1., 1., 2., 4.6]:
		game.intro.age = at
		tap(Vector2(800, 420))
		game.system_back()
		expect(game.intro.active and not game.opening_hand.active, "touch and back cannot skip intro")
	finger(Vector2(800, 420), true)
	game._process(1.)
	finger(Vector2(800, 420), false)
	expect(game.opening_hand.active and game.opening_hand.marked.is_empty(), "intro release consumed")
	var opening = game.opening_hand
	opening.select_cards(game)
	opening.elapsed = 1.
	tap(Vector2(1293,192))
	expect(opening.marked.is_empty() and opening.phase == opening.SELECT, "empty mulligan header")
	game.opponent=-1
	pos = opening.center(2)
	inspect(pos)
	expect(opening.marked.is_empty(), "holding an opening card cannot mark it")
	tap(pos)
	expect(opening.marked == [2], "tap marks once")
	inspect(pos)
	expect(opening.marked == [2], "holding a marked card keeps the mark")
	tap(opening.ACCEPT.get_center())
	expect(opening.phase == opening.RETURN, "confirm still works")


func board_gestures():
	# Godot's default Android scroll deadzone can drop every drag when
	# the two contacts move symmetrically. Injected events bypass that filter.
	expect(ProjectSettings.get_setting("input_devices/pointing/android/disable_scroll_deadzone", false), "Android delivers fixed-center pinches")
	var center = game.board_c[38]
	var second = center + Vector2(240, 0)
	var hero = game.g.heroes[0]
	game.select_unit(hero.z)
	var before = [hero.z, hero.ap, game.g.turn, game.g.players[0].energy, game.focused]
	for order in [[0, 1], [1, 0]]:
		finger(center, true, 0)
		finger(second, true, 1)
		drag(second + Vector2(80, 10), 1)
		expect(game.zoom > 1. and game.touch.pinching, "pinch zoom")
		var at = game.board_c[38]
		drag(center + Vector2(0, 40), 0)
		drag(second + Vector2(80, 50), 1)
		expect(game.board_c[38].y > at.y + 25, "two finger pan follows fingers")
		finger(center, false, order[0])
		drag(center + Vector2(6, 8), order[1])
		finger(second, false, order[1])
		expect(not game.touch.pinching and before == [hero.z, hero.ap, game.g.turn, game.g.players[0].energy, game.focused], "no accidental walk")
		expect(game.cell(game.board_c[38]) == 38, "projected tile after pinch")
		game.zoom = 1.
		game.zoom_goal = 1.
		game.pan_offset = Vector3.ZERO
		game.position_view()
	# Replay a 200 -> 320 span with a fixed midpoint on each axis.
	var midpoint = game.board_c[40]
	for axis in [Vector2.RIGHT, Vector2.DOWN]:
		finger(midpoint - axis * 100, true)
		finger(midpoint + axis * 100, true, 1)
		for i in range(1, 11):
			drag(midpoint - axis * (100 + 6 * i))
			drag(midpoint + axis * (100 + 6 * i), 1)
		expect(is_equal_approx(game.zoom, 1.6) and game.cell(midpoint) == 40, "pinch follows span without shifting the center tile")
		finger(midpoint + axis * 160, false, 1)
		finger(midpoint - axis * 160, false)
		expect(not game.touch.pinching and before == [hero.z, hero.ap, game.g.turn, game.g.players[0].energy, game.focused], "fixed-center pinch only changes view")
		game.zoom = 1.
		game.zoom_goal = 1.
		game.pan_offset = Vector3.ZERO
		game.position_view()
	finger(center, true)
	drag(second)
	drag(center)
	finger(center, false)
	expect(hero.z == 37 and game.pan_offset == Vector3.ZERO, "one finger never pans or walks after a drag")
	finger(center, true)
	finger(second, true, 1)
	finger(second, true, 2)
	finger(second, false, 2, true)
	finger(second, false, 1)
	finger(center, false)
	expect(hero.z == 37 and not game.touch.pinching, "cancel three fingers")
	game.clear_focus()


func card_drag_ownership():
	for release_first in [false, true]:
		game.start(123, 0)
		game.wait = 0.
		var p = game.g.players[0]
		p.hand = [137]
		p.energy = 1
		game.sync()
		game.hud.buttons = {}
		var dest = game.board_c[38]
		var other = game.board_c[41]
		finger(game.hud.card_rect(0).get_center(), true)
		drag(dest)
		finger(game.board_c[40], true, 1)
		drag(other, 1)
		expect(game.dragging and not game.touch.pinching and game.drag_position == dest and game.zoom == 1., "second finger cannot steer the card or camera")
		if not release_first:
			finger(other, false, 1)
			expect(game.dragging and p.energy == 1 and 38 not in game.g.units, "second finger cannot commit a card")
		finger(dest, false)
		if release_first:
			drag(game.board_c[39], 1)
			finger(game.board_c[39], false, 1)
		expect(38 in game.g.units and p.energy == 0 and p.hand.is_empty(), "only original finger commits the card")
		expect(game.touch.active < 0 and game.touch.fingers.is_empty() and not game.dragging and not game.confirm, "last release has no leftover gesture")


func unit_gestures():
	game.layout = 1
	game.start(804,0)
	var g = game.g
	g.obstacles = []
	var hero = g.heroes[0]
	hero.ap = 3
	var target = g.spawn(5,1,39)
	target.ap = 3
	game.sync()
	game.select_unit(39)
	game._process(.05)
	var a = game.board_c[37]
	var b = game.board_c[38]
	var c = game.board_c[39]
	finger(a,true)
	drag(b)
	expect(game.focused==37 and not game.touch.unit_drag.is_empty() and hero.z==37,"drag before release")
	finger(c,true,1)
	finger(c,false,1)
	finger(b,false)
	expect(game.focused==39 and game.marks.is_empty() and hero.ap==3,"pinch restores inspection without hostile targets")
	finger(a,true)
	drag(b)
	finger(b,false,0,true)
	expect(game.focused==39 and hero.ap==3,"cancel restores selection")
	finger(a,true)
	drag(b)
	finger(Vector2(1,1),false)
	expect(game.focused==39 and hero.ap==3,"off board release")
	finger(a,true)
	drag(b)
	finger(b,false)
	expect(hero.z==38 and hero.ap==2,"one swipe one move")
	game._process(game.wait+.01)
	var hp = target.hp
	target.hp-=1
	finger(c,true)
	game.touch.started_ms-=game.touch.HOLD_MS+1
	var peek=game.hud.preview_at(c)
	expect(peek.get("id")==target.id and game.hud.life_text(target)=="生命 %d / %d"%[hp-1,hp],"held enemy live health")
	finger(c,false)
	expect(game.hud.preview_at(c).is_empty() and target.hp==hp-1 and hero.ap==2,"health inspection does not attack")
	hp=target.hp
	finger(b,true)
	drag(c)
	finger(c,false)
	expect(target.hp<hp and hero.ap==1,"one swipe one attack")


func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.handheld = true
	game.quiet = true
	game.set_process(false)
	await process_frame
	var hud = game.hud
	inspect_library(hud)
	hud.buttons = {"modes": Rect2(110, 320, 360, 62)}
	tap(Vector2(232, 360))
	expect(hud.section == "setup", "touch opens combined battle setup")
	expect(not hud.buttons.has("trial_routes"), "no trial button in battle setup")
	expect(game.profile.get_deck(4)==hud.D.DECKS[4],"current list selected by default")
	game.system_back()
	expect(hud.section == "home", "Android menu back")
	game.layout = 1
	game.profile.hero = 0
	game.deck = 4
	hud.buttons = {"pick19": Rect2(0, 0, 1600, 900)}
	game.start(123, 0)
	var normal_hand = game.g.players[0].hand
	game.g.players[0].hand=[4,4,4,4,4,4,4,4]
	hud.battle_safe=Rect2(48,0,1480,864)
	expect(hud.battle_safe.encloses(hud.end_button()),"end turn inside safe area")
	for i in 8:
		var face=hud.card_rect(i)
		expect(hud.battle_safe.encloses(face) and not face.intersects(hud.end_button()) and hud.card_at(face.get_center())==i,"safe hand slot")
	hud.battle_safe=Rect2(0,0,1600,900)
	game.g.players[0].hand=normal_hand
	var initial = game.board_c[game.g.heroes[0].z]
	finger(initial, true)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(hud.preview_at(initial).get("id") == game.g.heroes[0].id, "opening hold ignores setup buttons")
	finger(initial, false)
	game.wait = 0
	board_gestures()
	var p = game.g.players[0]
	p.hand = [9, 4, 0]
	p.energy = 10
	hud.buttons = {}
	var card = hud.card_rect(0).get_center()
	p.energy = 0
	tap(card)
	expect(game.chosen < 0 and game.guide.notice.contains("3 点") and p.hand == [9,4,0], "touch explains shortfall")
	finger(card,true)
	drag(game.board_c[38])
	finger(game.board_c[38],false)
	expect(game.chosen < 0 and not game.dragging and p.energy==0 and 38 not in game.g.units, "unaffordable drag never commits")
	p.energy = 10
	tap(initial)
	expect(game.focused==37, "touch selects board piece")
	game.system_back()
	expect(game.focused < 0 and not game.confirm, "Android back clears selection first")
	finger(card, true)
	drag(card + Vector2(5, -4))
	expect(not game.dragging and game.chosen == -1, "small motion does not turn a hold into a drag")
	expect(hud.preview_at(card).is_empty() and game.chosen == -1, "touch down defers selection")
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(hud.preview_at(card).get("k") == 9, "hold hand to inspect")
	drag(game.board_c[38])
	finger(game.board_c[38], false)
	expect(game.chosen == -1 and p.energy == 10 and 38 not in game.g.units, "hold cannot become drop")
	finger(card, true)
	drag(card + Vector2(4, 2))
	finger(card + Vector2(-3, 1), false)
	expect(game.chosen == 0 and 38 in game.aim and not game.dragging and p.energy == 10, "tap with slight movement only selects the card")
	game.system_back()
	tap(card)
	expect(game.chosen == 0 and 38 in game.aim, "tap card")
	var cell = game.board_c[38]
	hud.buttons.next=hud.end_button()
	var turn=game.g.turn
	finger(cell,true)
	drag(hud.end_button().get_center())
	finger(hud.end_button().get_center(),false)
	expect(game.g.turn==turn and game.chosen==0 and game.g.side==0 and p.energy==10,"aim crossing a button cannot end turn")
	finger(cell, true)
	finger(cell + Vector2(156,0), true, 1)
	drag(cell + Vector2(194,0), 1)
	finger(cell, false, 1)
	finger(cell, false)
	expect(game.zoom > 1. and game.chosen == 0 and 38 in game.aim and not game.g.units.has(38) and p.energy==10, "pinch on legal card target")
	game.zoom = 1.
	game.zoom_goal = 1.
	game.pan_offset = Vector3.ZERO
	game.position_view()
	finger(card, true)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	finger(card, false)
	expect(game.chosen == 0 and hud.preview_at(card).is_empty(), "holding selected card keeps aim")
	tap(card)
	expect(game.chosen == -1, "tap again cancels")
	tap(card)
	game.system_back()
	expect(game.chosen == -1 and not game.confirm, "back cancels")
	finger(card, true)
	finger(game.board_c[38], true, 1)
	finger(game.board_c[38], false, 1)
	expect(
		game.touch.active == 0 and game.chosen == -1 and p.energy == 10 and not game.g.units.has(38),
		"second finger ignored"
	)
	drag(game.board_c[38])
	expect(game.dragging, "drag")
	hud.mouse = game.drag_position
	var guide = hud.indicator
	var drag_arrows = guide.preview(hud)
	expect(drag_arrows.size() == 1 and drag_arrows[0][1] == game.drag_position, "touch arrow follows pointer")
	finger(game.board_c[38], false, 0, true)
	expect(not game.dragging and p.energy == 10 and not game.g.units.has(38), "interrupted touch")
	expect(guide.preview(hud).is_empty() and guide.released.is_empty(), "interrupted touch clears arrow")
	# A short swipe can end on an adjacent invalid cell. Never infer a
	# different destination or consume the card. Offer the tap route.
	finger(card, true)
	drag(game.board_c[37])
	hud.mouse = game.drag_position
	expect(guide.preview(hud)==[[37,hud.mouse,null]],"invalid drag marks the finger before release")
	finger(game.board_c[37], false)
	expect(p.hand==[9,4,0] and p.energy==10 and game.chosen<0 and not game.dragging, "rejected drag costs nothing")
	expect(game.guide.notice == "落点无效，牌已收回。", "invalid release reports only the result")
	expect(guide.preview(hud).is_empty() and guide.released.is_empty(), "rejected drag does not fire")
	tap(card)
	expect(game.chosen==0 and 38 in game.aim and game.guide.notice=="", "tapping again restores normal aim")
	game.system_back()
	finger(card, true)
	drag(game.board_c[38])
	finger(game.board_c[38], false)
	expect(game.g.units.has(38) and p.energy == 7 and p.hand.size() == 2, "single drag summon")
	expect(guide.released == [[game.g.heroes[0].z,38,guide.TARGET]], "drop fades original arrow without delaying summon")
	game._process(.6)
	tap(hud.card_rect(1).get_center())
	var origin = game.board_c[37]
	finger(origin, true)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(hud.preview_at(origin).get("k") == 12, "inspect legal target")
	finger(origin, false)
	expect(game.chosen == 1 and p.energy == 7 and game.g.heroes[0].w == -1, "inspect keeps target")
	tap(origin)
	expect(game.g.heroes[0].w == 0 and p.energy == 4, "equip")
	game._process(game.wait + .01)
	game.g.heroes[0].ap = 2 # enough to walk and strike
	var slot = game.board_c[37]
	finger(slot, true)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(hud.preview_at(slot).get("id")==game.g.heroes[0].id and hud.inspect_effects(game.g.heroes[0])[0][0][3]==0,"hold armed hero")
	expect(hud.subject_at(Vector2(55,45)).is_empty(),"old weapon panel does not intercept")
	finger(slot, false)
	tap(game.board_c[28])
	expect(game.focused == -1 and game.g.heroes[0].z == 37 and game.g.heroes[0].ap == 2, "neutral after equip")
	tap(game.board_c[37])
	tap(game.board_c[28])
	expect(game.g.heroes[0].z == 28, "move")
	# Side steps now finish with a planted turn. Exercise the next touch
	# on the first ready frame, with a one-second upper bound.
	game._process(minf(1., game.wait + .001))
	expect(game.wait <= 0., "ready to attack after facing the enemy")
	var enemy = game.g.spawn(4, 1, 29)
	game.sync()
	game.select_unit(28)
	var target = game.board_c[29]
	var old_hp = enemy.hp
	var old_ap = game.g.heroes[0].ap
	expect(29 in game.marks, "adjacent enemy is attackable")
	finger(target, true)
	expect(enemy.hp == old_hp and hud.preview_at(target).is_empty(), "no attack or preview on press")
	drag(target + Vector2(6, 4))
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(hud.preview_at(target).get("id") == enemy.id, "inspect enemy after jitter")
	finger(target, false)
	expect(enemy.hp == old_hp and game.g.heroes[0].ap == old_ap, "release cannot attack")
	finger(target, true)
	drag(origin)
	drag(target)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(hud.preview_at(target).is_empty(), "moving away cancels hold permanently")
	finger(target, false)
	finger(target, true)
	finger(target, false, 0, true)
	expect(enemy.hp == old_hp and game.focused == 28, "canceled touch preserves selection")
	finger(target, true)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	game.system_back()
	finger(target, false)
	expect(enemy.hp == old_hp and not game.confirm, "back during hold")
	tap(target)
	expect(enemy.hp == old_hp - 4 and game.g.heroes[0].ap == old_ap - 1, "tap attacks exactly once")
	game._process(1.)
	expect(hud.durability(hud.equipped(0)) == "3/4" and hud.D.insignia(0)[1] == "4", "remaining vs printed durability")
	game.battle_settings = true
	game.settings_action("book")
	expect(hud.library.page == hud.library.HOME, "battle shortcut goes to contents")
	hud.library.select("tab_book_1")
	game.system_back()
	expect(game.book and hud.library.page==hud.library.HOME,"back to book contents")
	game.system_back()
	expect(not game.book and game.battle_settings and not game.confirm, "back to battle settings")
	game.system_back()
	expect(not game.battle_settings, "resume after reading")
	game.system_back()
	expect(game.battle_settings and not game.confirm, "pause on idle back")
	game.system_back()
	expect(not game.confirm and game.screen == "battle", "resume")
	hud.buttons = {"next": Rect2(1270, 765, 304, 106)}
	tap(Vector2(1340, 820))
	expect(game.g.side == 1, "end turn")
	game.start(123,0)
	game.wait = 0.
	game.g.obstacles = []
	game.g.players[0].hand = [96]
	game.g.players[0].energy = 5
	var friend = game.g.spawn(4,0,39)
	friend.ap = 2
	game.sync()
	hud.buttons = {}
	game.pick_card(0)
	tap(game.board_c[38])
	expect(game.anchor == 38 and game.aim == [39], "touch pins summon")
	var head = game.board_c[39] - Vector2(0,game.tile.y*.68)
	finger(head,true)
	game.touch.started_ms -= game.touch.HOLD_MS + 1
	expect(hud.preview_at(head).get("id")==friend.id,"can inspect a raised unit while choosing")
	finger(head,false)
	expect(game.card_picks.is_empty() and game.anchor==38,"long press never accepts relocation")
	tap(head)
	expect(game.card_picks==[39] and game.g.players[0].energy==5,"tap model to choose the ally")
	var pending = game.card_picks.duplicate()
	game.system_back()
	expect(game.anchor==38 and game.card_picks.is_empty() and game.aim==[39],"back removes only second pick")
	game.system_back()
	expect(game.anchor < 0 and game.chosen==0 and 38 in game.aim and not game.confirm,"back removes only first pick")
	expect(friend.z==39 and game.g.players[0].energy==5 and game.g.players[0].hand==[96],"back preserves resources")
	tap(game.board_c[38])
	tap(game.board_c[39])
	var start = game.board_c[31]
	finger(start,true)
	finger(start+Vector2(165,0),true,1)
	drag(start+Vector2(193,12),1)
	finger(start,false)
	finger(start+Vector2(193,12),false,1)
	expect(game.anchor == 38 and game.card_picks == pending and game.zoom > 1., "pinch preserves pending picks")
	expect(friend.z == 39 and game.g.players[0].energy == 5 and 38 not in game.g.units, "no deployment during gesture")
	finger(game.board_c[31],true)
	drag(game.board_c[40])
	expect(game.g.players[0].energy==5 and friend.z==39,"touch aim has no side effects")
	finger(game.board_c[40],false)
	game._process(1.)
	game._process(1.)
	expect(friend.z==40 and game.g.players[0].energy==3,"touch-up commits once at final point")
	expect(game.focused==-1 and friend.ap==2,"a card shifting a ready unit leaves no focus")
	tap(game.board_c[41])
	expect(friend.z==40 and friend.ap==2,"an empty tap after a shift cannot spend AP")
	card_drag_ownership()
	unit_gestures()
	keyboard_back(hud)
	inspect_lists(hud)
	print("TOUCH ", count, " ERRORS ", failures)
	quit(int(failures > 0))
