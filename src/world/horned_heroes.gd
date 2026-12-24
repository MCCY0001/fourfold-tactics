extends "res://src/world/voxel_parts.gd"
## Local +X is forward, Y is up. Both sides of the face are modeled in Z.
## Pieces are appended to the actor's single MultiMesh in joint order.
const W = preload("res://data/wardrobe.gd")
const DRAGON = 6
const DEMON = 3
const SIDES = [-1, 1]
const GOLD = "f5a71d"
const SUN = "ffd554"
const OCHRE = "a95615"

var race
var parts
var dragon
var armor
var plate
var piping
var gem
var enamel
var cuff
var dark


static func supports(id):
	return id == DRAGON or id == DEMON


func _init(artist, species, outfit):
	model = artist
	race = species
	parts = outfit
	dragon = race == DRAGON
	armor = "242a43" if dragon else "341d30"
	plate = "445577" if dragon else "5d3541"
	piping = "92bbed" if dragon else "ed4740"
	gem = "23deff" if dragon else "ff3418"
	enamel = "2353b4" if dragon else "aa1928"
	cuff = "698cbd" if dragon else "ae2238"
	dark = "101936" if dragon else "210f22"


func cloth(slot):
	return W.FABRIC[race][parts[slot]] if parts[slot] else enamel


func trim(slot):
	return W.EDGE[race][parts[slot]] if parts[slot] else GOLD


func build(weapon):
	var spine = mark()
	tail()
	joint("tail", spine, Vector3(-.139, .302, 0))
	var cape = model.cubes.size()
	wear(W.BACK)
	model.record("cape", cape, Vector3(-.16, .56, 0))
	wear(W.FEET)
	wear(W.LEGS)
	var chest_start = model.cubes.size()
	wear(W.CHEST)
	# Keep the drake barrel-chested and low, the lord narrow at the
	# waist with a flared rib cage. Scale the fitted garments with the bones.
	var chest = Basis(Vector3.UP, -.28 if dragon else -.39)
	if dragon:
		orient(chest_start, Vector3(0, -.015, 0), chest.scaled_local(Vector3(1.045, 1.01, 1.10)))
	else:
		orient(
			chest_start,
			Vector3(.008, -.022, 0),
			Basis(Vector3.BACK, -.039) * chest.scaled_local(Vector3(.94, 1.13, .955))
		)
	var face_start = model.cubes.size()
	head()
	wear(W.HEAD)
	# Preserve the jaw pivot when raising the skull. The horn sockets,
	# eye planes and temples use this same frame, including when dressed.
	var neck = Vector3(0, .628, 0)
	var face = Basis.from_scale(Vector3(1.005, 1.10, 1.055) if dragon else Vector3(.899, 1.138, .947))
	if not dragon:
		face = Basis(Vector3.BACK, -.085) * face
	var offset = Vector3(.012, -.008, 0) if dragon else Vector3(.051, .033, 0)
	orient(face_start, neck + offset - face * neck, face)
	joint("skull", face_start, neck + offset)
	var shoulders_start = mark()
	wear(W.SHOULDERS)
	if dragon:
		orient(shoulders_start, Vector3(-.005, -.023, 0), Basis.from_scale(Vector3(1.11, 1.042, 1.075)))
	else:
		orient(shoulders_start, Vector3(.013, -.021, 0), Basis.from_scale(Vector3(1.035, 1.13, 1.105)))
	var arms_start = mark()
	arms(weapon)
	if weapon >= 0:
		# Carry both hands and the weapon together; attacks keep their
		# individual wrist and forearm pivots.
		joint("carry", arms_start, Vector3(.018, .429, 0))


func head():
	if not dragon:
		demon_head()
		return
	# Cheek, nose bridge and jaw have coincident centerlines. Only the
	# nostrils and eyelids are insets; the muzzle itself spans both sides.
	var hide = "437cd5"
	var brow = "335db4"
	var rear = "254c9e"
	var jaw = "eff3ee"
	var nose = "8ecdff"
	var scale = "6caff3"
	block(-.021, .679, 0, .301, .249, .296, dark)
	block(-.035, .83, 0, .368, .292, .36, rear, 0, .018, -.08)
	block(.041, .878, 0, .388, .192, .422, hide, -.043, -.14, -.09)
	block(.024, .951, 0, .351, .104, .364, brow, -.09, .05, -.25)
	block(-.052, .976, 0, .309, .118, .278, "3b69bd", -.117, 0, -.43)
	for side in SIDES:
		block(-.123, .968, side * .141, .138, .078, .09, "294eab", .26, .38, -.24)
		block(-.176, .993, side * .132, .119, .057, .077, "5188da", -.18, .39, -.36)
		block(-.176, .933, side * .147, .139, .076, .084, "5085c8", -.12, .56, -.32)
		block(.109, .951, .158 * side, .117, .052, .08, "5b93ef", -.25, .12, -.25)
	block(-.15, .834, 0, .145, .242, .332, rear, .08, .14, -.15)
	block(.098, .79, 0, .301, .157, .334, hide, 0, -.13)
	# A sloping nasal bridge reaches the top of the short muzzle. The lower
	# jaw tucks in by a step at the chin instead of projecting past the lip.
	var length = .38
	block(.229, .862, 0, .149, .091, .253, hide, -.59, -.14)
	block(.219, .905, 0, .145, .054, .27, brow, -.32, -.11)
	block(.268, .825, 0, .117, .053, .235, scale, -.37, -.11)
	block(.204, .678, 0, .295, .074, .333, jaw, 0, -.29, .09)
	block(.285, .692, 0, (length - .285) * 2. - .028, .068, .268, jaw, 0, -.17)
	block(.282, .724, 0, (length - .282) * 2. - .012, .015, .297, dark, -.01, -.23)
	block(.24, .773, 0, (length - .24) * 2., .087, .33, nose, -.012, -.307)
	block(.308, .796, 0, (length - .308) * 2. - .008, .035, .275, nose, -.036, -.17)
	for s in SIDES:
		# Each cheek runs from behind the eye down into the chin.
		block(.115, .728, s * .15, .183, .119, .131, jaw, -.056, -.29, .08)
		block(.068, .736, s * .177, .066, .105, .092, "d5dce2", .015, -.09, .0)
		block(.034, .766, s * .19, .082, .073, .083, "acc1dc", -.08, .12, -.09)
		block(.174, .699, s * .152, .114, .089, .074, jaw, -.038, -.28)
		block(.235, .699, s * .145, .119, .046, .046, jaw, 0, -.51)
		block(.231, .76, s * .154, .145, .059, .059, nose, -.029, -.59)
		block(length - .053, .794, s * .146, .028, .026, .011, "233767", -.085)
		yaw(.17 * s)
		block(.282, .713, s * .152, .049, .027, .032, "fff8e0", -.07, -.24, -.24)
		eye(s)
		fins(s)
	# The keeled crest climbs out of the bridge then folds over the nape.
	for n in 4:
		var y = [.987, 1.02, 1.044, 1.02][n]
		var x = .161 - .102 * n
		block(
			x,
			y,
			0,
			.124,
			.093,
			.101,
			["355bb6", "4077cf", "3157ac", "203983"][n],
			-.21 if n < 2 else .12,
			0,
			-.34
		)
		block(
			x - .014,
			y + .034,
			0,
			.106,
			.041,
			.066,
			["4685df", "5b9deb", "6bb7ff", "4e91dd"][n],
			-.21 if n < 2 else .12,
			0,
			-.44
		)
	block(-.182, .972, 0, .149, .114, .131, brow, .37, .44, -.24)
	# Layered neck plates are visible from behind and between wing roots.
	for j in 3:
		block(
			-.179 - .026 * j, .698 + .071 * j, 0, .105, .075, .269 - .022 * j, brow if j == 1 else rear, -.15
		)
		for side in SIDES:
			block(
				-.191 - .019 * j,
				.712 + .079 * j,
				.108 * side,
				.079,
				.071,
				.109,
				rear if j % 2 else brow,
				-.36,
				.22
			)
			yaw(.48 * side)
	block(-.202, .92, 0, .103, .093, .093, brow, -.48, .64)


