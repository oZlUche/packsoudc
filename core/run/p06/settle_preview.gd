## P06-0（docs/collaboration/推进/P06.md）：只读的结算去向预览 —— 原型，不挂正式入口、不写存档、不发奖励、不改共享结算。
## 拿结算前那一局的只读副本（[method RunState.to_dict] → [method RunState.from_dict]），逐件判去向，原局一个字节都不动。
##
## 判的顺序（P06「一件物品如何结算」）：
##   1. 不结算：商人的（还没成交）、随身之物（钉在角色身上）、委托物 —— 这几样本来就不进结算
##   2. 已确认托付（[SafeModule] 交出去的）→ 已保住 · 托付待领
##   3. 撤离：棋盘上的 → 已带出；战败：还在【匣】里的 → 已保住 · 牺牲待领，匣本身消耗
##   4. 遗失行囊候选：没保住的里面，按配置名单挑一件（价值最高，等价按定义 id、编号排）→ 可追索
##   5. 其余 → 已损失
## 【匣】（牺牲）和【遗失行囊】还没有实物，这里用 [param sim] 显式给「模拟输入」，结果里逐条标出来。
## 容器和内容分开判（包是一件，包里的东西各是一件）；一摞按件数记。
class_name SettlePreview
extends RefCounted

const KEPT := "kept"            # 已保住
const CARRIED := "carried"      # 已带出（撤离）
const RECOVERABLE := "recoverable"     # 可追索
const LOST := "lost"            # 已损失
const SKIPPED := "skipped"      # 不结算

const WHY_MERCHANT := "merchant"
const WHY_ON_TABLE := "on_table"     # QA-P06-Preview：你放上商人秤的（待售，没成交）—— 列出来，不结算
const WHY_PINNED := "pinned"
const WHY_COMMISSION := "commission"
const WHY_RUN_ONLY := "run_only"     # GARDENER-02
const WHY_ENTRUSTED := "entrusted"
const WHY_CARRIED := "carried"
const WHY_SACRIFICE := "sacrifice"
const WHY_BOX_USED := "box_used"
const WHY_BOX_IDLE := "box_idle"
const WHY_LOST_BAG := "lost_bag"
const WHY_NOT_LISTED := "not_listed"
const WHY_LEFT := "left"

## 遗失行囊不挑的：金银、消耗品（食物、药、弹药、补给、食材）
const NOT_EQUIPMENT: Array[StringName] = [&"food", &"remedy", &"charm", &"ammo", &"supply", &"ingredient", &"seed"]


## [param outcome] = &"extracted" / &"defeated"。[param sim]（都可省）：
##   box_uids     Array[int]  当作【匣】的包（棋盘上的包，里面的东西 = 棋盘上落在这个包里的件）；初试只允许一个生效，取编号最小的那个
##   lost_pool    Array[String]  遗失行囊的高价值装备名单（定义 id）；没给 = 不生成
##   old_record   Dictionary  上一份遗失行囊记录 {"uid", "state": "pending" / "retrieved"}：取回过的不能再领（预览只显示，不复活）；
##                QA-P06-Preview：还「pending」（没领）= 保留旧记录、这一次不生成第二份（正式的单份约束按 P06-3）
## 返回 {outcome, rows: Array[Dictionary], totals: {类 → 件数}, counts: {定义 id → 件数}, box, lost_bag, sim: Array[String], error: String}
## QA-P06-Preview：同一编号出现在两处（坏档、双持）= 冲突：error 写明编号，rows 为空、不生成任何保住 / 可追索的结果
static func preview(state: RunState, outcome: StringName, sim: Dictionary = {}) -> Dictionary:
	var out := {"outcome": String(outcome), "rows": [], "totals": {}, "counts": {}, "box": -1, "lost_bag": -1, "sim": [], "error": ""}
	if state == null:
		return out
	var merchant := {}     # 未成交的归属只在开着的店里看得到（副本不带店）：先从原局读出来
	for raw in state._owned_now():
		if state._merchant_owns((raw as ItemInstance).uid):
			merchant[(raw as ItemInstance).uid] = true
	var table: Array = []     # QA-P06-Preview：你放上秤、还没成交的（在商人棋盘上，副本里没有）—— 原局读出来，列为不结算
	var shop: ShopSession = state.events.current_shop if state.events != null else null
	if shop != null and shop.active:
		for raw in shop.board.items():
			if not shop.is_merchants((raw as ItemInstance).uid):
				table.append(raw)
	var dup := _duplicate_uid(state)
	if dup >= 0:
		out["error"] = "duplicate_uid:%d" % dup     # 冲突：明确报错，不出任何可领结果
		return out
	var copy := RunState.from_dict(state.to_dict(), state.chapter, state.items, state.enemies, state.sets)
	if copy == null:
		return out
	_judge(copy, outcome == &"extracted", sim, merchant, out)
	copy.dispose()
	for raw in table:
		var it := raw as ItemInstance
		var r := {"uid": it.uid, "def": String(it.def.id), "name": Names.of(it.def), "n": it.stack_count(), "where": "shop_table",
			"cat": SKIPPED, "why": WHY_ON_TABLE, "sim": false}
		(out["rows"] as Array).append(r)
		out["totals"][SKIPPED] = int(out["totals"].get(SKIPPED, 0)) + it.stack_count()
		out["counts"][r["def"]] = int(out["counts"].get(r["def"], 0)) + it.stack_count()
	return out


