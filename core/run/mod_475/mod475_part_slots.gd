## MOD-475：规则构件（RulePartDef）的四槽、合法性与编辑预览对照。只读：样本在内存里造、用临时导入上下文，
## 不写正式资产、不改词表与导入器。
##
## 独立做法：自己按 OWN_SLOTS 逐槽读出已填的槽（计数、首项、声明基类），把首项单独放进一份只填一槽的副本算预览，
## 与 [method RulePartDef.filled] / part / root / preview 逐项比；导入走 [method ContentImporter.import_rule_part]，
## 记下诊断与是否进了登记表。
class_name Mod475PartSlots
extends RefCounted

## 自己的一份：槽名 → 声明基类（与 RulePartDef.SLOTS 同序，但不读它）
const OWN_SLOTS := [["trigger", &"Trigger"], ["cadence", &"Cadence"], ["cost", &"Cost"], ["effect", &"CombatEffect"]]


## 已填的槽名，按 OWN_SLOTS 顺序
static func own_filled(def: RulePartDef) -> Array:
	var out: Array = []
	for pair in OWN_SLOTS:
		if def.get(pair[0]) != null:
			out.append(pair[0])
	return out


static func base_of(slot: String) -> StringName:
	for pair in OWN_SLOTS:
		if pair[0] == slot:
			return pair[1]
	return &""


## 每个已填槽里的东西是不是它声明的基类
static func bases_ok(def: RulePartDef) -> bool:
	for slot in own_filled(def):
		var v: Object = def.get(slot)
		if not ContentSchema.instance_is(v, base_of(slot)):
			return false
	return true


## 只留首个已填槽的副本（浅：槽里的对象共用，只用来算预览）
static func first_only(def: RulePartDef) -> RulePartDef:
	var copy := RulePartDef.new()
	copy.id = def.id
	var filled := own_filled(def)
	if not filled.is_empty():
		copy.set(filled[0], def.get(filled[0]))
	return copy


static func type_of(v: Object) -> String:
	return String(ContentSchema.registry_name_of(v)) if v != null else ""


## 一行对照：内存里的 def（可带导入结果）
static func row(label: String, def: RulePartDef, report: ImportReport = null, registered: Variant = null) -> Dictionary:
	var filled := own_filled(def)
	var first: String = filled[0] if not filled.is_empty() else ""
	var p := def.part()
	var r := {
		"label": label,
		"slots": filled,
		"types": filled.map(func(s: String) -> String: return type_of(def.get(s))),
		"filled": def.filled(),
		"own_filled": filled.size(),
		"part_slot": _slot_of(def, p),
		"own_first": first,
		"root": String(def.root()),
		"own_root": String(base_of(first)),
		"bases_ok": bases_ok(def),
		"preview": def.preview(),
		"first_preview": first_only(def).preview(),
	}
	r["match"] = r.filled == r.own_filled and r.part_slot == r.own_first and r.root == r.own_root \
		and r.preview == r.first_preview
	r["own_legal"] = filled.size() == 1 and def.id != &"" and r.bases_ok
	if report != null:
		r["import_ok"] = report.ok()
		r["errors"] = report.errors.map(func(e: Dictionary) -> String: return str(e.get("message", "")))
		r["registered"] = registered
	return r


static func _slot_of(def: RulePartDef, p: Object) -> String:
	if p == null:
		return ""
	for pair in OWN_SLOTS:
		if def.get(pair[0]) == p:
			return pair[0]
	return "?"


## 用一份新的上下文导入一条构件数据（字典的键序就是赋值次序）
static func import_row(label: String, data: Dictionary, ctx: ContentImporter.Context = null) -> Dictionary:
	var c := ctx if ctx != null else ContentImporter.Context.new()
	var report := ImportReport.new()
	var def := ContentImporter.import_rule_part(data, c, report)
	var reg: bool = def.id != &"" and c.rule_parts.get(def.id, null) == def
	var r := row(label, def, report, reg)
	r["keys"] = data.keys().filter(func(k) -> bool: return k != "id" and k != "display_name")
	return r


## 「预览非空但不合法」：导入报错，或独立判定不合法，而预览照样给出了文字
static func shown_but_illegal(r: Dictionary) -> bool:
	return r.preview != "" and (not r.get("import_ok", true) or not r.own_legal)


## 卡要的样本：四种单槽、全空、两槽、四槽、换赋值次序、冷却与其他节奏、检查与费用、反例
static func samples() -> Array:
	var trig := {"type": "on_schedule"}
	var cool := {"type": "cooldown", "seconds": 1.5}
	var cost := {"type": "resource", "amount": 5.0}
	var eff := {"type": "deal_damage", "amount": 3}
	return [
		["扳机", {"id": "s_trig", "trigger": trig}],
		["节奏·冷却", {"id": "s_cool", "cadence": cool}],
		["节奏·每次", {"id": "s_always", "cadence": {"type": "always"}}],
		["节奏·轮读", {"id": "s_cycle", "cadence": {"type": "cycle", "seconds": 2.0}}],
		["费用·资源", {"id": "s_cost", "cost": cost}],
		["费用·限次", {"id": "s_uses", "cost": {"type": "uses"}}],
		["检查·概率", {"id": "s_chance", "cost": {"type": "chance", "percent": 50}}],
		["检查·资源条件", {"id": "s_rc", "cost": {"type": "resource_condition"}}],
		["效果", {"id": "s_eff", "effect": eff}],
		["全空", {"id": "s_none"}],
		["两槽 扳机+节奏", {"id": "s_tc", "trigger": trig, "cadence": cool}],
		["两槽 节奏+扳机（换序）", {"id": "s_ct", "cadence": cool, "trigger": trig}],
		["两槽 效果+费用", {"id": "s_ec", "effect": eff, "cost": cost}],
		["四槽", {"id": "s_all", "trigger": trig, "cadence": cool, "cost": cost, "effect": eff}],
		["四槽（倒序）", {"id": "s_rev", "effect": eff, "cost": cost, "cadence": cool, "trigger": trig}],
		["缺 id", {"effect": eff}],
		["槽里放错基类", {"id": "s_wrong", "trigger": {"type": "deal_damage"}}],
		["槽里未知类型", {"id": "s_unknown", "effect": {"type": "nope"}}],
		["效果多一个未知字段", {"id": "s_field", "effect": {"type": "deal_damage", "amount": 3, "bogus": 1}}],
		["构件里引用构件", {"id": "s_nested", "trigger": "@on_schedule"}],
	]