func eye(s):
	# A continuous cheek plane turns the eye toward the muzzle. There is
	# one eye per side, with a dark upper lid and a bright inset pupil.
	var first = model.cubes.size()
	block(.002, .005, 0, .157, .082, .042, dark, -.07)
	block(.013, -.004, .023 * s, .081, .058, .013, "008ade")
	block(.009, -.003, .031 * s, .046, .057, .01, "1eeaff", 0, 0, 0, 0, .84)
	block(.01, -.003, .038 * s, .023, .039, .008, "e1ffff", 0, 0, 0, 0, 1.)
	block(-.006, .01, .039 * s, .019, .018, .009, "fffef0", 0, 0, 0, 0, 1.)
	block(.006, .048, .019 * s, .217, .053, .063, "182c60", -.186, -.08)
	block(-.004, .079, .007 * s, .202, .046, .071, "467ad1", -.21, -.17)
	block(-.098, -.011, .006 * s, .055, .056, .046, "719adc", .08)
	orient(first, Vector3(.193, .836, s * .185), Basis(Vector3.UP, s * .49))


func fins(s):
	# Three fans of ice scales taper away from the cheek.
	for j in 3:
		var x = -.141 - .008 * (j % 2)
		var y = .878 - .08 * j
		var z = s * (.212 - .011 * j)
		var a = [-.28, .078, .349][j]
		var first = model.cubes.size()
		# Each scale has a shadowed keel, a broad middle and a cut ice tip.
		block(-.038, -.016, 0, .079, .228, .091, "203d80", PI * .5, 0, -.84)
		block(-.057, .001, s * .014, .079, .24, .105, ["62b1ee", "427cd2", "60adfc"][j], PI * .5, 0, -.83)
		block(-.15, .012, s * .018, .046, .121, .069, ["a3f8ff", "79ccff", "a2edff"][j], PI * .48, 0, -1.18)
		block(-.052, .032, s * .027, .022, .172, .066, "81d6fa" if j != 1 else "66a0ea", PI * .535, 0, -.39)
		block(.063, .0, s * .004, .115, .086, .109, ["3c73c4", "305ebc", "4179ce"][j], .035, .18, -.21)
		orient(first, Vector3(x, y, z), Basis(Vector3.UP, .31 * s) * Basis(Vector3.BACK, a))
	block(.015, .856, s * .21, .087, .094, .057, "3767c2", .14)
	block(-.043, .937, s * .192, .096, .044, .07, "5197eb", -.19, .29)


func demon_head():
	# A cut brow and a short, forward-facing jaw, separate from the ice
	# dragon's long cheek line. Both temples lead into swept, notched ears.
	block(-.008, .675, 0, .33, .245, .34, "381727")
	metal(-.038, .624, 0, .33, .047, .384, "842330", -.01)
	block(-.035, .816, 0, .342, .328, .38, "831429", -.09, .22, -.23)
	block(.031, .853, 0, .403, .245, .434, "bf2225", -.062, -.07, -.11)
	block(.024, .944, 0, .337, .137, .349, "b01b24", -.036, -.035, -.31)
	# Narrow, arched occiput and stepped ridges framing the single horn.
	if parts[W.HEAD] != 4:
		block(.019, .99, 0, .253, .105, .256, "b91920", .079, .14, -.52)
		block(.084, 1.019, 0, .151, .074, .177, "de2923", .092, 0, -.47)
		for s in SIDES:
			for i in 3:
				var x = .091 - .081 * i
				var y = .991 - .019 * i
				block(x, y, .125 * s, .124, .056, .086, "7a1521", .16, .14, -.29)
				block(x + .008, y + .019, .13 * s, .105, .035, .071, "e63c25", .18, .14, -.26)
	block(-.143, .917, 0, .138, .206, .28, "6d152a", .51, .17, -.3)
	block(-.153, .829, 0, .117, .217, .318, "65172a", -.071, .24, -.25)
	for i in 4:
		var y = .96 - .07 * i
		block(
			-.138 - .018 * i,
			y,
			0,
			.146,
			.092,
			.237 - .012 * i,
			"801324" if i % 2 else "a51e23",
			.30,
			.39,
			-.13
		)
	# The bridge slopes directly into the muzzle. The chin is a single
	# continuous mass beneath the mouth, with a small dark central point.
	block(.175, .848, 0, .156, .156, .217, "d92824", -.14, -.25, -.13)
	block(.24, .836, 0, .086, .138, .137, "e9392a", -.32, -.23, -.24)
	block(.196, .677, 0, .257, .105, .34, "a41721", -.012, -.19, .21)
	block(.249, .65, 0, .132, .064, .236, "b51b20", .064, .02, .41)
	block(.243, .651, 0, .135, .051, .198, "861326", .06, -.13, .41)
	block(.216, .622, 0, .094, .062, .116, "411526", -.15, .12, .72)
	block(.239, .73, 0, .182, .019, .334, "351022", -.012, -.17)
	block(.232, .777, 0, .175, .086, .339, "dc2622", -.02, -.19, -.16)
	block(.293, .782, 0, .069, .082, .224, "ee3727", -.059, -.19, -.3)
	for side in SIDES:
		var s = float(side)
		block(.328, .791, .077 * s, .01, .022, .023, "590e1a", -.13)
		var eye_start = model.cubes.size()
		block(0, 0, 0, .148, .078, .042, "3c0917", -.19)
		block(.009, .003, .023 * s, .094, .045, .014, "d82406", -.16, 0, 0, 0, .38)
		block(.017, 0, .032 * s, .059, .051, .011, "ff7307", -.17, 0, 0, 0, .84)
		block(.024, -.002, .038 * s, .024, .038, .009, "fff377", -.09, 0, 0, 0, 1.)
		block(.006, .052, .015 * s, .19, .055, .067, "49121c", -.33, .17)
		block(-.007, .071, .004 * s, .169, .041, .077, "af2225", -.34, .16)
		orient(eye_start, Vector3(.217, .843, .194 * s), Basis(Vector3.UP, .629 * s))
		# Two turning planes carry the cheekbone into the jaw hinge.
		block(.126, .754, .183 * s, .167, .079, .081, "ce2222", .19, -.34, -.11)
		yaw(.30 * s)
		block(.111, .701, .168 * s, .155, .068, .072, "aa1724", .14, -.16)
		yaw(.28 * s)
		block(.231, .715, .171 * s, .051, .044, .058, "af5933", -.09, .08, -.29)
		block(.237, .746, .18 * s, .041, .079, .043, "ffda9f", -.26, -.08, -1.18)
		block(.265, .686, s * .134, .074, .053, .073, "d93220", -.04, -.23, .34)
		block(.036, .756, .214 * s, .087, .039, .032, "711222", .37)
		# Charcoal cartilage, recessed red lining and a gold ear clasp.
		var ear_start = model.cubes.size()
		block(-.059, .018, 0, .234, .106, .069, "511523", -.39, .61)
		block(-.086, .025, .027 * s, .161, .048, .04, "ac2428", -.32, .62)
		block(-.181, .084, .007 * s, .048, .15, .049, "591021", 1.06, 0, -1.26)
		metal(-.112, -.004, .033 * s, .032, .055, .036, "e59c32", -.33)
		orient(ear_start, Vector3(-.014, .826, .201 * s), Basis(Vector3.UP, .43 * s))
		for j in 3:
			var x = -.083 - .039 * j
			block(x, .737 + .063 * j, .188 * s, .163, .079, .077, "391528" if j % 2 else "581628", .39, .52)
			block(x - .036, .724 + .063 * j, .218 * s, .064, .04, .042, "8d2230", .39, .5)


