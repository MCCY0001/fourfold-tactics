extends RefCounted
## Real geometry for the illuminated cabinet and the rotating exhibit.
## Atlas silhouettes become closed, two-sided embossed solids with a cast rim.
const Icons=preload("res://src/ui/festival_icons.gd")
const Gilt=preload("res://src/ui/festival_gilt.gd")
const K=Icons.K
const F=preload("res://data/festival.gd")
const Finish=preload("res://src/ui/festival_metal.gdshader")
const EDGE=76
const SIZE=EDGE+2
const SIDE=SIZE+1
var models={}
var view
var holder
var objects=[]
var card_views=[]
var source=[]
var item=""
var dragging=false
var previous=Vector2.ZERO
var angle=Vector2.ZERO
var zoom=1.
var spin=false
var stamp=0.
var accent=K.GOLD
var anim=[]

static func art_for(id):
	var tex
	var box
	if id in F.CURSES:
		tex=Icons.Sigil.Seals
		box=Icons.Sigil.region(Icons.Sigil.index(id))
	elif id in F.Hex.RELICS:
		tex=Icons.Sigil.Relics
		box=Icons.Sigil.gift(16+F.Hex.RELICS.keys().find(id))
	elif id=="forge":
		tex=Icons.ACTIONS
		var cell=tex.get_size()/Vector2(4,2)
		box=Rect2(Vector2(cell.x*3,cell.y),cell)
	elif id in F.RELICS:
		var i=F.RELICS.keys().find(id)
		tex=Icons.ITEMS if i<8 else Icons.ACTIVE
		box=Icons.treasure_region(i)
	else:
		var i=Gilt.IDS.find(id)
		tex=Gilt.texture_for(i)
		box=Gilt.region(i)
	var image=tex.get_image()
	if image.is_compressed():image.decompress()
	var region=image.get_region(Rect2i(box))
	region.convert(Image.FORMAT_RGBA8)
	return region

static func coating(tint,polish=.25):
	var material=ShaderMaterial.new()
	material.shader=Finish
	material.set_shader_parameter("base",tint)
	material.set_shader_parameter("polish",polish)
	return material

