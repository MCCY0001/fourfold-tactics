extends SceneTree
## godot --headless -s tools/bake_realms.gd
## A 7×7 and a 9×9 board have the same physical footprint. Only the
## five-row variant needs a shorter bridge span and a second depth field.
const Diorama=preload("res://src/world/diorama.gd")
const SIZE=1024
var heights=PackedFloat32Array()


func project(p: Vector3, sun: Vector3) -> Vector3:
	# Parallel sunlight in valley.gdshader, projected onto the y=0 plane.
	return Vector3((p.x-sun.x*p.y/sun.y+13.)*SIZE/26.-.5,(p.z-sun.z*p.y/sun.y+18.)*SIZE/26.-.5,p.y)


func triangle(a: Vector3,b: Vector3,c: Vector3):
	var ab = b-a
	var ac = c-a
	var area = ab.x*ac.y-ab.y*ac.x
	if absf(area)<.0001: return
	var x1 = maxi(0,ceili(minf(a.x,minf(b.x,c.x))))
	var x2 = mini(SIZE-1,floori(maxf(a.x,maxf(b.x,c.x))))
	var y1 = maxi(0,ceili(minf(a.y,minf(b.y,c.y))))
	var y2 = mini(SIZE-1,floori(maxf(a.y,maxf(b.y,c.y))))
	if x1>x2 or y1>y2: return
	var dx=ac.y/area
	var dy=-ab.y/area
	for y in range(y1,y2+1):
		var u=((x1-a.x)*ac.y-(y-a.y)*ac.x)/area
		var v=((y-a.y)*ab.x-(x1-a.x)*ab.y)/area
		var j:int=y*SIZE+x1
		for x in range(x1,x2+1):
			if u>=0. and v>=0. and u+v<=1.:
				heights[j]=maxf(heights[j],a.z+u*ab.z+v*ac.z)
			u+=dx
			v+=dy
			j+=1


func bake(mesh: ArrayMesh, sun: Vector3):
	heights.resize(SIZE*SIZE)
	heights.fill(-8.)
	var arrays=mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for i in xyz.size(): xyz[i]=project(xyz[i],sun)
	for i in range(0,indices.size(),3):
		var j=indices[i]
		# Water, sky, moving cloth, steam, carts, lifts and visitors are
		# receivers only: their rest position must not leave a fixed shadow.
		if roundi(uv[j].x) not in [0,2,3]: continue
		triangle(xyz[j],xyz[indices[i+1]],xyz[indices[i+2]])
	var image=Image.create_from_data(SIZE,SIZE,false,Image.FORMAT_RF,heights.to_byte_array())
	image.convert(Image.FORMAT_RH)
	mesh.set_meta("sky_depth",image)


func _init():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/realms"))
	var d=Diorama.new()
	d.add_child(d.props)
	d.add_child(d.covenant)
	var errors = preload("res://tools/grove/bake.gd").new().bake(Diorama.SUN_AXES[0])
	if "--forest" in OS.get_cmdline_user_args():
		d.free()
		quit(errors)
		return
	for i in range(1,8):
		for depth in [4.5,22.5/7.]:
			d.configure(i,depth)
			var mesh=d.static_mesh()
			bake(mesh,Diorama.SUN_AXES[i])
			var path="res://assets/realms/%d-%d.res"%[i,roundi(depth*100.)]
			var result=ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
			if result!=OK: errors+=1
			print(path," ",mesh.surface_get_array_index_len(0)/3," triangles ",error_string(result))
	d.free()
	quit(errors)
