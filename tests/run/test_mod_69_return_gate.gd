## MOD-69 拾荒返程的发现资格接口（[Mod69Gate] [Mod69Run]）：「能否判定」与本章成功上限分开、判定前只读查询、移动回执。
## 发现关：照常行走、回访、首访战斗，不调判定（原演练记录里没有 judge 行）、不加时、成功次数任何时候都不写；与 MOD-19 原
## 做法（临时记满再放回）对照，位置、时间、成功、判定记录、批次、回访点、战斗相同。核成功 0 / 2 / 3 次、口袋预备、待重试、
## 旧批次、连走中断、两次存读、续走只看下一合法步；返程盾只读 Mod19Carry.shield；给一线的 judge_gate。
extends RefCounted

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")


static func _off() -> Mod19Config:
	return Mod19Config.without([Mod19Keys.JUDGE])


static func _walk(p: P, ids: Array, cfg: Mod19Config, opts: Dictionary = {}) -> Array:
	var out: Array = []
	for id in ids:
		out.append(Mod69Gate.step(p, cfg, int(id), opts))
	return out


## 与 MOD-19 对照时比较的部分（记录行不比：本层的 pass 行多一个 gate）
static func _core(p: P) -> Array:
	return [p.here(), p.clock(), p.record["hits"], (p.record["judged"] as Dictionary).keys(), (p.record["batches"] as Array).size(),
		p.record["p4"], p.record["battles"], bool(p.record["pocket"]), p.travel().arrivals.keys()]


static func run_query(t: TestCase) -> void:
	t.begin("MOD-69 · 判定前只读查询：资格与上限分开，再加开关闸门；查询不改任何东西")
	var s := T.seed_where({4: true, 1: true, 5: true})
	var p := P.open(M.LOOP, [K.S4], {"seed": s})
	var on := Mod19Config.from({})
	var before := JSON.stringify(p.to_dict())
	var q1 := Mod69Gate.query(p, on, 1)
	t.eq([q1["eligible"], q1["rule"], q1["will_judge"], JSON.stringify(p.to_dict()) == before], [R.J_FIRST, R.J_FIRST, false, true], "首访：无资格；只读")
	_walk(p, [1, 4, 5, 4, 1, 0, 4, 5], on)
	var q4 := Mod69Gate.query(p, on, 4)
	t.eq([p.hits(), q4["eligible"], q4["rule"], q4["cap"], q4["will_judge"]], [3, R.J_JUDGED, R.J_JUDGED, {"hits": 3, "max": 3, "full": true}, false], "三次成功后回 4：本章判过")
	_walk(p, [9, 8], on)
	var q9 := Mod69Gate.query(p, on, 9)
	t.eq([q9["eligible"], q9["rule"], q9["will_judge"], q9["judge"]], ["", R.J_FULL, false, R.J_FULL], "满额后回 9：资格成立，上限另报 full，不判")
	var qo := Mod69Gate.query(p, _off(), 4)
	t.eq([qo["gate"], qo["judge"]], [Mod69Gate.G_CLOSED, R.J_JUDGED], "闸门关：已判过的仍报原因（不改写）")
	var fresh := P.open(M.LOOP, [], {"seed": T.seed_where({4: true})})
	_walk(fresh, [4, 0], on)
	var qc := Mod69Gate.query(fresh, _off(), 4)
	var qn := Mod69Gate.query(fresh, on, 4)
	t.eq([qn["will_judge"], qn["judge"], qc["will_judge"], qc["judge"], qc["eligible"]], [true, "", false, Mod69Gate.OFF, ""], "回访 4：开着会判；关着显示 off、资格仍成立")
	t.eq(Mod69Gate.query(fresh, on, 99)["why"], P.X_NO_ROAD, "不相邻：没有路")
	t.eq([Mod69Gate.gate_of(fresh, on).call(4), Mod69Gate.gate_of(fresh, _off()).call(4)], [true, false], "交一线的 judge_gate：开 true、关 false")


