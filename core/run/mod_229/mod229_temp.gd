## MOD-229 临时守护层授予、休眠与清除：包住原 RunState._grant_temp / _drop_temp_on_convert / 成交清除与 temp_issued，
## 不改它们，不改 TempLayers 与编译。
##
## 原规则：奉大地、构筑小样、普通搜索或正常战利品取得的清单盾首次入包挂「大地守护」，每次远征一次（temp_issued）；
## 改信脱离大地、出售成交、确认托付、回营摘掉，次数不退；有效信仰「一时断开只是休眠、编译不算、不清」。
## 删了信物之后，奉着的神不会再断联，唯一让有效信仰变空的是「不奉神」—— 原 _check_faith_changed 把它当改信，标记全清。
## 本层：
## - [method look] / [method split] 只读：授予记录（temp_issued）与编译生效分开列，每件 {state}：
##   active（挂着、在包里、有效奉大地：编译算）/ dormant（挂着、有效信仰暂断：编译不算）/ stowed（挂着、不在包里）/
##   cleared（本局发过给它、已摘：出售、托付、改信）/ none
## - [method grant]：只在构筑小样、在包里、不是商人的货、原 refusal 为空时调原 _grant_temp 一次，核记录与标记
## - [method select]：改信走这里。大地 → 不奉神 = 暂断：原 select_faith 照调（原规则会清），随后把这次被清的标记原样挂回，
##   编译因有效信仰为空自然不算；大地 → 别的神 = 正式改信：照原样清，次数不退。永久层（旧赐福派生定义）一概不碰
class_name Mod229Temp
extends RefCounted

const PREFIX := "mod229:"
const X_NO_SAMPLE := "no_sample"
const X_NOT_IN_BAG := "not_in_bag"
const X_MERCHANT := "merchant"
const X_REFUSED := "refused"         # 原 TempLayers.refusal 不为空（理由在 detail）
const X_FAILED := "grant_failed"     # 调了原授予却没挂上 / 没记上

const S_ACTIVE := "active"
const S_DORMANT := "dormant"
const S_STOWED := "stowed"
const S_CLEARED := "cleared"
const S_NONE := "none"

const K_PAUSE := "pause"         # 大地 → 不奉神：暂断，标记挂回
const K_RESUME := "resume"       # 不奉神 → 大地：恢复
const K_CONVERT := "convert"     # 大地 → 别的神：正式改信，清（次数不退）
const K_OTHER := "other"


static func _src(run: RunState, inst: ItemInstance) -> String:
	return String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))


static func _in_bag(run: RunState, inst: ItemInstance) -> bool:
	return run.board != null and run.board.has_item(inst.uid) and run.board.bag_of(inst.uid) != GridInventory.EMPTY_UID


static func state_of(run: RunState, inst: ItemInstance) -> String:
	if TempLayers.held(inst):
		if not _in_bag(run, inst):
			return S_STOWED
		return S_ACTIVE if run.active_faith_id() == TempLayers.EARTH else S_DORMANT
	var rec: Variant = run.temp_issued.get(String(TempLayers.EARTH_GUARD))
	if rec is Dictionary and int((rec as Dictionary).get("uid", -1)) == inst.uid:
		return S_CLEARED
	return S_NONE


## 这件为什么不能发（空 = 能发）
static func why_not(run: RunState, inst: ItemInstance) -> Dictionary:
	if not run.build_sample:
		return {"why": PREFIX + X_NO_SAMPLE}
	if not _in_bag(run, inst):
		return {"why": PREFIX + X_NOT_IN_BAG}
	if run._merchant_owns(inst.uid):
		return {"why": PREFIX + X_MERCHANT}
	var r := TempLayers.refusal(inst, TempLayers.EARTH_GUARD, _src(run, inst), run.active_faith_id(), run.temp_issued)
	if r != "":
		return {"why": PREFIX + X_REFUSED, "detail": r}
	return {"why": ""}


## 只读：一件的状态、授予记录与编译算不算
static func look(run: RunState, inst: ItemInstance) -> Dictionary:
	var st := state_of(run, inst)
	return {"uid": inst.uid, "def": String(inst.def.id), "state": st, "effective": st == S_ACTIVE,
		"issued": run.temp_issued.duplicate(true), "grant": why_not(run, inst)}


## 只读：这一局所有相关件（挂着的 + 记录里的那件）分账
static func split(run: RunState) -> Dictionary:
	var rows: Array = []
	var seen := {}
	for raw in run._owned_now():
		var inst := raw as ItemInstance
		if TempLayers.held(inst) or state_of(run, inst) == S_CLEARED:
			rows.append(look(run, inst))
			seen[inst.uid] = true
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	var eff: Array = rows.filter(func(r: Dictionary) -> bool: return bool(r["effective"])).map(func(r: Dictionary) -> int: return int(r["uid"]))
	return {"issued": run.temp_issued.duplicate(true), "rows": rows, "effective": eff, "faith": String(run.selected_faith), "active": String(run.active_faith_id())}


## 授予：条件都成立才调原 _grant_temp 一次。返回 {why, granted}
static func grant(run: RunState, inst: ItemInstance) -> Dictionary:
	var w := why_not(run, inst)
	if String(w["why"]) != "":
		return w
	run._grant_temp(inst)     # 原入口
	var rec: Variant = run.temp_issued.get(String(TempLayers.EARTH_GUARD))
	if not TempLayers.held(inst) or not (rec is Dictionary) or int((rec as Dictionary).get("uid", -1)) != inst.uid:
		return {"why": PREFIX + X_FAILED}
	return {"why": "", "granted": inst.uid}


## 改信。返回 {why（原 select_faith 的拒绝理由）, kind, kept（暂断挂回的 uid）, cleared（正式改信摘掉的 uid）}
static func select(run: RunState, id: StringName) -> Dictionary:
	var from := run.selected_faith
	var marks := {}
	for raw in run._owned_now():
		var inst := raw as ItemInstance
		if TempLayers.held(inst):
			marks[inst.uid] = [inst, (inst.state[TempLayers.MARK_KEY] as Dictionary).duplicate(true)]
	var why := run.select_faith(id)     # 原入口（换神时原规则会清）
	var to := run.selected_faith
	var kind := K_OTHER
	if from == TempLayers.EARTH and to == &"":
		kind = K_PAUSE
	elif from == &"" and to == TempLayers.EARTH:
		kind = K_RESUME
	elif to != &"" and to != TempLayers.EARTH and from != to:
		kind = K_CONVERT     # 从大地或暂断状态改奉别的神：正式改信
	var kept: Array = []
	var cleared: Array = []
	for uid in marks:
		var inst: ItemInstance = marks[uid][0]
		if TempLayers.held(inst):
			continue
		if why == "" and kind == K_PAUSE:
			inst.state[TempLayers.MARK_KEY] = marks[uid][1]     # 暂断：原样挂回（编译因有效信仰为空不算）
			kept.append(uid)
		else:
			cleared.append(uid)
	kept.sort()
	cleared.sort()
	if not kept.is_empty() and run.board != null:
		run.board.changed.emit()     # 让界面、编译跟着重算；_check_faith_changed 看信仰没变，不会再清
	return {"why": why, "kind": kind if why == "" else K_OTHER, "kept": kept, "cleared": cleared}
