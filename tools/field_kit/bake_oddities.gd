extends SceneTree

const Bake := preload("res://tools/field_kit/bake_food.gd")
# Per-axis guide pairs: source pixels in tile (-1 takes full sheet), destination in hundredths of a cell.
# Keep the entire painted contour inside the silhouette before applying any shadow.
const GUIDES := {
	"golden_laurel": ["oddities",0,[44,12,470,288],[92,8,248,94,462,193]],
	"bronze_ritual_vessel": ["ritual",-1,[0,5,1536,295],[40,4,750,95,985,177]],
	"gilded_bust": ["odd_alt",4,[6,9,154,107,358,193,506,291],[65,5,243,108,459,194]],
	"golden_peacock": ["odd_alt",1,[52,8,320,192,430,292],[66,5,193,107,349,193,480,295]],
	"golden_colossus": ["oddities",4,[52,10,145,108,367,192,460,290],[14,5,183,108,470,296]],
	"golden_chariot": ["oddities",5,[4,6,317,192,491,296],[122,6,450,194]],
}

func _init() -> void:
	var brush := Image.load_from_file("res://tools/field_kit/masters/brush.png")
	for id in GUIDES:
		var g: Array = GUIDES[id]
		var def := load("res://data/items/"+id+".tres") as ItemDef
		var sheet := Image.load_from_file("res://tools/field_kit/masters/"+g[0]+".png")
		if def == null or sheet == null or sheet.get_size() != Vector2i(1536,1024):
			quit(1)
			return
		sheet.convert(Image.FORMAT_RGBA8)
		var tile := sheet if g[1] == -1 else sheet.get_region(Rect2i(g[1]%3*512,g[1]/3*512,512,512))
		if g[1] == -1:
			# Drop very low alpha residue in the full-size master before resizing.
			for y in tile.get_height():
				for x in tile.get_width():
					if tile.get_pixel(x,y).a < 0.1:
						tile.set_pixel(x,y,Color.TRANSPARENT)
		tile.fix_alpha_edges()
		Bake._paint(tile,brush,id)
		var size := def.shape.size_rotated(0)
		var icon := Image.create_empty(size.x*160,size.y*160,false,Image.FORMAT_RGBA8)
		var xs: Array = g[2]
		var ys: Array = g[3]
		for y in range(0,ys.size()-2,2):
			for x in range(0,xs.size()-2,2):
				var piece := tile.get_region(Rect2i(xs[x],ys[y],xs[x+2]-xs[x],ys[y+2]-ys[y]))
				var at := Vector2i(roundi(xs[x+1]*1.6),roundi(ys[y+1]*1.6))
				var end := Vector2i(roundi(xs[x+3]*1.6),roundi(ys[y+3]*1.6))
				piece.resize(end.x-at.x,end.y-at.y,Image.INTERPOLATE_LANCZOS)
				icon.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),at)
		for px in [60,160]:
			var img := Bake._fit(icon,size*px,px,1.0,id)
			for y in size.y:
				for x in size.x:
					if Vector2i(x,y) in def.shape.cells:
						continue
					var rect := Rect2i(x*px,y*px,px,px)
					var gap := img.get_region(rect)
					for v in px:
						for u in px:
							if gap.get_pixel(u,v).a > 0.25:
								push_error("%s overlap at %s" % [id,rect.position+Vector2i(u,v)])
								quit(1)
								return
					img.fill_rect(rect,Color.TRANSPARENT)
			var path: String = "res://assets/items/"+("@2x/" if px == 160 else "")+id+".png"
			if not FileAccess.file_exists(path) or img.save_png(path) != OK:
				quit(1)
				return
		print("OK ",id)
	quit()