static func solid(id):
	var pic=art_for(id)
	var thumb=pic.duplicate()
	thumb.resize(EDGE,EDGE,Image.INTERPOLATE_BILINEAR)
	var depth=PackedFloat32Array()
	depth.resize(SIZE*SIZE)
	var medallion=id in F.BLESSINGS
	for y in EDGE:
		for x in EDGE:
			var c=thumb.get_pixel(x,y)
			if c.a>.52:depth[(y+1)*SIZE+x+1]=SIZE
	# Distance to a boundary defines the convex cross section.
	for direction in [1,-1]:
		for j in depth.size():
			var i=j if direction==1 else depth.size()-j-1
			if depth[i]>0.:
				depth[i]=minf(depth[i],minf(depth[i-direction],depth[i-direction*SIZE])+1.)
	var vertices=PackedVector3Array()
	var uv=PackedVector2Array()
	var colors=PackedColorArray()
	var indices=PackedInt32Array()
	for y in SIDE:
		for x in SIDE:
			var coord=Vector2(x-1,y-1)/EDGE
			var i=clampi(y,1,SIZE-1)*SIZE+clampi(x,1,SIZE-1)
			var d=(depth[i]+depth[i-1]+depth[i-SIZE]+depth[i-SIZE-1])*.25
			var c=thumb.get_pixel(clampi(x-1,0,EDGE-1),clampi(y-1,0,EDGE-1))
			var convex=clampf(1.-(coord-Vector2(.5,.5)).length_squared()*4.,0.,1.)
			var thick=.07+(.072*convex if medallion else .205*sqrt(minf(d/14.,1.)))+.018*minf(2,d)
			var height=thick+c.get_luminance()*(.052 if medallion else .035)
			for side in [1,-1]:
				vertices.append(Vector3(coord.x*2.-1.,1.-coord.y*2.,height*side))
				uv.append(coord)
				colors.append(Color.WHITE)
	for y in range(1,SIZE-1):
		for x in range(1,SIZE-1):
			var i=y*SIZE+x
			if depth[i]==0.:continue
			var a=(y*SIDE+x)*2
			var b=a+2
			var c=b+SIDE*2
			var d=c-2
			indices.append_array(PackedInt32Array([a,b,c,a,c,d,a+1,c+1,b+1,a+1,d+1,c+1]))
			for edge in [[-SIZE,a,b],[1,b,c],[SIZE,c,d],[-1,d,a]]:
				if depth[i+edge[0]]>0.:continue
				var start=vertices.size()
				for v in [edge[1],edge[2],edge[2]+1,edge[1]+1]:
					vertices.append(vertices[v])
					uv.append(Vector2(0.,float(v%2)))
					colors.append(Color.BLACK)
				indices.append_array(PackedInt32Array([start,start+1,start+2,start,start+2,start+3]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	pic.fix_alpha_edges()
	pic.generate_mipmaps()
	var mat=coating(Color.WHITE,.78)
	mat.set_shader_parameter("relief",true)
	mat.set_shader_parameter("art",ImageTexture.create_from_image(pic))
	mesh.surface_set_material(0,mat)
	return mesh

func model(id):
	if id not in models:
		if models.size()>=9:models.erase(models.keys()[0])
		models[id]=solid(id)
	return models[id]

func prepare(h,dimensions):
	if not is_instance_valid(view):
		view=SubViewport.new()
		view.transparent_bg=true
		view.gui_disable_input=true
		view.own_world_3d=true
		view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		view.msaa_3d=Viewport.MSAA_2X
		h.add_child(view)
		var lens=Camera3D.new()
		view.add_child(lens)
		lens.set_orthogonal(dimensions.y,.1,3000.)
		lens.position=Vector3(0,0,1100)
		lens.current=true
		holder=Node3D.new()
		view.add_child(holder)
	view.size=dimensions
	for obj in holder.get_children():obj.queue_free()
	for vp in card_views:vp.queue_free()
	card_views.clear()
	objects.clear()
	anim.clear()

func release():
	if is_instance_valid(view):view.queue_free()
	view=null
	holder=null
	source=[]
	objects.clear()
	card_views.clear()

static func place(parent,mesh,pos,mat=null):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh
	obj.position=pos
	if mat:obj.material_override=mat
	parent.add_child(obj)
	return obj

static func block(parent,pos,dimensions,color,polish=.22):
	var box=BoxMesh.new()
	box.size=dimensions
	return place(parent,box,pos,coating(color,polish))

func print_card(h,parent,k,mod_id,rite=-1):
	# Render the actual card control once, with the same crest and instance seal.
	var vp=SubViewport.new()
	vp.size=Vector2i(324,432)
	vp.disable_3d=true
	vp.transparent_bg=false
	vp.gui_disable_input=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	view.add_child(vp)
	card_views.append(vp)
	var brush=load("res://src/ui/hud.gd").new()
	brush.paint_slot="festival_card"
	brush.paint_key=[k,mod_id,rite]
	brush.m=h.m
	brush.size=vp.size
	vp.add_child(brush)
	# One beveled perimeter cut from the same eight corners as full_card.
	# The face samples inside the printed sheet, never its canvas border.
	var rank=F.DB.CARDS[k].rank
	var tint=Color(F.DB.TINT[rank])
	parent.set_meta("tier",rank)
	parent.set_meta("key",k)
	var mat=coating(Color.WHITE,.31)
	mat.set_shader_parameter("art",vp.get_texture())
	mat.set_shader_parameter("is_card",true)
	var cut=[1.8,4.,5.5,4.,7.][rank]
	var edge=K.GOLD if rank>=3 else tint.lightened(.28)
	var loops=[]
	for strip in [[2.,-5.],[0.,-3.],[0.,2.],[1.5,4.3],[3.,5.5]]:
		var w=78.-strip[0]
		var height=104.-strip[0]
		var z=strip[1]
		loops.append([Vector3(-w+cut,height,z),Vector3(w-cut,height,z),Vector3(w,height-cut,z),Vector3(w,-height+cut,z),Vector3(w-cut,-height,z),Vector3(-w+cut,-height,z),Vector3(-w,-height+cut,z),Vector3(-w,height-cut,z)])
	var bands=[edge,tint.darkened(.36),edge,tint]
	for j in 4:
		var border=SurfaceTool.new()
		border.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			var n=(i+1)%8
			for point in [loops[j][i],loops[j][n],loops[j+1][i],loops[j+1][i],loops[j][n],loops[j+1][n]]:
				border.add_vertex(point)
		place(parent,border.commit(),Vector3.ZERO,coating(bands[j],.57))
	for side in [0,4]:
		var face=SurfaceTool.new()
		face.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			for p in [Vector3(0,0,loops[side][0].z),loops[side][i],loops[side][(i+1)%8]]:
				face.set_uv(Vector2(.5+p.x/156.,.5-p.y/208.))
				face.add_vertex(p)
		place(parent,face.commit(),Vector3.ZERO,mat if side else coating(Color("154368")))
	for size in [48,37,19]:
		var stud=block(parent,Vector3(0,0,-6.-(48-size)*.12),Vector3(size,size,2),Color("227eb7") if size==37 else edge)
		stud.rotation.z=PI/4.
	if rank>=2:
		var gem=SphereMesh.new()
		gem.radius=5.5 if rank==2 else 7.
		gem.height=gem.radius*2.
		gem.radial_segments=8
		gem.rings=3
		var bezel=block(parent,Vector3(0,98,6),Vector3(12,12,2),edge,.75)
		bezel.rotation.z=PI/4
		place(parent,gem,Vector3(0,98,8),coating(tint,.9))

func filigree(h,center):
	if h.m.profile.reduced_motion:return
	for node in objects:
		if not node or not node.visible or not node.has_meta("tier"):continue
		var rank=node.get_meta("tier")
		if rank==0:continue
		var tint=Color(F.DB.TINT[rank])
		var clock=h.m.tick+node.get_meta("key")*.117
		# Project the edge local to each moving card, including tilt and scale.
		for j in 6+5*rank:
			var age=fposmod(clock*(.26+.03*(j%4))+j*.618,1.)
			var side=1 if j%2 else -1
			var point=node.transform*Vector3(side*(81.+sin(j+clock*3.)*5.),94.-188*age,6.)
			var p=center+Vector2(point.x,-point.y)
			var strength=sin(age*PI)*(.55+.44*sin(j*13+clock*4))
			if strength<.08:continue
			var size=(1.+rank*.32)*strength
			h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*10,Vector2.ONE*20),false,Color(tint,strength*.72))
			h.draw_circle(p,maxf(.55,size),Color(tint.lightened(.58),strength),true,-1,true)
			if j%5==0 and rank>=2:
				var ray=Vector2(0,6*size)
				h.draw_line(p-ray,p+ray,Color(tint.lightened(.57),strength),1.35,true)
				ray=ray.orthogonal()*.53
				h.draw_line(p-ray,p+ray,Color(K.CREAM,strength),1.15,true)
		if rank>=2:
			var point=node.transform*Vector3(0,98,9)
			var p=center+Vector2(point.x,-point.y)
			var glint=pow(.5+.5*sin(clock*2.6),5.)
			h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*28,Vector2.ONE*56),false,Color(tint,glint))
			if glint>.22:h.jewel(p,3.+4.*glint,Color(K.CREAM,glint))

