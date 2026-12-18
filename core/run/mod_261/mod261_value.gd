## MOD-261：物品现值与本局新增价值（只读预估）。
##
## 拆开原版 [method ItemValue.of_instance] → [method ItemValue.of_in] → [method ItemValue.net_in] 的每一步：
## 实例覆盖价（state.value，乘摞数）或定义价 × 摞数、破损折价（至少 1）、整件所在包的倍率（跨包 / 地面不乘）、本金与净值。
## 每步照原入口的次序与取整算，最后与原入口逐件对账；整板按 UID 只算一次，金银照结算跳过。
## 报价带布局戳：换位、换包、改本金或摞数后旧报价失效。不发钱、不改结算。
class_name Mod261Value
extends RefCounted

const K := preload("res://core/run/mod_261/mod261_keys.gd")


## 一件的拆解：[param board] 为 null = 地面 / 保险箱（不乘包倍率）
static func item(inst: ItemInstance, board: ItemContainer) -> Dictionary:
	var stack := inst.stack_count()
	var override := inst.state.has("value")
	var unit := maxi(0, int(inst.state["value"])) if override else ItemValue.of(inst.def)
	var total := unit * stack
	var broken := not override and inst.is_broken()
	var own := total
	if broken:
		own = maxi(1, int(roundf(float(total) * inst.def.wear.broken_value_ratio)))
	var bag := ItemWeight.bag_def_of(inst, board)
	var mult := 1.0 if bag == null else bag.bag_value_mult
	var full := own if bag == null or mult == 1.0 else maxi(1, roundi(float(own) * mult))
	var has_basis := inst.has_basis()
	var net := full
	if has_basis:
		net = 0 if own <= 0 else roundi(float(full) * float(maxi(0, own - inst.basis())) / float(own))
	var row := {
		"uid": inst.uid, "def": String(inst.def.id), "source": "override" if override else "def",
		"unit": unit, "stack": stack, "broken": broken, "own": own,
		"bag": String(bag.id) if bag != null else "", "mult": mult, "full": full,
		"basis": inst.basis() if has_basis else -1, "net": net,
	}
	row["matches"] = own == ItemValue.of_instance(inst) and full == ItemValue.of_in(inst, board) and net == ItemValue.net_in(inst, board)
	return row


## 整板（whole）：按 UID 只算一次，金银跳过（同结算）；返回 {rows, value, net, skipped, stamp}
static func whole(c: ItemContainer, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var rows: Array = []
	var seen := {}
	var skipped: Array = []
	var value := 0
	var net := 0
	for x in c.items():
		var inst := x as ItemInstance
		if seen.has(inst.uid):
			continue
		seen[inst.uid] = true
		if inst.def.is_bullion():
			skipped.append(inst.uid)
			continue
		var r := item(inst, c)
		rows.append(r)
		value += int(r["full"])
		net += int(r["net"])
	out["rows"] = rows
	out["value"] = value
	out["net"] = net
	out["skipped"] = skipped
	out["stamp"] = stamp(c)
	return out


## 布局戳：每件的 UID、位置、朝向、所在包、覆盖价、本金、摞数与剩余次数（按 UID 排序）
static func stamp(c: ItemContainer) -> String:
	var parts: Array = []
	var g := c as GridInventory
	for x in c.items():
		var inst := x as ItemInstance
		var bag_uid := g.bag_of(inst.uid) if g != null else -1
		parts.append([inst.uid, inst.origin.x, inst.origin.y, inst.rotation, bag_uid,
			int(inst.state.get("value", -1)), inst.basis() if inst.has_basis() else -1, inst.stack_count(), inst.charges()])
	parts.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return str(parts).sha256_text()


## 旧报价还算不算数：布局戳没变才算
static func still_valid(quote: Dictionary, c: ItemContainer) -> bool:
	return quote.get("stamp", "") == stamp(c)