func demon_horn():
	# Every crown uses these same medial sections. The different circlets
	# and fluting below the tip never spawn an extra lateral horn.
	var style = parts[W.HEAD]
	var path = [
		Vector2(.162, .931),
		Vector2(.184, 1.004),
		Vector2(.169, 1.088),
		Vector2(.13, 1.158),
		Vector2(.076, 1.211),
		Vector2(.012, 1.244),
		Vector2(-.051, 1.258)
	]
	var widths = [.155, .145, .119, .092, .061, .032]
	# Alter the rise and hook of the same horn. The socket stays fixed.
	var rise = [1., .93, 1.06, 1.105, .82, 1.035][style]
	var hook = [1., .79, 1.25, .95, .72, 1.19][style]
	for i in range(2, path.size()):
		path[i] = path[1] + (path[i] - path[1]) * Vector2(hook, rise)
	var obsidian = ["291425", "402132", "492838", "563041", "392333", "241629"]
	var ring = trim(W.HEAD) if style else "b46928"
	var heat = cloth(W.HEAD) if style else "ff5615"
	block(.17, .943, 0, .164, .115, .218, "56162a", -.21, -.04, -.32)
	for j in widths.size():
		var p = (path[j] + path[j + 1]) * .5
		var v = path[j + 1] - path[j]
		var r = widths[j]
		var first = model.cubes.size()
		var color = obsidian[j] if not style else (cloth(W.HEAD) if j < 4 else obsidian[j])
		# The local Y axis follows the horn. Negative top taper narrows
		# both cross-section dimensions, all the way to the terminal point.
		block(0., 0., 0., r, v.length() + .031, r * 1.08, color, 0., 0., -.77 if j == 5 else -.24, .52)
		if j in [[0], [0, 1], [0, 2, 4], [0, 1, 3, 4], [0], [0, 3]][style]:
			metal(0., -.006, 0., r * 1.122, .026, r * 1.21, ring, 0., 0., -.13)
		if j in [1, 3] and style != 4:
			var core = ["ff5615", "ff8e20", "e278ff", "ff1d2a", "", "72dfff"][style]
			block(0., -.021, 0., r * 1.084, .008, r * 1.174, core, 0, 0, -.04, 0, .51)
			if style == 5 or style == 3:
				block(.51 * r, .005, 0, .012, v.length() * .7, .032, core, .12, 0, -.57, 0, .85)
		if j == 5:
			block(0., v.length() * .614, 0., .017, .046, .018, obsidian[j], 0, 0, -1.35, .32)
		orient(first, Vector3(p.x, p.y, 0), Basis(Vector3.BACK, v.angle() - PI * .5))
	# A keystone on the brow ties the horn socket into both orbital rims.
	metal(.247, .945, 0, .067, .074, .074, ring, -.21, 0, -.38)
	block(.269, .945, 0, .043, .044, .036, heat, -.21, 0, -.35, 0., .48)
	if not style:
		return
	for s in SIDES:
		metal(.117, .961, s * .114, .083, .043, .138, ring, -.19)
		match style:
			1:  # A broad, riveted copper brow extends over the eyes.
				metal(.092, .94, .184 * s, .206, .068, .073, heat, -.18, .12)
				metal(.055, .946, .228 * s, .04, .042, .02, ring, .785)
			2:  # Split, inset purple flame behind the ear.
				for j in 3:
					metal(
						.058 - .079 * j,
						.941 + .019 * j,
						.189 * s,
						.138,
						.077 - .014 * j,
						.075,
						heat,
						-.29,
						.49
					)
					block(
						.051 - .079 * j,
						.929 + .019 * j,
						.222 * s,
						.086,
						.019,
						.021,
						ring,
						-.29,
						.41,
						0,
						.34,
						.38
					)
			3:  # Hinged crown, with a ruby at each temple.
				for j in 4:
					metal(.105 - .076 * j, .949 + .013 * j, s * .186, .083, .076, .062, heat, -.12, 0, -.17)
					metal(.104 - .076 * j, .98 + .013 * j, s * .193, .082, .022, .069, ring, -.12)
				metal(.05, .952, .22 * s, .092, .094, .033, ring, .785)
				block(.05, .952, .241 * s, .065, .066, .025, "ac101d", .785, 0, 0, .53, .21)
				block(.06, .962, .253 * s, .028, .028, .014, "ffc064", .785, 0, 0, 0, .8)
			4:  # Low helm, with the cheek plates cut away around the ear.
				metal(-.034, .956, .102 * s, .35, .135, .234, heat, -.045, .035, -.18)
				metal(-.047, .931, .21 * s, .111, .044, .036, ring, -.06)
				metal(.049, .913, .211 * s, .116, .093, .052, heat, -.18)
				metal(.123, .914, .217 * s, .036, .067, .047, ring, -.26)
				metal(-.137, .911, .19 * s, .087, .104, .048, heat, -.13)
			5:  # Blue enamel sweeps back along the cheek.
				metal(.084, .94, .185 * s, .209, .068, .092, heat, -.31, .43)
				metal(-.063, .979, .192 * s, .184, .053, .066, ring, -.21, .81)
				block(-.053, .95, .218 * s, .16, .036, .042, "73ceff", -.21, .78, 0, .42, .57)
				metal(.098, .907, .219 * s, .042, .085, .057, ring, .24, 0, .62)


