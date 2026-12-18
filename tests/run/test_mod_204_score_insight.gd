extends RefCounted
## MOD-204：结算得分、最佳一局与见识入账。真 absorb 对照：阶梯上下界、零分、同分、旧最佳只记价值、胜败同分、禁发见识、
## 同局重报、写失败重试（隔离临时档）、两轮重启；提示开关不影响入账。

const K := preload("res://core/run/mod_204/mod204_keys.gd")
const M := preload("res://core/run/mod_204/mod204_ledger.gd")
const PATH := "user://test_mod204_meta.json"


static func _res(id: String, outcome: StringName, visited: int, battles: int = 0) -> RunResult:
	var r := RunResult.new()
	r.run_id = id
	r.outcome = outcome
	r.visited = visited
	r.battles_won = battles
	r.chapter_id = &"free_mode"
	return r


static func _copy(r: RunResult) -> RunResult:
	return _res(r.run_id, r.outcome, r.visited, r.battles_won)


static func _view(m: MetaState) -> Array:
	return [m.settled_runs, m.runs, m.score, m.insight, m.insight_earned, m.best_run, m.history]


## 同一份结果：原版 absorb 一份、候选 plan + commit 一份，比这段账
static func _both(real: MetaState, mine: MetaState, r: RunResult, grant: bool = true) -> Dictionary:
	var a := _copy(r)
	real.absorb(a, 0, grant)
	var b := _copy(r)
	b.compute_score(0)
	var p := M.plan(mine, b, grant)
	var c := M.commit(mine, b, p)
	return {"plan": p, "commit": c, "score": a.score}


## 找访问数使总分正好为 s（找不到 -1）
static func _visits_for(s: int, outcome: StringName) -> int:
	for n in 3000:
		var r := _res("x", outcome, n)
		if r.compute_score(0) == s:
			return n
	return -1


static func run_ladder(t: TestCase) -> void:
	t.begin("MOD-204 · 阶梯上下界与零分：每一档的前一分与正好那一分，候选与原版 absorb 的积分、见识、最佳、局序逐项相同")
	var rules := ScoreRules.load_rules()
	t.check(rules.insight_ladder.size() > 0, "有阶梯")
	var real := MetaState.new()
	var mine := MetaState.new()
	var z := _both(real, mine, _res("z", &"defeated", 0))
	t.eq([z["score"], z["plan"]["insight"], z["plan"]["best_replace"]], [0, 0, false], "零分：不发见识、不记最佳")
	t.eq(_view(mine), _view(real), "零分：同原版")
	var hit := 0
	for gate in rules.insight_ladder:
		for s in [gate - 1, gate]:
			var n := _visits_for(s, &"defeated")
			if n < 0:
				continue
			hit += 1
			var b := _both(real, mine, _res("g%d" % s, &"defeated", n))
			t.eq(int(b["plan"]["insight"]), rules.insight_for(s), "%d 分：%d 点见识" % [s, rules.insight_for(s)])
	t.check(hit >= 2, "至少踩到一档的上下界（%d 次）" % hit)
	t.eq(_view(mine), _view(real), "整串下来：积分、局序、见识余额与累计、最佳、对局记录同原版")


static func run_best(t: TestCase) -> void:
	t.begin("MOD-204 · 最佳一局：同分不换；旧最佳只记价值时按价值比；胜败同分先来的留着")
	var real := MetaState.new()
	var mine := MetaState.new()
	var s1 := _res("a", &"defeated", 10).compute_score(0)
	var n1 := 10
	var n2 := 11
	while _res("b", &"defeated", n2).compute_score(0) <= s1:
		n2 += 1
	var s2 := _res("b", &"defeated", n2).compute_score(0)
	real.best_run = {"value": s1}
	mine.best_run = {"value": s1}
	t.check(s1 > 0 and s2 > s1, "凑出 %d、%d 分" % [s1, s2])
	var same := _both(real, mine, _res("v1", &"defeated", n1))
	t.check(not bool(same["plan"]["best_replace"]), "和旧价值 %d 同分：不换" % s1)
	var up := _both(real, mine, _res("v2", &"defeated", n2))
	t.check(bool(up["plan"]["best_replace"]) and int(mine.best_run["score"]) == s2, "%d 分：换成新的（记分）" % s2)
	var ext := _visits_for(s2, &"extracted")
	t.check(ext >= 0, "撤离也凑得出 %d 分" % s2)
	var tie := _both(real, mine, _res("e2", &"extracted", ext))
	t.check(not bool(tie["plan"]["best_replace"]) and String(mine.best_run["outcome"]) == "defeated", "撤离同分：先来的战败局留着")
	t.eq(_view(mine), _view(real), "同原版")


