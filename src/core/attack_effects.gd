extends RefCounted
## A single overload is paid for once. Independent effects coexist, duplicate
## effects take the greatest value. Empty means no overload is available.

static func resolve(g, u):
	if u.exhaust or u.overloaded == g.turn:
		return {}
	var native = u.get("over", g.C[u.k].get("over", {}))
	# The workshop grants a shot to machines and armed buildings. A gunner
	# who already has a shot also receives the workshop's armor on firing.
	var grants = u.k in g.MACHINES or (u.k in g.DB.BUILDINGS and g.C[u.k].atk > 0)
	var workshop = (grants or not native.is_empty() or u.salvo) and g.neighbors(u, 51)
	if not workshop and not u.salvo:
		return native
	var result = native.duplicate()
	if workshop:
		if grants:
			merge(result, g.C[51].grant_over)
		merge(result, g.C[51].on_over)
	if u.salvo:
		merge(result, g.C[52].over)
		if g.beside(u, true):
			merge(result, g.C[52].near_building)
	return result


static func merge(result, source):
	for key in source:
		result[key] = maxi(result.get(key, 0), source[key])


static func summary(effects):
	var labels = PackedStringArray()
	if effects.has("damage"):
		labels.append("伤害 +%d" % effects.damage)
	if effects.has("splash"):
		labels.append("溅射 %d" % effects.splash)
	if effects.has("armor"):
		labels.append("护甲 %d" % effects.armor)
	if effects.has("repair"):
		labels.append("毁建筑回血 %d" % effects.repair)
	if effects.has("withdraw"):
		labels.append("移步 %d" % effects.withdraw)
	return " · ".join(labels)


static func short_label(effects):
	return "超载 +%d" % effects.damage if effects.has("damage") else "超载"

