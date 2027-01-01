extends RefCounted
## Transparent artwork. Three independent materials keep the moving reflections
## staggered. These sprites never own input or a reward.
const Sigil=preload("res://src/ui/festival_sigil.gd")
const Art=preload("res://src/ui/festival_art.gd")
const FX=preload("res://src/ui/festival_gilt.gdshader")
const BaseIDs=["wall","heat","hunt","blood","drum","mirror","frost","soul","torch","watch","trail","oath"]
const Prayers=preload("res://src/core/festival_prayers.gd")
static var IDS=BaseIDs+Prayers.EXTRA.keys().filter(func(id):return id not in Prayers.CAMP)+Prayers.CAMP+Sigil.Hex.SIGNS.keys()

const COLORS=["78b7fe","ff992f","3feb98","ff3352","ff7534","c093ff","55c8ff","bc6aff","ffb744","48d8e4","66f5cb","e84e66"]
var sprites=[]
var active=0

func clear():
	for node in sprites:node.visible=false
	active=0

static func color(i):
	return Color(COLORS[i%COLORS.size()])

static func still(h,item,p,w,tint=Color.WHITE):
	Art.draw(h,item,p,w,tint)

func draw(h,item,p,w,focus,arrival):
	var id=IDS.find(item)
	var reduced=h.m.profile.reduced_motion
	var time=h.m.tick if not reduced else 0.
	var clock=time+id*.59
	var tint=color(id)
	var size=w*(1.08 if focus else 1.)
	if not reduced:p.y+=sin(clock*1.8)*4.
	# Soft falloff from the existing radial brush. No concentric bands.
	h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*size,Vector2.ONE*size*2.),false,Color(tint,.36 if focus else .19))
	if not reduced:
		for j in 18:
			var phase=fposmod(j*.618+time*(.21+.03*(j%4)),1.)
			var x=sin(float(id*7+j*13)+time*.33)
			var pt=p+size*Vector2(.57*x,.59-1.27*phase)
			var light=pow(sin(phase*PI),3.)*(.59+.38*sin(clock*3.+j))
			var r=(.72+float(j%4)*.32)*(1.+arrival)
			h.draw_circle(pt,r,Color(tint.lightened(.46),light),true,-1,true)
			if j%4==0:
				h.draw_line(pt-Vector2(0,6),pt+Vector2(0,6),Color(tint.lightened(.6),light*.76),1.,true)
				h.draw_line(pt-Vector2(4,0),pt+Vector2(4,0),Color(tint.lightened(.6),light*.76),1.,true)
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
	mat.set_shader_parameter("emphasis",float(focus))
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("motion",float(not reduced))
	mat.set_shader_parameter("reveal",arrival if not reduced else 0.)
