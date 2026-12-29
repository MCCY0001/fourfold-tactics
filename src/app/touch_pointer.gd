extends RefCounted

## Convert one touch stream to the pointer events used by the board and the deck editor.
## Positions already use the viewport's logical coordinates, including letterboxing.
const OUTSIDE = Vector2(-1000, -1000)
const HOLD_MS = 440
const SLOP = 24.
var active := -1
var position := OUTSIDE
var origin := OUTSIDE
var started_ms := 0
var subject = {}
# The drag origin stays fixed even when the pointer crosses another actor.
var unit_drag = {}
var actionable = false
var board_press := false
var fingers := {}
var pinching := false
var span := 0.
var center := Vector2.ZERO


func reset():
	unit_drag = {}
	fingers.clear()
	pinching = false
	clear_press()


func clear_press():
	board_press = false
	active = -1
	position = OUTSIDE
	subject = {}
	actionable = false


# Only the battlefield can claim a second finger. A card drag keeps
# ownership of its original pointer even when it crosses onto the board.
func camera_gesture(event, on_board, change_view):
	if not pinching and not board_press and active >= 0:
		return false
	if event is InputEventScreenTouch:
		if event.pressed and (on_board or board_press or pinching):
			fingers[event.index] = event.position
			board_press = true
			if fingers.size() == 2 and not pinching:
				pinching = true
				clear_press()
				var pair = fingers.values()
				center = (pair[0] + pair[1]) * .5
				span = maxf(16., pair[0].distance_to(pair[1]))
			elif fingers.size() > 2:
				span = 0.
		elif not event.pressed:
			fingers.erase(event.index)
			if pinching:
				# Until every finger lifts, never convert a gesture back to a tap.
				span = 0.
				if fingers.is_empty():
					reset()
				return true
	elif event.index in fingers:
		fingers[event.index] = event.position
		if pinching and span > 0. and fingers.size() == 2:
			var pair = fingers.values()
			var next_center = (pair[0] + pair[1]) * .5
			var next_span = maxf(16., pair[0].distance_to(pair[1]))
			change_view.call(center, next_center, next_span / span)
			span = next_span
			center = next_center
	return pinching


func translate(event):
	if event is InputEventScreenTouch:
		if event.pressed:
			if active != -1:
				return null
			active = event.index
			origin = event.position
			started_ms = Time.get_ticks_msec()
		elif event.index != active:
			return null
		var tap = InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = event.pressed
		tap.position = event.position
		tap.global_position = event.position
		tap.button_mask = MOUSE_BUTTON_MASK_LEFT if event.pressed else 0
		tap.double_click = event.double_tap
		tap.canceled = event.canceled
		position = tap.position
		if not event.pressed:
			reset()
		return tap
	if event is InputEventScreenDrag and event.index == active:
		var move = InputEventMouseMotion.new()
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		move.position = event.position
		move.global_position = event.position
		move.relative = event.position - position
		position = event.position
		return move
	return null


func page_step(end: Vector2):
	var delta = end-origin
	if absf(delta.x) < 90. or absf(delta.x) < absf(delta.y)*1.5:
		return 0
	return 1 if delta.x < 0. else -1


func is_holding():
	# Once held, moving the finger must never start a drag or commit a tap.
	return active >= 0 and not subject.is_empty() and not subject.has("aim") and not subject.has("page") and Time.get_ticks_msec() - started_ms >= HOLD_MS
