## MOD-34：假退必闪与借势（纯函数，只用 [P07AndreusCombosDodge] 的 fresh、foe，不复制判定）。
##
## 战前：[method options] 给可选方案（普通开战总在；假退要持 01S4 且键开）。[method ticket] 记下选择与两键，
## [method fix] 时假退键已关就拒（`mod34:feint_off`），不把旧的假退改成普通开战，也不耗机会；玩家可另选普通开战。
## 方案只在战前副本固定：借势份数按键（关 = 0，必闪照旧，普通闪避也不回耐），战斗中不再问。
## 战中：[method send] 逐事件走原服务，回执加判定来源与取样次数；同一事件重发回原结果。
class_name Mod34FeintRules
extends RefCounted

const K := preload("res://core/run/mod_34/mod34_feint_keys.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const PLAIN := "plain"
const FEINT := "feint"

const WHY_FEINT_OFF := "mod34:feint_off"
const WHY_NO_CARD := "mod34:no_card"
const WHY_CHOICE := "mod34:choice"
const WHY_STALE := "mod34:stale"


#region 战前
## [param held]：`feint` 持 01S4、`lean` 借势份数
static func options(res: Dictionary, held: Dictionary) -> Array:
	var out: Array = [PLAIN]
	if bool(held.get("feint", false)) and K.on(res, K.FEINT_KEY):
		out.append(FEINT)
	return out


static func ticket(res: Dictionary, held: Dictionary, choice: String) -> Dictionary:
	return {"choice": choice, "feint_on": K.on(res, K.FEINT_KEY), "lean_on": K.on(res, K.LEAN_KEY),
		"held": {"feint": bool(held.get("feint", false)), "lean": int(held.get("lean", 0))}}


## 固定方案：{ok, why, plan}。[param base]：`stamina`、`stamina_max`、`light`、`seed` 等原样带进 fresh
static func fix(res: Dictionary, held: Dictionary, t: Dictionary, base: Dictionary) -> Dictionary:
	var choice := String(t.get("choice", ""))
	if not choice in [PLAIN, FEINT]:
		return {"ok": false, "why": WHY_CHOICE, "plan": {}}
	if choice == FEINT:
		if not K.on(res, K.FEINT_KEY):
			return {"ok": false, "why": WHY_FEINT_OFF, "plan": {}}
		if not bool(held.get("feint", false)):
			return {"ok": false, "why": WHY_NO_CARD, "plan": {}}
	if bool(t.get("lean_on", true)) != K.on(res, K.LEAN_KEY) or (t.get("held", {}) as Dictionary) != {"feint": bool(held.get("feint", false)), "lean": int(held.get("lean", 0))}:
		return {"ok": false, "why": WHY_STALE, "plan": {}}
	var o := base.duplicate()
	o["feint"] = choice == FEINT
	o["lean"] = int(held.get("lean", 0)) if K.on(res, K.LEAN_KEY) else 0
	return {"ok": true, "why": "", "plan": o}


static func fight(plan: Dictionary) -> Dictionary:
	return D.fresh(plan)
#endregion


#region 战中
## 送一个敌方事件：{ok, why, state, res}；res 加 `draws`（这次取样次数 0 / 1）
static func send(s0: Dictionary, ev: Dictionary) -> Dictionary:
	var e := {"id": String(ev["id"]), "kind": String(ev["kind"]), "segments": int(ev.get("segments", 1)), "loss": int(ev.get("loss", 0))}
	if int(ev.get("roll", -1)) >= 0:
		e["roll"] = int(ev["roll"])
	var r := D.foe(s0, e)
	if bool(r["ok"]):
		var rec: Dictionary = (r["res"] as Dictionary).duplicate()
		rec["draws"] = 1 if String(rec["src"]) in [D.SRC_CHANCE, D.SRC_ROLL_MISS] and not bool(rec.get("replay", false)) else 0
		r["res"] = rec
	return r


## 整段：{state, rows, loss, regain, layers, sure_left, draws}
static func run(plan: Dictionary, events: Array) -> Dictionary:
	var s := fight(plan)
	var rows: Array = []
	var loss := 0
	var regain := 0
	var draws := 0
	for ev in events:
		var r := send(s, ev)
		s = r["state"]
		var rec: Dictionary = r["res"]
		rows.append(rec)
		loss += int(rec.get("loss", 0))
		regain += int(rec.get("stamina", 0))
		draws += int(rec.get("draws", 0))
	return {"state": s, "rows": rows, "loss": loss, "regain": regain, "layers": int(s["layers"]), "sure_left": int(s["sure"]),
		"draws": draws, "stamina": int(s["stamina"])}
#endregion
