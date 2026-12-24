## P04（docs/collaboration/P04.md §1、§2）：编译期的三层构筑加成 —— 永久词条、孤王行囊、大地守护。
## 全是纯函数，只读棋盘与实例，正式编译、P03 试摆和提示共用这一份（[BattleCompiler.compile] 调用）。
##
## - 词条（[ItemAffixes]）：固定、比例照加；贴边要有一格贴棋盘边界或缺格（和【天地】分层的「大地」同一判定），
##   留白要整件在一个包里且这个包至少还空 `min_free` 格。条件不满足只休眠。
## - 孤王行囊（[member ItemDef.bag_solo]）：碰到这个包的东西（整件在里面的 + 跨在上面的 + 不参战的）去重后恰好一件、
##   整件在包里、参战、在词条清单里 → 这件每有一个空格加一份。零空格没有。
## - 大地守护（[TempLayers]）：奉大地时，挂着它的盾按分层：大地自身格挡 +2；支柱自身 +1，再给四邻接触的另一面合格参战盾 +1
##   （多个按行、列、编号取第一件，接触多格不重复）；穹顶没有。
class_name BuildLayers
extends RefCounted

const GROUND_SELF := 2
const PILLAR_SELF := 1
const PILLAR_NEIGHBOUR := 1


#region 词条
static func apply_affixes(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	if board == null:
		return
	var deep := {}
	var deep_ready := false
	var r := ItemAffixes.rules()
	for uid in fighters:
		var inst := board.get_item(uid)
		var data := MovedAffix.live(inst, board)     # SCAV-MOVE-01：临时移入的也算
		if data.is_empty():
			continue
		var stat := ItemAffixes.stat_for(inst.def, String(data.get("src", "")), r)     # P05-3：按品类的来源落在品类主属性上
		if not ItemAffixes.STATS.has(stat):
			continue
		var key: StringName = ItemAffixes.STATS[stat]
		for raw in data.get("rolls", []):
			var row: Dictionary = raw
			var id := StringName(String(row.get("id", "")))
			var value := int(row.get("value", 0))
			if value <= 0:
				continue
			match id:
				ItemAffixes.FLAT:
					StatModifier.make(key, StatModifier.Mode.ADD, value).apply_to(stats[uid], 1)
				ItemAffixes.PCT:
					if key != BattleStats.BLOCK and not BattleStats.additive_only(key):
						StatModifier.make(key, StatModifier.Mode.MULT, value).apply_to(stats[uid], 1)
				ItemAffixes.EDGE:
					if not deep_ready:
						deep = EarthHeaven.depths(board)
						deep_ready = true
					if touches_edge(inst, deep):
						StatModifier.make(key, StatModifier.Mode.ADD, value).apply_to(stats[uid], 1)
				ItemAffixes.ROOM:
					var need := int(((r.get("candidates", {}) as Dictionary).get(String(ItemAffixes.ROOM), {}) as Dictionary).get("min_free", 2))
					if room_ok(board, uid, need):
						StatModifier.make(key, StatModifier.Mode.ADD, value).apply_to(stats[uid], 1)
				_:
					AffixKinds.apply(board, inst, id, value, key, fighters, stats[uid])     # AFFIX-01


## 贴边：至少一格离边界 0 圈（[method EarthHeaven.depths]）
static func touches_edge(inst: ItemInstance, deep: Dictionary) -> bool:
	for local in inst.cells():
		if int(deep.get(inst.origin + local, 0)) == 0:
			return true
	return false


## 留白：整件在一个包里，这个包还空着至少 [param need] 格
static func room_ok(board: GridInventory, uid: int, need: int) -> bool:
	var bag_uid := board.bag_of(uid)
	return bag_uid != GridInventory.EMPTY_UID and free_cells(board, bag_uid) >= need


## 这个包里还空着几个能放东西的格
static func free_cells(board: GridInventory, bag_uid: int) -> int:
	var bag := board.get_item(bag_uid)
	if bag == null:
		return 0
	var n := 0
	for local in bag.cells():
		var c := bag.origin + local
		if not board.is_blocked(c) and board.cell_uid(c) == GridInventory.EMPTY_UID:
			n += 1
	return n
#endregion


#region 孤王行囊
## 这个包现在给谁加多少：{"uid", "stat", "free", "amount"}；不生效返回空表并在 "why" 里说原因（给提示用）
static func solo_of(board: GridInventory, bag_uid: int, fighters: Array[int]) -> Dictionary:
	var bag := board.get_item(bag_uid) if board != null else null
	if bag == null or bag.def == null or bag.def.bag_solo.is_empty():
		return {}
	var touching := {}
	for uid in board.contents_of(bag_uid):
		touching[uid] = true
	for uid in board.straddlers_of(bag_uid):
		touching[uid] = true
	if touching.size() != 1:
		return {"why": "empty" if touching.is_empty() else "crowded", "count": touching.size()}
	var uid: int = touching.keys()[0]
	if board.bag_of(uid) != bag_uid:
		return {"why": "straddle", "uid": uid}
	if not fighters.has(uid):
		return {"why": "benched", "uid": uid}
	var stat := ItemAffixes.stat_of(board.get_item(uid).def)
	var per := int(bag.def.bag_solo.get(String(stat), 0))
	if per <= 0:
		return {"why": "no_stat", "uid": uid}
	var free := free_cells(board, bag_uid)
	if free <= 0:
		return {"why": "no_room", "uid": uid}
	return {"uid": uid, "stat": stat, "free": free, "amount": per * free}


static func apply_solo_bags(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	if board == null:
		return
	for raw in board.items():
		var bag := raw as ItemInstance
		if bag == null or bag.def == null or bag.def.bag_solo.is_empty() or not board.acts_as_bag(bag.def):
			continue
		var got := solo_of(board, bag.uid, fighters)
		if not got.has("amount"):
			continue
		var key: StringName = ItemAffixes.STATS[got["stat"]]
		StatModifier.make(key, StatModifier.Mode.ADD, int(got["amount"])).apply_to(stats[int(got["uid"])], 1)
#endregion


#region 大地守护
## 每件挂着大地守护的盾这一场给谁加多少格挡：[{"from", "to", "amount", "role"}]（按 from 升序）
static func earth_guard_grants(board: GridInventory, fighters: Array[int], dormant: Dictionary = {}) -> Array:
	var out: Array = []
	if board == null:
		return out
	var roles := {}
	var roles_ready := false
	for uid in fighters:
		var inst := board.get_item(uid)
		if dormant.has(uid) or StringName(String(TempLayers.of(inst).get("kind", ""))) != TempLayers.EARTH_GUARD:
			continue
		if not roles_ready:
			roles = EarthHeaven.roles(board, true)
			roles_ready = true
		var role: StringName = roles.get(uid, &"")
		match role:
			EarthHeaven.GROUND:
				out.append({"from": uid, "to": uid, "amount": GROUND_SELF, "role": role})
			EarthHeaven.PILLAR:
				out.append({"from": uid, "to": uid, "amount": PILLAR_SELF, "role": role})
				var other := pillar_target(board, uid, fighters, dormant)
				if other != GridInventory.EMPTY_UID:
					out.append({"from": uid, "to": other, "amount": PILLAR_NEIGHBOUR, "role": role})
	return out


## 支柱的那一面邻盾：四邻接触、参战、清单里的盾、不是自己；多个按行、列、编号取第一件
static func pillar_target(board: GridInventory, uid: int, fighters: Array[int], dormant: Dictionary = {}) -> int:
	var inst := board.get_item(uid)
	var mine := {}
	for local in inst.cells():
		mine[inst.origin + local] = true
	var best := GridInventory.EMPTY_UID
	var best_key := Vector3i(1 << 30, 1 << 30, 1 << 30)
	for c in mine:
		for d in EarthHeaven.DIRS:
			var other := board.cell_uid((c as Vector2i) + d)
			if other == GridInventory.EMPTY_UID or other == uid or not fighters.has(other) or dormant.has(other):
				continue
			var o := board.get_item(other)
			if o == null or not o.def.tags.has(&"shield") or ItemAffixes.stat_of(o.def) != &"block":
				continue
			var k := Vector3i(o.origin.y, o.origin.x, other)
			if k < best_key:
				best_key = k
				best = other
	return best


static func apply_earth_guard(board: GridInventory, fighters: Array[int], stats: Dictionary, dormant: Dictionary = {}) -> void:
	for g in earth_guard_grants(board, fighters, dormant):
		StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, int(g["amount"])).apply_to(stats[int(g["to"])], 1)
#endregion
