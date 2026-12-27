extends Node3D
## Physical objectives share the tile coordinate system with the figures.
## The battle owns availability. Only the contact cues start transient effects.
const R = preload("res://src/core/realm_event.gd")
const Mason = preload("res://src/world/stonework.gd")
const BRASS = Color("eda445")
const GOLD = Color("ffe489")
const IRON = Color("364058")
const UP = Vector3.UP
var tiles = {}
var pulses = []
var fading = []
var models = {}


func trigger(kind, z, now, dest = -1):
	pulses.append({"kind":kind, "z":z, "start":now, "dest":dest})


func pulse_age(z, now):
	for i in range(pulses.size()-1,-1,-1):
		if pulses[i].z == z:
			return now-pulses[i].start
	return 2.


func occupant(m,z):
	for task in m.cues:
		var event = task.event
		if event.t=="arrival" and event.has("move") and event.z==z:
			return null
		if event.t=="impact" and event.has("landing") and event.z==z and event.landing in m.DB.ARMY:
			return null
	return m.g.units.get(z)


func spent(m, z, u):
	var g = m.g
	var uses = g.realm.used
	match g.terrain:
		R.SOUL: return z in uses and not m.cues.any(func(c): return c.event.z == z and c.event.get("source") == "魂火")
		R.DRUM: return z in uses and not m.cues.any(func(c): return c.event.get("drum",false) and c.event.origin == z)
		R.FLAG: return u != null and u.id in uses and not m.cues.any(func(c): return c.event.z == z and c.event.get("flag",false))
		R.RAIL: return u != null and u.id in uses
		R.MIRROR: return g.side in uses
	return false


func update(m):
	var g = m.g
	var theme = m.scenery
	var now = m.tick
	var active = g.grass if theme == R.GROVE else g.realm.cells
	var pending = g.sprouts if theme == R.GROVE else g.realm.forecast
	while not pulses.is_empty() and now-pulses.front().start > .84:
		pulses.pop_front()
	for z in tiles.keys():
		if z in active or z in pending:
			continue
		var old = tiles[z]
		tiles.erase(z)
		if m.animals and old.base.visible:
			fading.append([old,now,old.base.scale,old.base.position])
		else:
			old.node.queue_free()
	for i in range(fading.size()-1,-1,-1):
		var entry = fading[i]
		var age = now-entry[1]
		if age >= .53 or not m.animals:
			entry[0].node.queue_free()
			fading.remove_at(i)
		else:
			retire(entry[0],theme,smoothstep(0.,.53,age),entry[2],entry[3])
	for z in active + pending:
		var preview = z in pending
		var u = occupant(m,z)
		var used = not preview and spent(m,z,u)
		var key = 1 if preview else (2 if used else 0)
		var tile = tiles.get(z)
		if not tile:
			var node = Node3D.new()
			node.position = Vector3(z%9-4,0,int(z/9)-4)*m.spacing.x + UP*.018
			node.scale = Vector3.ONE*m.spacing.x
			add_child(node)
			tile = {"node":node,"key":-1,"start":now,"occupied":false,"claimed":now-1.}
			tiles[z] = tile
		if tile.key != key:
			if tile.key == 1 or tile.key == 2:
				tile.start = now
			tile.resuming = tile.key == 2
			tile.opening = tile.key == 1
			tile.key = key
			if not key in models:
				models[key] = make(m.rim,theme,preview,used and theme != R.SOUL)
			for child in tile.node.get_children():
				tile.node.remove_child(child)
				child.queue_free()
			tile.base = m.rim.instance(models[key][0])
			tile.node.add_child(tile.base)
			if models[key].size()>1:
				tile.part = m.rim.instance(models[key][1])
				tile.base.add_child(tile.part)
				if theme==R.MIRROR: tile.part.position.y = .35
			if theme==R.RAIL and g.realm.exit_at(theme,z)<z:
				tile.node.rotation.y = PI
		var age = pulse_age(z,now)
		var clock = now+z if m.animals else 0.
		var grow = maxf(.04,smoothstep(0.,.42,now-tile.start)) if m.animals else 1.
		var scale0 = 1.
		if preview and theme != R.GROVE:
			scale0 = .67 + .035*sin(clock*3.)
		elif tile.opening:
			var dormant = [.29,.13,.28,.5,.55,.64,.42,.11][theme]
			scale0 = lerpf(.67,1.,grow) if theme!=R.GROVE else 1.
			grow = lerpf(dormant,1.,grow)
		elif tile.resuming and not used:
			grow = .78+.22*grow
		var anchor = Vector3.ZERO
		if theme in [R.DRUM,R.FLAG,R.SOUL,R.MIRROR]:
			if tile.occupied != (u != null):
				tile.occupied = u != null
				tile.claimed = now
			var amount = smoothstep(0.,.17,now-tile.claimed) if m.animals else 1.
			if not tile.occupied:
				amount = 1.-amount
			anchor = Vector3(.36 if z%9<=4 else -.36,0.,.092)*amount
			scale0 *= 1.-.29*amount
		var base = tile.base
		base.position = anchor
		base.scale = Vector3(scale0,scale0*grow,scale0)
		if preview and theme != R.GROVE:
			forecast_pose(tile,theme,clock,grow)
			continue
		var wave = maxf(0.,1.-age/.63)
		match theme:
			R.GROVE:
				# Shear the tops while roots stay planted at the four edges.
				base.basis = Basis.IDENTITY
				base.basis.y = Vector3(.61*wave*sin(age*19.),grow,.23*wave*sin(age*27.))
			R.DRUM:
				base.rotation.y = -.62*(1.-grow)
				var beat = cos(age*22.)*wave if used else 0.
				base.scale.y *= 1.-beat*.23
				tile.part.rotation.z = -beat*.53 if used else .1*sin(clock*5.)
				tile.part.position.y = -.043*beat if used else .015*sin(clock*5.)
			R.FLAG:
				tile.part.position.y = -.19 if used else .021*sin(clock*3.6)+wave*.10
				tile.part.scale.x = maxf(.03,grow)
				tile.part.rotation.y = .16*sin(clock*4.) + .7*wave
			R.SOUL:
				base.visible = not used or age<.51
				if used:
					var pull = smoothstep(0.,.51,age)
					var heart = Vector3(.29, .065, .38)
					base.position = anchor.lerp(heart,pull)+UP*.47*sin(pull*PI)
					base.scale *= maxf(.01,1.-pull*pull)
				tile.part.position.y = .05*sin(clock*3.)
				tile.part.rotation.y = clock*2.
			R.MIRROR:
				tile.part.rotation.z = clock*.9
				base.rotation.x = -PI*.45*(1.-grow)
				base.scale.x *= 1.+.21*wave*sin(age*20.)
			R.ICE:
				tile.part.scale.y = grow+wave*1.2
				base.scale.x *= .65+.35*grow
				base.scale.z *= .65+.35*grow
			R.FIRE:
				tile.part.scale.y = 1.+.23*sin(clock*7.)+wave*2.1
				tile.part.rotation.y = clock
			R.RAIL:
				base.scale.x *= maxf(.03,grow)
				tile.part.position.x = .055*sin(clock*4.)


