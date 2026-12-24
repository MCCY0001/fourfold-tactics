extends "res://src/ui/hud.gd"
## A separate canvas item lets all card drawing commands share the same
## burn front. Sparks only use the surrounding HUD, never the hand slots.
var card_id
const FACE = Rect2(-126, -168, 252, 336)


func _ready():
	super()
	mouse_filter = MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/cinder.gdshader")
	hide()


func reveal(k, pos, stretch, angle, progress):
	position = pos
	scale = stretch
	rotation = angle
	card_id = k
	material.set_shader_parameter("progress", progress)
	show()
	queue_redraw()


func _draw():
	full_card(card_id, FACE, true, 1., true)