func horns():
	if not dragon:
		demon_horn()
		return
	var headpiece = parts[W.HEAD]
	var path = [
		Vector2(.075, .95),
		Vector2(.025, 1.018),
		Vector2(-.052, 1.055),
		Vector2(-.132, 1.068),
		Vector2(-.216, 1.072),
		Vector2(-.285, 1.089),
		Vector2(-.341, 1.119),
		Vector2(-.365, 1.166),
		Vector2(-.355, 1.208)
	]
	var widths = [.105, .105, .098, .09, .08, .067, .051, .032]
	var hues = ["aa5512", "dc810f", "f3a41a", "e7aa1d", "fac145", "ffd567", "fcdb83", "ffe6a4"]
	for s in SIDES:
		for i in widths.size():
			var p = (path[i] + path[i + 1]) * .5
			var length = path[i].distance_to(path[i + 1])
			var angle = (path[i] - path[i + 1]).angle()
			var thick = widths[i]
			var z = s * (.154 + .011 * i)
			var pigment = hues[i] if not headpiece else (trim(W.HEAD) if i % 3 != 0 else cloth(W.HEAD))
			var taper = .61 if i == 7 else .09
			block(p.x, p.y, z, length + thick * .30, thick, thick * 1.08, pigment, angle, taper, 0, .41)
			if i in [1, 3, 5]:
				var lip = path[i] * .8 + path[i + 1] * .2
				metal(lip.x, lip.y, z, .014, thick * 1.06, thick * 1.14, "ffd444", angle)
		metal(.069, .955, s * .153, .118, .041, .131, trim(W.HEAD), -.42)
	if headpiece:
		# Load the crest onto the horn sockets rather than adding a second
		# pair above the horns. Each silhouette retains its own profile.
		var metal_color = trim(W.HEAD)
		for s in SIDES:
			for i in [0, 1, 2, 3, 2, 3][headpiece]:
				var n = i + 1
				var pt = path[n]
				var size = widths[n]
				var angle = (path[n] - path[n + 1]).angle()
				metal(pt.x, pt.y, s * (.154 + .011 * n), .034, size * 1.21, size * 1.27, metal_color, angle)
				if headpiece >= 3:
					metal(
						pt.x,
						pt.y + .055,
						s * (.164 + .011 * n),
						.054,
						.087 + .014 * (headpiece - 3),
						.05,
						cloth(W.HEAD),
						.31,
						0,
						-.61
					)
			metal(.112, .958, s * .114, .075, .054, .143, metal_color, -.35)
		var band = cloth(W.HEAD)
		metal(.214, .966, 0, .061, .046, .32, band, -.18)
		metal(.234, .968, 0, .035, .023, .323, metal_color, -.17)
		for s in SIDES:
			match headpiece:
				1:  # Sun discs on the horn sockets.
					metal(.074, .953, .206 * s, .119, .117, .046, metal_color, .785)
					metal(.074, .953, .232 * s, .069, .069, .034, band, .785)
				2:  # Clear, angled shards hugging the temples.
					for j in 3:
						metal(
							.153 - .053 * j,
							.952 + .017 * j,
							.181 * s,
							.052,
							.118,
							.065,
							metal_color,
							.85,
							0,
							-.95
						)
				3:  # A high wave folding over a second band of blue.
					for j in 3:
						metal(.141 - .093 * j, .959 + .027 * j, .19 * s, .126, .077, .078, band, -.3, .31)
						metal(
							.133 - .093 * j,
							.99 + .027 * j,
							.202 * s,
							.122,
							.033,
							.068,
							metal_color,
							-.31,
							.49
						)
				4:  # Layered winter brow guard.
					metal(.061, .953, s * .164, .273, .082, .088, band, -.13)
					block(.03, .918, s * .206, .201, .055, .062, "e0edf6", -.13)
				5:  # Violet crystal facets cut in descending steps.
					for j in 3:
						metal(.147 - .07 * j, .944 + .018 * j, .198 * s, .082, .066, .053, band, .61, 0, -.13)
						block(
							.149 - .07 * j,
							.944 + .018 * j,
							.222 * s,
							.045,
							.041,
							.033,
							metal_color,
							.61,
							0,
							0,
							.38,
							.42
						)
		var first = model.cubes.size()
		metal(.242, 0, 0, .065, .093, .093, metal_color, -.09)
		block(.27, 0, 0, .043, .062, .062, band, -.11, 0, 0, .41, .19)
		orient(first, Vector3(0, .973, 0), Basis(Vector3.RIGHT, PI * .25))


func tail():
	var trail = [
		Vector2(-.114, .305),
		Vector2(-.237, .226),
		Vector2(-.332, .147),
		Vector2(-.43, .106),
		Vector2(-.526, .105),
		Vector2(-.603, .129),
		Vector2(-.648, .164)
	]
	for i in 6:
		var p = (trail[i] + trail[i + 1]) * .5
		var a = (trail[i] - trail[i + 1]).angle()
		var w = (.131 - .014 * i) if dragon else (.074 - .006 * i)
		var z = -.043 + maxi(0, i - 2) * .04
		block(
			p.x, p.y, z, .136, w, w * 1.1, ("3875c8" if i % 2 else "2a52aa") if dragon else "891428", a, .18
		)
		if dragon:
			block(p.x, p.y + w * .48, z, .061, .066 - i * .006, w * .54, "71ccff", a + .38, 0, -.55)
		elif i == 5:
			block(p.x - .028, p.y + .02, z, .079, .104, .074, "bd1925", .55, 0, -.74)


func wings():
	var pick = parts[W.BACK]
	if pick:
		var start = model.cubes.size()
		model.back_piece(race, pick, .756, .202)
		# Keep tall wings aft of the pauldrons and below the cheek fins.
		var center = Vector3(-.217, .519, 0)
		var shape = Basis(Vector3.BACK, .16).scaled_local(Vector3(.91, .86, .89))
		orient(start, center - shape * center, shape)
		return
	if not dragon:
		bat_wings()
		return
	# Blue flight feathers fold into a fan along the back. The outward
	# ridge and gold clasps pick up the light at the edge of each layer.
	for s in SIDES:
		var first = model.cubes.size()
		block(-.185, .553, 0, .208, .148, .136, "2655ad", .28)
		block(-.265, .534, 0, .115, .182, .131, dark, -.37)
		var lengths = [.238, .337, .379, .404, .347, .29, .235, .114]
		var colors = ["182c68", "163477", "1c419b", "214db5", "1f43a2", "223c93", "29439e", "2d49ae"]
		for i in 8:
			var t = i / 7.
			var h = lengths[i]
			var x = -.214 - i * .053
			var y = .636 + .043 * sin(t * PI) - .374 * pow(t, 1.65)
			var z = s * (.085 * t + .026 * sin(PI * t))
			var frame = "2957b8" if i < 4 else "304cb7"
			block(x - .038, y - h * .46, z, .096, h, .074, colors[i], -.24, 0, .21)
			block(x, y, z, .093, .09, .105, frame, .12 + t * .61, .16, -.12)
			if i in [1, 4, 7]:
				block(x - .036, y - h * .44, z + s * .027, .043, h + .021, .065, frame, -.24, 0, .19)
			block(x, y + .035, z + s * .013, .077, .038, .087, "568cee", .11 + t * .6)
			if i in [3, 6, 7]:
				metal(x - .063, y - h * .885, z, .071, .03, .079, GOLD, -.24)
		# Inner vanes follow the fold, ending in staggered ice scales.
		for j in 4:
			var x = -.277 - j * .061
			var y = .474 - j * .043
			var z = s * (-.039 - .008 * j)
			var h = .241 + j * .026
			var start = model.cubes.size()
			block(0, 0, 0, .159, h, .155, ["20398b", "162c6b", "1d388e", "203e93"][j], 0, 0, .43)
			block(.018, .005, -.071 * s, .079, h + .024, .044, "244ba7", 0, 0, .73)
			block(.02, -h * .445, -.066 * s, .058, .075, .031, "5494da", 0, 0, .91)
			block(.016, h * .29, -.094 * s, .112, .056, .037, "376cca", .32, .28)
			orient(start, Vector3(x, y, z), Basis(Vector3.BACK, -.21 - .082 * j))
		orient(first, Vector3(0, 0, s * .092), Basis(Vector3.UP, s * .397))