## 原局里同一编号出现在不止一处（棋盘、地面、托付、节点寄存、开着的店的货架）：返回那个编号；没有 -1
static func _duplicate_uid(state: RunState) -> int:
	var seen := {}
	var all: Array = state._owned_now()
	var stored := NodeStorageModule.of(state)
	if stored != null:
		for contents in stored.nodes.values():
			all.append_array(contents)
	var shop: ShopSession = state.events.current_shop if state.events != null else null
	if shop != null and shop.active:
		all.append_array(shop.display_items())
	var dups: Array[int] = []
	for raw in all:
		var uid := (raw as ItemInstance).uid
		if seen.has(uid):
			dups.append(uid)
		seen[uid] = true
	if dups.is_empty():
		return -1
	dups.sort()
	return dups[0]


static func _judge(s: RunState, extracted: bool, sim: Dictionary, merchant: Dictionary, out: Dictionary) -> void:
	var safe := SafeModule.of(s)
	var all: Array = s._owned_now()
	var stored := NodeStorageModule.of(s)
	if stored != null:
		for contents in stored.nodes.values():
			all.append_array(contents)
	all.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	var rows := {}
	# 1. 不结算
	var open: Array[ItemInstance] = []
	for raw in all:
		var it := raw as ItemInstance
		var why := ""
		if merchant.has(it.uid):
			why = WHY_MERCHANT
		elif it.is_pinned():
			why = WHY_PINNED
		elif it.def.is_commission():
			why = WHY_RUN_ONLY if it.def.is_run_only() else WHY_COMMISSION
		if why != "":
			rows[it.uid] = _row(s, it, SKIPPED, why)
		else:
			open.append(it)
	# 2. 已确认托付
	for it in open:
		if safe != null and safe.is_sealed(it.uid) and safe.inventory.has_item(it.uid):
			rows[it.uid] = _row(s, it, KEPT, WHY_ENTRUSTED)
	# 3. 撤离带出 / 战败牺牲
	var boxes: Array = (sim.get("box_uids", []) as Array).duplicate()
	boxes.sort()
	if not boxes.is_empty():
		(out["sim"] as Array).append("匣 = 编号 %s（模拟输入，初试只认一个：%d）" % [str(boxes), int(boxes[0])])
	for it in open:
		if rows.has(it.uid):
			continue
		if extracted:
			if s.board.has_item(it.uid):
				rows[it.uid] = _row(s, it, CARRIED, WHY_CARRIED)
			continue
		if boxes.is_empty() or not s.board.has_item(it.uid):
			continue
		var box := int(boxes[0])
		if it.uid == box:
			rows[it.uid] = _row(s, it, LOST, WHY_BOX_USED, true)
			out["box"] = box
		elif boxes.has(it.uid):
			rows[it.uid] = _row(s, it, LOST, WHY_BOX_IDLE, true)
		elif s.board.bag_of(it.uid) == box:
			rows[it.uid] = _row(s, it, KEPT, WHY_SACRIFICE, true)
	# 4. 遗失行囊（只从没保住的里挑，撤离没有损失就不挑）
	var pool: Array = sim.get("lost_pool", [])
	if not pool.is_empty():
		(out["sim"] as Array).append("遗失行囊名单（模拟配置）：%s" % ", ".join(pool.map(func(x: Variant) -> String: return String(x))))
	var best: ItemInstance = null
	var old: Dictionary = sim.get("old_record", {})
	var old_pending := String(old.get("state", "")) == "pending"
	for it in open:
		if old_pending:
			break     # QA-P06-Preview：上一份还没领 —— 保留它，这一次不生成第二份
		if rows.has(it.uid) or not pool.has(String(it.def.id)) or not _equipment(it.def):
			continue
		if best == null or _before(it, best):
			best = it
	if not old.is_empty():
		(out["sim"] as Array).append("上一份遗失行囊：编号 %d，%s（模拟输入；取回过的不复活%s）" % [int(old.get("uid", -1)), String(old.get("state", "")),
			"；还没领 = 保留旧记录，不生成第二份" if old_pending else ""])
	if best != null:
		rows[best.uid] = _row(s, best, RECOVERABLE, WHY_LOST_BAG, true)
		out["lost_bag"] = best.uid
	# 5. 其余
	for it in open:
		if not rows.has(it.uid):
			var listed := pool.has(String(it.def.id)) and _equipment(it.def)
			rows[it.uid] = _row(s, it, LOST, WHY_LEFT if listed or pool.is_empty() else WHY_NOT_LISTED)
	var list: Array = []
	for raw in all:
		var r: Dictionary = rows[(raw as ItemInstance).uid]
		list.append(r)
		out["totals"][r["cat"]] = int(out["totals"].get(r["cat"], 0)) + int(r["n"])
		out["counts"][r["def"]] = int(out["counts"].get(r["def"], 0)) + int(r["n"])
	out["rows"] = list


