## MOD-05 A2：营地开关的候选宿主。拿真实 [GameFlow] 的服务（meta、物品表、集市规则、设施资格），
## 先问 [Mod05CampRules]，允许了才调真实服务落账一次；不允许时不动存档、不抽随机、不扣钱。
##
## 不改 GameFlow：MOD-07 接线时把这里每个方法的「先问再交」搬进 GameFlow 对应入口（见 [method Mod05CampRules.entry_points]）。
## flow 为 null = 缺服务（替身）：查询照答，提交一律拒绝 [constant WHY_NO_SERVICE]。
class_name Mod05CampHost
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")

const WHY_NO_SERVICE := "no_service"
const PREFIX := "mod05:"     # 拒绝原因前缀（宿主据此区分本卡拒绝与服务自己的原因）

var flow: GameFlow = null
var snap: Dictionary = {}
var log_rows: Array[Dictionary] = []     # 每次问规则的结果（测试与对照表用）


func _init(p_flow: GameFlow, p_snap: Dictionary) -> void:
	flow = p_flow
	snap = p_snap


## 原资格（真实 facility_open）
func facility_open(id: StringName) -> bool:
	return flow != null and flow.facility_open(id)


func ask(action: String, facts: Dictionary = {}) -> Dictionary:
	var a: Dictionary = R.ACTIONS.get(action, {})
	var f := facts.duplicate()
	if not f.has("facility_open") and bool(a.get("facility", false)):
		var fid: String = K.row_of(String(a["key"])).get("facility", "") if String(a.get("key", "")) != "" else ""
		f["facility_open"] = facility_open(StringName(fid)) if fid != "" else flow != null
	var r := R.allow(snap, action, f)
	if flow == null and String(a.get("submit", "")) != "" and (bool(r["ok"]) or r["why"] == R.WHY_FACILITY):
		r = {"ok": false, "why": WHY_NO_SERVICE, "key": r["key"], "phase": r["phase"], "effect": R.OFF_REFUSE}
	log_rows.append({"action": action, "ok": r["ok"], "why": r["why"], "effect": r["effect"]})
	return r


static func refused(r: Dictionary) -> String:
	return PREFIX + String(r["why"])


#region 集市与换货
## 只读估价：不受任何键影响（关集市仍能算）
func price_of(def: ItemDef) -> int:
	return Market.price_of(flow.market(), def) if flow != null and def != null else 0


## 收费预设价：沿用 GameFlow.preset_price（只读）
func preset_price(def: LoadoutDef) -> int:
	return flow.preset_price(def) if flow != null else 0


func buy_listed(stall: StringName, id: StringName) -> String:
	var r := ask("market.buy")
	return flow.buy_listed(stall, id) if r["ok"] else refused(r)


func sell_item(uid: int) -> int:
	var r := ask("market.sell")
	return flow.sell_item(uid) if r["ok"] else -1


func refresh_market() -> String:
	var r := ask("barter.paid")
	return flow.refresh_market() if r["ok"] else refused(r)


## 一局后的免费补货：键关则跳过（不抽）。返回跑没跑
func after_run_market() -> bool:
	if not ask("barter.after_run")["ok"]:
		return false
	flow.after_run_market()
	return true
#endregion


#region 补箭
## 报价（只读）：一捆箭补满要多少钱；关集市照算
func arrow_quote(uid: int) -> Dictionary:
	var r := ask("fletch.quote")
	if not r["ok"]:
		return {"ok": false, "why": refused(r), "cost": 0}
	var inst := flow.meta.warehouse.get_item(uid) if flow.meta != null else null
	if inst == null or not Fletching.is_bundle(inst):
		return {"ok": false, "why": "", "cost": 0}
	return {"ok": true, "why": "", "cost": Fletching.cost_of(flow.market(), inst)}


func refill_arrows(uid: int) -> String:
	var r := ask("fletch.refill")
	return flow.refill_arrows(uid) if r["ok"] else refused(r)
#endregion


#region 炼金与锻造
func alchemy_preview(uids: Array) -> Dictionary:
	var r := ask("alchemy.preview")
	return flow.alchemy_preview(uids) if r["ok"] else {"why": refused(r)}