# The warlord leans into the swing on a split hoof. Bind both toes and
# the rear spur to the ankle so the whole hoof plants and lifts together.
func demon_hooves(preview):
	var shoe = parts[W.FEET]
	var hoof = "451f30" if not shoe else cloth(W.FEET)
	var rim = "c7812a" if not shoe else trim(W.FEET)
	for s in SIDES:
		var first = model.cubes.size()
		var x = -.173 * s
		var z = .175 * s
		if not preview:
			block(-.008, .221, 0, .139, .21, .154, "4d1a27", -.23 * s)
			metal(.012, .203, .068 * s, .105, .123, .062, "6a2433", .24 * s, 0, .22)
			metal(.016, .203, .096 * s, .058, .058, .033, rim, .785)
		block(-.052, .106, 0, .123, .125, .152, "661828", .32)
		block(-.037, .072, 0, .132, .116, .177, dark, -.08, 0, -.12)
		for j in SIDES:
			block(.055, .064, j * .05, .167, .101, .091, hoof, -.11, .08, -.26, .27)
			metal(.118, .047, j * .053, .061, .065, .082, "512938" if not shoe else hoof, -.16, -.09, -.28)
			block(.046, .026, j * .05, .18, .028, .096, "1f1121")
		metal(-.037, .145, 0, .187, .053, .171, rim, -.23)
		metal(-.015, .177, 0, .164, .065, .167, armor, -.24)
		metal(-.116, .165, 0, .075, .041, .095, rim, .39, .42)
		if shoe:
			for j in shoe:
				metal(.038 - j * .028, .186, s * .084, .017, .043, .021, rim, .14)
		orient(first, Vector3(x, 0, z), Basis(Vector3.UP, -s * .19))
		if not preview:
			model.record("leg" + str(s), first, Vector3(x * .64, .25, z))


func demon_tassets():
	var black = "381b2d"
	var brass = "dd952b"
	block(0, .272, 0, .357, .149, .375, black, 0, 0, -.19)
	block(.003, .302, 0, .387, .074, .401, "511e26")
	# The back leg is covered by a strip of torn red cloth. The leading
	# thigh is free to swing beneath the overlapping black steel lames.
	for s in SIDES:
		for j in 3:
			var x = .103 - .112 * j
			var y = .242 + .016 * j * s
			metal(x, y, s * .196, .142, .125, .074, ["492433", "2e1d2c", "4a2633"][j], .16 * s, 0, -.31)
			metal(x, y - .046, s * .205, .145, .022, .068, brass, .15 * s)
			metal(x + .039, y + .026, s * .231, .022, .022, .017, "ffc44a", .785)
	for i in 3:
		var first = model.cubes.size()
		var h = [.144, .193, .109][i]
		block(.0, -h * .49, 0, .047, h, .088, ["aa1820", "871426", "c72323"][i], -.02, 0, .21)
		block(.025, -h * .58, 0, .016, .066, .017, "ec5030", -.02)
		orient(first, Vector3(.195, .311, (i - 1) * .075), Basis(Vector3.RIGHT, .17))
	metal(.21, .291, 0, .051, .057, .154, brass, -.08)
	metal(.235, .289, 0, .019, .035, .119, "4d2432", -.08)


func demon_cuirass():
	# Obsidian ribs overlap a narrow ember core, under a turned-up gorget.
	var rim = "cc8025"
	block(-.013, .443, 0, .353, .299, .41, "251324", 0., 0., .38)
	block(.019, .311, 0, .39, .069, .427, "5e2727")
	for j in 3:
		var y = .349 + j * .067
		metal(-.182, y, 0, .074, .085, .333 + j * .025, "39232d", .093)
		metal(-.229, y, 0, .035, .044, .132, "612f34", -.24)
		for s in SIDES:
			var first = model.cubes.size()
			var color = ["422030", "582b35", "472836"][j]
			metal(0, 0, 0, .079, .081, .189, color, -.14)
			metal(.037, -.023, 0, .028, .02, .187, rim if j == 2 else "8b4328", -.13)
			orient(
				first,
				Vector3(.172, .008 + y, s * .116),
				Basis(Vector3.UP, s * .37) * Basis(Vector3.RIGHT, -.39 * s)
			)
	metal(0, .569, 0, .385, .099, .394, "511e2b", -.13, 0, -.08)
	metal(.025, .582, 0, .336, .031, .418, rim, -.11)
	block(.018, .615, 0, .301, .073, .339, "4c1121")
	# Vent set into the centre of the breastbone.
	metal(.217, .455, 0, .053, .184, .14, "2a1926", .03, 0, .56)
	metal(.246, .457, 0, .039, .161, .101, "ce7331", .04, 0, .64)
	block(.266, .461, 0, .022, .126, .071, "7e1115", .03, 0, .62)
	block(.279, .47, 0, .013, .094, .041, "ff4817", .13, 0, .38, .18, .91)
	block(.284, .456, 0, .014, .054, .022, "ffb222", -.26, 0, -.36, 0, .93)
	for side in SIDES:
		metal(-.133, .553, .184 * side, .088, .083, .079, rim, .32)


func demon_pauldron(s):
	# The scythe arm carries the heavy mantle. On the opposite shoulder
	# two smaller lames leave room to lift the shaft.
	var heavy = s > 0
	var bronze = "f1a633"
	var first = model.cubes.size()
	if heavy:
		for j in 2:
			metal(
				-.158 - .062 * j, .095 - .014 * j, .09, .073, .148 - .031 * j, .091, "4f1b27", .85, .03, -1.06
			)
	block(0, -.009, 0, .271, .161, .204, "241625", 0, 0, -.22)
	for i in 3 if heavy else 2:
		var y = -.067 + i * .061
		var z = s * (.071 + i * .017)
		var width = [.26, .337, .278][i] if heavy else [.236, .266][i]
		metal(-.018 * i, y, z, width, .098, .131, ["39202c", "622b32", "48242e"][i], .06 * i, 0, -.28)
		metal(
			-.018 * i,
			y - .036,
			z + s * .023,
			width + .005,
			.034,
			.117,
			bronze if i == 1 else "ae5222",
			.06 * i
		)
	if heavy:
		metal(-.091, .093, .073, .206, .066, .152, "582933", -.25, .18, -.47)
		metal(-.108, .117, .073, .164, .028, .146, bronze, -.25, .21, -.39)
		metal(-.164, .097, .106, .065, .046, .091, bronze, -.11, .19, -.27)
		for j in 3:
			var x = -.125 + j * .089
			metal(x, .028, .167, .093, .113 - j * .022, .044, "321b29", .16, 0, -.38)
			metal(x, .018, .194, .026, .028, .017, "eda73a", .785)
			metal(x - .008, -.052, .16, .063, .063, .047, "b15a21", .19, 0, .86)
		metal(-.173, .024, .091, .058, .183, .136, "4b2029", .34, 0, -.46)
		metal(-.205, .076, .09, .03, .087, .121, bronze, .34, 0, -.19)
	else:
		metal(.071, .011, -.109, .064, .092, .127, bronze, .14)
	orient(first, Vector3(-.042, .519, s * .237), Basis(Vector3.BACK, -.18 if heavy else .22))


