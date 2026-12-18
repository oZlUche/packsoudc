## MOD-350：配装变动的配对结果与连带影响（只读明细）。照 BattleFactor.paired 同一串种子逐场记两份配装对同一个对手的
## 胜负（含平局）、我方余血、时长与差值（甲 − 乙），汇总配对数（余血缺测的对不进余血区间）与方向；cut 把同一张真实棋盘
## 「拿掉一件后重新编译」与「编译后按 UID 移除」并排，列出两边相对原配装的连带变化，有连带的不归因为那一件的单独贡献。
## 只用原有通用物品，原输入不改。
class_name Mod350Pair
extends RefCounted

const K := preload("res://core/run/mod_350/mod350_keys.gd")


static func _side(r: BattleResult) -> Dictionary:
	var hp: Variant = BattleMetrics.hp_ratio(r, 0)
	return {"outcome": "win" if r.winner == 0 else ("draw" if r.is_draw() else "loss"), "hp": hp, "duration": r.duration_sec()}


static func _run(me: CombatantSpec, foe: CombatantSpec, s: int, limit: float, overtime: OvertimeRules) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	return BattleSim.run(me, foe, rng, limit, overtime)


static func _dir(v: Variant) -> String:
	if v == null:
		return "none"
	return "a" if float(v) > 1e-9 else ("b" if float(v) < -1e-9 else "same")


## 逐种子：{rows: [{k, seed, a, b, win_diff, hp_diff, duration_diff}], n, pairs: {win, hp, duration}, draws, dir, mean}
static func trace(a: CombatantSpec, b: CombatantSpec, foe: CombatantSpec, seeds: Array[int], limit: float = BattleSim.DEFAULT_TIME_LIMIT,
		overtime: OvertimeRules = null, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var rows: Array = []
	var sums := {"win": 0.0, "hp": 0.0, "duration": 0.0}
	var counts := {"win": 0, "hp": 0, "duration": 0}
	var draws := {"a": 0, "b": 0}
	for k in seeds.size():
		var ra := _side(_run(a, foe, seeds[k], limit, overtime))
		var rb := _side(_run(b, foe, seeds[k], limit, overtime))
		var wd := (1.0 if ra["outcome"] == "win" else 0.0) - (1.0 if rb["outcome"] == "win" else 0.0)
		var hd: Variant = null
		if ra["hp"] != null and rb["hp"] != null:
			hd = float(ra["hp"]) - float(rb["hp"])
		var dd := float(ra["duration"]) - float(rb["duration"])
		draws["a"] += 1 if ra["outcome"] == "draw" else 0
		draws["b"] += 1 if rb["outcome"] == "draw" else 0
		for pr in [["win", wd], ["hp", hd], ["duration", dd]]:
			if pr[1] != null:
				sums[pr[0]] += float(pr[1])
				counts[pr[0]] += 1
		rows.append({"k": k, "seed": seeds[k], "a": ra, "b": rb, "win_diff": wd, "hp_diff": hd, "duration_diff": dd})
	var mean := {}
	var dir := {}
	for key in sums:
		var m: Variant = null
		if int(counts[key]) > 0:
			m = float(sums[key]) / float(counts[key])
		mean[key] = m
		dir[key] = _dir(m)
	return {"on": true, "why": "ok" if not seeds.is_empty() else "no_seeds", "rows": rows, "n": seeds.size(), "pairs": counts, "draws": draws, "mean": mean, "dir": dir}


## 同一张真实棋盘拿掉 [param uid]：rebuilt = 棋盘上移除后重新编译，cut = 编译后按 UID 移除（BattleFactor.without_item）。
## {found, removed, rebuilt_collateral（相对原配装、不算那一种）, cut_notes, between（rebuilt 对 cut）, single}
static func cut(board: GridInventory, uid: int, baseline: CombatantBaseline, set_rules: Array[AbilityRule] = [] as Array[AbilityRule]) -> Dictionary:
	var orig := BattleCompiler.compile_board(board, baseline, [] as Array[StatModifier], set_rules)
	var inst := board.get_item(uid)
	var cutr := BattleFactor.without_item(orig, uid)
	if inst == null:
		return {"found": false, "removed": "", "cut_notes": cutr["collateral"], "cut_spec": cutr["spec"], "single": false}
	# 在原棋盘上拿下来、重新编译、原位放回（uid、位置、旋转都不变）
	var at := inst.origin
	var rot := inst.rotation
	board.remove(uid)
	var rebuilt := BattleCompiler.compile_board(board, baseline, [] as Array[StatModifier], set_rules)
	var back := board.place(inst, at, rot)
	var declared: Array[StringName] = [inst.def.id]
	var rc := BattleFactor.collateral(orig, rebuilt, declared)
	var between: Array[String] = []
	if cutr["spec"] != null:
		between = BattleFactor.collateral(rebuilt, cutr["spec"], [] as Array[StringName])
	return {"found": true, "removed": String(inst.def.id), "same_name_left": _count(rebuilt, inst.def.id),
		"rebuilt": rebuilt, "cut_spec": cutr["spec"], "rebuilt_collateral": rc, "cut_notes": cutr["collateral"], "between": between,
		"single": rc.is_empty() and between.is_empty(), "restored": back}


static func _count(spec: CombatantSpec, id: StringName) -> int:
	var n := 0
	for it in spec.items:
		n += 1 if it.def_id == id else 0
	return n

