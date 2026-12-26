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
var actionable = false


func reset():
	active = -1
	position = OUTSIDE
	subject = {}
	actionable = false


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


func is_holding():
	# Once held, moving the finger must never start a drag or commit a tap.
	return active >= 0 and not subject.is_empty() and not subject.has("aim") and Time.get_ticks_msec() - started_ms >= HOLD_MS