static func position(i,columns):
	return Vector2(446+1090.*((i%columns)+.5)/columns,254+(i/columns)*301)

func shelf(h,r,hot):
	var cols=2 if r.length==3 else 3
	var key=[cols,r.market.duplicate()]
	var built=key!=source
	if built:
		source=key
		prepare(h,Vector2i(1180,644))
		for row in 2:
			var origin=Vector3(0,50-row*301,-32)
			var shelf=block(holder,origin,Vector3(1074,21,113),Color("612625"))
			shelf.rotation.x=.15
			for d in [[10,4,"f7ad51"],[5,6,"a34d24"],[0,4,"712827"],[-7,3,"d58233"]]:
				block(holder,origin+Vector3(0,d[0],62),Vector3(1073,d[1],4),Color(d[2]))
			for step in range(-5,6):
				block(holder,origin+Vector3(step*99,3,64),Vector3(4,4,3),K.GOLD)
		for i in cols*2:
			var it=r.market[i]
			var p=position(i,cols)
			var base=Vector3(p.x-990,428-p.y,0)
			objects.append(null)
			anim.append(0.)
			if it==null:continue
			var stand=Node3D.new()
			stand.position=base
			holder.add_child(stand)
			if it is int:
				block(stand,Vector3(0,-103,11),Vector3(178,14,40),Color("402225"))
				block(stand,Vector3(0,-99,31),Vector3(181,4,5),Color("fdb84c"))
				for side in [-1,1]:
					block(stand,Vector3(67*side,-91,35),Vector3(12,20,9),Color("ebb654"))
			else:
				for layer in [[-106,99,12,"58212c"],[-99,95,4,"e79832"],[-94,89,8,"1e2739"],[-89,87,3,"ffcc64"]]:
					var base_mesh=CylinderMesh.new()
					base_mesh.radial_segments=24
					base_mesh.height=layer[2]
					base_mesh.top_radius=layer[1]
					base_mesh.bottom_radius=layer[1]
					var foot=place(stand,base_mesh,Vector3(0,layer[0],0),coating(Color(layer[3])))
					foot.rotation.x=.12
					foot.scale.z=.63
			var node=Node3D.new()
			holder.add_child(node)
			node.position=base
			objects[i]=node
			if it is int:print_card(h,node,it,4 if i==3 else (3 if i in [2,5] else 0))
			else:place(node,model("salve" if it=="flask" else it),Vector3.ZERO).scale=Vector3.ONE*91.
	var time=h.m.tick
	for i in objects.size():
		var obj=objects[i]
		if not obj:continue
		var focus=i==hot
		var moving=not h.m.profile.reduced_motion
		var goal=1. if focus else 0.
		anim[i]=move_toward(anim[i],goal,.16) if moving else 0.
		var p=position(i,cols)
		var tilt=clampf((990.-p.x)/1500.,-.27,.27)
		var shift=anim[i]
		var card=r.market[i] is int
		obj.rotation=Vector3(-.245 if card else -.11,tilt+(.13*sin(time*.9+i) if not card and moving else .035)-.39*shift,tilt*.14)
		obj.position=Vector3(p.x-990,428-p.y+12*shift,12+54*shift)
		obj.scale=Vector3.ONE*(1.+.055*shift)
	if built:stamp=time
	if built or not h.m.profile.reduced_motion or time-stamp<.3:
		view.render_target_update_mode=SubViewport.UPDATE_ONCE
	h.draw_texture_rect(view.get_texture(),Rect2(400,106,1180,644),false)
	filigree(h,Vector2(990,428))

