extends RefCounted
## Only the shelves and printed cards use geometry. Items keep their original 2D artwork.
const Icons=preload("res://src/ui/festival_icons.gd")
const K=Icons.K
const F=preload("res://data/festival.gd")
const Finish=preload("res://src/ui/festival_metal.gdshader")
var view
var holder
var objects=[]
var card_views=[]
var source=[]
var stamp=0.
var anim=[]

static func coating(tint,polish=.25):
	var material=ShaderMaterial.new()
	material.shader=Finish
	material.set_shader_parameter("base",tint)
	material.set_shader_parameter("polish",polish)
	return material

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
		preload("res://src/world/lighting.gd").setup(view)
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
	if is_instance_valid(view):
		view.queue_free()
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
	parent.set_meta("face",mat)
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
			var p=project(node,center,point)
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
			var p=project(node,center,point)
			var glint=pow(.5+.5*sin(clock*2.6),5.)
			h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*28,Vector2.ONE*56),false,Color(tint,glint))
			if glint>.22:h.jewel(p,3.+4.*glint,Color(K.CREAM,glint))

static func project(node,center,point):
	var d=point-node.position
	var q=node.position+d/(1.-d.z*node.get_meta("projection",0.))
	return center+Vector2(q.x,-q.y)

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
				continue
			var node=Node3D.new()
			holder.add_child(node)
			node.position=base
			objects[i]=node
			print_card(h,node,it,4 if i==3 else (3 if i in [2,5] else 0))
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
		obj.rotation=Vector3(-.245,tilt+.035-.39*shift,tilt*.14)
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
	if not seq.any(func(entry):return entry[2] is int or entry[2]=="edition"):
		if view:release()
		return
	source=key
	prepare(h,Vector2i(1600,900))
	for entry in seq:
		anim.append(Vector3.ZERO)
		var id=entry[2]
		if not (id is int or id=="edition"):
			objects.append(null)
			continue
		var obj=Node3D.new()
		holder.add_child(obj)
		objects.append(obj)
		obj.visible=false
		print_card(h,obj,id if id is int else F.HERO[r.race][3],entry[5].mod if entry.size()>5 else (0 if id is int else 3),entry[5].rite if entry.size()>5 else -1)

func rise(h,index,p,w,offset,t,hover):
	var obj=objects[index]
	obj.visible=true
	var moving=not h.m.profile.reduced_motion
	var amount=(1.-t) if moving else 0.
	var roll=sin(t*PI)
	var idle=sin(h.m.tick*1.7+index*1.8)*.052 if moving else 0.
	# Cursor position is measured against the resting face, independent of the
	# animated transform. Raise the edge under the pointer towards the camera.
	var goal=Vector3.ZERO
	if hover and moving and t>=1.:
		var aim=((h.mouse-p)/Vector2(w*.5,w*.667)).clamp(-Vector2.ONE,Vector2.ONE)
		if h.keyboard_id!="":aim=Vector2.ZERO
		goal=Vector3(aim.x,aim.y,1.)
	var pose=anim[index].lerp(goal,1.-exp(-21.*h.get_process_delta_time())) if moving else Vector3.ZERO
	if pose.distance_squared_to(goal)<.00001:pose=goal
	var changed=pose!=anim[index]
	anim[index]=pose
	var lift=pose.z
	var rest=1.-lift
	obj.position=Vector3(p.x-800,450-p.y+lift*14,index*45+roll*84+lift*128)
	obj.rotation=Vector3(-.64*amount+(-.065+idle)*rest-.26*pose.y,
		offset*.105*rest+amount*1.77-.32*pose.x,-offset*.085*rest+amount*.38)
	obj.scale=Vector3.ONE*w*(1.+.16*roll+.075*lift)/156.
	if changed:
		obj.get_meta("face").set_shader_parameter("inspection",pose)
		var projection=lift*.00145
		obj.set_meta("projection",projection)
		var pivot=Vector4(obj.position.x,obj.position.y,obj.position.z,projection)
		for mesh in obj.get_children():
			mesh.material_override.set_shader_parameter("pivot",pivot)

func render(h):
	if not view:return
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	h.draw_texture_rect(view.get_texture(),K.SHEET,false)
	filigree(h,Vector2(800,450))