static func run_no_grant_and_dup(t: TestCase) -> void:
	t.begin("MOD-204 · 禁发见识只停见识；同局重报 duplicate 什么也不发；没有 run_id 的旧凭据再交 changed")
	var real := MetaState.new()
	var mine := MetaState.new()
	var n := _visits_for(rules_gate(), &"defeated")
	var ng := _both(real, mine, _res("ng", &"defeated", n), false)
	t.eq([ng["plan"]["insight"], mine.insight, mine.score > 0], [0, 0, true], "禁发：分照加，见识 0")
	var r := _res("ng", &"defeated", n)
	r.compute_score(0)
	var again := M.plan(mine, r)
	t.check(bool(again["duplicate"]) and String(M.commit(mine, r, again)["why"]) == "duplicate", "同局重报：duplicate")
	real.absorb(_copy(r))
	t.eq(_view(mine), _view(real), "原版重报也什么都不发：同原版")
	var anon := _res("", &"defeated", n)
	anon.compute_score(0)
	var p := M.plan(mine, anon)
	t.check(bool(M.commit(mine, anon, p)["ok"]), "没 run_id：第一次入账")
	t.eq(String(M.commit(mine, anon, p)["why"]), "changed", "同一份预览再交：changed，不二次加分")


static func rules_gate() -> int:
	var l := ScoreRules.load_rules().insight_ladder
	return l[0] if not l.is_empty() else 10


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-204 · 写失败整段退回、同一份预览重试；写成后两轮重启读回同一份账，再报 duplicate")
	var c := TestSupport.load_content()
	MetaSave.remove(PATH)
	var mine := MetaState.new()
	var real := MetaState.new()
	var n := _visits_for(rules_gate(), &"extracted")
	var r := _res("wf", &"extracted", n)
	r.compute_score(0)
	var before := _view(mine)
	var p := M.plan(mine, r)
	var fail := M.commit(mine, r, p, func(_m: MetaState) -> bool: return false)
	t.eq(String(fail["why"]), "save_failed", "写失败：save_failed")
	t.eq(_view(mine), before, "整段退回：分、见识、最佳、局序、记录都没动")
	var ok := M.commit(mine, r, p, func(w: MetaState) -> bool: return MetaSave.write(w, PATH) == OK)
	t.check(bool(ok["ok"]), "同一份预览重试：写成")
	real.absorb(_copy(r))
	t.eq(_view(mine), _view(real), "重试后同原版（只加一次）")
	var m := mine
	for turn in 2:
		var back := MetaSave.read(c.items, PATH)
		t.eq(JSON.stringify(back.to_dict()["best_run"]), JSON.stringify(m.to_dict()["best_run"]), "第 %d 次重启：最佳一局一样" % (turn + 1))
		t.eq([back.score, back.insight, back.insight_earned, back.runs], [m.score, m.insight, m.insight_earned, m.runs], "第 %d 次重启：积分、见识、局序一样" % (turn + 1))
		t.check(bool(M.plan(back, r)["duplicate"]), "第 %d 次重启：再报 duplicate" % (turn + 1))
		MetaSave.write(back, PATH)
		m = back
	MetaSave.remove(PATH)


static func run_notice(t: TestCase) -> void:
	t.begin("MOD-204 · 提示开关：关 / 坏值只去提示，入账结果一样")
	var n := _visits_for(rules_gate(), &"defeated")
	var res := []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var m := MetaState.new()
		var r := _res("nt", &"defeated", n)
		r.compute_score(0)
		var p := M.plan(m, r, true, cfg)
		M.commit(m, r, p)
		res.append([p["notice"].size(), _view(m)])
	t.check(int(res[0][0]) > 0, "开：有提示")
	t.eq([res[1][0], res[2][0]], [0, 0], "关 / 坏值：没提示")
	t.eq([res[1][1], res[2][1]], [res[0][1], res[0][1]], "入账一样")
