## MOD-357：撤离策略与见识阶梯的实局对照。复走与原 play 逐字相同；首次决定撤离的步数、估分、档位；出生即撤、临界达档、低体力、
## 无可用出口、开局失败、步数上限；汇总分母另核，卡住估值不算撤离
extends RefCounted

const IB := preload("res://core/run/calibration/insight_bench.gd")
const R := preload("res://core/run/mod_357/mod357_route.gd")

static var _ctx: Dictionary = {}


static func _c() -> Dictionary:
	if _ctx.is_empty():
		_ctx = IB.content()
	return _ctx


static func _cfg(sd: int, st: String) -> Dictionary:
	return {"seed": sd, "strategy": st, "difficulty": "normal", "techs": []}


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只回原 play 一行；未知键留；存读回一致")
	var on := R.look(_c(), _cfg(1, "rush"))
	t.check(String(on["why"]) == "" and on.has("trace") and bool(on["reference_only"]), "缺省开：有复走明细")
	var off := R.look(_c(), _cfg(1, "rush"), {}, {Mod357Config.KEY: false})
	t.check(String(off["why"]) == "off" and not off.has("trace"), "关：只给原一行")
	t.eq(JSON.stringify(off["orig"]), JSON.stringify(on["trace"]["row"]), "关时原一行 = 开时复走那一行")
	t.eq(String(R.look(_c(), _cfg(1, "rush"), {}, {Mod357Config.KEY: 1})["why"]), "invalid", "写成数字：只停明细")
	var cfg := Mod357Config.from({Mod357Config.KEY: false, "x": "y"})
	t.eq(cfg.unknown, {"x": "y"}, "未知键原样留")
	t.eq(Mod357Run.restore(JSON.parse_string(JSON.stringify(Mod357Run.save(cfg)))).why(), "off", "存读回：关")
	t.eq(Mod357Run.restore({"mod357": 3}).why(), "", "存坏了：缺省开")


static func run_pairs(t: TestCase) -> void:
	t.begin("同种子配对：种子 1～3 × 四种策略，复走那一行与原 play 逐字相同；首次撤离步数不超过总步数；操作数不含步数")
	var pairs := R.pair(_c(), [1, 2, 3])
	t.eq(pairs.size(), 12, "12 局")
	for p in pairs:
		var tag := "种子 %d %s" % [p["seed"], p["strategy"]]
		t.check(bool(p["same"]), "%s：与原一行相同（%s）" % [tag, String(p["orig"].get("outcome", ""))])
		var m: Dictionary = p["mine"]
		var row: Dictionary = m["row"]
		if String(row["outcome"]) == "extracted":
			t.check(m["first_leave"] != null and int(m["first_leave"]["step"]) <= int(row["steps"]), "%s：撤离了 → 有首次决定撤离（第 %s 步 / 共 %d 步）" % [tag, str(m["first_leave"]["step"]) if m["first_leave"] != null else "无", int(row["steps"])])
			t.check(int(m["first_leave"]["actions"]) <= int(row["actions"]), "%s：决定时的操作数不超过终局" % tag)
		if String(p["strategy"]) == "explore_all":
			t.check(m["first_leave"] == null or String(m["first_leave"]["why"]) == "no_target", "%s：不看体力的那档只会因为没点可去才撤（%s）" % [tag, str(m["first_leave"])])
	var again := IB.play(_c(), _cfg(2, "tier1"))
	t.eq(JSON.stringify(again), JSON.stringify(pairs[5]["orig"]), "同种子再跑原 play 一样")
	var cs := R.compare_summary(pairs.map(func(p: Dictionary) -> Dictionary: return p["orig"]))
	t.eq(cs["diffs"], [], "原 summarize 与独立汇总（原公式）一致")
	for g in cs["mine"]:
		t.eq(float(g["steps_plus_actions"]), float(g["actions_only"]) + float(g["steps"]) * float(g["n"]), "%s：每百次操作的分母 = 操作 + 步数" % g["key"])


static func run_rush(t: TestCase) -> void:
	t.begin("出生即撤：第 0 步就决定走，原因 rush；估分是出生点的估分")
	var m := R.trace(_c(), _cfg(1, "rush"), {"trace": true})
	var f: Dictionary = m["first_leave"]
	t.check(String(f["why"]) == "rush" and int(f["step"]) == 0, "第 0 步、rush（%s）" % str(f))
	t.check(String(m["end_by"]) in ["over", "extract"] and String(m["row"]["outcome"]) == "extracted", "走到撤离点撤了（%s：到点结算即撤 = over，站在点上再撤 = extract）" % m["end_by"])
	t.check(int(f["est"]) >= 0 and int(f["tier"]) == ScoreRules.load_rules().insight_for(int(f["est"])), "档位按估分查")


static func run_tier_edge(t: TestCase) -> void:
	t.begin("临界达档：tier1 在估分刚过第一档的那一步决定撤离；前一步估分还没到")
	var gate: int = ScoreRules.load_rules().insight_ladder[0]
	var hits := 0
	for sd in [1, 2, 3, 4, 5, 6]:
		var m := R.trace(_c(), _cfg(sd, "tier1"), {"trace": true})
		var f: Variant = m["first_leave"]
		if f == null or String(f["why"]) != "tier":
			continue
		hits += 1
		var k := int(f["step"])
		t.check(int(f["est"]) >= gate and int(f["tier"]) >= 1, "种子 %d：第 %d 步估分 %d ≥ 第一档 %d" % [sd, k, int(f["est"]), gate])
		var trail: Array = m["trail"]
		t.eq(int(trail[k - 1]["est"]), int(f["est"]), "种子 %d：决定那一刻的估分 = 第 %d 步走完的估分" % [sd, k])
		if k >= 2:
			t.check(int(trail[k - 2]["est"]) < gate, "种子 %d：前一步估分 %d 还没到" % [sd, int(trail[k - 2]["est"])])
		t.check(int(m["row"]["steps"]) >= k, "种子 %d：之后才往撤离点走" % sd)
	t.check(hits > 0, "六个种子里有按达档撤的（%d 局）" % hits)


