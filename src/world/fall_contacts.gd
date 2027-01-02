extends RefCounted
## World-space contacts for the retired piece only. Pivot scale, facing,
## mirrored rig proportions and the initial hit recoil are already applied.

# MeshInstance bounds include empty corners, especially around a swept wing.
# Reject clear parts cheaply. Only test the actual points of a possible contact.
static var clouds = {}


static func contact(part: MeshInstance3D, xf: Transform3D, limit: float) -> Vector3:
	if (xf * part.get_aabb()).position.y >= limit:
		return Vector3(0., limit, 0.)
	var mesh = part.mesh
	if not clouds.has(mesh):
		var points = PackedVector3Array()
		for i in mesh.get_surface_count():
			points.append_array(mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
		clouds[mesh] = points
	var axis = xf.basis.transposed().y
	var low: float = INF
	var point: Vector3 = Vector3.ZERO
	var vertices: PackedVector3Array = clouds[mesh]
	for p: Vector3 in vertices:
		var d = axis.dot(p)
		if d < low:
			low = d
			point = p
	return xf * point


static func clearance(joint, plane: float) -> float:
	var low = plane
	for part in joint.get_children():
		if part is MeshInstance3D and part.visible:
			low = minf(low, contact(part, part.global_transform, low).y)
	return plane - low


# Roll the hand onto the board before solving the elbow and the second grip.
# Local Y runs along the shaft, Z runs through the face of a shield.
static func brace(fig, h: Transform3D, slot: String, f) -> Transform3D:
	var floor_y = f.body.global_position.y
	var world = fig.global_transform
	var up: Vector3 = world.basis.transposed().y
	var height = (world * h.origin).y - floor_y
	var normal = up.normalized()
	var scale = up.length()
	var palm = height / scale
	var turn = 1. - smoothstep(37., 119., palm)
	if turn > 0.:
		var along = (world.basis.inverse() * f.direction).normalized()
		var face = -normal if f.style == &"dive" else normal
		var flat = Basis(along.cross(face), along, face)
		h.basis = h.basis.slerp(flat, turn)
	var lift = maxf(0., 34. * scale - height)
	if fig.joints.has(slot):
		var hold = h
		if slot == "shield":
			hold = h.translated_local(Vector3.BACK * (21. if fig.study else 14.))
		for part in fig.joints[slot].get_children():
			if part is MeshInstance3D and part.visible:
				lift = maxf(lift, floor_y - contact(part, world * hold * part.transform, floor_y).y)
	h.origin += normal * (lift / scale)
	return h


# Rotate a contacting extremity around its socket, keeping the root attached.
# The support of a long, slanted wing can be very far from its bounding box.
static func fold(joint, socket: Vector3, plane: float):
	var part = joint.get_child(0)
	var p = contact(part, part.global_transform, plane)
	if p.y >= plane: return
	var a = joint.to_global(socket)
	var r = p - a
	var axis = r.cross(Vector3.UP)
	if axis.length_squared() < .000001: return
	var angle = asin(clampf((plane - a.y) / r.length(), -1., 1.)) - atan2(r.y, axis.length())
	var turn = Basis(axis.normalized(), minf(angle, .55))
	joint.global_transform = Transform3D(turn, a - turn * a) * joint.global_transform


# Loose fabric bunches up under the body. Keep its upper edge pinned rather
# than letting a cape or tunic lift a fallen soldier off the board.
static func drape(joint, plane: float):
	var depth = clearance(joint, plane)
	if depth <= 0.: return
	var high = plane
	for part in joint.get_children():
		high = maxf(high, (part.global_transform * part.get_aabb()).end.y)
	var ratio = maxf(.08, (high - plane) / (high - plane + depth))
	var xf = joint.global_transform
	xf.basis = xf.basis.scaled(Vector3(1., ratio, 1.))
	xf.origin.y = plane + (xf.origin.y - plane + depth) * ratio
	joint.global_transform = xf


# If an elbow or helmet stopped the body first, leave the boots planted.
# Re-solve the knees from the new ankle sockets without stretching the feet.
static func plant(fig, plane, lift):
	var normal = fig.global_transform.basis.transposed().y
	for label in ["leg1", "leg-1"]:
		var joint = fig.joints[label]
		var low = plane + lift
		for part in joint.get_children():
			if part.visible:
				low = minf(low, contact(part, part.global_transform, low).y)
		if low <= plane: continue
		var local = joint.transform.translated(-normal * (low - plane) / normal.length_squared())
		fig.pose(label, fig.transform * local * fig.transform.affine_inverse())


static func settle(f, fig, pivot, u):
	var plane = f.body.global_position.y
	# Allow a small downward correction after the last rebound as well.
	var low = plane + 16. * f.unit_scale * smoothstep(.68, .81, u)
	for label in fig.joints:
		var joint = fig.joints[label]
		if not joint.visible or label in ["cape", "skirt", "skiff"]: continue
		low -= clearance(joint, low)
	var lift = plane - low
	pivot.global_position.y += lift
	if fig.wears_boots() and lift > .0001:
		plant(fig, plane, minf(lift, 55. * f.unit_scale))
		var extra = 0.
		for label in ["leg1", "leg-1", "shin1", "shin-1", "thigh1", "thigh-1"]:
			if fig.joints.has(label):
				extra += clearance(fig.joints[label], plane - extra)
		pivot.global_position.y += extra
	for label in ["cape", "skirt"]:
		if fig.joints.has(label):
			drape(fig.joints[label], plane)
	if fig.joints.has("skiff"):
		fig.joints.skiff.global_position.y += clearance(fig.joints.skiff, plane)