# Keep positions and timing in FestivalStage. No random selection occurs here.
func present(h,seq,r):
	var key=[r.race,seq]
	if key==source:return
	source=key
	prepare(h,Vector2i(1600,900))
	for entry in seq:
		var id=entry[2]
		var obj=Node3D.new()
		holder.add_child(obj)
		objects.append(obj)
		obj.visible=false
		if id is int or id=="edition":
			print_card(h,obj,id if id is int else F.HERO[r.race][3],entry[5].mod if entry.size()>5 else (0 if id is int else 3),entry[5].rite if entry.size()>5 else -1)
		elif id in F.RELICS or id in F.BLESSINGS:
			place(obj,model(id),Vector3.ZERO)

func rise(h,index,p,w,offset,t,card,hover):
	var obj=objects[index]
	obj.visible=true
	var moving=not h.m.profile.reduced_motion
	var amount=(1.-t) if moving else 0.
	var roll=sin(t*PI)
	var idle=sin(h.m.tick*1.7+index*1.8)*.052 if moving else 0.
	var tilt=offset*.105 if card else idle*2.
	var yaw=tilt+amount*1.77+(-.27 if hover and moving else 0.)
	obj.position=Vector3(p.x-800,450-p.y,index*45+roll*84+int(hover)*110)
	obj.rotation=Vector3(-.64*amount-.065+idle,yaw,-offset*.085+amount*.38)
	obj.scale=Vector3.ONE*w*(1.+.16*roll)*(1./156 if card else .5)