static func run_low(t: TestCase) -> void:
	t.begin("低体力：体力压到三分之一线上第 0 步就走（原因 low）；高一点不走")
	var at := func(extra: int) -> Callable:
		return func(s: RunState) -> void:
			s.vitality.current = int(floor(float(s.vitality.maximum) * IB.LOW_VITALITY)) + extra
	var low := R.trace(_c(), _cfg(1, "explore"), {"setup": at.call(0)})
	t.check(low["first_leave"] != null and String(low["first_leave"]["why"]) == "low" and int(low["first_leave"]["step"]) == 0, "压到线上：第 0 步因低体力走（%s）" % str(low["first_leave"]))
	var high := R.trace(_c(), _cfg(1, "explore"), {"setup": at.call(1)})
	t.check(high["first_leave"] == null or int(high["first_leave"]["step"]) > 0, "高 1 点：第 0 步不走（%s）" % str(high["first_leave"]))
	var tier := R.trace(_c(), _cfg(1, "tier1"), {"setup": at.call(0)})
	t.eq(String(tier["first_leave"]["why"]), "low", "tier1 也看体力：没到档也走")


static func run_no_exit(t: TestCase) -> void:
	t.begin("无可用出口：撤离点全标成撤不了，rush 停在原地记 stuck；估值按未撤离算，不当撤离入账")
	var close_all := func(s: RunState) -> void:
		var ids: Array = []
		for id in s.map.node_ids():
			if NodeEvents.effective_type(s.map.get_node(id)) == &"extract":
				ids.append(id)
		IB._closed_exits[s.get_instance_id()] = ids
	var m := R.trace(_c(), _cfg(1, "rush"), {"setup": close_all})
	var row: Dictionary = m["row"]
	t.check(String(m["end_by"]) == "no_exit" and String(row["outcome"]) == "stuck" and int(row["steps"]) == 0, "没处撤：stuck、0 步（%s / %s）" % [m["end_by"], row["outcome"]])
	t.check(String(m["stuck"]["estimate_outcome"]) == "defeated" and not bool(m["stuck"]["extract_bonus_in"]) and int(row["lit"]) == 0, "估值按倒下：无撤离加分、不点亮")
	var tl: Array = R.tally([row])
	t.check(float(tl[0]["extract_rate"]) == 0.0 and int(tl[0]["stuck"]) == 1 and int(tl[0]["extracted"]) == 0, "汇总：撤离率 0、卡住 1")
	t.eq(float(IB.summarize([row])[0]["extract_rate"]), 0.0, "原 summarize 撤离率也是 0")
	t.check(IB._closed_exits.is_empty() and IB._skip.is_empty(), "走完台子内部表清空")


static func run_start_failed(t: TestCase) -> void:
	t.begin("开局失败：不存在的章节两边都记 start_failed；原汇总把它算进分母，另列开局成功口径")
	var bad := {"seed": 1, "strategy": "explore", "chapter": "no_such_chapter", "difficulty": "normal", "techs": []}
	var o := IB.play(_c(), bad)
	var m := R.trace(_c(), bad)
	t.eq(JSON.stringify(o), JSON.stringify(m["row"]), "两边一样")
	t.check(String(o["outcome"]) == "start_failed" and m["first_leave"] == null, "start_failed、没有撤离决定")
	var ok := IB.play(_c(), _cfg(2, "explore"))
	var rows := [o, ok]
	var cs := R.compare_summary(rows)
	t.eq(cs["diffs"], [], "原公式对得上")
	var g: Dictionary = cs["mine"][0]
	t.check(int(g["n"]) == 2 and int(g["started"]) == 1 and int(g["failed"]) == 1, "两局：一局开成、一局失败")
	var won := 1.0 if String(ok["outcome"]) == "extracted" else 0.0
	t.check(absf(float(g["extract_rate"]) - won / 2.0) < 0.000001 and absf(float(g["extract_rate_started"]) - won) < 0.000001,
		"原撤离率 %.2f（含失败局）；开局成功口径 %.2f" % [float(g["extract_rate"]), float(g["extract_rate_started"])])
	t.check(absf(float(g["score"]) - float(ok["score"]) / 2.0) < 0.000001, "原平均分把失败局记 0 分摊进去")
	t.eq(R.tally([o])[0]["extract_rate_started"], null, "全是失败局：开局成功口径缺测（null，不是 0）")


static func run_step_cap(t: TestCase) -> void:
	t.begin("步数上限：副本把上限压到 3，局没完就停，记 stuck、step_cap；缺省上限与原一致")
	var m := R.trace(_c(), _cfg(1, "explore_all"), {"max_steps": 3})
	t.check(String(m["end_by"]) == "step_cap" and int(m["row"]["steps"]) == 3 and String(m["row"]["outcome"]) == "stuck", "停在第 3 步：%s / %s" % [m["end_by"], m["row"]["outcome"]])
	t.eq(m["first_leave"], null, "不看体力那档没决定撤离")
	var full := R.trace(_c(), _cfg(1, "explore_all"))
	t.eq(JSON.stringify(full["row"]), JSON.stringify(IB.play(_c(), _cfg(1, "explore_all"))), "缺省上限：与原一行相同")
	t.check(String(full["end_by"]) in ["over", "extract", "no_exit"], "缺省 120 步内结束（%s，%d 步）" % [full["end_by"], int(full["row"]["steps"])])
