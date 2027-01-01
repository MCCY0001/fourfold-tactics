extends RefCounted
## Transparent artwork. Three independent materials keep the moving reflections
## staggered. These sprites never own input or a reward.
const F=preload("res://data/festival.gd")
const Art=preload("res://src/ui/festival_art.gd")
const FX=preload("res://src/ui/festival_gilt.gdshader")
# Include historical items for old saves. The encyclopedia uses only current pools.
static var IDS=F.BLESSINGS.keys()+F.RELICS.keys()

var sprites=[]
var active=0

func clear():
	for node in sprites:node.visible=false
	active=0

static func still(h,item,p,w,tint=Color.WHITE):
	Art.draw(h,item,p,w,tint)

func draw(h,item,p,w,focus,arrival,rank):
	var tint=Color(F.DB.TINT[rank])
	var id=IDS.find(item)
	var reduced=h.m.profile.reduced_motion
	# The gameplay clock stops when reading the encyclopedia in battle.
	var time=h.rules.elapsed if not reduced else 0.
	var clock=time+id*.59
	var size=w*(1.08 if focus else 1.)
	if not reduced:p.y+=sin(clock*1.8)*4.
	# Soft falloff from the existing radial brush. No concentric bands.
	h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*size,Vector2.ONE*size*2.),false,Color(tint,.36 if focus else .19))
	h.Metal.rarity_light(h,Rect2(p-Vector2.ONE*size*.5,Vector2.ONE*size),rank,tint,clock,true,focus)
	if active>=sprites.size():
		var node=Sprite2D.new()
		node.texture=Art.ART
		node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.material=ShaderMaterial.new()
		node.material.shader=FX
		h.add_child(node)
		sprites.append(node)
	var sprite=sprites[active]
	active+=1
	sprite.visible=true
	sprite.position=p
	sprite.scale=Vector2.ONE*size*1.58/sprite.texture.get_size()
	var box=Art.regions[item]
	var uv=box.position/sprite.texture.get_size()
	var dims=box.size/sprite.texture.get_size()
	var mat=sprite.material
	mat.set_shader_parameter("frame_uv",Vector4(uv.x,uv.y,dims.x,dims.y))
	mat.set_shader_parameter("light_color",tint)
	mat.set_shader_parameter("grade",float(rank))
	mat.set_shader_parameter("emphasis",float(focus))
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("motion",float(not reduced and h.m.profile.flash>0))
	mat.set_shader_parameter("reveal",arrival if not reduced else 0.)
