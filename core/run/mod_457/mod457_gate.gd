## MOD-457：只受指定伤害类型时的拦截顺序。
## 独立模型：出手方改型 → 受击方改型（真实伤害不改，类型复原）→ 受伤前已取消？→ 限制（空 = 不限；
## 真实伤害或最终类型不等于限制 → 拦下）→ 护甲（吃护甲的类型才扣）→ 生命。其他防御固定为无。
## 实际：用一个包走真实伤害结算，读探针（限制之前的类型与取消标记）、包的最终类型与取消标记、护甲与生命差、伤害事件与受击后响应。
class_name Mod457Gate
extends RefCounted

const K := preload("res://core/run/mod_457/mod457_keys.gd")


## [param c]：{only, type, raw（定点）, armor（定点）, conv_a, conv_v, cancel}
static func model(c: Dictionary) -> Dictionary:
	var type_in := StringName(c["type"])
	var pure := DamageTypes.get_def(type_in).pure
	var t := type_in
	if not pure and String(c.get("conv_a", "")) != "":
		t = StringName(c["conv_a"])
	if not pure and String(c.get("conv_v", "")) != "":
		t = StringName(c["conv_v"])
	var raw := int(c["raw"])
	var only := StringName(c.get("only", ""))
	var at := "none"
	if bool(c.get("cancel", false)):
		at = "before"
	elif only != &"" and raw > 0 and (pure or t != only):
		at = "gate"
	if at != "none":
		return {"type": String(t), "at": at, "cancelled": true, "armor": 0, "hp": 0}
	var armor := 0
	if DamageTypes.get_def(t).armor_absorbable and not pure:
		armor = mini(int(c.get("armor", 0)), raw)
	return {"type": String(t), "at": at, "cancelled": false, "armor": -armor, "hp": -(raw - armor)}


## 实际一包的结果。[param book] 是受击方最后一位探针的账本（只取正式那一遍）
static func actual(packet: DamagePacket, book: Array, before: Array, after: Array) -> Dictionary:
	var seen: Dictionary = {}
	for r in book:
		if r["origin"] == packet.origin and not bool(r["converting"]):
			seen = r
	var at := "none"
	if packet.cancelled:
		at = "before" if bool(seen.get("cancelled", false)) else "gate"
	return {"type": String(packet.type), "at": at, "cancelled": packet.cancelled,
		"armor": int(after[0]) - int(before[0]), "hp": int(after[1]) - int(before[1]), "seen_type": String(seen.get("type", ""))}


## 对照：逐项不一致的字段名
static func compare(m: Dictionary, got: Dictionary) -> Array:
	var bad: Array = []
	for k in ["type", "at", "cancelled", "armor", "hp"]:
		if m[k] != got[k]:
			bad.append(k)
	return bad


## 明细：开关关了只给开关结果
static func detail(m: Dictionary, got: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := {"bad": compare(m, got), "model": m, "got": got}
	out.merge(k)
	return out