static func run_closed_parity(t: TestCase) -> void:
	t.begin("MOD-69 · 发现关：不调判定、不写成功次数，与 MOD-19 原做法结果相同")
	var s := T.seed_where({4: true, 1: false})
	var route := [1, 4, 0, 4, 5, 9, 8, 4, 1]
	var a := P.open(M.LOOP, [K.P4, K.S4], {"seed": s})
	var b := P.open(M.LOOP, [K.P4, K.S4], {"seed": s})
	var rows := _walk(a, route, _off())
	for id in route:
		Mod19Return.step_to(b, int(id), _off())
	t.eq(_core(a), _core(b), "位置、时间、成功、判定、批次、回访点、战斗、口袋、到访与 MOD-19 相同")
	var judged := rows.filter(func(r: Dictionary) -> bool: return bool(r["judged"]))
	var moved := rows.filter(func(r: Dictionary) -> bool: return int(r["hits_before"]) != int(r["hits_after"]))
	var offs := rows.filter(func(r: Dictionary) -> bool: return String(r["judge"]) == Mod69Gate.OFF)
	t.eq([judged.size(), moved.size(), offs.size() > 0, a.record["hits"], Mod69Gate.facts(a, _off())["judge_rows"]], [0, 0, true, {}, 0], "每一步都没调判定，成功次数一直没有这一章的键；本要判的写 off")
	var times := rows.map(func(r: Dictionary) -> int: return int(r["time"]))
	t.eq(times, route.map(func(_x) -> int: return 1), "每步一时间（不收口袋、不加时）")
	t.eq([rows.back()["shield"], rows.back()["shield"] > 0], [Mod19Carry.shield(a, _off()), true], "回执里的返程盾 = Mod19Carry.shield（只读）")


static func run_open_same(t: TestCase) -> void:
	t.begin("MOD-69 · 发现开：与原演练逐字一致")
	var s := T.seed_where({4: true, 1: true})
	var a := P.open(M.LOOP, [K.P3, K.P4], {"seed": s})
	var b := P.open(M.LOOP, [K.P3, K.P4], {"seed": s})
	var route := [1, 4, 0, 4, 1, 2]
	var rows := _walk(a, route, Mod19Config.from({}))
	T.walk(b, route)
	t.eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()), "开着：演练状态与直接调原演练相同")
	t.eq(rows.map(func(r: Dictionary) -> bool: return bool(r["judged"])), [false, false, false, true, true, false], "回执如实标出哪两步调了判定")


static func run_counts(t: TestCase) -> void:
	t.begin("MOD-69 · 成功 0 / 2 / 3 次时关闸：成功次数原样，上限另列")
	var rows: Array = []
	for want in [0, 2, 3]:
		var s := T.seed_where({4: true, 1: true, 5: true})
		var p := P.open(M.LOOP, [], {"seed": s})
		var pre: Array = [[], [1, 4, 0, 4, 1], [1, 4, 5, 4, 1, 0, 4, 5]][[0, 2, 3].find(want)]
		_walk(p, pre, Mod19Config.from({}))
		var h0 := p.hits()
		var r := _walk(p, [0, 4, 5, 9, 8, 4, 1, 0], _off())
		var q := Mod69Gate.query(p, _off(), 4)
		rows.append([want, h0, p.hits(), r.filter(func(x: Dictionary) -> bool: return bool(x["judged"])).size(), q["cap"]["full"]])
	t.eq(rows, [[0, 0, 0, 0, false], [2, 2, 2, 0, false], [3, 3, 3, 0, true]], "关着走一圈：0 / 2 / 3 次都不变、不判；满额另列")


static func run_pocket(t: TestCase) -> void:
	t.begin("MOD-69 · 口袋预备：关着备着不付，开了在下一判付")
	var s := T.seed_where({4: true, 5: true})
	var p := P.open(M.LOOP, [K.S4], {"seed": s})
	_walk(p, [4, 0], Mod19Config.from({}))
	var r: Dictionary = _walk(p, [4], _off(), {"pocket": true})[0]
	t.eq([r["judge"], r["time"], r["pocket_armed"], r["judged"], p.hits()], [Mod69Gate.OFF, 1, true, false, 0], "关着带口袋回 4：一步一时间，口袋备着，不判")
	_walk(p, [1, 0], Mod19Config.from({}))
	var q := Mod69Gate.query(p, Mod19Config.from({}), 1)
	var r2: Dictionary = _walk(p, [1], Mod19Config.from({}))[0]
	t.eq([q["pocket"], r2["judged"], r2["time"], r2["pocket_armed"], bool(p.judged_of(1)["pocket"])], [true, true, 2, false, true], "开着回 1：查询标出会收口袋，判时收一步（共 2）")


