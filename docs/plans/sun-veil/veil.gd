extends Node2D
const SX = 224
const SY = 56
var panels = []
func build(folder, bounds):
	scale=bounds/Vector2(1747,900)
	var im=Image.load_from_file(folder+"/closed.png")
	im.generate_mipmaps()
	var tex=ImageTexture.create_from_image(im)
	var shader=Shader.new()
	shader.code=FileAccess.get_file_as_string(folder+"/cloth.gdshader")
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	var xy=PackedVector2Array()
	var idx=PackedInt32Array()
	for y in range(SY+1):
		for x in range(SX+1):
			xy.append(Vector2(float(x)/SX,float(y)/SY))
			if x<SX and y<SY:
				var k=y*(SX+1)+x
				var j=k+SX+1
				idx.append_array(PackedInt32Array([k,k+1,j,j,k+1,j+1]))
	a[Mesh.ARRAY_VERTEX]=xy
	a[Mesh.ARRAY_TEX_UV]=xy
	a[Mesh.ARRAY_INDEX]=idx
	var plane=ArrayMesh.new()
	plane.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	plane.custom_aabb=AABB(Vector3(-10,-10,-1),Vector3(1770,930,2))
	for side in [-1,1]:
		var leaf=MeshInstance2D.new()
		leaf.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		leaf.mesh=plane
		leaf.texture=tex
		var m=ShaderMaterial.new()
		m.shader=shader
		m.set_shader_parameter("side",float(side))
		leaf.material=m
		add_child(leaf)
		panels.append(m)
func sample(time):
	for m in panels:
		m.set_shader_parameter("seconds",time)
