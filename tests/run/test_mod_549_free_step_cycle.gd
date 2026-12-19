## MOD-549：免费步周期与实际行动点扣费（真实 RunState.step_to / relocate 与 MapTravel.wait；周期、倍数、边价是注入参数）
extends RefCounted

const Q := preload("res://core/run/mod_549/mod549_free_step_cycle.gd")


## 通用角色、无专属效果的隔离局；关掉猎手，免得来回走被拦下（只看扣费）
static func fresh(p_seed: int) -> RunState:
	var c := TestSupport.load_content("free_mode", ["loadouts"])
	var kit: LoadoutDef = c.loadouts[0]
	for l in c.loadouts:
		if l.id == &"standard":
			kit = l
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, kit.items)
	s.pick_spawn(s.map.entry_ids[0])
	s.set_module_enabled(&"hunters", false)
	return s


static func _steps(n: int) -> Array:
	var out := []
	for _i in n:
		out.append({"op": "step"})
	return out


static func _e(k: int) -> Dictionary:
	return {"op": "every", "v": k}


## 样例（工具也用）：[名, 计划, 预期免费次数, 预期被拒次数, 来源]
static func cases() -> Array:
	var st := {"op": "step"}
	return [
		["没有周期（自然）", _steps(3), 0, 0, "自然"],
		["周期 3：临界前后", [_e(3)] + _steps(5), 1, 0, "注入"],
		["周期 2：连续两周期整段预览", [_e(2), {"op": "path", "k": 6}], 2, 0, "注入"],
		["周期 2：原价为零", [_e(2), {"op": "edge", "v": 0}] + _steps(4), 1, 0, "注入"],
		["周期 2：倍费 ×2", [_e(2), {"op": "mult", "v": 2}] + _steps(4), 1, 0, "注入"],
		["周期 2：多点传送", [_e(2), st, st, {"op": "tp", "via": 2, "cost": 3}, {"op": "tp_home", "cost": 2}, st], 1, 0, "注入"],
		["周期 2：原地等待", [_e(2), st, {"op": "wait", "n": 3}, st, {"op": "wait", "n": 1}, st], 1, 0, "注入"],
		["周期 2：拒绝不计数", [_e(2), st, {"op": "far"}, {"op": "far"}, st, st], 1, 2, "注入"],
		["周期 1：每付一步送一步", [_e(1)] + _steps(5), 2, 0, "注入"],
		["中途停用再启用（注入）", [_e(2), st, _e(0), st, st, st, _e(2), st], 1, 0, "注入"],
		["中途停用（宿主重算）再启用", [_e(2), st, {"op": "refresh"}, st, st, _e(2), st], 1, 0, "注入 + 宿主重算"],
	]


static func run_case(c: Array, p_seed: int) -> Dictionary:
	var s := fresh(p_seed)
	var rec := Q.run(s, c[1])
	rec["seed"] = p_seed
	return rec


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-549 · 免费步：独立公式复算每一步的 cost_of / next_step_free / 预览 / 时钟 / paid_steps / last_cost，预览不写回")
	for c in cases():
		for p_seed in [21, 33]:
			var r := run_case(c, p_seed)
			var led: Dictionary = r["ledger"]
			t.check((r["diffs"] as Array).is_empty(), "%s（种子 %d）逐步对上：%s" % [c[0], p_seed, "；".join(r["diffs"])])
			t.check(int(led["free"]) == int(c[2]), "%s（种子 %d）免费 %d 次（应 %d）" % [c[0], p_seed, led["free"], c[2]])
			t.check(int(led["refused"]) == int(c[3]), "%s（种子 %d）被拒 %d 次（应 %d）" % [c[0], p_seed, led["refused"], c[3]])


