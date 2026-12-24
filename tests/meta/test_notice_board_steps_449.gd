## 449：告示栏纸条的门槛随这一方声望提高 —— 每满 25 升一阶（这一阶或低一阶掷一个）；交货单抬稀有度下限（到模板 cap 为止），
## 局里办的单抬最低难度（到已开放的最高进阶为止）；门槛到顶后多出的阶每阶 +1 件；酬金跟着涨；难度不够的局不记进度
extends RefCounted

const R342 := preload("res://tests/meta/test_reputation_342.gd")


static func run_apply_step(t: TestCase) -> void:
	t.begin("449 · 按阶写门槛：交货单抬稀有度到 cap、局里的单抬最低难度到已开放的进阶；到顶后多出的阶 +1 件")
	var p := {"material": "metal"}
	t.eq(NoticeBoard.apply_step(&"hand_in", p, 0, 3, 5), 0, "0 阶：不加件数")
	t.check(not p.has("min"), "0 阶：没有稀有度门槛")
	p = {"material": "metal"}
	t.eq(NoticeBoard.apply_step(&"hand_in", p, 2, 3, 0), 0, "2 阶、cap 3：不加件数")
	t.eq(int(p.get("min", 0)), 2, "2 阶：稀有度不低于稀有")
	t.check(not p.has("min_a"), "交货单不要求难度")
	p = {"material": "stone"}
	t.eq(NoticeBoard.apply_step(&"hand_in", p, 4, 1, 12), 3, "4 阶、cap 1：多出 3 阶 → +3 件")
	t.eq(int(p.get("min", 0)), 1, "石料最多要优良")
	p = {"kind": "normal"}
	t.eq(NoticeBoard.apply_step(&"defeat_enemies", p, 3, 0, 5), 0, "3 阶、开到进阶五：不加件数")
	t.eq(int(p.get("min_a", 0)), 3, "最低难度进阶三")
	p = {"kind": "normal"}
	t.eq(NoticeBoard.apply_step(&"defeat_enemies", p, 3, 0, 1), 2, "只开到进阶一：多出 2 阶 → +2 件")
	t.eq(int(p.get("min_a", 0)), 1, "最低难度不超过已开放的")
	p = {}
	t.eq(NoticeBoard.apply_step(&"visit_nodes", p, 2, 0, 0), 2, "一级进阶都没开：全变成件数")
	t.check(not p.has("min_a"), "没开进阶就不要求难度")


static func run_board_rises(t: TestCase) -> void:
	t.begin("449 · 告示栏：声望高的那方贴出来的纸条带门槛、酬金更高；说明写出门槛；开放后不满 25 的照旧")
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.market_seed = 7
	var book := m.commissions
	R342._open_legion(book)
	book.rep["legion"] = 49
	NoticeBoard.first_fill(m)
	var low := NoticeBoard.posted(book)
	t.check(not low.is_empty(), "贴出来了")
	t.check(low.all(func(id: String) -> bool:
		var prm: Dictionary = book.notes[id]["params"]
		return not prm.has("min") and not prm.has("min_a")), "49 声望（开放后不满 25）：没有门槛")
	var m2 := MetaState.new(GameFlow.load_meta_rules())
	m2.market_seed = 7
	R342._open_legion(m2.commissions)
	m2.commissions.rep["legion"] = 125     # 开放在 25：4 阶，每张 3 或 4 阶
	m2.grant_unlock(Pact.UNLOCK)     # 466：开到「进阶三」= 铜板开着、撤离过的最高点数是第二档的门槛
	m2.pact_best = Pact.threshold(2)
	NoticeBoard.first_fill(m2)
	for _i in 6:
		m2.runs += 1
		NoticeBoard.refresh(m2)
	var b2 := m2.commissions
	var seen := 0
	for id in b2.notes:
		var n: Dictionary = b2.notes[id]
		var prm: Dictionary = n["params"]
		var goal := StringName(String(n["goal"]))
		if SecondNotes.ROWS.values().any(func(r: Dictionary) -> bool: return StringName(String(r["goal"])) == goal):
			continue     # NOTE-02 的新纸条不分档
		var span: Array = NoticeBoard.BANDS[goal][int(n["band"])]
		seen += 1
		if goal == &"hand_in":
			var cap := 3 if String(prm.get("material", "")) == "metal" else 2
			t.eq(int(prm.get("min", 0)), cap, "%s 交货单：稀有度到 cap" % id)
			t.check(int(n["count"]) >= int(span[0]) + 3 - cap and int(n["count"]) <= int(span[1]) + 4 - cap, "%s 多出的阶加件数" % id)
		else:
			t.eq(int(prm.get("min_a", 0)), 3, "%s 局里的单：最低难度到已开放的第三档" % id)
			t.check(int(n["count"]) >= int(span[0]) and int(n["count"]) <= int(span[1]) + 1, "%s 件数最多多 1" % id)
		var d := Commissions.def(StringName(String(id)))
		var want := UiText.t("commission.min_rarity") % UiText.t("tip.rarity_%d" % int(prm.get("min", 0))) if prm.has("min") \
			else UiText.t("commission.min_a") % NoticeBoard.a_name(int(prm.get("min_a", 0)))
		t.check(d != null and d.stages[0].text.ends_with(want), "%s 说明写出门槛：%s" % [id, d.stages[0].text if d != null else "?"])
	t.check(seen > 0, "高声望也贴出来了")


static func run_min_a_gate(t: TestCase) -> void:
	t.begin("449 · 最低难度：这一局难度不够，击败不记；够了就记")
	var st := CommissionStage.new()
	st.goal = &"defeat_enemies"
	st.params = {"kind": "normal", "min_a": 2}
	var mod := CommissionModule.new()
	var run := RunState.new()
	mod._run = run
	t.check(not mod.difficulty_ok(st), "没有难度（普通）：不够")
	var diff := DifficultyDef.new()
	diff.level = 1
	run.difficulty = diff
	t.check(not mod.difficulty_ok(st), "进阶一：不够")
	diff.level = 2
	t.check(mod.difficulty_ok(st), "进阶二：够")
	st.params = {"kind": "normal"}
	diff.level = 0
	t.check(mod.difficulty_ok(st), "没有门槛：什么难度都记")