func dissolve_items(uids: Array) -> Dictionary:
	var r := ask("alchemy.dissolve")
	return flow.dissolve_items(uids) if r["ok"] else {"count": 0, "dust": 0, "why": refused(r)}


func forge(id: StringName, dust: Dictionary = {}, picks: Dictionary = {}) -> String:
	var r := ask("smithy.forge")
	return flow.forge(id, dust, picks) if r["ok"] else refused(r)
#endregion


#region 科技
func tech_level(id: StringName) -> int:
	return TechService.level(flow.meta, id) if flow != null else 0


func submit_tech(id: StringName, uid: int) -> bool:
	return ask("tech.submit")["ok"] and flow.submit_tech(id, uid)


func upgrade_tech(id: StringName) -> bool:
	return ask("tech.upgrade")["ok"] and flow.upgrade_tech(id)


## 按本趟开关推导科技效果：单关项按 0 级推导，等级表原样放回（不删等级）
func derive_effects() -> void:
	if flow == null or flow.meta == null:
		return
	var keep: Dictionary = flow.meta.tech_levels
	flow.meta.tech_levels = R.levels_for_effects(snap, keep)
	TechService.derive(flow.meta, flow.tech_defs)
	flow.meta.tech_levels = keep
#endregion


#region 苗圃
func sow_crop(plot: int, crop: StringName) -> String:
	var r := ask("nursery.sow")
	return flow.sow_crop(plot, crop) if r["ok"] else refused(r)


func harvest_crop(plot: int) -> Dictionary:
	var r := ask("nursery.harvest")
	return flow.harvest_crop(plot) if r["ok"] else {"why": refused(r), "crop": "", "items": 0}


## 一局结算的苗圃推进：键关不推进生长
func nursery_advance(run_id: String) -> bool:
	if not ask("nursery.advance")["ok"]:
		return false
	return Nursery.advance(flow.meta, run_id)
#endregion


#region 食堂
## 出发吃饭：按 [method Mod05CampRules.depart_meal] 的操作单对真实食堂执行。返回 {meal, ops}
func depart_meal(has_meal: bool, cells: Array = [], tutorial: bool = false) -> Dictionary:
	var plan := R.depart_meal(snap, {"canteen_open": flow != null and flow.canteen_open(), "tutorial": tutorial,
		"has_meal": has_meal, "cells_mode": not cells.is_empty()})
	log_rows.append({"action": "canteen.eat", "ok": plan["why"] == "", "why": plan["why"], "effect": "run" if plan["why"] == "" else R.OFF_SKIP})
	if flow == null:
		return plan
	var c := flow.meta.canteen
	for op in plan["ops"]:
		match String(op):
			"load_cells":
				c.load_cells(cells)
			"record_eaten":
				c.record_eaten()
			"clear_last":
				c.last.clear()
			"clear_pot":
				c.pot.clear()
				c.eaten = false
	return plan
#endregion


#region 委托
func take_commission(id: StringName, pick: StringName = &"") -> String:
	var r := ask("commission.take")
	return flow.take_commission(id, pick) if r["ok"] else refused(r)


## 自动接取与告示栏首次补满（新信）：键关跳过
func sync_commissions() -> bool:
	if not ask("commission.sync")["ok"]:
		return false
	flow.sync_commissions()
	return true


## 结算后的告示栏扣时限与补位：键关跳过（期限不动）
func board_refresh() -> bool:
	if not ask("commission.board")["ok"] or not flow.commissions_visible():
		return false
	NoticeBoard.refresh(flow.meta, flow.items)
	return true


## 旧凭据收尾：已接下的照常领取。键关时直接调服务、不触发自动接取与补信
func claim_commission(id: StringName) -> Dictionary:
	var taken := flow != null and flow.meta.commissions.taken().has(id)
	var r := ask("commission.claim", {"taken": taken})
	if not r["ok"]:
		return {"ok": false, "done": false, "why": refused(r)}
	if K.on(snap, K.COMMISSIONS):
		return flow.claim_commission(id)
	var d := Commissions.def(id)
	if d == null or not flow.commissions_visible():
		return {"ok": false, "done": false}
	var got := Commissions.claim(flow.meta, d, flow.items)
	if bool(got["ok"]):
		flow.save_meta()
	return got
#endregion