# Each dormant object has a different silhouette, readable even without motion.
func forecast_pose(tile,theme,t,grow):
	var base = tile.base
	var part = tile.part
	match theme:
		R.DRUM:
			base.scale.y *= .42
			part.rotation.z = .46
			part.position.y = -.13
		R.FLAG:
			part.scale.x = .12
			base.scale.y *= .55
		R.SOUL:
			part.scale = Vector3.ONE * (.42+.08*sin(t*4.))
			part.position.y = .06
		R.FIRE, R.ICE:
			part.scale.y = .13 if theme == R.ICE else .28+.11*sin(t*5.)
			base.scale.x = grow*(.48 if theme == R.ICE else .82)
		R.RAIL:
			base.scale.x = maxf(.04,.46*grow)
			part.position.y = -.06
		R.MIRROR:
			base.rotation.x = -PI*.47
			base.position.y += .15*grow
			part.rotation.z = t*.41


# Use the retiring instance, never the new tile at the same coordinates.
func retire(tile,theme,t,size0,at):
	var base = tile.base
	var left = maxf(.004,1.-t)
	base.scale = size0 * left
	match theme:
		R.GROVE:
			base.scale = Vector3(1.,left,1.)
			base.rotation.z = .48*t
		R.ICE:
			base.scale = size0 * Vector3(1.+.19*t,left*left,1.+.19*t)
			tile.part.position.y = .12*sin(t*PI)
		R.FIRE:
			tile.part.scale.y = left*left
			base.position.y = -.035*t
		R.SOUL:
			base.position = at+Vector3(.14*sin(t*TAU),.62*t,0.)
			tile.part.rotation.y = t*4.
		R.FLAG:
			tile.part.scale.x = left*left
			base.scale = size0 * Vector3(1.,left,1.)
		R.RAIL:
			base.scale = size0 * Vector3(left,1.,1.)
			base.position.x = -.34*t
		R.DRUM:
			tile.part.position.y = .27*sin(t*PI)
			base.scale.y *= 1.+.25*sin(t*PI)
			base.rotation.y = t*1.1
		R.MIRROR:
			base.rotation.x = -PI*.5*t
			base.scale.x *= 1.+sin(PI*t)
			tile.part.rotation.z = TAU*t


