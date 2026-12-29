extends Node2D
# Reuse the solar rig and sample its unembroidered folds between the sun motifs.
const PALETTES = {
	"sun":["401c06","b75a0a","f9ae3a","ffdc79"],
	"earth": ["301b17","905639","db9a65","ffe1a0"],
	"nature":["0b2822","287554","89bc68","ffe490"],
	"brute":["310e19","a22324","f46039","ffca73"],
	"skill":["0e1e37","30558e","86b3ce","f4edd4"],
	"hunt":["0c1c24","176360","53a697","f7d8a1"],
	"church":["221437","63418a","b693d2","ffe298"]
}

func build(folder, bounds, faith):
	var rig=load(folder+"/veil.gd").new()
	add_child(rig)
	rig.build(folder,bounds)
	var embroidery=Image.new()
	embroidery.load_svg_from_string(FileAccess.get_file_as_string(folder+"/"+faith+".svg"))
	embroidery.generate_mipmaps()
	var motif=ImageTexture.create_from_image(embroidery)
	var original=FileAccess.get_file_as_string(folder+"/cloth.gdshader")
	var shader=Shader.new()
	shader.code=original.get_slice("void fragment()",0)+FileAccess.get_file_as_string(folder+"/brocade.gdshaderinc")
	for panel in rig.panels:
		var side=panel.get_shader_parameter("side")
		panel.shader=shader
		panel.set_shader_parameter("side",side)
		panel.set_shader_parameter("emblem",motif)
		for j in 4:
			panel.set_shader_parameter(["dark","base","light","thread"][j],Color(PALETTES[faith][j]))
	return rig
