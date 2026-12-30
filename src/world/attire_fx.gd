extends MultiMeshInstance3D
## A single batch of depth-tested, animated marks in sculpt coordinates.
## Sockets move with the model. No world trails or scene-level emitters.
const Paint = preload("res://shaders/attire.gdshader")
const W = preload("res://data/wardrobe.gd")
const LIGHT = ["ffb437","ff7625","78ed88","ff3720","ff662d","29e9ff","46caff","a979ff"]
const ACCENT = ["fff6ab","6dffff","ff9bf5","ffaf24","ffcf52","ff75bf","b6ffff","49ffe2"]
# Same order as the motif constants in attire.gdshader.
enum { STAR, FEATHER, GEAR, SPARK, BUTTERFLY, LEAF, BLAZE, CLAW, FOX, FLAKE, SHARD, MOON, SOUL, SUN, WOLF }
static var batches = {}


# Only a single matching collection earns a silhouette effect. Independent
# pieces can be legendary too, even when they share a shape with a set.
static func collection(race, look):
	var group = W.items(race,0)[look[0]].set_id
	if group not in [2,3]:
		return -1
	for slot in range(1, W.SLOTS.size()):
		if W.items(race,slot)[look[slot]].set_id != group:
			return -1
	return group


func _init(race, group, board):
	name = "AttireFX"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key = Vector3i(race,group,int(board))
	if not batches.has(key):
		batches[key] = build(race, group == 3, board)
	multimesh = batches[key]


# Each motif has a centre, half extents, type, phase, inclination and tint.
# Pack animation parameters once. The vertex shader advances them together.
static func mark(marks, kind, x, y, z, w, h, phase, tilt = 0., tint = 0.):
	var axes = Basis.from_scale(Vector3(w,h,1.))
	marks.append([Transform3D(axes, Vector3(x,y,z)), Color(kind/255.,fposmod(phase,1.),.5+tilt/TAU,tint)])


static func pattern(race, glory, board):
	var marks = []
	if race == 0 and glory:
		mark(marks,SUN,0,199,-70,101,101,0.)
	for side in [-1,1]:
		var s = float(side)
		var shift = .38 if side > 0 else 0.
		match race:
			0: # The royal standard fans into pinions of sunlight.
				for j in (4 if glory else 2):
					mark(marks, FEATHER, s*(103-j*4), 187-j*20, -47, 17-j, (76 if glory else 54)-j*6, .03*j, -s*(.69+j*.32), .17*j)
				if glory:
					mark(marks, STAR, s*104,248,-39,23,32,shift,.0,.45)
			1: # Flywheels turn over the two furnace outlets.
				mark(marks, GEAR,s*104,185,-46,53 if glory else 35,53 if glory else 35,shift,0.,.84 if glory else .18)
				if glory:
					mark(marks, GEAR,s*135,137,-32,25,25,shift+.31,0.,.05)
				for j in (6 if glory else 3):
					mark(marks, SPARK,s*(87+9*(j%4)),178,-28,5,17,shift+j*.173,-s*.2)
			2: # Night butterflies open and fold their wings above falling leaves.
				mark(marks, BUTTERFLY,s*112,191,19,37 if glory else 30,35 if glory else 28,shift,-s*.29, .88 if glory else .06)
				if glory:
					mark(marks, BUTTERFLY,s*115,93,27,24,22,.51+shift,s*.43,.12)
				for j in (4 if glory else 2):
					mark(marks, LEAF,s*(87+12*j),149,6,11,17,shift+j*.253,s*.56,.21*j)
			3: # The wing edges burn in tiers. Stagger the outermost tongues.
				for j in (3 if glory else 1):
					mark(marks,BLAZE,s*(91+j*23),187-j*22,-43,41-j*6,(99 if glory else 62)-j*12,shift+.23*j,-s*(.24+.19*j),.16*j)
				for j in (5 if glory else 2):
					mark(marks,SPARK,s*(94+11*j),158,-4,5,12,shift+j*.207,-s*.36,.35)
			4: # Three parallel claw strokes, beating in time with the drums.
				for j in 3:
					mark(marks,CLAW,s*(109+j*12),191-j*14,-21,15 if glory else 10,70 if glory else 48,.045*j,-s*.55,.21*j)
				if glory:
					mark(marks,WOLF,s*133,119,42,32,38,.0,-s*.09,.17)
			5: # Two blue fox lights. The festival adds a pair of rose flames
				# on a nearer orbit with sparks shed by the rising flame tips.
				mark(marks,FOX,s*111,180,-3,44 if glory else 32,63 if glory else 46,shift,-s*.18)
				if glory:
					mark(marks,FOX,s*110,96,55,29,42,.54+shift,s*.27,.94)
				for j in (3 if glory else 1):
					mark(marks,SPARK,s*(98+12*j),179,-1,5,9,shift+j*.333,-s*.26,.68*j/2.)
			6: # A pair of prismatic ice fans catches falling, spinning snow.
				for j in (3 if glory else 1):
					mark(marks,SHARD,s*(99+15*j),198-21*j,-57,18-j*2,68-j*10,shift+j*.09,-s*(.33+.38*j),j*.25)
				mark(marks,FLAKE,s*119,138,52,27 if glory else 18,27 if glory else 18,shift,0.,.76)
				if glory:
					mark(marks,FLAKE,s*98,257,-21,21,21,shift+.44,0.,.5)
			7: # The spirit lamps carry a crescent and drifting souls.
				mark(marks,SOUL,s*116,161,28,28,51,shift,-s*.36,.9)
				if glory:
					mark(marks,MOON,s*85,171,-44,59,82,shift,-s*.37,.07)
					mark(marks,SOUL,s*83,84,53,18,32,.52+shift,s*.19,.41)
		# Glints are sparse on the board. All positions stay above the base.
		var n = 2 if board else (9 if glory else 4)
		for i in n:
			var seed = fposmod(.618*i+.21*race+shift,1.)
			var x = s*(81+54*fposmod(seed*5.1,1.))
			var y = 51+seed*192.
			var size = (11. if board else 5. + 9.*fposmod(seed*8.2,1.))
			var snow = race == 6 and i%3 == 1
			mark(marks,FLAKE if snow else STAR,x,y,38-92.*seed,size,size if snow else size*1.32,seed,.0,seed)
	return marks


static func build(race, glory, board):
	var marks = pattern(race, glory, board)
	var paint = ShaderMaterial.new()
	paint.shader = Paint
	paint.set_shader_parameter("pigment",Color(LIGHT[race]))
	paint.set_shader_parameter("accent",Color(ACCENT[race]))
	paint.set_shader_parameter("glory",glory)
	paint.set_shader_parameter("board",board)
	var plane = QuadMesh.new()
	plane.size = Vector2(2,2)
	plane.material = paint
	var batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = plane
	batch.instance_count = marks.size()
	batch.custom_aabb = AABB(Vector3(-210,-20,-170),Vector3(420,390,340))
	for i in marks.size():
		batch.set_instance_transform(i, marks[i][0])
		batch.set_instance_custom_data(i, marks[i][1])
	return batch
