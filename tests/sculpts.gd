extends SceneTree
## Exercise the displayed rigid meshes, independently of old motion-channel tests.
const Review = preload("res://src/ui/figure_review.gd")
const Wardrobe = preload("res://data/wardrobe.gd")
const Cards = preload("res://data/cards.gd")
var total = 0
var failures = 0
var room


func _initialize():
	call_deferred("run")


func expect(ok, detail):
	total += 1
	if not ok:
		failures += 1
		if failures < 8:
			printerr("FAIL ", room.actor, " gear ", room.gear, " ", room.at, " ", detail)


func check_hands(f):
	var j = f.joints
	for s in ["1", "-1"]:
		var sleeve = j["upper" + s]
		var cuff = j["lower" + s]
		expect((sleeve.transform * (Vector3.UP * 60.)).distance_to(cuff.position) < .002, "elbow")
		expect((cuff.transform * (Vector3.UP * 60.)).distance_to(j["palm" + s].position) < 18., "wrist")
	if f.weapon == -1:
		expect(not j.has("grip"), "unarmed")
		return
	expect(j.palm1.position.distance_to(j.grip.position) < .001, "primary grip")
	expect(j.palm1.basis.y.dot(j.grip.basis.y) > .999, "shaft axis")
	if f.weapon in f.HEAVY:
		expect((j.grip.transform * (Vector3.DOWN * f.support)).distance_to(j["palm-1"].position) < .001, "haft")
	if f.weapon in f.TWIN:
		expect(j.second.position.distance_to(j["palm-1"].position) < .001, "second grip")
	if f.weapon in f.BOW or f.weapon == 20:
		var knot = j.string1.transform * Vector3.UP
		expect(knot.distance_to(j["string-1"].transform * Vector3.UP) < .001, "string")
		if f.weapon in f.BOW and room.mode == 2 and is_equal_approx(room.at, .48):
			expect(knot.distance_to(j["palm-1"].position) < .01, "draw")


func exercise(mode):
	room.choose("mode" + str(mode))
	var f = room.figure
	var j = f.joints
	expect(room.model.multimesh.visible_instance_count == 0 and j.has("torso"), "visible sculpt")
	var stand = {}
	for label in j:
		stand[label] = j[label].transform
	if room.actor == 0 and room.gear in [0, 33]:
		expect(j.grip.basis.y.dot(Vector3.UP) > .97, "upright sword")
	for t in [0., .13, .28, .48, .63, .89, 1.]:
		room.at = t
		room.sample()
		for label in j:
			expect(j[label].transform.is_finite(), label)
			if mode == 2 and t == 1.:
				expect(stand[label].is_equal_approx(j[label].transform), "recover " + label)
		if f.race >= 0:
			check_hands(f)


func run():
	room = Review.new()
	root.add_child(room)
	var count = 0
	for r in 8:
		for slot in 6:
			for item in Wardrobe.items(r, slot).values():
				var tile = room.artist.miniature(r, slot, item)
				expect(tile.get_child(0).get_child_count() > 0, "tile")
				tile.free()
				count += 1
		room.choose("select" + str(r))
		exercise(0)
		exercise(1)
		for w in [-1] + Cards.WEAPONS:
			room.gear = w
			exercise(2)
	expect(count == 288, "wardrobe")
	for i in 25:
		room.choose("select" + str(i + 8))
		expect(room.figure.rig_id == (Cards.ARMY + [88])[i], "troop")
		for action in 3:
			exercise(action)
	room.free()
	print("SCULPTS_OK ", total, " checks, ", count, " outfits, 136 hero loadouts, 25 units, ERRORS ", failures)
	quit(1 if failures else 0)

