extends Node2D
const SX = 224
const SY = 100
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
	for x in range(SX+1):
		for y in range(SY+1):
			xy.append(Vector2(float(x)/SX,float(y)/SY))
			if x<SX and y<SY:
				var k=x*(SY+1)+y
				var j=k+SY+1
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
		var rope=Binding.new()
		rope.position.x=1747 if side>0 else 0
		rope.scale.x=-side
		add_child(rope)
		cords.append(rope)

var cords=[]
func sample(time):
	for i in 2:
		var dt=time-.235-(2*i-1)*.012
		var tighten=smoothstep(1.09,1.68,dt)
		var recoil=maxf(0,dt-1.68)
		var radius=136.-74.*tighten-3.*sin(18.*recoil)*exp(-9.*recoil)
		var grip=lerpf(874.,264.,smoothstep(0.,1.54,dt))+radius-136.
		panels[i].set_shader_parameter("grip",grip)
		panels[i].set_shader_parameter("tension",tighten)
		panels[i].set_shader_parameter("seconds",time)
		cords[i].update_loop(dt,grip,tighten)

class Binding extends Node2D:
	var length_x:float
	var slack:float
	var t:float
	func update_loop(dt,grip,tension):
		t=dt
		length_x=grip+4.
		slack=1.-tension
		queue_redraw()

	func braid(pts:PackedVector2Array, r:float, travel:float):
		draw_polyline(pts,Color("55270a"),r+3,true)
		draw_polyline(pts,Color("b26a19"),r,true)
		var curve=Curve2D.new()
		for q in pts:
			curve.add_point(q)
		var n=curve.get_baked_length()
		var s=fposmod(travel,8.)
		while s<n:
			var a=curve.sample_baked(s)
			var tangent=(curve.sample_baked(minf(n,s+1))-curve.sample_baked(maxf(s-1,0))).normalized()
			var normal=Vector2(-tangent.y,tangent.x)
			var v=(normal*.69+tangent*.52)*r*.48
			draw_line(a-v,a+v,Color("f4b745"),6,true)
			draw_line(a-v,a+v*.45,Color("ffe395"),2.6,true)
			s+=8.

	func _draw():
		# The bight hangs from a column pin, swings around the cloth, then shortens.
		var wrap=smoothstep(.72,1.19,t)
		var fall=maxf(0,t-1.35)
		var x0=119.
		var yy=450.
		var turn=wrap*PI*.5
		var reach=lerpf(156.,length_x-x0,smoothstep(.65,1.,wrap))
		var tangent=Vector2(sin(turn),cos(turn))
		var normal=Vector2(-tangent.y,tangent.x)
		var run=PackedVector2Array()
		for j in 81:
			var f=1.-absf(j-40.)/40.
			var split=sin(PI*f)
			var spread=(7.+split*13.*(1.-wrap))*sqrt(maxf(0.,1.-pow(f,20.)))
			var q=Vector2(x0,yy)+tangent*reach*f
			q+=normal*((1. if j>40 else -1.)*spread+wrap*(f*21.+split*(5.+38.*slack)))
			q.x+=sin(6.*f)*3.*(1.-wrap)
			run.append(q)
		braid(run,12.,-74.*(1.-slack))
		var pin=Vector2(x0,yy)
		draw_circle(pin,13,Color("643512"))
		draw_circle(pin,10,Color("ce842d"))
		draw_circle(pin+Vector2(-2,-2),6,Color("ffd474"))
		var free=PackedVector2Array()
		for j in 18:
			var f=j/17.
			var swing=sin(15.*fall)*exp(-4.*fall)
			free.append(pin+Vector2(-8.*f+f*f*(25.*swing+3.),(23.+65.*(1.-slack))*f))
		braid(free,8.,65.*(1.-slack))
		var tip=free[-1]
		draw_colored_polygon(PackedVector2Array([tip+Vector2(-4,0),tip+Vector2(4,0),tip+Vector2(10,24),tip+Vector2(-10,24)]),Color("bf7821"))
		for j in range(-2,3):
			draw_line(tip,tip+Vector2(j*4,23),Color("f5bd59"),2,true)
		draw_circle(tip,7,Color("73411b"))
		draw_circle(tip,5,Color("ffc75a"))