func bat_wings():
	# Jointed, high shoulders with concave scallops between the fingers.
	# The membranes stay behind the jaw and either side of the tail.
	for s in SIDES:
		var first = model.cubes.size()
		var joints = [
			Vector2(-.16, .528),
			Vector2(-.291, .602),
			Vector2(-.414, .693),
			Vector2(-.511, .724),
			Vector2(-.592, .635),
			Vector2(-.67, .493),
			Vector2(-.714, .315)
		]
		for i in joints.size() - 1:
			var v = joints[i + 1] - joints[i]
			var p = joints[i] + v * .5
			var w = .106 - i * .01
			block(p.x, p.y, 0, v.length() + .033, w, w, "521529", v.angle(), -.18)
			block(p.x, p.y + .029, s * .014, v.length() + .016, w * .46, w * .78, "9d1f29", v.angle(), -.21)
		# Strips overlap in depth to keep the underside closed at oblique views.
		var scallop = [.28, .315, .318, .26, .174, .248, .291, .296, .253, .183, .283, .336, .358, .312]
		for i in scallop.size():
			var x = -.234 - i * .034
			var y = .737 - absf(x + .501) * (.79 if x > -.501 else 1.78)
			var h = y - scallop[i]
			var a = -.125 if i < 8 else .082
			var col = ["73122a", "901329", "b11a2b", "a81624", "7c0e23"][i % 5]
			block(x, y - h * .5, s * .006, .063, h + .026, .066, col, a)
			block(x, scallop[i] + .012, s * .005, .057, .041, .067, "d32e26", .08)
		# Dark ribs meet at the wrist, with two elongated tips below them.
		for node in [Vector2(-.263, .291), Vector2(-.408, .147), Vector2(-.531, .145), Vector2(-.707, .297)]:
			var wrist = Vector2(-.49, .705)
			var p = (wrist + node) * .5
			var v = node - wrist
			block(p.x, p.y, s * .013, v.length() + .035, .04, .092, "3a1221", v.angle(), -.47)
			block(p.x, p.y, s * .057, v.length(), .023, .024, "89282d", v.angle(), -.48)
			block(node.x, node.y - .019, s * .006, .046, .094, .058, "431324", v.angle() + PI * .5, 0, .89)
		metal(-.49, .713, 0, .093, .082, .119, "601925", .52, 0, -.23)
		metal(-.49, .716, .064 * s, .05, .054, .032, "da8531", .785)
		orient(first, Vector3(0, 0, s * .079), Basis(Vector3.UP, s * .443))


func boots(preview):
	if not dragon:
		demon_hooves(preview)
		return
	# The front and rear foot are offset in both axes. Attach every plate
	# down to the sole to the corresponding stride pivot.
	var shoe = parts[W.FEET]
	for s in SIDES:
		var first = model.cubes.size()
		var x = -.149 * s
		var z = .18 * s
		var boot = "55647a" if not shoe else cloth(W.FEET)
		if not preview:
			block(x * .74, .203, z, .158, .187, .148, armor, -.18 * s)
		block(x + .033, .042, z, .259, .063, .216, dark, 0, .073)
		metal(x, .132, z + s * .083, .102, .097, .055, boot, .785, 0, -.14)
		metal(x, .132, z + s * .116, .038, .041, .018, trim(W.FEET), .785)
		metal(x + .037, .079, z, .226, .073, .178, boot, -.025, .11, -.092)
		block(x - .012, .129, z, .167, .117, .161, plate if not shoe else boot, .07)
		metal(x - .006, .164, z, .207, .039, .196, trim(W.FEET), -.13 * s)
		metal(x - .002, .187, z, .178, .023, .177, OCHRE if not shoe else boot, -.13 * s)
		metal(x + .038, .127, z + s * .083, .121, .058, .044, boot, .19)
		metal(x + .078, .114, z + s * .088, .04, .042, .043, plate, .19)
		for j in [-1, 0, 1]:
			metal(
				x + .133 - .015 * abs(j),
				.068,
				z + j * .058,
				.099,
				.067,
				.056,
				"7d8ba4" if not shoe else boot,
				-.11,
				-.12,
				-.08
			)
		if shoe:
			for j in shoe:
				metal(x + .056 - .036 * j, .115, z + s * .084, .023, .051, .027, trim(W.FEET), .34)
		if not preview:
			model.record("leg" + str(s), first, Vector3(x * .6, .247, z))


func fauld():
	if not dragon and not parts[W.LEGS]:
		demon_tassets()
		return
	var color = armor if not parts[W.LEGS] else cloth(W.LEGS)
	block(0, .262, 0, .368, .138, .399, color, 0, 0, -.12)
	for s in SIDES:
		for i in 3:
			var x = (i - 1) * .132
			var z = s * (.189 - .012 * abs(i - 1))
			var y = .254 - .019 * abs(i - 1)
			metal(x, y, z, .13, .119, .075, color, -x * .68, 0, -.16)
			metal(x, y - .043, z + s * .003, .136, .039, .081, trim(W.LEGS), -x * .68)
		block(s * .169, .232, 0, .091, .099, .352, color, .14 * s)
		metal(s * .179, .194, 0, .09, .036, .354, trim(W.LEGS), .14 * s)
	if parts[W.LEGS]:
		model.regalia(race, parts, .76, .194, W.LEGS)


func breastplate():
	if not dragon and not parts[W.CHEST]:
		demon_cuirass()
		return
	var base = armor if not parts[W.CHEST] else cloth(W.CHEST)
	var rim = trim(W.CHEST)
	block(0, .419, 0, .335, .32, .37, base, 0, 0, .11)
	block(0, .301, 0, .368, .056, .416, "452637")
	metal(.185, .302, 0, .058, .084, .089, rim)
	for s in SIDES:
		metal(-.178, .438, s * .075, .056, .224, .149, plate, .06)
		metal(.165, .447, s * .081, .087, .232, .202, base, -.115)
		yaw(s * .26)
		metal(.16, .493, s * .139, .082, .047, .13, rim, -.29)
		yaw(.68 * s)
		block(.092, .418, s * .187, .082, .162, .056, model.trim, -.13)
	for i in 3:
		block(-.192, .372 + i * .06, 0, .044, .047, .116, plate)
	block(0, .573, 0, .331, .1, .342, cloth(W.CHEST))
	block(.051, .623, 0, .289, .055, .285, dark)
	for side in SIDES:
		metal(-.173, .532, .118 * side, .074, .125, .067, rim, -.37)
		block(-.212, .479, .09 * side, .044, .09, .049, cloth(W.CHEST), .23)
	metal(.028, .589, 0, .324, .028, .375, rim)
	# Faceted enamel badge set into a gold bezel.
	var first = model.cubes.size()
	metal(.21, 0, 0, .048, .15, .15, OCHRE)
	metal(.237, 0, 0, .034, .136, .136, rim)
	metal(.256, 0, 0, .021, .108, .108, dark)
	block(.27, 0, 0, .026, .093, .093, gem, 0., 0., 0., .43, .28)
	block(.284, .009, .012, .01, .059, .056, "18b1f4" if dragon else "ff641d", 0, 0, 0, .7, .26)
	block(.292, .023, .018, .012, .025, .031, "c5ffff" if dragon else "ffeaa3", 0, 0, 0, 0, .83)
	orient(first, Vector3(0, .462, 0), Basis(Vector3.RIGHT, PI / 4))
	if parts[W.CHEST]:
		var extra = model.cubes.size()
		model.regalia(race, parts, .762, .196, W.CHEST)
		orient(extra, Vector3(-.024, .012, 0), Basis.from_scale(Vector3(.976, 1., 1.)))