static func import_rows() -> Array:
	var out: Array = []
	for s in samples():
		out.append(import_row(s[0], s[1]))
	return out


## 内存里按不同赋值次序填同样的槽：part / root / preview 只看槽的固定次序
static func memory_rows() -> Array:
	var orders := [["trigger", "effect"], ["effect", "trigger"], ["cost", "cadence"], ["cadence", "cost"],
		["effect", "cost", "cadence", "trigger"], ["trigger", "cadence", "cost", "effect"]]
	var out: Array = []
	for order in orders:
		var def := RulePartDef.new()
		def.id = &"mem"
		for slot in order:
			def.set(slot, _obj(slot))
		var r := row("内存 " + " → ".join(PackedStringArray(order)), def)
		r["keys"] = order
		out.append(r)
	return out


static func _obj(slot: String) -> Resource:
	match slot:
		"trigger":
			return OnSchedule.new()
		"cadence":
			var c := CooldownCadence.new()
			c.seconds = 1.5
			return c
		"cost":
			var r := ResourceCost.new()
			r.amount = 5.0
			return r
	var d := DealDamage.new()
	d.amount = 3.0
	return d


## 不合法的构件仍进了登记表：引用它时按首项的基类放行、按别的槽的基类拒绝
static func ref_rows() -> Array:
	var ctx := ContentImporter.Context.new()
	ctx.strict = true
	ContentImporter.import_rule_part({"id": "two", "cadence": {"type": "cooldown", "seconds": 1.5}, "trigger": {"type": "on_schedule"}}, ctx, ImportReport.new())
	var out: Array = []
	for slot in ["trigger", "cadence"]:
		var rep := ImportReport.new()
		var data := {"trigger": {"type": "on_battle_start"}, "cadence": {"type": "always"}, "effects": [{"type": "deal_damage"}]}
		data[slot] = "@two"
		var rule := ContentImporter._make_object(&"AbilityRule", data, "r", ctx, rep) as AbilityRule
		var got: Object = rule.get(slot) if rule != null else null
		out.append({"slot": slot, "ok": rep.ok(), "got": type_of(got),
			"errors": rep.errors.map(func(e: Dictionary) -> String: return str(e.get("message", "")))})
	return out


## 真实构件库（data/rule_parts，只读）：每份都正好一槽、基类对、预览非空，与作者数据 id 一一对应
static func real_rows() -> Array:
	ContentLibrary.reset()
	var parts := ContentLibrary.parts()
	var out: Array = []
	for id in _sorted_ids(parts.keys()):
		out.append(row(id, parts[StringName(id)] as RulePartDef))
	return out


static func _sorted_ids(keys: Array) -> Array:
	var out: Array = keys.map(func(k) -> String: return String(k))
	out.sort()
	return out


## 编辑器下拉（ContentLibrary.parts_for）给出的顺序与按 id 字面排序的对照（注释说「按 id 排」）
static func order_rows() -> Array:
	var out: Array = []
	for pair in OWN_SLOTS:
		var got: Array = ContentLibrary.parts_for(pair[1]).map(func(p: RulePartDef) -> String: return String(p.id))
		var want: Array = got.duplicate()
		want.sort()
		out.append({"root": String(pair[1]), "got": got, "sorted": want, "same": got == want})
	return out


## 数据不同、预览相同的成对样本（编辑器列表里分不出来）
static func collision_rows() -> Array:
	var pairs := [
		["伤害 3 / 伤害 9", {"type": "deal_damage", "amount": 3}, {"type": "deal_damage", "amount": 9}, "effect"],
		["冷却 2 秒 / 轮读 总 2 秒 单次 0.5 秒", {"type": "cooldown", "seconds": 2.0}, {"type": "cycle", "seconds": 2.0, "step_seconds": 0.5}, "cadence"],
	]
	var out: Array = []
	for p in pairs:
		var a := import_row("a", {"id": "a", p[3]: p[1]})
		var b := import_row("b", {"id": "b", p[3]: p[2]})
		out.append({"label": p[0], "a": a.preview, "b": b.preview, "ok": a.import_ok and b.import_ok, "same": a.preview == b.preview})
	return out


static func real_ids_match() -> bool:
	var lib: Array = ContentLibrary.parts().keys().map(func(k) -> String: return String(k))
	lib.sort()
	return lib == Array(ContentPaths.ids_in("res://data/authoring/rule_parts"))
