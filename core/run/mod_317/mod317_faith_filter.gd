## MOD-317：信仰没开的局，掉落与精英宝箱里归神的东西拿掉的逐件解释（只读）。
## 照 NodeEvents._strip_faith（普通掉落 dropped、珍宝 treasure、额外奖励 bounty 三处，按原顺序留下不归神的；
## 找不到定义的照留）和 _faith_ok（精英宝箱必出的一件与多给的一件，归神的换成空、不补抽）逐件说明去向。
## 输入是赐福替换之后的那一份（不改 MOD-294 的变体选择，也不改 MOD-189 的奖励资格）；都在副本上算。
class_name Mod317FaithFilter
extends RefCounted

const KEY := &"loot.faith_filter"
const KEYS := ["dropped", "treasure", "bounty"]

## 每件的去向
const KEPT := &"kept"     # 不归神，留下
const KEPT_MISSING := &"kept_missing"     # 找不到定义，原函数照留（记为异常）
const REMOVED := &"removed"     # 归神（信物、赐福版、手写的赐福道具），拿掉
const FAITH_ON := &"faith_on"     # 这局有信仰，不过滤


## 一件归不归神：{found, faith, blessed}
static func faith_of(items: ItemDatabase, id: StringName) -> Dictionary:
	var d := items.get_def(id) if items != null else null
	return {"found": d != null, "faith": d != null and d.has_faith(), "blessed": d != null and d.is_blessed(),
		"tag": String(d.faith_tag()) if d != null else ""}


## 过滤掉落（照 _strip_faith）。[param rolled] 不动；返回 {rolled, rows, removed, missing}
static func strip(rolled: Dictionary, items: ItemDatabase, faith_enabled: bool) -> Dictionary:
	var out := rolled.duplicate(true)
	var rows: Array = []
	var removed := 0
	var missing := 0
	if items == null:
		return {"rolled": out, "rows": rows, "removed": 0, "missing": 0}
	for key in KEYS:
		if not rolled.has(key):
			continue
		var kept: Array[StringName] = []
		var src: Array = rolled.get(key, [])
		for at in src.size():
			var id := StringName(String(src[at]))
			var f := faith_of(items, id)
			var fate := FAITH_ON
			if not faith_enabled:
				if not bool(f["found"]):
					fate = KEPT_MISSING
					missing += 1
				elif bool(f["faith"]):
					fate = REMOVED
					removed += 1
				else:
					fate = KEPT
			if fate != REMOVED:
				kept.append(id)
			rows.append({"key": key, "at": at, "id": id, "found": f["found"], "faith": f["faith"], "blessed": f["blessed"],
				"tag": f["tag"], "fate": fate, "to": kept.size() - 1 if fate != REMOVED else -1})
		if not faith_enabled:
			out[key] = kept
	return {"rolled": out, "rows": rows, "removed": removed, "missing": missing}


## 精英宝箱的两件（照 _faith_ok）：归神的换成空，不补抽。返回 {prize, bonus, rows}
static func chest(prize: StringName, bonus: StringName, items: ItemDatabase, faith_enabled: bool) -> Dictionary:
	var rows: Array = []
	var got := {}
	for pair in [["prize", prize], ["bonus", bonus]]:
		var id: StringName = pair[1]
		var f := faith_of(items, id)
		var out := id
		var fate := FAITH_ON if faith_enabled else KEPT
		if id == &"":
			fate = &"none"
		elif not faith_enabled and bool(f["faith"]):
			out = &""
			fate = REMOVED
		elif not faith_enabled and not bool(f["found"]):
			fate = KEPT_MISSING
		got[pair[0]] = out
		rows.append({"slot": pair[0], "id": id, "found": f["found"], "faith": f["faith"], "fate": fate, "out": out})
	return {"prize": got["prize"], "bonus": got["bonus"], "rows": rows}


## 对照原函数：同一份输入交 events._strip_faith（副本）与本卡，比结果
static func check_strip(events: NodeEvents, rolled: Dictionary) -> Dictionary:
	var want := rolled.duplicate(true)
	if not events.faith_enabled:
		events._strip_faith(want)
	var got: Dictionary = strip(rolled, events.items, events.faith_enabled)["rolled"]
	var same := true
	for key in KEYS:
		if want.has(key) != got.has(key) or (want.has(key) and JSON.stringify(want[key]) != JSON.stringify(got[key])):
			same = false
	return {"ok": same, "want": want, "got": got}


## 对照原函数：精英宝箱两件与 events._faith_ok 一致
static func check_chest(events: NodeEvents, prize: StringName, bonus: StringName) -> Dictionary:
	var c := chest(prize, bonus, events.items, events.faith_enabled)
	var want := [events._faith_ok(prize), events._faith_ok(bonus)]
	return {"ok": [c["prize"], c["bonus"]] == want, "want": want, "got": [c["prize"], c["bonus"]]}


## 直接掉落这一路的实际去向：过滤后照原函数装包、摆尸体（副本；包的随机数用这个点自己的那条，不挪别的）。返回尸体里的 id（按摆放先后）
static func corpse_ids(events: NodeEvents, node: MapNode, content: Dictionary, rolled: Dictionary, core := false) -> Array:
	var r: Dictionary = strip(rolled, events.items, events.faith_enabled)["rolled"]
	r["bags"] = DropResolver.bags_for(r, content, events.enemies, events.pool, events.bag_pool, events.items, events._rng_for(node, "loot_bags"), core)
	var board := DropResolver.corpse_of(content, r, events.items)
	var out: Array = []
	if board != null:
		for inst in board.items():
			if inst.def != null and not inst.def.is_bag:
				out.append(inst.def.id)
	return out