func render(h):
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	h.draw_texture_rect(view.get_texture(),K.SHEET,false)
	filigree(h,Vector2(800,450))

func open(h,id):
	if id not in F.RELICS and id not in F.BLESSINGS and id not in F.CURSES:return
	item=id
	prepare(h,Vector2i(680,680))
	place(holder,model(id),Vector3.ZERO)
	angle=Vector2(-.08,.27)
	zoom=1.
	spin=not h.m.profile.reduced_motion
	dragging=false
	stamp=h.m.tick
	accent=Color("da86fb") if id in F.CURSES else K.GOLD if id in F.RELICS else Gilt.color(Gilt.IDS.find(id))

func close():
	item=""
	dragging=false
	release()

func handle(e):
	if item=="":return false
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_ESCAPE,KEY_BACKSPACE:close()
			KEY_LEFT:angle.y-=.3;spin=false
			KEY_RIGHT:angle.y+=.3;spin=false
			KEY_SPACE:spin=not spin
		return true
	if e is InputEventMouseButton or e is InputEventScreenTouch:
		if e is InputEventScreenTouch and e.index!=0:return true
		if not e.pressed:dragging=false;return true
		if e is InputEventMouseButton:
			if e.button_index==MOUSE_BUTTON_RIGHT:close();return true
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				zoom=clampf(zoom+(.08 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -.08),.65,1.2)
				return true
		var p=e.position
		if Rect2(957,628,383,63).has_point(p):close()
		elif Rect2(957,542,183,60).has_point(p):spin=not spin
		elif Rect2(1154,542,186,60).has_point(p):angle=Vector2.ZERO;zoom=1.;spin=false
		elif p.x<930:dragging=true;previous=p;spin=false
	elif dragging and (e is InputEventScreenDrag or e is InputEventMouseMotion):
		var change=e.position-previous
		angle.y+=change.x*.012
		angle.x=clampf(angle.x+change.y*.011,-1.42,1.42)
		previous=e.position
	return true

func exhibit(h):
	h.buttons.clear()
	h.draw_rect(K.SHEET,Color("030b18f4"))
	K.panel(h,Rect2(144,89,1312,722))
	var dt=clampf(h.m.tick-stamp,0.,.08)
	stamp=h.m.tick
	if spin:angle.y+=dt*.57
	var pos=Vector2(536,445)
	h.draw_texture_rect(h.shadow_map,Rect2(pos-Vector2.ONE*360,Vector2.ONE*720),false,Color(accent,.28))
	for i in 2:h.draw_arc(pos,293+i*12,0,TAU,112,Color(accent,.19),1.4,true)
	for j in 12:h.jewel(pos+Vector2.from_angle(j*PI/6.)*299,4.,accent)
	holder.rotation=Vector3(angle.x,angle.y,0.)
	holder.scale=Vector3.ONE*270*zoom
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	h.draw_texture_rect(view.get_texture(),Rect2(pos-Vector2.ONE*340,Vector2.ONE*680),false)
	K.label(h,"左右拖动旋转   ·   上下拖动倾斜",250,787,570,20,K.SUB,true)
	K.label(h,F.Hex.duration(item) if item in F.CURSES else "主动宝物" if item in F.RELICS else "祝福纹章",958,244,390,23,K.TEAL)
	K.label(h,F.effects([item]),958,310,399,40,K.GOLD,false,true)
	var text=F.Hex.text(item,h.m.profile.saga.run.get("terms",{}),F.CURSES).get_slice(" · ",1) if item in F.CURSES else F.SIGNS[item][1]
	if item in F.RELICS:
		var data=F.RELICS[item]
		text+="。每战 %d 次，消耗 %d 能量"%[data[2],data[4]]
		if data[3]:text+="，冷却 %d 轮"%data[3]
	for j in 5:K.label(h,text.substr(j*16,16),958,375+32*j,391,23,K.CREAM)
	K.button(h,"inspect_spin",Rect2(957,542,183,60),"暂停" if spin else "旋转")
	K.button(h,"inspect_front",Rect2(1154,542,186,60),"正面")
	K.button(h,"inspect_close",Rect2(957,628,383,63),"返回",K.Role.PRIMARY)
