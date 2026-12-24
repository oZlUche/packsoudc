class_name P06ParcelLedger
extends RefCounted
## P06-3 r2 战败明细（docs/collaboration/推进/发布/P06-3.md 第 4 条，C5、C11）：只读这一次结算（[RunResult] 和它的包裹计划），
## 逐件分成「已保住 / 遗失 / 不可保留 / 去向待核实」。同组同名同说明的并成一行（堆叠按件数加）。
## 只说明本次结果：不写包裹在哪、还剩几次、能不能找回。只在这一局参与了包裹（[member RunResult.parcel_plan] 非空）时列。

const KEPT := "kept"
const LOST := "lost"
const UNKEPT := "unkept"
const UNVERIFIED := "unverified"
const ORDER := [KEPT, LOST, UNKEPT, UNVERIFIED]


## 分组：`[{key, rows: [{def, count, note}]}]`，按 [constant ORDER]，空组不出。撤离、没参与包裹返回空
static func groups(r: RunResult, items: ItemDatabase) -> Array:
	var out: Array = []
	if r == null or r.is_extracted() or r.parcel_plan.is_empty():
		return out
	var by := {}
	for k in ORDER:
		by[k] = []
	for inst in r.safe_items:
		_add(by[KEPT], inst, UiText.t("loss_ledger.entrusted"))
	for inst in r.sacrifice_items:
		_add(by[KEPT], inst, UiText.t("loss_ledger.tucked" if String(r.destinations.get(inst.uid, {}).get("by", "")) == FalseBottom.KEY else "loss_ledger.sacrificed"))
	for inst in r.homed_items:
		_add(by[KEPT], inst, UiText.t("loss_ledger.homed"))
	var routes: Dictionary = r.parcel_plan.get("routes", {})
	for inst in r.lost_items:
		var to := String((routes.get(inst.uid, {}) as Dictionary).get("to", P06MapParcels.TO_HELD))
		if to == P06MapParcels.TO_UNKEPT:
			_add(by[UNKEPT], inst, "")
		elif to == P06MapParcels.TO_PARCEL and r.parcel_done != P06MapParcels.DONE_STALE:     # 迟到的旧结算没进包：待核实
			_add(by[LOST], inst, "")
		else:
			_add(by[UNVERIFIED], inst, "")
	for inst in r.reclaimed_items:
		_add(by[UNKEPT], inst, "")     # 整合 P06：回收的配发本体
	if r.box_used != &"":
		by[UNKEPT].append({"def": items.get_def(r.box_used) if items != null else null, "count": 1, "note": UiText.t("loss_ledger.box")})
	var odd := int(r.parcel_plan.get("odd", 0))
	if odd > 0:
		by[UNVERIFIED].append({"def": null, "count": odd, "note": UiText.t("loss_ledger.unverified")})
	for k in ORDER:
		if not (by[k] as Array).is_empty():
			out.append({"key": k, "rows": by[k]})
	return out


## 一组里加一件：同定义同说明的并成一行（件数按堆叠加）
static func _add(rows: Array, inst: ItemInstance, note: String) -> void:
	if inst == null or inst.def == null:
		rows.append({"def": null, "count": 1, "note": UiText.t("loss_ledger.unverified")})
		return
	for row in rows:
		if row["def"] == inst.def and row["note"] == note:
			row["count"] = int(row["count"]) + inst.stack_count()
			return
	rows.append({"def": inst.def, "count": inst.stack_count(), "note": note})


## 一行的字：「名字 ×N · 说明」（没说明只写名字；没有物品的说明行只写说明）
static func row_text(row: Dictionary) -> String:
	var def: ItemDef = row.get("def", null)
	if def == null:
		return String(row["note"]) if int(row.get("count", 0)) <= 1 else "%s ×%d" % [String(row["note"]), int(row["count"])]
	var name_ := Names.of(def)
	if int(row["count"]) > 1:
		name_ += " ×%d" % int(row["count"])
	return name_ if String(row["note"]) == "" else "%s · %s" % [name_, String(row["note"])]
