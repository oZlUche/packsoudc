class_name P06LossLedger
extends RefCounted
## P06-3B 战败后每件物品的去向（docs/collaboration/推进/发布/P06-3B.md，C1、C3～C5、C11）：
## 只读这一次结算（[RunResult]）和实际入账结果（[MetaState]），分组成「已保住 / 可追索 / 已损失 / 去向待核实」，
## 同一组里同名同因的合成一行（堆叠按件数加）。不改归属、存档、发奖或追索次数。

const KEPT := "kept"
const RECOVERABLE := "recoverable"
const LOST := "lost"
const UNVERIFIED := "unverified"
const ORDER := [KEPT, RECOVERABLE, LOST, UNVERIFIED]


## 分组：`[{key, rows: [{def, count, note}]}]`，按 [constant ORDER]，空组不出。
## [param items] 用来认消耗掉的匣；[param eligible] 是遗失行囊的候选名单（标「没入选」用）；撤离返回空（撤离页不列）
static func groups(r: RunResult, meta: MetaState, items: ItemDatabase, eligible: Array = []) -> Array:
	var out: Array = []
	if r == null or r.is_extracted():
		return out
	var by := {}
	var doubt: ItemInstance = null
	for k in ORDER:
		by[k] = []
	for inst in r.safe_items:
		_add(by[KEPT], inst, UiText.t("loss_ledger.entrusted") + " · " + _arrival(inst, meta))
	for inst in r.sacrifice_items:
		_add(by[KEPT], inst, UiText.t("loss_ledger.sacrificed") + " · " + _arrival(inst, meta))
	for inst in r.homed_items:
		_add(by[KEPT], inst, UiText.t("loss_ledger.homed"))
	match r.lost_pack_reason:
		"selected":
			if r.lost_pack_item != null:
				_add(by[RECOVERABLE], r.lost_pack_item, UiText.t("loss_ledger.pack") % [r.chapter_name, int(r.lost_pack.get("danger", 0)), int(r.lost_pack.get("chances", 0))])
		"pending":
			by[RECOVERABLE].append({"def": null, "count": 0, "note": UiText.t("loss_ledger.pack_old")})
		"invalid":
			doubt = _doubtful(r, eligible)
			if doubt != null:
				_add(by[UNVERIFIED], doubt, UiText.t("loss_ledger.invalid"))
			else:
				by[UNVERIFIED].append({"def": null, "count": 0, "note": UiText.t("loss_ledger.invalid")})
	if r.box_used != &"":
		by[LOST].append({"def": items.get_def(r.box_used) if items != null else null, "count": 1, "note": UiText.t("loss_ledger.box")})
	var picked := r.lost_pack_reason in ["selected", "pending"]
	for inst in r.lost_items:
		if inst == doubt:
			continue     # 归属没确认的那件只进「去向待核实」，不算已损失
		var passed := picked and P06LostPack.is_equipment(inst.def) and eligible.has(String(inst.def.id))
		_add(by[LOST], inst, UiText.t("loss_ledger.not_picked") if passed else UiText.t("loss_ledger.unprotected"))
	var known := ["carried", "entrusted", "lost", "sacrificed", "homed", "box_used", P06LostPack.TARGET]
	var odd := 0
	for uid in r.destinations:
		if not known.has(String((r.destinations[uid] as Dictionary).get("target", ""))):
			odd += 1
	if odd > 0:
		by[UNVERIFIED].append({"def": null, "count": odd, "note": UiText.t("loss_ledger.invalid")})
	for k in ORDER:
		if not (by[k] as Array).is_empty():
			out.append({"key": k, "rows": by[k]})
	return out


## 选中了却归属对不上（[method P06LostPack.attach] 记成 invalid）的那件：同一份名单再选一次（选择是纯函数、不改任何东西）；
## 名单本身坏了选不出来返回 null
static func _doubtful(r: RunResult, eligible: Array) -> ItemInstance:
	var rows: Array = []
	var by_key := {}
	for inst: ItemInstance in r.lost_items:
		var key := P06LostPack.key_of(r.run_id, inst.uid)
		rows.append({"item_key": key, "def_id": String(inst.def.id), "value": ItemValue.of(inst.def),
			"is_equipment": P06LostPack.is_equipment(inst.def), "unprotected_loss": true})
		by_key[key] = inst
	var out := P06LossSelector.select_loss(rows, eligible, false)
	if String(out.get("reason", "")) != P06LossSelector.REASON_SELECTED:
		return null
	return by_key.get(String(out["item_key"]), null)


## 一组里加一件：同定义同说明的并成一行（件数按堆叠加）
static func _add(rows: Array, inst: ItemInstance, note: String) -> void:
	if inst == null or inst.def == null:
		return
	for row in rows:
		if row["def"] == inst.def and row["note"] == note:
			row["count"] = int(row["count"]) + inst.stack_count()
			return
	rows.append({"def": inst.def, "count": inst.stack_count(), "note": note})


## 入账到哪：带回的待置入棋盘上 = 待领（回基地仓库页置入），否则已到账
static func _arrival(inst: ItemInstance, meta: MetaState) -> String:
	if meta != null and meta.board != null and meta.board.has_item(inst.uid):
		return UiText.t("loss_ledger.waiting")
	return UiText.t("loss_ledger.arrived")


## 一行的字：「名字 ×N · 说明」（没有物品的说明行只写说明）
static func row_text(row: Dictionary) -> String:
	var def: ItemDef = row.get("def", null)
	if def == null:
		return String(row["note"]) if int(row.get("count", 0)) <= 0 else "%s ×%d" % [String(row["note"]), int(row["count"])]
	var name_ := Names.of(def)
	if int(row["count"]) > 1:
		name_ += " ×%d" % int(row["count"])
	return "%s · %s" % [name_, String(row["note"])]
