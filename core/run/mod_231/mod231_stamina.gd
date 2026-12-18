## MOD-231：装备耐力预估与实战缺耐力对照，对照 [method StaminaEstimate.of] / [method StaminaEstimate.breakdown]
## （单位级回复、各件每秒消耗、分档）与同场原始日志里的 [constant BattleEvent.ITEM_SKIPPED]（[constant RuleEngine.SHORT] 记缺的资源）。
## - [method estimate]：绑定这一次编译（凭据 = 编出来的每件属性与规则），逐件列急速、频率、显式 / 隐含（扳机）消耗、每秒消耗，
##   回复分基线与道具，另列预估不算的触发型规则（没有节奏、但要花耐力）
## - [method skips]：只读日志，按双方与实例分「缺耐力」「缺别的」「旧日志没写原因」
## - [method report]：两者并列，不拿预估反推实际次数；开关只去明细，不碰编译与出手
class_name Mod231Stamina
extends RefCounted


static func stamp(spec: CombatantSpec) -> String:
	var rows: Array = []
	if spec != null:
		for ci in spec.items:
			var c := ci as CompiledItem
			var st := {}
			for k in c.stats.keys():
				st[String(k)] = c.stats.total_of(k)
			rows.append([c.source_uid, String(c.def_id), st, c.rules.size()])
	return JSON.stringify(rows).md5_text()


static func _cost_parts(rule: AbilityRule, stats: StatSet) -> Dictionary:
	var explicit := 0.0
	var implied := 0.0
	var own := {}
	for c in rule.costs:
		own[c] = true
	for c in rule.effective_costs():
		var rc := c as ResourceCost
		if rc == null or rc.resource_key != BattleStats.RES_STAMINA:
			continue
		if own.has(c):
			explicit += rc.stamina_per_use(stats)
		else:
			implied += rc.stamina_per_use(stats)
	return {"explicit": explicit, "implied": implied}


## {stamp, cost, regen, ratio, rating, rows: [...], regen_rows, untracked: [...]}
static func estimate(spec: CombatantSpec, cfg: Variant = null) -> Dictionary:
	var on := bool(Mod231Keys.resolve(cfg)["on"])
	var b := StaminaEstimate.breakdown(spec)
	var out := {"stamp": stamp(spec), "cost": b["cost"], "regen": b["regen"], "ratio": b["ratio"], "rating": b["rating"],
		"rows": [], "regen_rows": [], "untracked": []}
	if spec == null or not on:
		return out
	var rt := CombatantRuntime.from_spec(spec, 0)
	for ci in spec.active_items():
		var it := ci as CompiledItem
		for r in it.rules:
			var rule := r as AbilityRule
			if rule == null:
				continue
			var parts := _cost_parts(rule, it.stats)
			var per_use := float(parts["explicit"]) + float(parts["implied"])
			if rule.cadence == null:
				if per_use > 0.0:
					out["untracked"].append({"uid": it.source_uid, "def_id": String(it.def_id), "per_use": per_use})
				continue
			var loaded_free := rule.free_when_loaded and rt.is_loaded(it.source_uid)
			var hz := rule.cadence.estimated_hz(it.stats)
			out["rows"].append({"uid": it.source_uid, "def_id": String(it.def_id), "haste": StatMath.to_float(it.stats.total_of(BattleStats.HASTE)),
				"hz": hz, "explicit": parts["explicit"], "implied": parts["implied"],
				"per_sec": 0.0 if loaded_free or hz <= 0.0 else hz * per_use, "loaded_free": loaded_free})
	out["regen_rows"] = (b["regen_rows"] as Array).map(func(x: Dictionary) -> Dictionary: return {"uid": int(x["uid"]), "def_id": String(x["def_id"]), "per_sec": float(x["per_sec"])})
	return out


## 日志里的跳过：{side: {uid: {stamina, other, unknown}}}
static func skips(result: BattleResult) -> Dictionary:
	var out := {0: {}, 1: {}}
	if result == null:
		return out
	for e in result.log:
		var ev := e as BattleEvent
		if ev.name != BattleEvent.ITEM_SKIPPED or not out.has(ev.side):
			continue
		var uid := int(ev.payload.get("uid", 0))
		var row: Dictionary = (out[ev.side] as Dictionary).get_or_add(uid, {"stamina": 0, "other": 0, "unknown": 0})
		if not ev.payload.has(RuleEngine.SHORT):
			row["unknown"] += 1
		elif String(ev.payload[RuleEngine.SHORT]) == String(BattleStats.RES_STAMINA):
			row["stamina"] += 1
		else:
			row["other"] += 1
	return out


## 一方因耐力不足跳过的总次数
static func stamina_skips(result: BattleResult, side: int) -> int:
	var n := 0
	var s: Dictionary = skips(result)[side]
	for uid in s:
		n += int(s[uid]["stamina"])
	return n


static func report(spec: CombatantSpec, result: BattleResult, side: int = 0, cfg: Variant = null) -> Dictionary:
	var on := bool(Mod231Keys.resolve(cfg)["on"])
	return {"estimate": estimate(spec, cfg), "skips": skips(result)[side] if on else {}, "stamina_skips": stamina_skips(result, side),
		"assist": on, "assist_why": String(Mod231Keys.resolve(cfg)["why"])}
