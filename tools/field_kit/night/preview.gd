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
# Coordinates in the same 9x5 layout, with actual bag placement and tag checks.
const CONTENTS := {
	"023": {
		"beast_fang":Vector2i(0,0), "game_meat":Vector2i(1,1), "bronze_official_seal":Vector2i(0,3),
		"fire_crystal":Vector2i(3,0), "brass_gear":Vector2i(2,1), "crystal_shards":Vector2i(5,1),
		"mint_bundle":Vector2i(6,0), "dried_fruit":Vector2i(7,1), "healing_draught":Vector2i(8,0),
		"arrows":Vector2i(6,3), "ice_crystal":Vector2i(3,2), "prism_crystal":Vector2i(2,3),
		"blood_ruby":Vector2i(5,3),
	},
	"024": {
		"ale":Vector2i(0,0), "gold_ingot":Vector2i(2,1), "glazed_inkstone":Vector2i(3,0),
		"silver_goblet":Vector2i(6,1), "gilded_ring":Vector2i(5,0), "emerald":Vector2i(7,2),
		"brass_compass":Vector2i(3,3), "roast_meat_2":Vector2i(0,3), "mainspring":Vector2i(1,4),
	},
	"025": {
		"gold_ingot":Vector2i(0,0), "healing_draught":Vector2i(3,0),
		"brass_gear":Vector2i(0,1), "roast_meat_2":Vector2i(1,2), "blood_ruby":Vector2i(3,2),
	},
}
var equipped := "--equipped" in OS.get_cmdline_user_args()
var layered := "--layered" in OS.get_cmdline_user_args()
var batch_id := Batch.selected()
var targets := 0

func _populate() -> bool:
	var group: Dictionary = Batch.plan(db).get(batch_id,{})
	if group.is_empty():
		push_error("Specify an existing --batch")
		return false
	if layered:
		if equipped or CONTENTS.has(batch_id):
			push_error("--layered needs a non-bag batch without --equipped")
			return false
		grid = GridInventory.new(GRID,1,true)
		for x in [0,3,6]:
			var top := "treasure_satchel" if x == 3 else "lone_king_pack"
			if not grid.place(ItemInstance.create(db.get_def(top)),Vector2i(x,0)):
				return false
			if not grid.place(ItemInstance.create(db.get_def("bag_leather")),Vector2i(x,2)):
				return false
	if equipped:
		if not CONTENTS.has(batch_id):
			push_error("Missing equipped fixture for "+batch_id)
			return false
		grid = GridInventory.new(GRID,1,true)
	targets = group.size()
	var target_uids := {}
	var crossings := 0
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
		if not grid.place(item,group[id].origin,group[id].rotation):
			push_error("Cannot place "+id)
			return false
		if layered and grid.bag_of(item.uid) == GridInventory.EMPTY_UID:
			crossings += 1
		target_uids[item.uid] = true
		for px in [60,160]:
			var tex := ItemPainter.art_of(def,px,variant)
			if not tex and "--baseline" in OS.get_cmdline_user_args():
				continue
			if not tex or Vector2i(tex.get_size()) != Vector2i(ItemPainter.art_rect(def,px).size.round()):
				push_error("Texture size mismatch for "+id)
				return false
	if layered:
		print("LAYERED_OK bags=",grid.bags().size()," targets=",targets," crossings=",crossings)
	if equipped:
		return _fill_bags()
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

func _fill_bags() -> bool:
	if grid.bags().size() != targets:
		push_error("Expected all targets on bag layer")
		return false
	var used := {}
	var crossings := 0
	var contents: Dictionary = CONTENTS[batch_id]
	for id: String in contents:
		var def := db.get_def(id)
		if not def or def.is_bag:
			push_error("Invalid bag content "+id)
			return false
		var item := ItemInstance.create(def)
		if not grid.place(item,contents[id]):
			push_error("Cannot equip "+id+" in "+batch_id)
			return false
		var owners := {}
		for cell in item.cells():
			var owner := grid.bag_at(item.origin+cell)
			if owner == GridInventory.EMPTY_UID:
				return false
			owners[owner] = true
			used[owner] = true
		if owners.size() > 1:
			if grid.bag_of(item.uid) != GridInventory.EMPTY_UID:
				return false
			crossings += 1
			print("CROSS_BAG ",id)
	if used.size() != targets or (targets > 1 and crossings == 0):
		push_error("Not all bags exercised in "+batch_id)
		return false
	print("EQUIPPED_OK bags=",targets," contents=",contents.size()," crossings=",crossings)
	return true

func _set_cell_size(index: int) -> void:
	super(index)
	board.position.x = size.x*0.5-GRID.x*board.cell_px*0.5

func _draw() -> void:
	if not cloth:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("211d1a"))
	var px := board.cell_px
	var dims := Vector2(GRID)*px
	draw_texture_rect(cloth,Rect2(board.position,dims).grow(0.1*px),false)
	var title := "已装备背包" if equipped else "行囊混装"
	if layered:
		title = "六包混装"
	_label("%s    ·    每格 %d 像素" % [title,int(px)],800,256,31,"f5d6a5")
	var state := "重绘前" if baseline else "重绘后"
	_label("第 %s 批    ·    %d 件%s    ·    同包共 %d 件" % [batch_id,targets,state,grid.items().size()],800,778,23,"d8b683")
	_label("空格切换 80 / 60 / 48 像素",800,925,20,"bc9e80")
