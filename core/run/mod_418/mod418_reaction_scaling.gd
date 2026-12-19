## MOD-418：元素反应随层数变化的参数往返。沿 [method ContentImporter.import_reaction]（内联写法抽成 [member ReactionDef.scaling]）与
## [method ContentExporter.dump]（写回内联）追踪每一处随 N 变的字段：效果序号、字段、写法、系数与封顶；独立按写法算不同层数 N 时该是多少，
## 与 [method ReactionDef.effects_for] 的实际值比；导出再导入一轮，比两轮的定位与数值。不改反应系数、不注册到反应表、不碰百科说明。
class_name Mod418ReactionScaling
extends RefCounted

const AuthoringContext := preload("res://core/authoring/authoring_context.gd")
const NS := [0, 1, 2, 3, 5, 10, 12]
const REMOVED := "不跑"


## 独立读内联写法（不调导入器）：[{effect, key, field, kind, x, max（无 = null）, why（"" = 合法）}]
static func own_rows(data: Dictionary) -> Array:
	var out: Array = []
	var effects: Variant = data.get("effects", [])
	if not (effects is Array):
		return out
	for i in (effects as Array).size():
		var e: Variant = effects[i]
		if not (e is Dictionary):
			continue
		for key in (e as Dictionary).keys():
			var spec: Variant = e[key]
			if not (spec is Dictionary) or key == "buff":
				continue
			var s := spec as Dictionary
			var row := {"effect": i, "key": String(key), "field": ReactionDef.BUFF_DURATION if key == "duration_sec" else String(key), "kind": "", "x": 0.0,
				"max": s.get("max", null), "why": ""}
			if s.has("per_stack"):
				row.kind = ReactionDef.KIND_PER_STACK
				if s.per_stack is float or s.per_stack is int:
					row.x = float(s.per_stack)
				else:
					row.why = "per_stack 不是数"
			elif String(s.get("stacks", "")) == "n":
				row.kind = ReactionDef.KIND_N
			elif String(s.get("stacks", "")) == "n/2":
				row.kind = ReactionDef.KIND_HALF
			elif String(s.get("seconds", "")) == "n":
				row.kind = ReactionDef.KIND_SECONDS
				if not s.has("max"):
					row.why = "按秒没写 max"
			else:
				row.why = "不认识的写法"
			out.append(row)
	return out


## 独立算：写法给的数（N × X / N / N 除以 2 向下取整），写了 max 就按 max 封顶（max 是数才算）
static func own_value(row: Dictionary, n: int) -> float:
	var v := float(n)
	match String(row.kind):
		ReactionDef.KIND_PER_STACK:
			v = n * float(row.x)
		ReactionDef.KIND_HALF:
			v = floorf(n / 2.0)
	var cap: Variant = row.max
	if cap is float or cap is int:
		v = minf(v, float(cap))
	return v


## 导入一份：{def, errors: [[path, message]…], ok}
static func load_one(data: Dictionary) -> Dictionary:
	var r := ImportReport.new()
	var def := ContentImporter.import_reaction(data, AuthoringContext.context(), r)
	var errs: Array = []
	for e in r.errors:
		errs.append([String(e.get("path", "")), String(e.get("message", ""))])
	return {"def": def, "errors": errs, "ok": r.ok()}


## 量 [param n] 时一行实际跑的值（effects_for 的复制品上读）；整条不跑返回 [constant REMOVED]
static func actual(def: ReactionDef, row: Dictionary, n: int) -> Variant:
	var effs := def.effects_for(n)
	var i := int(row.effect)
	if i >= effs.size() or effs[i] == null:
		return REMOVED
	var e: CombatEffect = effs[i]
	if String(row.field) == ReactionDef.BUFF_DURATION:
		var a := e as ApplyStatus
		if a == null or a.buff == null:
			return null
		return a.buff.duration_sec
	return e.get(String(row.field))


