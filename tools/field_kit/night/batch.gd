extends RefCounted

const PATH := "res://tools/field_kit/night/queue.tsv"
const ROOT := "res://tools/field_kit/masters/night/"
const GRID := Vector2i(9,5)

static func selected() -> String:
	var args := OS.get_cmdline_user_args()
	var idx := args.find("--batch")
	return args[idx+1] if idx >= 0 and idx+1 < args.size() else ""

static func mask_of(def: ItemDef) -> String:
	var span := def.shape.size_rotated(0)
	var rows := PackedStringArray()
	for y in span.y:
		var row := ""
		for x in span.x:
			row += "#" if Vector2i(x,y) in def.shape.cells else "."
		rows.append(row)
	return "/".join(rows)

# Validate the complete plan so a shape change cannot silently move an adjacent item.
static func plan(db: ItemDatabase) -> Dictionary:
	var file := FileAccess.open(PATH,FileAccess.READ)
	if not file:
		push_error("Missing queue")
		return {}
	file.get_line()
	var groups := {}
	var taken := {}
	var seen := {}
	while file.get_position() < file.get_length():
		var row := file.get_line().split("\t")
		if row.size() != 7:
			push_error("Invalid row: "+str(row))
			return {}
		var batch := row[0]
		var id := row[1]
		var base_id := id.get_slice("@",0)
		var def := db.get_def(base_id)
		if "@" in id and ItemPainter.variant_file(def,StringName(id.get_slice("@",1))) != id:
			push_error("Unknown art variant "+id)
			return {}
		var origin := Vector2i(row[4].to_int(),row[5].to_int())
		var fill := row[6].to_float()
		if not def or seen.has(id) or def.id != StringName(base_id) or mask_of(def) != row[3] or fill <= 0 or fill > 1:
			push_error("Check "+batch+" / "+id)
			return {}
		seen[id] = true
		if not groups.has(batch):
			groups[batch] = {}
			taken[batch] = {}
		# The preview is five rows tall. Long weapons use a horizontal placement.
		var rot := 1 if def.shape.size_rotated(0).y > GRID.y else 0
		for cell in def.cells_rotated(rot):
			var at: Vector2i = origin+cell
			if not Rect2i(Vector2i.ZERO,GRID).has_point(at) or taken[batch].has(at):
				push_error("Invalid placement "+batch+" / "+id+" at "+str(at))
				return {}
			taken[batch][at] = true
		groups[batch][id] = {"origin":origin,"fill":fill,"rotation":rot}
	print("QUEUE_OK batches=",groups.size()," files=",seen.size())
	return groups