func make(rim,theme,preview,used):
	var b = Mason.new(251+theme)
	var part = Mason.new(578+theme)
	var ink = Color("7992a5") if used else Color(R.COLORS[theme])
	if preview:
		ink = ink.lerp(Color("92a5b7"),.55)
	var trim = IRON if used or preview else BRASS
	var light = Color("b7cbcd") if used else GOLD
	match theme:
		R.GROVE:
			rim.grass_tile(b,Vector3.ZERO,1.,not preview)
			return [b.finish()]
		R.DRUM:
			b.beam(UP*.01,UP*.18,.217,.255,Color("632433") if used else Color("ae2522"),16)
			b.beam(UP*.18,UP*.36,.255,.218,Color("70312a") if used else Color("ea452b"),16)
			for y in [.04,.33]:
				b.beam(UP*y,UP*(y+.037),.243,.243,trim,16)
			b.beam(UP*.36,UP*.379,.213,.211,light,16)
			b.beam(UP*.379,UP*.385,.09,.09,ink,12)
			for i in 12:
				var p = Vector3.RIGHT.rotated(UP,i*TAU/12.)
				b.beam(p*.224+UP*.067,p*.251+UP*.19,.013,.016,light,5)
				b.beam(p*.251+UP*.19,p*.224+UP*.33,.016,.013,light,5)
			for s in [-1,1]:
				var head = Vector3(.089*s,.475,.012*s)
				part.beam(Vector3(.32*s,.39,.13*s),head,.019,.016,Color("743839"))
				part.crag(head-UP*.045,Vector3(.061,.101,.058),light)
		R.FLAG:
			b.slab(UP*.08,Vector3(.33,.08,.27),IRON)
			b.beam(Vector3.ZERO,UP*.795,.039,.023,trim)
			b.beam(UP*.76,UP*.91,.082,.001,light,5)
			part.kind = 7
			for i in 5:
				var a = Vector3(.082*i,.735,-.04)
				var c = a+Vector3(.082,0.,0.)
				var d = Vector3.DOWN*(.345-i*.049)
				var e = d+UP*.049
				part.face(a,c,a+d,ink)
				part.face(c,c+e,a+d,ink)
				part.beam(a+d,c+e,.022,.022,Color("983224"))
			part.face(Vector3(.07,.68,0),Vector3(.195,.61,0),Vector3(.07,.506,0),Color("c6362a"))
		R.SOUL:
			b.beam(UP*.02,UP*.1,.18,.115,Color("2a3161"),8)
			b.beam(UP*.1,UP*.137,.115,.2,BRASS,8)
			part.kind = Mason.GEM
			part.crag(UP*.18,Vector3(.175,.31,.175),ink,10)
			part.beam(UP*.41,Vector3(.07,.65,0.),.123,.003,Color("d0fff6"),8)
			for i in 3:
				var p = Vector3.RIGHT.rotated(UP,TAU*i/3.)
				part.blade(p*.082+UP*.12,p*.231+UP*.385,.082,Color("29acbe"))
		R.MIRROR:
			b.slab(UP*.064,Vector3(.65,.065,.25),IRON)
			for i in 24:
				var p = Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/24.)
				var q = Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/24.)
				var o = UP*.35
				b.beam(o+p*.31,o+q*.31,.03,.031,trim)
				if i%4==0:
					b.crag(o+p*.324-UP*.05,Vector3(.052,.106,.052),light,5)
				part.kind = Mason.GEM
				part.face(Vector3.ZERO,p*.28,q*.28,ink.darkened(.26+.16*sin(i*.55)))
				if i%6<4:
					part.beam(p*.219+Vector3.BACK*.01,q*.219+Vector3.BACK*.01,.016,.019,light)
		R.RAIL:
			for i in 5:
				b.slab(Vector3((i-2)*.173,.041,0.),Vector3(.102,.045,.675),Color("743d27"),.011)
			for s in [-1,1]:
				b.slab(Vector3(0.,.08,s*.22),Vector3(.94,.047,.079),IRON,.01)
				b.slab(Vector3(0.,.095,s*.22),Vector3(.94,.018,.044),light,.008)
				for x in [-.23,.08]:
					part.kind = Mason.GEM
					part.beam(Vector3(x,.106,.135*s),Vector3(x+.19,.107,0),.037,.037,ink)
		R.ICE, R.FIRE:
			var ice = theme==R.ICE
			b.beam(Vector3.ZERO,UP*.027,.402,.398,Color("639de0") if ice else Color("632135"),9)
			for i in 9:
				var p = Vector3.RIGHT.rotated(UP,i*TAU/9.)
				var a = p*.3+UP*.025
				b.kind = Mason.GEM
				b.beam(UP*.036,a,.015,.036,ink)
				b.kind = 0
				b.crag(a,Vector3(.127,.074,.103),Color("c6edff") if ice else Color("473344"),6)
				part.kind = Mason.GEM
				if ice:
					part.beam(a,p*.39+UP*(.185+.068*(i%3)),.08,.002,ink,5)
				else:
					part.beam(p*.18,p*.13+UP*(.165+.08*(i%3)),.107,.006,ink if i%2 else GOLD,6)
	return [b.finish(),part.finish()]