static func run_pending_batch(t: TestCase) -> void:
	t.begin("MOD-69 · 待重试与旧批次：关闸不碰")
	var s := T.seed_where({4: false}, func(x: int) -> bool: return T.again_roll(x, 4) < R.AGAIN_CHANCE)
	var old := P.open(M.LOOP, [K.S2], {"seed": s})
	T.walk(old, [4, 0, 4])
	t.eq(String(old.pending().get("kind", "")), "again", "开着失手：正等再试")
	var r: Dictionary = Mod69Gate.step(old, _off(), 0)
	t.eq([r["why"], old.here(), old.hits(), r["judged"]], [P.X_PENDING, 4, 0, false], "发现关、再试开：等待未了，不走")
	var g := Mod19Return.again(old, _off())
	var r2: Dictionary = Mod69Gate.step(old, _off(), 0)
	t.eq([String(g["why"]), r2["why"], old.here()], ["", "", 0], "再试键照常（属再试开关）；了结后照走")
	var sb := T.seed_where({4: true}, func(x: int) -> bool:
		var q := P.open(M.LOOP, [K.S1], {"seed": x})
		T.walk(q, [4, 0, 4])
		return String(q.pending().get("kind", "")) == "batch")
	var p := P.open(M.LOOP, [K.S1], {"seed": sb})
	T.walk(p, [4, 0, 4])
	var n0 := (p.record["batches"] as Array).size()
	t.eq([Mod69Gate.step(p, _off(), 0)["why"], String(Mod19Return.swap_batch(p, _off())["why"])], [P.X_PENDING, Mod19Return.X_DISABLED], "旧批次等选：不走；不新开交换")
	Mod19Return.keep_batch(p)
	_walk(p, [0, 1, 0, 4, 5, 4], _off())
	t.eq([(p.record["batches"] as Array).size(), Mod69Gate.facts(p, _off())["judge_rows"]], [n0, 1], "保留原批后关着走：不再造批，判定行只有开着那一次")


static func run_walk_save(t: TestCase) -> void:
	t.begin("MOD-69 · 连走中断、两次存读、续走只看下一合法步")
	var s := T.seed_where({4: true, 1: true})
	var cfg := _off()
	var p := P.open(M.LOOP, [K.P4], {"seed": s})
	_walk(p, [1, 4, 0], Mod19Config.from({}))
	p.set_encounter(4)
	var w := Mod69Gate.walk_to(p, cfg, 5)
	t.eq([w["why"], p.here(), (w["steps"] as Array).size() > 0, bool(w["steps"].back()["held"])], ["", 4, true, true], "连走到遭遇点停下，余下路线留着")
	var cur: P = p
	var c := cfg
	for i in 2:
		var back := Mod69Run.round_trip(cur, c)
		cur = back[0]
		c = back[1]
	t.eq([cur.here(), cur.hits(), c.on(Mod19Keys.JUDGE), (cur.record["walk"]["route"] as Array).size()], [p.here(), p.hits(), false, (p.record["walk"]["route"] as Array).size()], "两轮存读：位置、成功、闸门、余下路线原样")
	Mod19Return.end_encounter(cur, c)
	var on := Mod69Gate.walk_on(cur, c)
	t.eq([on["why"], cur.here(), cur.hits()], ["", 5, p.hits()], "遭遇结束后续走到 5，关着不判")
	cur.record["walk"] = {"route": [99], "stop": true, "to": 99}
	var bad := Mod69Gate.walk_on(cur, c)
	t.eq([bad["why"], (cur.record["walk"]["route"] as Array).size(), cur.here()], [P.X_NO_ROAD, 0, 5], "下一步不合法：收起余下路线，不走")
	t.eq(Mod69Gate.walk_on(cur, c)["why"], Mod69Gate.X_NO_WALK, "没有路线：不走")
