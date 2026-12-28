@tool
extends Node3D
## The permanent province meshes live in the packed scene. Each instance
## receives new materials and a clock. Only the forecourt and gallery slide
## when the formation contracts. Never scale soldiers or buildings here.
const PAINT = preload("res://assets/grove/materials.png")
const LEAVES = preload("res://assets/grove/leaves.png")
const SURFACES = preload("res://assets/realms/finishes.png")
const SEASONS = preload("res://assets/realms/seasons.png")
const LAND = preload("res://shaders/region.gdshader")
const WATER = preload("res://shaders/region_water.gdshader")
@export_range(1, 7) var region_id = 1
@export var sunlight_direction = Vector3(-.4, .86, .31)
@export_group("Palette")
@export var high_sky = Color("8ab6d2")
@export var horizon = Color("f8e2b7")
@export var fill = Color("7888aa")
@export var sunlight = Color("ffdda4")
@export var inlet = Color("1c4e6a")
@export var shoal = Color("6da8ab")
@export_group("Local light")
@export var lamp_west = Vector3(-6, .5, .5)
@export var lamp_east = Vector3(6, .5, .5)
@export var lamp_color = Color("ffd186")
@export_range(0., 1.) var strength = .18
var vents = []
var land = ShaderMaterial.new()
var water = ShaderMaterial.new()


func _ready():
	land.shader = LAND
	water.shader = WATER
	for part in get_children():
		if part is MeshInstance3D:
			part.material_override = water if part == $Water else land
			if part.mesh and part.mesh.has_meta("vents"):
				vents.append_array(part.mesh.get_meta("vents"))
	if Engine.is_editor_hint():
		var wall = load("res://assets/realms/%d-450.res" % region_id)
		fit(4.5, prepare(wall))


static func prepare(wall):
	return {
		"wall": wall,
		"sun": ImageTexture.create_from_image(wall.get_meta("sky_depth")),
		"pond": ImageTexture.create_from_image(wall.get_meta("ponds"))
	}


func fit(half_depth, atlas, ground = null, prop = null):
	var full = half_depth > 4.
	$Sidewalls.mesh = atlas.wall.get_meta("center") if full else atlas.wall
	$Extensions.mesh = atlas.wall if full else null
	$Extensions.visible = full
	$Forecourt.position.z = half_depth - 4.5
	$Gallery.position.z = 4.5 - half_depth
	for mat in [land, water, ground]:
		if mat == null:
			continue
		mat.set_shader_parameter("grove_paint", PAINT)
		mat.set_shader_parameter("grove_leaves", LEAVES)
		mat.set_shader_parameter("province_finish", SURFACES)
		mat.set_shader_parameter("grove_depth", atlas.sun)
		mat.set_shader_parameter("sun_axis", sunlight_direction)
	for mat in [land, water]:
		mat.set_shader_parameter("biome", region_id)
		mat.set_shader_parameter("horizon", horizon)
		mat.set_shader_parameter("high_sky", high_sky)
		mat.set_shader_parameter("key_light", sunlight)
		mat.set_shader_parameter("fill_light", fill)
		mat.set_shader_parameter("reflections", atlas.pond)
	land.set_shader_parameter("seasons", SEASONS)
	land.set_shader_parameter("west", lamp_west)
	land.set_shader_parameter("east", lamp_east)
	land.set_shader_parameter("lamp_color", lamp_color)
	land.set_shader_parameter("strength", strength)
	water.set_shader_parameter("reach", half_depth)
	water.set_shader_parameter("inlet", inlet)
	water.set_shader_parameter("shoal", shoal)
	if prop:
		prop.set_shader_parameter("sky_depth", atlas.sun)


func animate(t, enabled):
	land.set_shader_parameter("animated", enabled)
	land.set_shader_parameter("wind", t)
	water.set_shader_parameter("wind", t)