static func _equipment(def: ItemDef) -> bool:
	return not def.is_bullion() and not def.tags.any(func(t: StringName) -> bool: return NOT_EQUIPMENT.has(t))


## 价值高的先；一样按定义 id、编号（稳定身份）
static func _before(a: ItemInstance, b: ItemInstance) -> bool:
	var va := ItemValue.of_instance(a)
	var vb := ItemValue.of_instance(b)
	if va != vb:
		return va > vb
	if a.def.id != b.def.id:
		return String(a.def.id) < String(b.def.id)
	return a.uid < b.uid


static func _row(s: RunState, it: ItemInstance, cat: String, why: String, simulated: bool = false) -> Dictionary:
	return {"uid": it.uid, "def": String(it.def.id), "name": Names.of(it.def), "n": it.stack_count(), "where": _where(s, it),
		"cat": cat, "why": why, "sim": simulated}


static func _where(s: RunState, it: ItemInstance) -> String:
	var safe := SafeModule.of(s)
	if safe != null and safe.inventory != null and safe.inventory.has_item(it.uid):
		return "safe"
	if s.board != null and s.board.has_item(it.uid):
		var bag := s.board.bag_of(it.uid)
		return "board" if bag == GridInventory.EMPTY_UID else "board:bag%d" % bag
	if s.storage != null and s.storage.has_item(it.uid):
		return "ground"
	return "elsewhere"


## 一行给人看的：「甲 长剑 ×1 · 已保住 · 托付待领」
static func line(r: Dictionary) -> String:
	return "%s ×%d · %s · %s%s" % [r["name"], int(r["n"]), cat_text(String(r["cat"])), why_text(String(r["why"])), "（模拟）" if bool(r["sim"]) else ""]


static func cat_text(cat: String) -> String:
	return {KEPT: "已保住", CARRIED: "已带出", RECOVERABLE: "可追索", LOST: "已损失", SKIPPED: "不结算"}.get(cat, cat)


static func why_text(why: String) -> String:
	return {WHY_MERCHANT: "商人的，还没成交", WHY_ON_TABLE: "待售，还没成交", WHY_PINNED: "随身之物", WHY_COMMISSION: "委托物", WHY_RUN_ONLY: "仅本趟有用", WHY_ENTRUSTED: "托付待领",
		WHY_CARRIED: "正常带出", WHY_SACRIFICE: "牺牲待领", WHY_BOX_USED: "匣消耗", WHY_BOX_IDLE: "第二个匣不生效",
		WHY_LOST_BAG: "遗失行囊", WHY_NOT_LISTED: "不在遗失名单里", WHY_LEFT: "没有保护"}.get(why, why)
