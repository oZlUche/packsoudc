extends "res://tools/field_kit/valuables_six.gd"

const Batch := preload("res://tools/field_kit/night/batch.gd")
const ANCHORS := [
	"glazed_inkstone","blood_ruby","silver_brooch","gold_nugget","emerald",
	"roast_meat_2","ale","healing_draught","amethyst_geode","sealed_wine_jar",
	"silver_goblet","gilded_phiale","gold_torque","gold_ingot","silver_bar",
	"poison_vial","mead","bandage_roll","dried_fruit","brass_compass",
	"gilded_ring","jade_cicada","pearl_pendant","meat_stew","bronze_official_seal",
	"insect_amber","silver_nugget","warped_obsidian","ration","salve",
]
var batch_id := Batch.selected()
var targets := 0

func _populate() -> bool:
	var group: Dictionary = Batch.plan(db).get(batch_id,{})
	if group.is_empty():
		push_error("Specify an existing --batch")
		return false
	targets = group.size()
	var target_uids := {}
	for id: String in group:
		var def := db.get_def(id.get_slice("@",0))
		var item := ItemInstance.create(def)
		var variant := StringName()
		if "@" in id:
			var suffix := id.get_slice("@",1)
			variant = StringName(suffix)
			var level := suffix.substr(1).to_int()
			if suffix.begins_with("c") and def.wear:
				# Use a real charge count in this art band. Full durability uses the base art.
				for charge in range(def.wear.max_charges):
					if def.wear.art_variant(charge) == level:
						item.state[WearProfile.CHARGES_KEY] = charge
						break
			elif suffix.begins_with("s") and def.growth:
				item.state[GrowthProfile.STAGE_KEY] = level
			if ItemPainter.variant_of(item) != variant:
				push_error("Cannot reproduce state for "+id)
				return false
			print("VARIANT_OK ",id," state=",item.state)
		if not grid.place(item,group[id].origin):
			push_error("Cannot place "+id)
			return false
		target_uids[item.uid] = true
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px,variant)
			if not tex and "--baseline" in OS.get_cmdline_user_args():
				continue
			if not tex or Vector2i(tex.get_size()) != def.shape.size_rotated(0)*px:
				push_error("Texture size mismatch for "+id)
				return false
	for id: String in ANCHORS:
		var def := db.get_def(id)
		var fit := grid.find_first_fit(def,false)
		if fit.found and not grid.place(ItemInstance.create(def),fit.origin):
			return false
	# Leave no holes, including missing cells inside irregular shapes.
	for y in GRID.y:
		for x in GRID.x:
			var cell := Vector2i(x,y)
			if grid.cell_uid(cell) == GridInventory.EMPTY_UID:
				if not grid.place(ItemInstance.create(db.get_def("dried_fruit")),cell):
					return false
	# Diagnostic pass: preserve the exact positions of all unrelated items.
	if "--neighbors-only" in OS.get_cmdline_user_args():
		var original := grid.items().size()
		for inst in grid.items():
			if target_uids.has(inst.uid) and not grid.remove(inst.uid):
				return false
		if grid.items().size() != original-targets:
			return false
	return true

func _set_cell_size(index: int) -> void:
	super(index)
	board.position.x = size.x*0.5-GRID.x*board.cell_px*0.5

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	var px := board.cell_px
	var dims := Vector2(GRID)*px
	draw_texture_rect(cloth,Rect2(board.position,dims).grow(0.1*px),false)
	_label("行囊混装    ·    每格 %d 像素" % int(px),800,256,31,"f5d6a5")
	var state := "重绘前" if baseline else "重绘后"
	_label("第 %s 批    ·    %d 件%s    ·    同包共 %d 件" % [batch_id,targets,state,grid.items().size()],800,778,23,"d8b683")
	_label("空格切换 80 / 60 / 48 像素",800,925,20,"bc9e80")