## 独立期望：0 → 不跑；整数字段四舍五入（与原实现的 roundi 一致的写法），其余原值
static func expect(def: ReactionDef, row: Dictionary, n: int) -> Variant:
	var v := own_value(row, n)
	if is_zero_approx(v):
		return REMOVED
	var i := int(row.effect)
	if String(row.field) != ReactionDef.BUFF_DURATION and i < def.effects.size() and def.effects[i] != null and def.effects[i].get(String(row.field)) is int:
		return roundi(v)
	return v


## 一份样例的全部对照：导入、独立行 vs scaling、各 N 实际 vs 独立、导出写回、再导入一轮
static func check(data: Dictionary, ns: Array = NS) -> Dictionary:
	var first := load_one(data)
	var def: ReactionDef = first.def
	var rows := own_rows(data)
	var legal := rows.filter(func(r: Dictionary) -> bool: return r.why == "")
	var located: Array = []
	for r in def.scaling:
		located.append([int(r.effect), String(r.field), String(r.kind)])
	var own_located: Array = []
	for r in rows:
		if r.why == "" or r.why == "按秒没写 max":
			own_located.append([int(r.effect), String(r.field), String(r.kind)])
	var values: Array = []
	var mismatch: Array = []
	if first.ok:
		for r in legal:
			for n in ns:
				var got: Variant = actual(def, r, n)
				var want: Variant = expect(def, r, n)
				var same: bool = typeof(got) == typeof(want) and got == want if not (got is float or want is float) else (got is float or got is int) and (want is float or want is int) and is_equal_approx(float(got), float(want))
				values.append({"effect": r.effect, "field": r.field, "n": n, "got": got, "want": want, "same": same})
				if not same:
					mismatch.append("effects[%d].%s N=%d：实际 %s，独立 %s" % [r.effect, r.key, n, str(got), str(want)])
	var dumped := ContentExporter.dump(def)
	var text := ContentExporter.to_json(dumped)
	var parsed: Variant = JSON.parse_string(text)
	var second := load_one(parsed if parsed is Dictionary else {})
	var def2: ReactionDef = second.def
	var located2: Array = []
	for r in def2.scaling:
		located2.append([int(r.effect), String(r.field), String(r.kind)])
	var trip_values := true
	if first.ok and second.ok:
		for r in def.scaling:
			for n in ns:
				if str(actual(def, r, n)) != str(actual(def2, r, n)):
					trip_values = false
	return {"first": first, "rows": rows, "located": located, "own_located": own_located, "values": values, "mismatch": mismatch,
		"dumped": dumped, "second": second, "located2": located2, "same_place": located == located2, "same_scaling": def.scaling == def2.scaling,
		"same_values": trip_values, "no_scaling_key": not dumped.has("scaling")}


## 交换效果顺序：倒过来导入，scaling 的效果序号跟着换、字段与写法不变
static func swapped(data: Dictionary) -> Dictionary:
	var copy := data.duplicate(true)
	var effs: Array = copy.get("effects", [])
	effs.reverse()
	copy["effects"] = effs
	return copy


## 通用反应样例（火冰）：常量与缩放混排、一条效果两处缩放、封顶、按秒、N/2、整数字段上的 per_stack
static func sample() -> Dictionary:
	return {"id": "fire_ice", "display_name": "试", "elements": ["fire", "ice"], "effects": [
		{"type": "deal_damage", "damage_type": "physical", "damage_stat": "", "amount": {"per_stack": 2.0}, "percent": {"stacks": "n", "max": 4}},
		{"type": "apply_status", "buff": "bleed", "stacks": {"stacks": "n", "max": 5.0}},
		{"type": "apply_status", "buff": "deflect", "duration_sec": {"seconds": "n", "max": 10.0}},
		{"type": "apply_status", "buff": "poison", "stacks": {"stacks": "n/2"}},
		{"type": "shift_axis", "axis": "attack_speed", "delta": {"per_stack": 0.5}},
		{"type": "change_resource", "amount": {"per_stack": -5.0}},
	]}
