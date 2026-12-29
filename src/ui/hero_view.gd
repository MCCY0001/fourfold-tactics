extends RefCounted
## Shared camera for the hall and deck collection. All positions are in letterboxed
## viewport coordinates, the same logical space as the other menu controls.
const RECT = Rect2(437, 183, 536, 554)
const DECK_RECT = Rect2(34, 166, 332, 370)
const DEFAULT_ANGLE = -.8
const HEIGHT = 1.68
var angle = DEFAULT_ANGLE
var pitch = .205
var zoom = 1.
var focus = Vector2.ZERO
var manual = false
var fingers = {}
var mouse_drag = false
var mouse_at = Vector2.ZERO
# Use the radial envelope at a few elevations, computed only on a change
# of model. A full turn then has constant framing even for long weapons.
const CENTER = Vector3(0., .65, 0.)
const SAMPLES = 7
const INTERVAL = .20
var spans = PackedFloat32Array()
var span:
	get:
		if spans.is_empty():
			return HEIGHT
		var at = absf(pitch) / INTERVAL
		var i = mini(SAMPLES - 2, floori(at))
		return lerpf(spans[i], spans[i + 1], at - i)


func fit(statue, area = RECT):
	spans.clear()
	if DisplayServer.get_name() == "headless":
		return
	spans.resize(SAMPLES)
	spans.fill(1.57)
	var aspect = area.size.x / area.size.y
	var bounds = PackedVector2Array()
	if statue.has_meta("sculpt"):
		bounds = statue.get_meta("sculpt").envelope(statue.scale)
	for i in (0 if statue.has_meta("sculpt") else statue.multimesh.instance_count):
		var local = statue.multimesh.get_instance_transform(i)
		var p = local.origin * statue.scale - CENTER
		var half = (local.basis.x.abs() + local.basis.y.abs() + local.basis.z.abs()) * statue.scale.abs() * .5
		bounds.append(Vector2(absf(p.y) + half.y, Vector2(absf(p.x) + half.x, absf(p.z) + half.z).length()))
	for i in SAMPLES:
		var up = Vector2.from_angle(i * INTERVAL)
		var limit = 0.
		for ext in bounds:
			limit = maxf(limit, maxf(up.dot(ext), ext.y / aspect))
		spans[i] = maxf(spans[i], 2.055 * limit + .024)


func cancel():
	fingers.clear()
	mouse_drag = false


func reset():
	cancel()
	angle = DEFAULT_ANGLE
	pitch = .205
	focus = Vector2.ZERO
	zoom = 1.
	manual = false


func rotate(delta):
	if delta.is_zero_approx():
		return
	manual = true
	angle = wrapf(angle + delta.x * TAU / RECT.size.x, -PI, PI)
	pitch = clampf(pitch + delta.y * 2.1 / RECT.size.y, -.39, 1.07)


func magnify(factor, before, after):
	manual = true
	# Anchor the point beneath the cursor or between the two fingertips.
	var from = (before - RECT.get_center()) / RECT.size.y
	var to = (after - RECT.get_center()) / RECT.size.y
	var old = zoom
	zoom = clampf(zoom * factor, 1., 3.)
	var limit = Vector2(.61, .65) * (1. - 1. / zoom)
	focus = (focus + span * (from / old - to / zoom)).clamp(-limit, limit)


func mouse(e):
	if e is InputEventMouseMotion:
		if not mouse_drag:
			return false
		if (e.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			mouse_drag = false
			return false
		rotate(e.position - mouse_at)
		mouse_at = e.position
		return true
	if e is InputEventMagnifyGesture and RECT.has_point(e.position):
		magnify(e.factor, e.position, e.position)
		return true
	if not e is InputEventMouseButton:
		return false
	if e.button_index == MOUSE_BUTTON_LEFT and (not e.pressed or e.canceled):
		var active = mouse_drag
		mouse_drag = false
		return active
	if not e.pressed or not RECT.has_point(e.position):
		return false
	if e.button_index == MOUSE_BUTTON_LEFT:
		if e.double_click:
			reset()
		else:
			mouse_drag = true
			mouse_at = e.position
		return true
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var direction = 1. if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.
		magnify(pow(1.16, direction * (e.factor if e.factor > 0 else 1.)), e.position, e.position)
		return true
	return false


func touch(e):
	if e is InputEventScreenTouch:
		if e.canceled:
			var held = fingers.has(e.index)
			if held:
				cancel()
			return held
		if not e.pressed:
			return fingers.erase(e.index)
		# Do not steal the first press on a button. During a gesture
		# consume extra fingers so they cannot operate a wardrobe slot.
		if fingers.is_empty() and not RECT.has_point(e.position):
			return false
		if fingers.size() >= 2:
			return true
		if fingers.is_empty() and e.double_tap:
			reset()
		fingers[e.index] = e.position
		return true
	if not fingers.has(e.index):
		return false
	var previous = fingers[e.index]
	fingers[e.index] = e.position
	if fingers.size() == 1:
		rotate(e.position - previous)
	else:
		var keys = fingers.keys()
		var other = fingers[keys[1] if keys[0] == e.index else keys[0]]
		var old_gap = maxf(12., other.distance_to(previous))
		var gap = maxf(12., other.distance_to(e.position))
		magnify(gap / old_gap, (previous + other) * .5, (e.position + other) * .5)
	return true


# Project the model origin onto the same orthographic plane as the feet.
func floor_point(area):
	return area.get_center() + Vector2(-focus.x, CENTER.y*cos(pitch) - focus.y) * area.size.y * zoom / span


func apply(camera, statue):
	statue.rotation.y = angle - (.63 if statue.has_meta("sculpt") else 0.)
	camera.size = span / zoom
	camera.rotation = Vector3(-pitch, 0, 0)
	camera.position = CENTER + camera.basis * Vector3(focus.x, -focus.y, 3.6)
