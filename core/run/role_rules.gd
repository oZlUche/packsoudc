## 出征角色的局内规则。仅在自己的棋盘上读配发实物，临时战斗数值不写回定义。
extends RefCounted


static func rank(run: RunState, key: String) -> int:
	var lv := LevelModule.of(run)
	if lv == null or lv.paused:
		return 0
	var id := StringName("card_%s_%s" % [run.character_id, key])
	if run.active_faith_id() != &"" and (lv.rules().is_qual(id) or lv.rules().card(id).has("after")):
		return 0
	return lv.count_of(id)


static func bag(run: RunState, id: StringName) -> ItemInstance:
	for it: ItemInstance in run.board.bags():
		if it.is_pinned() and it.def.id == id:
			return it
	return null


static func before_battle(run: RunState, spec: CombatantSpec) -> void:
	RoleRun.of(run).compile(run, spec)     # 478：搬进角色基类的都从这里走
	if run.character_id != &"mechanist":
		return
	var box := bag(run, &"gear_case")
	if box == null:
		return
	var board := run.board
	var materials := preload("res://core/run/gear_material_map.gd").compile(board, box, rank(run, "retrofit") > 0, rank(run, "train") > 0)
	if not materials.is_empty():
		spec.gear_cards["materials"] = materials
	var driven: Array[int] = []
	var drivers: Array[int] = []
	var largest := 0
	var dims := preload("res://core/inventory/bag_geometry.gd").dims(box)
	var occupied := 0
	var size := {}
	for uid in board.contents_of(box.uid):
		var it := board.get_item(uid)
		var local := GridInventory.to_local(box, it)
		var cells := it.def.cells_rotated(local.rot)
		var right := 0
		for c in cells:
			if c.x + local.origin.x >= dims.x:
				right += 1
		if materials.has(uid):
			driven.append(uid)
			size[uid] = cells.size()
			continue
		var part := spec.item_of(uid)
		if part == null or not part.rules.any(func(r: AbilityRule) -> bool: return r.trigger.is_self_driven()):
			continue
		size[uid] = cells.size()
		if right == 0:
			driven.append(uid)
			part.stopped = rank(run, "bidirectional") == 0
		elif right == cells.size():
			drivers.append(uid)
	for y in dims.w:
		for x in range(dims.x, dims.x + dims.z):
			var p := box.def.shape.transform_point(Vector2i(x, y), box.rotation)
			if board.cell_uid(box.origin + p) != GridInventory.EMPTY_UID:
				occupied += 1
	driven.sort_custom(func(a: int, b: int) -> bool:
		return GridInventory.to_local(box, board.get_item(a)).origin.y < GridInventory.to_local(box, board.get_item(b)).origin.y)
	for uid in driven:
		if largest == 0 or size[uid] > size[largest]:
			largest = uid
	for uid in drivers:
		spec.gear_drives[uid] = driven
		spec.gear_period[uid] = (0.6 + 0.8 * occupied / (dims.z * dims.w)) * (0.8 + 0.1 * size[uid])
	for key in ["timing", "shift", "escape", "relay", "charge", "repeat", "pawl", "pressure", "resonance", "clutch", "recycle"]:
		spec.gear_cards[key] = rank(run, key)
	spec.gear_cards.energy = int(box.state.get("gear_energy", 0))
	spec.gear_cards.loss = int(box.state.get("gear_loss", 0))
	spec.gear_cards.train = rank(run, "train")
	if spec.gear_cards.train > 0:
		for branch in ["parallel", "series"]:
			spec.gear_cards[branch] = rank(run, branch)
	spec.gear_cards.cogs = rank(run, "cogs")
	spec.gear_cards.amplify = rank(run, "amplify") if spec.gear_cards.shift > 0 or spec.gear_cards.charge > 0 else 0
	preload("res://core/battle/gear_train.gd").prepare(board, board.contents_of(box.uid), spec)
	spec.gear_preload = rank(run, "preload") > 0
	spec.gear_discount = rank(run, "tune") * 8
	spec.gear_bonus[largest] = rank(run, "flywheel") * 12


## 用同一传动器预览全员成功时的拓扑，不模拟耐力、蓄力与换挡。
static func train_hint(run: RunState) -> String:
	var spec := run.compile_player(true)
	if spec.gear_drives.is_empty():
		return "请在机关匣右侧放入驱动件。"
	var sources: Array[int] = []
	sources.assign(spec.gear_drives.values()[0])
	var cards := spec.gear_cards.duplicate()
	var trace := {}
	cards["preview"] = trace
	var lines: Array[String] = ["假设各件均发动成功，不含换挡与蓄力。"]
	var name_of := func(id: int) -> String:
		var it := run.board.get_item(id)
		return "%s%s" % [it.def.display_name, it.origin + Vector2i.ONE]
	preload("res://core/battle/gear_train.gd").send(cards, sources, 1.0, func(uid: int, power: float) -> bool:
		var row: Dictionary = trace[uid]
		var inputs: Array[String] = []
		if int(cards.get("parallel", 0)) > 0:
			for parent: int in row.inputs:
				inputs.append("%s %.1f%%" % [name_of.call(parent), row.inputs[parent] * 100.0])
		else:
			var prev: int = row.from
			while trace.has(prev):
				inputs.push_front(name_of.call(prev))
				prev = trace[prev].from
		var via := " + " if int(cards.get("parallel", 0)) > 0 else " → "
		var suffix := "转出 %.1f%%" % (row.power * 80.0) if int(row.left) > 0 else "到此为止"
		var relay := float(cards.network[uid].relay)
		if relay > 0:
			suffix = "中继转出 %.1f%%" % (row.power * relay * 100.0)
		lines.append("%s → %s ×%.3f（%s）" % [via.join(inputs), name_of.call(uid), power, suffix])
		return true)
	return "当前没有可传动的匣外道具。" if lines.size() == 1 else "\n".join(lines)
