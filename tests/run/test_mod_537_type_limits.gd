## MOD-537：环图配额调整与禁邻改型的相互影响（逐步重放类型分配；构造变体只在本卡里改配置；会卡住的那套在子进程里限时跑）
extends RefCounted

const S := preload("res://core/run/mod_537/mod537_type_survey.gd")


static func _cfg(n: int) -> RingMapConfig:
	return (S.configs()[n] as Array)[1]


static func _steps(n: int, s: int, attempts: int, reverse := false):
	var made := S.build_like_generate(_cfg(n), s, attempts)
	var t: Dictionary = made.gen.tries[-1]
	return S.replay(_cfg(n), made.gen, t.pre, t.seed, t.state, reverse)


static func run_replay_matches_real(t: TestCase) -> void:
	t.begin("MOD-537 · 同一占位图、同一随机流位置重放类型分配，与实际成图逐点相同，类型规则的判定一致")
	for n in 3:
		var res := S.run(_cfg(n), 1, 6)
		var c: Dictionary = res.counts
		t.eq(int(c.replay_same), int(c.maps), "%s：成图的 %d 张重放全同" % [S.configs()[n][0], int(c.maps)])
		t.eq(int(c.replay_verdict_diff), 0, "%s：每次尝试类型规则判定一致 %s" % [S.configs()[n][0], res.notes])
		t.eq(int(c.adj_new_put), 0, "%s：配额起每次改型都没造出新的禁邻边" % S.configs()[n][0])
		t.eq(int(c.quota_bad_put), 0, "%s：配额起每次改型都没把配额顶出界" % S.configs()[n][0])
		t.eq(int(c.adj_left) + int(c.quota_left), 0, "%s：禁邻、配额两步之后都清零" % S.configs()[n][0])


static func run_contention_last_slot(t: TestCase) -> void:
	t.begin("MOD-537 · 三种必须型抢余位（每环恰好 1 个）：补不齐、找不到替换都因配额，图被拒（种子 3）")
	var res := S.run(_cfg(3), 3, 1, 2)
	var c: Dictionary = res.counts
	t.check(int(c.quota_left) > 0, "配额那一步之后仍有出界")
	t.check(int(c.no_alt_quota) > 0, "找替换失败的原因里有配额（旧类型已在下限 / 新类型已到上限）")
	t.check(int(c.reject_quota) > 0 or int(c.reject_adjacent) > 0, "这次尝试被校验拒：%s" % [c])


static func run_fixed_end(t: TestCase) -> void:
	t.begin("MOD-537 · 固定端点：出生点不许挨 battle，只改另一端（种子 1）")
	var steps = _steps(4, 1, 2).steps
	var rows := 0
	var ok := true
	for row in steps.adj_rows:
		if row.ta == "spawn" or row.tb == "spawn":
			rows += 1
			var spawn: int = row.a if row.ta == "spawn" else row.b
			ok = ok and not (row.changed as Array).has(spawn) and row.outcome != "no_replacement"
	t.check(rows > 0, "有出生点挨着 battle 的边（%d 条）" % rows)
	t.check(ok, "每条都改的是 battle 那一端，出生点不动，全部解掉")


static func run_no_replacement(t: TestCase) -> void:
	t.begin("MOD-537 · 无替换：普通类型两两都不许相邻，两端固定的和找不到替换的都留到最后，拒图（种子 1）")
	var res := S.run(_cfg(5), 1, 1, 2)
	var c: Dictionary = res.counts
	t.check(int(c.adj_both_fixed) > 0, "有两端都固定的违规边")
	t.check(int(c.adj_no_replacement) > 0, "有一端可改却找不到替换的违规边")
	t.check(int(c.reject_adjacent) > 0 and int(c.maps) == 0, "禁邻留到校验，两次尝试都被拒")


static func run_route_share(t: TestCase) -> void:
	t.begin("MOD-537 · 路线保底：偏搜索路线搜索点占满，搜索点不许挨搜索点 —— 找不到替换的原因是保底（种子 1）")
	var res := S.run(_cfg(6), 1, 1, 2)
	t.check(int(res.counts.no_alt_share) > 0, "找替换失败的原因里有路线保底")
	t.check(int(res.counts.adj_left) > 0, "禁邻那一步之后还剩违规边")


static func run_edge_order(t: TestCase) -> void:
	t.begin("MOD-537 · 边顺序调换：同一占位图、同一随机流，只把边倒过来，禁邻改的点不同（大型样例种子 1）")
	var a = _steps(2, 1, 32)
	var b = _steps(2, 1, 32, true)
	t.check(S.types_of(a.graph) != S.types_of(b.graph), "倒序后最终类型有不同")
	t.eq(S.type_rules(a.fails), S.type_rules(b.fails), "两种边序都过类型校验")


static func run_floor_stall(t: TestCase) -> void:
	t.begin("MOD-537 · 下限凑不齐：配额那一步原地打转（子进程限时 15 秒）")
	var r := S.child(7, 1, 15)
	t.check(bool(r.timed_out), "子进程到时被收掉（退出码 %d）" % int(r.code))
	var st: Dictionary = r.stall
	t.check(not st.is_empty() and st.get("stage") == "quota", "卡在配额那一步：%s" % [st])
	var all_same := not (st.get("pool", {}) as Dictionary).is_empty()
	for k in st.get("pool", {}):
		all_same = all_same and str(st.pool[k]) == str(st.get("type", ""))
	t.check(all_same and int(st.get("count", 0)) < int((st.get("quota", [0]) as Array)[0]), "候选只剩本来就是这个类型的点，个数仍低于下限")
