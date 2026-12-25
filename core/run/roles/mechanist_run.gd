## 机关师在一局里的专属部分（报告 478）。战斗里的那一半是 [MechanistBattle]，机关匣的扩格和进化在 [MechanistCase]
class_name MechanistRun
extends RoleRun

const Roles := preload("res://core/run/role_rules.gd")
## 【双向传动】左边那件自己出手时，只付百分之几耐力
const OWN_PAY := 30


func card_art() -> String:
	return "level/card_weapon_haste"


func bags_were_lent() -> bool:
	return true


func kit_skill() -> Dictionary:
	return {"active": false,
		"name": {"zh":"随身机关匣", "en":"Gear Case"},
		"text": {"zh":"匣内右侧武器出手会带动左侧武器，分别消耗耐力。左侧武器默认不自行出手。", "en":"Right-side attacks drive the left column. Each pays its own stamina. The left column starts with automatic attacks off."}}


#region 选牌
func card_useful(run: RunState, card_id: StringName) -> bool:
	if card_id in MechanistCase.EXPANSIONS:
		return not MechanistCase.expansion_plan(run, card_id, false).is_empty() or not MechanistCase.expansion_plan(run, card_id, true).is_empty()
	if card_id == &"card_mechanist_amplify":
		var lv := LevelModule.of(run)
		return lv.count_of(&"card_mechanist_shift") + lv.count_of(&"card_mechanist_charge") > 0
	return true


## 扩格的牌：格子先扩好才算拿到。没得选方向就先横后竖
func card_claimed(run: RunState, level: LevelModule, card_id: StringName, direction: int) -> bool:
	if card_id not in MechanistCase.EXPANSIONS:
		return true
	return level.eligible(card_id) and MechanistCase.expand(run, card_id, direction)
#endregion


#region 开战
## 机关匣：左侧是从动件（材料也算），右侧是主动件，跨着两边的都不算
func compile(run: RunState, spec: CombatantSpec) -> void:
	var me := MechanistBattle.of(spec)
	var box := Roles.bag(run, &"gear_case")
	if box == null:
		return
	var board := run.board
	var materials := preload("res://core/run/gear_material_map.gd").compile(board, box, Roles.rank(run, "retrofit") > 0, Roles.rank(run, "train") > 0)
	if not materials.is_empty():
		me.cards["materials"] = materials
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
			part.stopped = Roles.rank(run, "bidirectional") == 0
			if not part.stopped:
				me.own_pay[uid] = OWN_PAY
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
		me.drives[uid] = driven
		me.periods[uid] = (0.6 + 0.8 * occupied / (dims.z * dims.w)) * (0.8 + 0.1 * size[uid])
	for key in ["timing", "shift", "escape", "relay", "charge", "repeat", "pawl", "pressure", "resonance", "clutch", "recycle"]:
		me.cards[key] = Roles.rank(run, key)
	me.cards["energy"] = int(box.state.get("gear_energy", 0))
	me.cards["loss"] = int(box.state.get("gear_loss", 0))
	me.cards["train"] = Roles.rank(run, "train")
	if int(me.cards["train"]) > 0:
		for branch in ["parallel", "series"]:
			me.cards[branch] = Roles.rank(run, branch)
	me.cards["cogs"] = Roles.rank(run, "cogs")
	me.cards["amplify"] = Roles.rank(run, "amplify") if int(me.cards["shift"]) > 0 or int(me.cards["charge"]) > 0 else 0
	MechanistBattle.Train.prepare(board, board.contents_of(box.uid), spec)
	me.preload_first = Roles.rank(run, "preload") > 0
	me.discount = Roles.rank(run, "tune") * 8
	me.bonus[largest] = Roles.rank(run, "flywheel") * 12
#endregion


## 用同一传动器预览全员成功时的拓扑，不模拟耐力、蓄力与换挡。
static func train_hint(run: RunState) -> String:
	var spec := run.compile_player(true)
	var me := spec.role as MechanistBattle
	if me == null or me.drives.is_empty():
		return "请在机关匣右侧放入驱动件。"
	var sources: Array[int] = []
	sources.assign(me.drives.values()[0])
	var cards := me.cards.duplicate()
	var trace := {}
	cards["preview"] = trace
	var lines: Array[String] = ["假设各件均发动成功，不含换挡与蓄力。"]
	var name_of := func(id: int) -> String:
		var it := run.board.get_item(id)
		return "%s%s" % [it.def.display_name, it.origin + Vector2i.ONE]
	MechanistBattle.Train.send(cards, sources, 1.0, func(uid: int, power: float) -> bool:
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


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"brass_gear"
