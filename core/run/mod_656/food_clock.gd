## MOD-656：食物「按行动点逐份倒计时」的独立参考实现，并对真实 FoodModule 做只读审计
## 宿主按 RunState.stepped 的次数每份扣 1（一次 PassTime N 也只扣 1）。参考实现则按实际行动点差额逐份扣减。
## 本文件不改宿主的任何实现，也不写宿主的状态；只读 entries / stats_of / paused。
extends RefCounted

const EPS := 0.001
const KIND_OK := "ok"
const KIND_KNOWN := "known_stepped_model"
const KIND_UNEXPLAINED := "unexplained"
const KIND_MISSING := "missing_service"

## 每次操作一条审计记录（按发生顺序）
var ops: Array[Dictionary] = []
## 第一处不一致，一旦写入就不再覆盖
var first_mismatch: Dictionary = {}


## 宿主每份的深拷贝（只读）。缺服务时返回空
static func host_portions(food: FoodModule) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if food == null:
		return out
	for e in food.entries:
		var p: Dictionary = (e as Dictionary).duplicate(true)
		p["slot"] = out.size()
		p["alive"] = true
		out.append(p)
	return out


## 把存档里的 entries 转成参考份（构造夹具用）
static func from_entries(raw: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in raw:
		if e is Dictionary:
			var p: Dictionary = (e as Dictionary).duplicate(true)
			p["slot"] = out.size()
			p["alive"] = true
			out.append(p)
	return out


## 仍然生效的各份剩余步数（保持原顺序）
static func alive_lefts(list: Array[Dictionary]) -> Array[int]:
	var out: Array[int] = []
	for p in list:
		if bool(p.get("alive", true)):
			out.append(int(p.get("left", 0)))
	return out


## 纯参考：每份扣 [param delta] 个行动点，扣到 ≤0 即过期，并记录是否恰好到点、超出了多少
static func advance(list: Array[Dictionary], delta: int) -> Dictionary:
	var after: Array[Dictionary] = []
	var expired: Array[Dictionary] = []
	for p in list:
		var q: Dictionary = p.duplicate(true)
		var left := int(q.get("left", 0))
		if bool(q.get("alive", true)) and delta > 0:
			if left - delta <= 0:
				q["alive"] = false
				expired.append({"slot": int(q.get("slot", -1)), "id": String(q.get("id", "")), "left_before": left,
					"overshoot": delta - left, "exact": delta == left})
			else:
				q["left"] = left - delta
		after.append(q)
	return {"after": after, "expired": expired}


## 宿主契约模型：每次 stepped 每份扣 1，暂停时不扣
static func stepped_model(list: Array[Dictionary], stepped: int, paused: bool) -> Array[int]:
	var out: Array[int] = []
	var k := 0 if paused else stepped
	for left in alive_lefts(list):
		if left - k > 0:
			out.append(left - k)
	return out


## 仍然生效的各份体力上限合计（借用宿主的 stats_of 换算，只读）
static func stamina_of(food: FoodModule, list: Array[Dictionary]) -> float:
	var total := 0.0
	if food == null:
		return total
	for p in list:
		if bool(p.get("alive", true)):
			total += float(food.stats_of(p).get(BattleStats.MAX_STAMINA, 0.0))
	return total


## 审计一次操作。[param before] 是操作前宿主的快照；[param frozen] 表示模块已停用，参考时钟此时冻结（不补扣）
func audit(op: String, food: FoodModule, delta: int, stepped: int, frozen: bool, before: Array[Dictionary],
		compiled_delta: float, fixture: String = "", controlled: bool = true, extra: Dictionary = {}) -> Dictionary:
	var rec := {"op": op, "fixture": fixture, "controlled": controlled, "delta": delta, "stepped": stepped, "frozen": frozen}
	rec.merge(extra)
	if food == null:
		rec["kind"] = KIND_MISSING
		rec["mismatch"] = false
		ops.append(rec)
		return rec
	var after := host_portions(food)
	var ref := advance(before, 0 if frozen else delta)
	var ref_after: Array[Dictionary] = ref["after"]
	var host_lefts := alive_lefts(after)
	var ref_lefts := alive_lefts(ref_after)
	var model := stepped_model(before, stepped, food.paused)
	var s_before := 0.0 if frozen else stamina_of(food, before)
	var ref_sd := (0.0 if frozen else stamina_of(food, ref_after)) - s_before
	var host_sd := (0.0 if frozen else stamina_of(food, after)) - s_before
	var match_left := host_lefts == ref_lefts
	var match_stamina := absf(compiled_delta - ref_sd) <= EPS
	rec["host_before"] = alive_lefts(before)
	rec["host_after"] = host_lefts
	rec["ref_after"] = ref_lefts
	rec["model_after"] = model
	rec["expired"] = ref["expired"]
	rec["host_expired"] = before.size() - after.size()
	rec["ref_stamina_delta"] = ref_sd
	rec["host_stamina_delta"] = host_sd
	rec["compiled_stamina_delta"] = compiled_delta
	rec["compiled_matches_host"] = absf(compiled_delta - host_sd) <= EPS
	rec["match_left"] = match_left
	rec["match_stamina"] = match_stamina
	if not bool(rec["compiled_matches_host"]) and controlled:
		rec["kind"] = KIND_UNEXPLAINED
	elif match_left:
		rec["kind"] = KIND_OK
	elif host_lefts == model:
		rec["kind"] = KIND_KNOWN
	else:
		rec["kind"] = KIND_UNEXPLAINED
	rec["mismatch"] = not (match_left and match_stamina)
	if bool(rec["mismatch"]) and first_mismatch.is_empty():
		first_mismatch = rec.duplicate(true)
	ops.append(rec)
	return rec


## 汇总结果（可直接 JSON 化）
func report() -> Dictionary:
	var mism := 0
	var unexp := 0
	for r in ops:
		if bool(r.get("mismatch", false)):
			mism += 1
		if String(r.get("kind", "")) == KIND_UNEXPLAINED:
			unexp += 1
	return {"ops": ops.duplicate(true), "first_mismatch": first_mismatch.duplicate(true), "mismatches": mism, "unexplained": unexp}
