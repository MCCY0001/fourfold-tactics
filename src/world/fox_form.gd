extends Node3D

# Bell's four-legged form. Local +X points along the escape path.
var legs = []
var tail = Node3D.new()
var head = Node3D.new()
var paint = {}
const COAT = "eee7ff"
const LIGHT = "fff9ee"
const SHADOW = "a090bb"
const INK = "382239"
const SCARF = "00a8a8"


func piece(parent, shape, center, size, tint, angle = 0.):
	var part = MeshInstance3D.new()
	part.mesh = shape
	if not paint.has(tint):
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(tint)
		material.roughness = .76
		paint[tint] = material
	part.material_override = paint[tint]
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	part.transform = Transform3D(Basis(Vector3.BACK, angle) * Basis.from_scale(size), center)


func oval(parent, center, size, tint, angle = 0.):
	var shape = SphereMesh.new()
	shape.radial_segments = 9
	shape.rings = 5
	piece(parent, shape, center, size, tint, angle)


func point(parent, center, size, tint, angle):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 5
	mesh.top_radius = .012
	mesh.bottom_radius = .52
	mesh.height = 1.
	piece(parent, mesh, center, size, tint, angle)


func _ready():
	oval(self, Vector3.ZERO, Vector3(.54, .28, .26), COAT)
	oval(self, Vector3(.12, -.044, 0), Vector3(.29, .27, .24), LIGHT)
	for x in [-1, 1]:
		for z in [-1, 1]:
			var leg = Node3D.new()
			add_child(leg)
			legs.append(leg)
			leg.position = Vector3(.153 * x, -.037, .074 * z)
			oval(leg, Vector3(0, -.066, 0), Vector3(.113, .19, .1), COAT)
			oval(leg, Vector3(.019, -.156, 0), Vector3(.115, .079, .091), SHADOW)
	add_child(tail)
	tail.position = Vector3(-.17, .016, 0)
	oval(tail, Vector3(-.188, .029, 0), Vector3(.46, .235, .248), SHADOW, -.16)
	oval(tail, Vector3(-.30, .067, 0), Vector3(.392, .237, .244), COAT, -.38)
	point(tail, Vector3(-.485, .17, 0), Vector3(.209, .305, .199), LIGHT, .91)
	oval(self, Vector3(.153, .103, 0), Vector3(.233, .202, .316), SCARF, -.5)
	add_child(head)
	head.position = Vector3(.235, .192, 0)
	oval(head, Vector3.ZERO, Vector3(.329, .296, .374), COAT)
	oval(head, Vector3(.119, -.052, 0), Vector3(.242, .126, .217), LIGHT)
	oval(head, Vector3(.225, -.025, 0), Vector3(.062, .057, .073), INK)
	for s in [-1, 1]:
		point(head, Vector3(-.059, .15, s * .102), Vector3(.152, .245, .16), COAT, .34)
		point(head, Vector3(-.019, .158, s * .102), Vector3(.087, .166, .112), "df8c88", .34)
		oval(head, Vector3(.118, .028, s * .122), Vector3(.055, .086, .049), INK, -.16)
		oval(head, Vector3(.135, .04, s * .132), Vector3(.02, .024, .023), "ffcc39")
		oval(head, Vector3(.077, -.019, s * .163), Vector3(.079, .022, .025), "e14639", -.26)
		point(head, Vector3(-.08, -.045, s * .139), Vector3(.125, .205, .109), LIGHT, 1.62)


func escape(u, side):
	var t = smoothstep(.43, 1., u)
	var stride = TAU * (u - .43) * 6.8
	rotation.y = (.44 if side < 0 else PI - .44) + .23 * sin(t * TAU)
	position = Vector3(-side * (4.9 * t * t), .239 + .119 * absf(sin(stride)), -2.45 * t * t)
	scale = Vector3.ONE * (.01 + .96 * smoothstep(.23, .38, u))
	rotation.z = .13 * cos(stride)
	head.rotation.z = .14 * sin(stride + .36)
	tail.rotation.z = -.26 + .32 * sin(stride - .45)
	tail.rotation.y = .23 * cos(stride * .51)
	for i in 4:
		legs[i].rotation.z = (.35 if i < 2 else -.35) + .89 * sin(stride + (PI if i in [0, 3] else 0.))