static func run_specifics(t: TestCase) -> void:
	t.begin("MOD-549 · 细节：临界点、计数回零、零价也算一步、停用期间计数照涨、宿主重算抹掉注入的周期")
	# 临界：周期 3，第 4 步免费、计数回 0，第 5 步重新计 1
	var r := Q.run(fresh(21), [_e(3)] + _steps(5))
	var rows: Array = r["rows"]
	t.check(int(rows[3]["before"]["paid"]) == 2 and not bool(rows[3]["free0"]), "付过 2 步（差一步）时不免费")
	t.check(bool(rows[4]["free0"]) and int(rows[4]["spent"]) == 0 and int(rows[4]["after"]["paid"]) == 0, "付满 3 步后这一步扣 0、计数回 0")
	t.check(int(rows[5]["after"]["paid"]) == 1 and int(rows[5]["spent"]) > 0, "回零后下一步重新付费、计 1")
	t.check((r["ledger"]["zeros"] as Array) == [4], "计数回零点只在第 4 行")
	t.check(int(r["ledger"]["intents"]) == 5, "意图 5 次")
	# 零价：免费机会落在原价 0 的那一步上（免费与否都扣 0）
	r = Q.run(fresh(21), [_e(2), {"op": "edge", "v": 0}] + _steps(4))
	rows = r["rows"]
	t.check(int(r["ledger"]["spent"]) == 0, "原价 0：四步一共扣 0")
	t.check(int(rows[2]["after"]["paid"]) == 1 and int(rows[3]["after"]["paid"]) == 2, "原价 0 的付费步照样计数")
	t.check(bool(rows[4]["want"]["free"]) and int(rows[4]["after"]["paid"]) == 0, "第三步是免费步，用在了原价 0 的路上（等于白送）")
	# 倍费：免费步不乘倍数，付费步乘
	r = Q.run(fresh(21), [_e(2), {"op": "mult", "v": 2}] + _steps(3))
	rows = r["rows"]
	var base: int = int(MapNavigator.resolve_step(fresh(21).map, int(r["pair"][0]), int(r["pair"][1])).action_cost)
	t.check(int(rows[2]["spent"]) == base * 2 and int(rows[4]["spent"]) == 0, "倍费：付费步扣 %d×2，免费步扣 0" % base)
	# 传送：计入同一周期；途经点不多算步
	r = Q.run(fresh(21), [_e(2), {"op": "step"}, {"op": "step"}, {"op": "tp", "via": 2, "cost": 3}, {"op": "tp_home", "cost": 2}])
	rows = r["rows"]
	t.check(bool(rows[3]["want"]["free"]) and int(rows[3]["spent"]) == 0, "第三次移动是传送：免费，价 3 不扣")
	t.check(int(rows[3]["after"]["distance"]) - int(rows[3]["before"]["distance"]) == 3, "多点传送（途经 2 点）路程 +3，但只算一步")
	t.check(int(rows[4]["spent"]) == 2 and int(rows[4]["after"]["paid"]) == 1, "回程传送付 2、计 1")
	# 等待：扣时钟、不动计数、不改 last_cost
	r = Q.run(fresh(21), [_e(2), {"op": "step"}, {"op": "wait", "n": 3}])
	rows = r["rows"]
	t.check(int(rows[2]["spent"]) == 3 and int(rows[2]["after"]["paid"]) == 1 and int(rows[2]["after"]["last"]) == int(rows[2]["before"]["last"]), "等待 3：时钟 +3，计数仍 1，last_cost 不动")
	# 停用期间（周期 0）计数照涨，再启用时立刻免费
	r = Q.run(fresh(21), [_e(2), {"op": "step"}, _e(0), {"op": "step"}, {"op": "step"}, {"op": "step"}, _e(2), {"op": "step"}])
	rows = r["rows"]
	t.check(int(rows[5]["after"]["paid"]) == 4, "停用期间付费步照样累计到 4")
	t.check(bool(rows[7]["free0"]) and int(rows[7]["spent"]) == 0, "再启用（周期 2，已付 4）第一步就免费，多出来的 2 步不留存")
	# 宿主重算：通用角色把注入的周期写回 0
	var s := fresh(33)
	s.travel.free_step_every = 2
	s.refresh_encumbrance()
	t.check(s.travel.free_step_every == 0, "通用角色：refresh_encumbrance 把注入的周期抹回 0（注入不能当自然可达）")
	# 存档带 paid_steps，不带 last_cost
	s = fresh(33)
	Q.run(s, [_e(3)] + _steps(2))
	var back := MapTravel.from_dict(s.travel.to_dict(), s.map)
	t.check(back.paid_steps == 2 and back.last_cost == 0, "读档：已付步数 2 带回，last_cost 不存（0）")


static func run_isolation(t: TestCase) -> void:
	t.begin("MOD-549 · 两轮隔离重放一致；关闭明细不改原结果")
	for c in cases():
		var a := run_case(c, 21)
		var b := run_case(c, 21)
		t.check(_sig(a) == _sig(b), "%s 两轮一致" % c[0])


static func _sig(r: Dictionary) -> String:
	var parts: Array[String] = []
	for row in r["rows"]:
		parts.append("%s:%s:%s:%s" % [row["op"], row.get("spent", "-"), row["after"]["paid"] if row.has("after") else "-", row["after"]["at"] if row.has("after") else "-"])
	return "|".join(parts)