func shoulders(preview):
	var choice = parts[W.SHOULDERS]
	for s in SIDES:
		if preview and s < 0:
			continue
		if not dragon and not choice:
			demon_pauldron(s)
			continue
		var root = model.cubes.size()
		var rim = trim(W.SHOULDERS)
		var base = plate if not choice else cloth(W.SHOULDERS)
		# A domed cap with continuous raised trim, fitted over the upper arm.
		metal(0, .0, 0, .275, .159, .195, armor, 0, 0, -.16)
		metal(0, .009, .04 * s, .252, .137, .182, base, 0, 0, -.33)
		metal(-.005, .073, .066 * s, .181, .034, .139, base, 0, 0, -.29)
		metal(-.012, .021, .116 * s, .136, .106, .042, base)
		if not choice:
			metal(-.018, .001, .14 * s, .054, .089, .017, "536b8e", -.21, -.18)
			metal(.017, .005, .141 * s, .014, .088, .019, "8094ab", -.21)
		metal(.049, .013, .129 * s, .057, .097, .025, armor, -.13)
		for t in SIDES:
			metal(.091 * t, .005, .108 * s, .082, .102, .047, base, .42 * t)
			metal(.11 * t, .036, .122 * s, .105, .034, .052, rim, -.58 * t)
			metal(.146 * t, -.007, .122 * s, .031, .061, .045, rim)
			metal(.121 * t, -.042, .116 * s, .067, .034, .056, rim, .57 * t)
			metal(.139 * t, -.035, .015 * s, .035, .032, .209, rim)
		metal(0, .066, .123 * s, .146, .032, .061, rim)
		metal(0, -.062, .124 * s, .202, .043, .057, rim)
		if not choice:
			metal(.002, -.085, .121 * s, .195, .014, .054, OCHRE)
		metal(-.044, .071, .126 * s, .042, .05, .068, SUN if not choice else rim, .30)
		metal(-.045, .022, .153 * s, .025, .025, .018, SUN if not choice else rim, .785)
		orient(root, Vector3(-.022, .53, s * .235), Basis(Vector3.BACK, -.15))
		if choice:
			var overlay = model.cubes.size()
			model.shoulder_piece(race, choice, .462, s, base, rim)
			var outer = Basis.from_scale(Vector3(.85, .73, .9))
			orient(overlay, Vector3(-.012, .133, s * .061), outer)


func wear(slot, preview = false):
	var first = mark()
	match slot:
		W.HEAD:
			horns()
		W.CHEST:
			breastplate()
		W.SHOULDERS:
			shoulders(preview)
		W.LEGS:
			fauld()
		W.FEET:
			boots(preview)
		W.BACK:
			wings()

	if not preview:
		model.inlay(race, parts, slot, first)


func gauntlet(at, basis):
	var first = model.cubes.size()
	block(0, 0, 0, .132, .108, .125, dark)
	metal(-.009, .0, .014, .136, .116, .119, cuff)
	for i in 3:
		metal(.038 - i * .036, .005, .069, .033, .084, .027, piping if i == 0 else cuff)
	metal(.057, -.027, .029, .05, .058, .074, cuff, .27)
	metal(-.054, 0, .015, .025, .129, .135, plate)
	if not dragon:
		metal(-.056, .0, .034, .026, .132, .116, "722331")
		for j in 3:
			metal(.039 - j * .037, .04, .075, .025, .033, .019, "ed7450", -.037, 0, -.38)
	orient(first, at, basis)


func forearm(start, end, label = ""):
	var first = model.cubes.size()
	var dir = end - start
	var axis = dir.normalized()
	var side = axis.cross(Vector3.FORWARD).normalized()
	var facing = Basis(side, axis, side.cross(axis))
	block(0, 0, 0, .117, dir.length(), .117, armor)
	metal(0, dir.length() * .145, 0, .146, dir.length() * .23, .146, trim(W.SHOULDERS))
	orient(first, (start + end) * .5, facing)
	if not label.is_empty():
		model.record(label, first, start)


func fitted_grip(name, basis):
	var joint = model.joints[name]
	var first = model.cubes.size()
	gauntlet(joint[0], basis)
	for i in range(first, model.cubes.size()):
		joint[1].append([i, model.cubes[i][0]])


func arms(weapon):
	for s in SIDES:
		block(.022, .407, .251 * s, .17, .192, .152, armor, .24)
		if dragon:
			for j in 2:
				metal(-.011 + .041 * j, .412 - j * .047, .31 * s, .101, .081, .061, "496495", .249, 0, .45)
		else:
			metal(.023, .434, .291 * s, .171, .134, .121, "531b29", .39, .14, .11)
		metal(.058, .356, .253 * s, .148, .121, .144, plate, .19)
		metal(.009, .368, .285 * s, .085, .086, .104, armor, .34)
	if weapon < 0:
		for s in SIDES:
			var palm_start = mark()
			var hand = Vector3(.237, .339 if s == 1 else .405, s * .25)
			forearm(Vector3(.05, .358, s * .25), hand)
			gauntlet(
				hand, Basis(Vector3.BACK, .23 if s == 1 else .66) * Basis(Vector3.UP, .35 if s == 1 else 2.82)
			)
			joint("hand" + str(s), palm_start, Vector3(.052, .366, s * .25))
	elif weapon in [3, 18]:
		polearm(weapon == 3)
	else:
		model.held_item(weapon, .422, false)
		var bow = weapon in [1, 35]
		var elbow = Vector3(.11, .388, -.196) if bow else Vector3(.092, .376, .252)
		forearm(elbow, model.joints.grip[0], "forearm")
		if bow:
			var knot = model.joints.string[0]
			forearm(Vector3(.047, .37, .267), knot, "off_arm")
			model.record("draw_hand", model.cubes.size(), knot)
			fitted_grip("draw_hand", Basis.IDENTITY)
		elif model.joints.has("second"):
			# The off-hand blade has its own pivot and must not be swept
			# through the leading hand by the primary grip transform.
			var second = model.joints.second
			var palm = Vector3(.322, .396, -.212)
			var delta = palm - model.cubes[second[1][0][0]][0].origin
			model.joints.grip[1].resize(model.joints.grip[1].size() - second[1].size())
			second[0] = palm
			for piece in second[1]:
				piece[1].origin += delta
				model.cubes[piece[0]][0] = piece[1]
			forearm(Vector3(.08, .362, -.241), palm, "off_arm")
			fitted_grip("second", Basis(Vector3.BACK, -.47))
		else:
			var palm = Vector3(.202, .371, -.239)
			forearm(Vector3(.052, .359, -.25), palm)
			gauntlet(palm, Basis(Vector3.UP, PI))
		fitted_grip("grip", Basis(Vector3.BACK, -.55))


