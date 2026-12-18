## MOD-307：猎手战败预告与实际后果，只读明细。
##
## [method preview]：一只已生成猎手记下的 loss_id → 原 loss_option_of 实际给的档（找不到 / 旧档没写按第一档，标 fallback）、
## 悬浮说明 loss_hint（感知过才说）、遭遇正文里有没有这一档的说明、本场扣费 loss_cost_of（定义的、难度多扣的分开列）、逐项后果（类与说明）。
## [method trial] 在局副本上走原 fight 打完之后的那一段：赢了只移除；输了先扣本场（可选），再按顺序逐项 apply，
## 局终后不再执行后项（与原循环同），每项前后记体力、玩家位置、猎手位置 / 歇几步 / 驻守 / 存活、是否局终。
## 不重抽档（只读 loss_id）、不打这一场、不重做 MOD-145 的抵达恢复；真局不动。
class_name Mod307Loss
extends RefCounted

const K := preload("res://core/run/mod_307/mod307_keys.gd")


static func preview(sys: HunterSystem, uid: int, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if sys == null:
		return {"on": true, "why": "no_system"}
	var h := sys.by_uid(uid)
	var def := sys.def_of(h) if h != null else null
	if h == null or def == null:
		return {"on": true, "why": "no_hunter"}
	var option := sys.loss_option_of(h)
	var named := false
	for o in def.options():
		if o != null and (o as HunterLossOption).id == h.loss_id:
			named = true
	var outcomes: Array = []
	for o in (option.outcomes if option != null else []):
		var lo := o as HunterLossOutcome
		outcomes.append({"kind": lo.get_script().get_global_name() if lo != null else "", "text": lo.describe() if lo != null else ""})
	var ev_id := StringName(HunterSystem.ENCOUNTER_PREFIX + String(def.id) + ("/" + String(option.id) if option != null else ""))
	var ev: EventDef = sys.run.events.extra_defs.get(ev_id, null) if sys.run != null and sys.run.events != null else null
	var summary := option.summary() if option != null else ""
	var base := def.loss_cost
	var extra := sys.run.difficulty.hunter_loss_extra if sys.run != null and sys.run.difficulty != null else 0
	return {"on": true, "why": "ok", "uid": uid, "def": String(def.id), "stored": String(h.loss_id), "option": String(option.id) if option != null else "",
		"fallback": not named, "sensed": h.sensed, "hint": sys.loss_hint(h), "summary": summary,
		"encounter": String(ev_id), "encounter_found": ev != null, "encounter_has_line": ev != null and summary != "" and ev.text.contains(summary),
		"cost": sys.loss_cost_of(def), "cost_def": base, "cost_extra": extra, "outcomes": outcomes}


static func _state(c: RunState, h: Hunter) -> Dictionary:
	return {"vitality": c.vitality.current if c.vitality != null else -1, "player": c.travel.current_id,
		"hunter": h.node_id, "cooldown": h.cooldown, "guarding": h.guarding, "alive": h.alive, "over": c.is_over()}


## 局副本（难度、猎手定义由调用方给）
static func copy_of(run: RunState, difficulty: DifficultyDef, defs: Dictionary) -> RunState:
	var c := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	c.difficulty = difficulty
	c.hunter_defs = defs
	c.install_modules()
	return c


## 副本上走打完之后的那一段：{on, why, won, option, cost_paid, steps: [{index, kind, ran, before, after}], end, copy}
static func trial(run: RunState, difficulty: DifficultyDef, defs: Dictionary, uid: int, won: bool, pay_cost: bool = true, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var c := copy_of(run, difficulty, defs)
	var sys := c.hunters
	var h := sys.by_uid(uid) if sys != null else null
	var def := sys.def_of(h) if h != null else null
	if h == null or def == null:
		return {"on": true, "why": "no_hunter"}
	var start := _state(c, h)
	if won:
		h.alive = false
		return {"on": true, "why": "ok", "won": true, "option": "", "cost_paid": 0, "steps": [], "start": start, "end": _state(c, h), "copy": c}
	var cost := sys.loss_cost_of(def)
	var paid := 0
	if pay_cost and cost > 0:
		sys.spend_vitality(cost)
		paid = cost
	elif pay_cost and cost == NodeEvents.LOSS_DEATH:
		sys.kill_player()
	var option := sys.loss_option_of(h)
	var steps: Array = []
	var i := 0
	for o in (option.outcomes if option != null else [] as Array[HunterLossOutcome]):
		var lo := o as HunterLossOutcome
		var row := {"index": i, "kind": lo.get_script().get_global_name() if lo != null else "", "before": _state(c, h)}
		i += 1
		if c.is_over():
			row["ran"] = false
			row["why"] = "over"
			steps.append(row)
			continue
		if lo != null:
			lo.apply(h, sys)
		row["ran"] = lo != null
		row["after"] = _state(c, h)
		steps.append(row)
	return {"on": true, "why": "ok", "won": false, "option": String(option.id) if option != null else "", "cost": cost, "cost_paid": paid,
		"steps": steps, "start": start, "end": _state(c, h), "copy": c}
