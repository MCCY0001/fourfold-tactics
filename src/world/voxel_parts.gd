extends RefCounted
## Local +X is forward. Append a batch of beveled solids before recording a joint.
var model


# The material rounds the edges in world units. Tapers move the actual
# vertices, so the silhouette changes even against an empty background.
func block(x, y, z, w, h, depth, color, angle = 0., taper = 0., top = 0., polish = 0., glow = 0.):
	var basis = Basis(Vector3.BACK, angle).scaled_local(Vector3(w, h, depth))
	var xf = Transform3D(basis, Vector3(x, y, z))
	model.cubes.append([xf, Color(color), Color(taper, top, glow, polish)])


func metal(x, y, z, w, h, depth, color, angle = 0., taper = 0., top = 0.):
	block(x, y, z, w, h, depth, color, angle, taper, top, .82)


func yaw(angle):
	var xf = model.cubes[-1][0]
	xf.basis = Basis(Vector3.UP, angle) * xf.basis
	model.cubes[-1][0] = xf


func orient(first, origin, basis):
	var space = Transform3D(basis, origin)
	for i in range(first, model.cubes.size()):
		model.cubes[i][0] = space * model.cubes[i][0]


func mark():
	return model.cubes.size()


func joint(label, first, center):
	model.record(label, first, center)


# Fit a rigid bar, tassel, or quill between two sockets.
func bar(a, b, width, depth, dye, flare = 0., shine = 0., glow = 0.):
	var along = b - a
	var axis = along.normalized()
	var normal = Vector3.BACK if absf(axis.z) < .96 else Vector3.RIGHT
	var side = axis.cross(normal).normalized()
	var xf = Transform3D(Basis(side * width, along, side.cross(axis) * depth), (a + b) * .5)
	model.cubes.append([xf, Color(dye), Color(0., flare, glow, shine)])


func jewelcut(at, size, dye, glow = .45):
	block(at.x, at.y, at.z, size, size, size, dye, PI * .25, 0., 0., .53, glow)


func panel(first, origin, angle):
	orient(first, origin, Basis(Vector3.UP, angle))


# The same woven device on the lion standard and the royal muster.
func lion(top, step):
	const ROWS = [
		"..##....#.", "..####..##", ".####..##.", "..###..##.", "#..###..#.",
		".########.", "...#######", "..##.###..", ".##...##..", ".#....###.", "##.....###"
	]
	for y in ROWS.size():
		for x in ROWS[y].length():
			if ROWS[y][x] == "#":
				block(top.x + (x - 4.5) * step.x, top.y - y * step.y, top.z, step.x, step.y, .021, "fff5dc")
