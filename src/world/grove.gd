@tool
extends Node3D
## Geometry is shared by all three layouts. The forecourt and the north
## gallery follow the short board's last row. Water outlets move with them.
const PAINT = preload("res://assets/grove/materials.png")
const LEAVES = preload("res://assets/grove/leaves.png")
const EARTH = preload("res://shaders/grove.gdshader")
const RIVER = preload("res://shaders/grove_water.gdshader")
static var maps = {}
var land = ShaderMaterial.new()
var water = ShaderMaterial.new()


func _ready():
	land.shader = EARTH
	water.shader = RIVER
	for child in get_children():
		if child is MeshInstance3D:
			child.material_override = water if child == $Stream else land
	if Engine.is_editor_hint():
		fit(4.5)


func fit(half_depth, ground = null, prop = null):
	var key = roundi(100. * half_depth)
	if not maps.has(key):
		var wall = load("res://assets/realms/0-%d.res" % key)
		maps[key] = {
			"wall": wall,
			"sun": ImageTexture.create_from_image(wall.get_meta("sky_depth")),
			"pond": ImageTexture.create_from_image(wall.get_meta("ponds"))
		}
	var atlas = maps[key]
	var full = half_depth > 4.
	$Sidewalls.mesh = atlas.wall.get_meta("center") if full else atlas.wall
	$Extensions.mesh = atlas.wall if full else null
	$Extensions.visible = full
	$SouthQuay.position.z = half_depth - 4.5
	$NorthStands.position.z = 4.5 - half_depth
	for material in [land, water, ground]:
		if material:
			material.set_shader_parameter("grove_paint", PAINT)
			material.set_shader_parameter("grove_leaves", LEAVES)
			material.set_shader_parameter("grove_depth", atlas.sun)
	water.set_shader_parameter("reflections", atlas.pond)
	water.set_shader_parameter("grove_extent", half_depth)
	if prop:
		prop.set_shader_parameter("sky_depth", atlas.sun)


func animate(time, enabled):
	land.set_shader_parameter("wind", time)
	land.set_shader_parameter("animated", enabled)
	water.set_shader_parameter("wind", time)