func polearm(axe):
	var hand = Vector3(.289, .307, .241) if axe else Vector3(.34, .339, .179)
	var axis = (Vector3(.60, .708, -.353) if axe else Vector3(.366, .87, -.344)).normalized()
	var normal = Vector3(.405, .2, .89)
	var across = axis.cross(normal).normalized()
	var basis = Basis(across, axis, across.cross(axis))
	var offhand = hand + axis * .245
	forearm(Vector3(.024, .331, .265), hand, "forearm")
	forearm(Vector3(.121, .379, -.211), offhand, "support")
	var first = model.cubes.size()
	block(0, .209, 0, .056, .848, .056, "814521" if axe else "321623")
	for i in 7:
		var y = -.17 + i * .112
		block(0, y, .0, .065, .017, .063, "542432" if not axe else "61301f")
	metal(0, -.205, 0, .091, .048, .092, "67422e" if axe else GOLD)
	metal(0, .501, 0, .113, .052, .107, "677598" if axe else dark)
	metal(0, .556, 0, .105, .074, .101, "3f4562" if axe else "751827")
	if axe:
		axe_head()
	else:
		scythe_head()
	orient(first, hand, basis)
	gauntlet(hand, basis)
	gauntlet(offhand, basis)
	model.record("grip", first, hand)
	model.joints.support.append(offhand)
	# Blade traces follow the actual outer edge after the regrip.
	var tip = Vector3(.392, .692, 0) if axe else Vector3(.625, .526, 0)
	model.joints.grip.append(basis * tip)


func axe_head():
	# The eye and the poll run into one broad steel cheek. A stepped bit
	# thins toward both ends, with a darker heel above the haft.
	metal(-.026, .657, 0, .152, .237, .145, "424562", -.07)
	metal(-.052, .63, 0, .096, .17, .164, "737890", -.09)
	metal(-.039, .773, 0, .155, .141, .132, "717180", -.09, -.125)
	metal(-.107, .777, 0, .169, .087, .126, "777482", .11, -.15)
	metal(-.18, .744, 0, .087, .069, .11, "a5a2aa", .31, .18, -.28)
	metal(-.105, .813, 0, .144, .123, .146, "8c8998", .23, .06, .19)
	metal(-.042, .852, 0, .147, .089, .131, "a5a3b0", .18, .06, -.11)
	metal(-.118, .87, 0, .119, .057, .153, "c8c1be", .24, -.12, -.09)
	metal(-.02, .89, 0, .089, .051, .149, "ddd8d0", .23, -.05)
	metal(-.079, .571, 0, .09, .052, .177, "9da0af", -.12)
	metal(.006, .647, 0, .072, .142, .19, "57566d", -.046)
	for s in SIDES:
		metal(-.014, .71, s * .096, .042, .042, .021, "abaec0", .785)
	# Stagger the steps along the grain. Each course is a single large
	# plane under the lighter bevel, leaving a deep notch at the beard.
	metal(.144, .739, 0, .265, .267, .117, "60677b", .022, -.18, -.1)
	metal(.143, .861, 0, .271, .091, .109, "91919d", .058, -.26)
	metal(.126, .845, 0, .221, .074, .117, "8b8890", .06, -.21)
	metal(.158, .735, 0, .254, .18, .13, "6c7180", .05, -.19)
	metal(.106, .678, 0, .151, .103, .132, "606677", .04, -.18)
	metal(.185, .632, 0, .151, .115, .105, "61667e", -.19, -.19)
	metal(.223, .56, 0, .11, .113, .087, "68697a", -.33, -.18)
	metal(.249, .483, 0, .073, .104, .058, "797881", -.11, -.13, -.13)
	metal(.251, .425, 0, .04, .091, .036, "918e9b", -.12, -.19, .38)
	# Front of the blade and honed silver edge. The segments follow the
	# local cutting tangent so the outer facet catches a moving highlight.
	var edge = [
		Vector2(.23, .354),
		Vector2(.307, .439),
		Vector2(.345, .515),
		Vector2(.376, .607),
		Vector2(.392, .692),
		Vector2(.392, .778),
		Vector2(.373, .846),
		Vector2(.335, .911),
		Vector2(.283, .954)
	]
	for i in edge.size() - 1:
		var v = edge[i + 1] - edge[i]
		var t = i / 7.
		var thick = .1 + .90 * sin(t * PI)
		var width = .034 + .112 * thick
		var p = (edge[i + 1] + edge[i]) * .5
		var along = v.angle() - PI * .5
		var n = Vector2.from_angle(along)
		var q = p - n * (width * .52)
		var depth = .03 + .079 * thick
		if i == 0:
			block(q.x, q.y, 0, width * 1.18, v.length() + .03, depth, "e0d9cc", along, -.23, 1.32, .61, .27)
			continue
		var tip = -.69 if i == edge.size() - 2 else 0.
		metal(q.x, q.y, 0, width * 1.28, v.length() + .031, depth, "979aaa", along, -.39, tip)
		var w = .031 + .054 * thick
		q = p - n * (w * .38)
		block(q.x, q.y, 0, w, v.length() + .018, depth * .93, "f4ebde", along, -.48, tip, .53, .28)
		block(p.x, p.y, 0, .015, v.length() + .008, depth * .46, "fff4df", along, -.48, tip * .6, .68, .39)


func scythe_head():
	block(0, .672, 0, .109, .227, .11, "4d1028")
	metal(0, .589, 0, .143, .055, .136, GOLD)
	metal(.016, .728, 0, .148, .089, .116, "86112b", .18)
	metal(-.011, .704, 0, .082, .108, .121, "581327", -.07)
	# The spine carries the weight at the tang and tapers to a sharp tip.
	var path = [
		Vector2(-.26, .796),
		Vector2(-.19, .81),
		Vector2(-.12, .815),
		Vector2(-.039, .812),
		Vector2(.048, .814),
		Vector2(.133, .811),
		Vector2(.221, .8),
		Vector2(.306, .779),
		Vector2(.386, .747),
		Vector2(.455, .708),
		Vector2(.516, .662),
		Vector2(.566, .614),
		Vector2(.625, .526)
	]
	var thickness = [.028, .054, .091, .128, .153, .151, .143, .13, .111, .09, .064, .025]
	for i in thickness.size():
		var line = path[i + 1] - path[i]
		var p = path[i] + line * .5
		var h = thickness[i] * 1.19
		var v = Vector2(-line.y, line.x).normalized()
		var edge = p + v * (h * .5 - .008)
		var inner = p - v * (h * .5 - .012)
		var d = .023 + h * .38
		if i == 0 or i == thickness.size() - 1:
			var tilt = line.angle() - PI * .5
			var taper = 1.42 if i == 0 else -1.47
			metal(p.x, p.y, 0, h * 1.31, line.length() + .011, d, "c91221", tilt, 0, taper)
			var point = p + v * h * .24
			block(
				point.x,
				point.y,
				0,
				h * .49,
				line.length() + .012,
				d * 1.09,
				"ff7146",
				tilt,
				0,
				taper,
				.31,
				.46
			)
			continue
		metal(p.x, p.y, 0, line.length() + .008, h, d, "ab0f26" if i % 3 else "940c1f", line.angle())
		var ridge = p + v * (h * .19)
		metal(
			ridge.x,
			ridge.y,
			0,
			line.length() + .011,
			h * .58,
			d * 1.064,
			"df1924" if i % 3 else "f02120",
			line.angle(),
			0,
			-.09
		)
		metal(edge.x, edge.y, 0, line.length() + .013, .019, d * 1.102, "ff7160", line.angle())
		if h > .05:
			block(inner.x, inner.y, 0, line.length() + .004, h * .282, d * 1.053, "53102a", line.angle())
		if i in [3, 4, 5]:
			block(p.x, p.y - .023, 0, .012, .079, .098, "991127", line.angle())
	metal(.032, .739, 0, .047, .044, .124, "fa9029", PI * .25)
	metal(.031, .74, 0, .024, .024, .131, "942620", PI * .25)
