extends RefCounted
## Transparent artwork. Three independent materials keep the moving reflections
## staggered. These sprites never own input or a reward.
const Sigil=preload("res://src/ui/festival_sigil.gd")
const ART=preload("res://assets/festival/gilt_art.png")
const FX=preload("res://src/ui/festival_gilt.gdshader")
const MORE=preload("res://assets/festival/prayers.png")
const BaseIDs=["wall","heat","hunt","blood","drum","mirror","frost","soul","torch","watch","trail","oath"]
const Prayers=preload("res://src/core/festival_prayers.gd")
const CAMP=preload("res://assets/festival/actions_art.png")
static var IDS=BaseIDs+Prayers.EXTRA.keys().filter(func(id):return id not in Prayers.CAMP)+Prayers.CAMP+Sigil.Hex.SIGNS.keys()

static func texture_for(i):
	if i>=72:return Sigil.Relics
	return CAMP if i>=68 else (ART if i<12 else MORE)
const COLORS=["78b7fe","ff992f","3feb98","ff3352","ff7534","c093ff","55c8ff","bc6aff","ffb744","48d8e4","66f5cb","e84e66"]
const X=[0,370,720,1084,1448]
const Y=[3,359,716,1084]
var sprites=[]
var active=0

func clear():
	for node in sprites:node.visible=false
	active=0

static func region(i):
	if i>=72:return Sigil.gift(i-72)
	if i>=68:
		var tile=[1,2,0,4][i-68]
		var cell=CAMP.get_size()/Vector2(4,2)
		return Rect2(Vector2(tile%4,tile/4)*cell+Vector2.ONE*3,cell-Vector2.ONE*6)
	if i>=12:
		var j=i-12
		var y0=[0,187,357,528,695,850,1006,1173]
		var row=j/8
		var col=j%8
		var x0=[0,195,359,527,695,864,1032,1196,1341] if row==0 else [0,170,335,505,674,837,1006,1170,1341]
		return Rect2(x0[col],y0[row],x0[col+1]-x0[col],y0[row+1]-y0[row])
	var x=i%4
	var y=i/4
	return Rect2(X[x],Y[y],X[x+1]-X[x],Y[y+1]-Y[y])

static func color(i):
	return Color(COLORS[i%COLORS.size()])

static func still(h,item,p,w,tint=Color.WHITE):
	var id=IDS.find(item)
	h.draw_texture_rect_region(texture_for(id),Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),region(id),tint)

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
		node.texture=ART
		node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		node.material=ShaderMaterial.new()
		node.material.shader=FX
		h.add_child(node)
		sprites.append(node)
	var sprite=sprites[active]
	active+=1
	sprite.visible=true
	sprite.texture=texture_for(id)
	sprite.position=p
	sprite.scale=Vector2.ONE*size*1.58/sprite.texture.get_size()
	var box=region(id)
	var uv=box.position/sprite.texture.get_size()
	var dims=box.size/sprite.texture.get_size()
	var mat=sprite.material
	mat.set_shader_parameter("frame_uv",Vector4(uv.x,uv.y,dims.x,dims.y))
	mat.set_shader_parameter("light_color",tint)
	mat.set_shader_parameter("emphasis",float(focus))
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("motion",float(not reduced))
	mat.set_shader_parameter("reveal",arrival if not reduced else 0.)
