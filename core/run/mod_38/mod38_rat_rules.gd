## MOD-38：游走补层与冷却的开关接入（纯函数，只用 [P07AndreusCombosDodge] 的 fresh、mine、foe、chance，不复制计数规则）。
##
## 开战：[method start] 按键给份数（关 = 0：不计数、不开冷却、不补层），持牌原样列出，固有一层与其他开局选项照原样。
## 逐事件：[method send] 走原服务，回执加触发号（本场第几次补层，0 = 这次没补）、下一击概率、计数与冷却。
## 同场改配置：[method retune] 从下一事件起生效，计数从 0 重来、不补算旧攻击，已有层数和冷却保留；下一场 [method start] 重新读键。
class_name Mod38RatRules
extends RefCounted

const K := preload("res://core/run/mod_38/mod38_rat_keys.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")


## [param o]：原服务 fresh 的开局选项（`rat` 为持有份数，其余照传）。返回 {state, rat_on, cards}
static func start(res: Dictionary, o: Dictionary) -> Dictionary:
	var p := o.duplicate()
	var held := int(o.get("rat", 0))
	p["rat"] = held if K.on(res) else 0
	return {"state": D.fresh(p), "rat_on": K.on(res), "cards": {"rat": held}}


## 送一个事件（`side` = me / foe，其余同原服务）：{ok, why, state, res}；res 加 trigger、next、count、cool
static func send(s0: Dictionary, ev: Dictionary) -> Dictionary:
	var r := D.mine(s0, ev) if String(ev.get("side", "me")) == "me" else D.foe(s0, ev)
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	var rec: Dictionary = (r["res"] as Dictionary).duplicate()
	rec["trigger"] = int(s["rat_fired"]) if bool(rec.get("rat_fired", false)) else 0
	rec["next"] = D.chance(s)
	rec["count"] = int(s["rat_count"])
	rec["cool"] = int(s["rat_cool"])
	r["res"] = rec
	return r


## 同场改配置：从下一事件起按新键与份数计，计数清零（不补算旧攻击），层数与冷却不动
static func retune(s0: Dictionary, res: Dictionary, held: int) -> Dictionary:
	var s := s0.duplicate(true)
	s["rat"] = clampi(held, 0, D.RAT_MAX) if K.on(res) else 0
	s["rat_count"] = 0
	return s


## 整段：{state, rows, loss, triggers, layers}
static func run(res: Dictionary, o: Dictionary, events: Array) -> Dictionary:
	var s: Dictionary = start(res, o)["state"]
	var rows: Array = []
	var loss := 0
	for ev in events:
		var r := send(s, ev)
		s = r["state"]
		var rec: Dictionary = r["res"]
		rows.append(rec)
		loss += int(rec.get("loss", 0))
	return {"state": s, "rows": rows, "loss": loss, "triggers": int(s["rat_fired"]), "layers": int(s["layers"])}
