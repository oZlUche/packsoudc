## P07-L1-10 压怒实战 A1 核心（[P07BruteDelayRunClue]、[P07BruteDelayRun]、[P07BruteDelayRunText]）：
## 蛮神真实怒气规则（[BruteRagePerk] 按牌编出来的）、真实伤害结算、借用的出手节奏：
## 这一场第一笔真实受伤、实际至少两层的怒气写一条线索（来源、失去的生命、层数、散去时刻、期间出手、散去后的第一下），一场一条；
## 全挡、只得一层、第二笔、怒气计时被改、散去再生都按规则；线索规则只看不改（同一场的伤害、得层、随机抽取逐条相同）；
## 本局状态：去重、选牌附属位窗口、跳过 / 接受、改信、存读与坏档。
extends RefCounted

const P := preload("res://core/run/faith/p07_brute_delay_practice.gd")
const C := preload("res://core/run/faith/p07_brute_delay.gd")
const Clue := preload("res://core/run/p07/p07_brute_delay_run_clue.gd")
const Run := preload("res://core/run/p07/p07_brute_delay_run.gd")
const Text := preload("res://core/battle/faith/p07_brute_delay_run_text.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


## 本方：借用的短剑 + 按 [param cards] 编出来的怒气规则；[param clue] = 放线索规则
static func _me(row: Dictionary, clue: bool) -> Dictionary:
	return P._guarded(P.UID_BASE, func() -> Dictionary:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var nums: Array = row.get("me", [40.0, 2.0])
		var inst := ItemInstance.create(P.borrowed(float(nums[0]), float(nums[1])))
		b.place(inst, Vector2i(0, 0), 0)
		var rules: Array[AbilityRule] = [P.rage_rule(row.get("cards", {"temper": 1}))]
		if clue:
			Clue.attach(rules)
		var base := CombatantBaseline.with_hp(float(row.get("hp", P.ME_HP)))
		if float(row.get("block", 0.0)) > 0.0:
			base.base_stats[String(BattleStats.BLOCK)] = float(row["block"])
		return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules), "uid": inst.uid}) as Dictionary


## 一场：{clues: [载荷], sig（去掉线索那条的逐条事件）, rolls, uid, log}
static func _fight(scene: String, clue: bool, tune: Dictionary = {}) -> Dictionary:
	var row := P.row_of(scene).duplicate()
	row.merge(tune, true)
	var mine := _me(row, clue)
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var trace := BattleTrace.new()
	var res := BattleSim.run(mine["spec"] as CombatantSpec, P.foe_spec(scene, tune), rng, float(row.get("seconds", P.SECONDS)), null, trace)
	var clues: Array = []
	var sig: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and Text.handles(e.payload):
			clues.append(e.payload)
			continue
		var pl := e.payload.duplicate()
		pl.erase("root")     # 事件序号：线索那条多占一个号
		sig.append("%d|%s|%d|%s" % [e.time, e.name, e.side, JSON.stringify(pl)])
	var rolls: Array = []
	for r in trace.of_kind(BattleTrace.RNG):
		rolls.append([int(r["t"]), JSON.stringify(r["data"])])
	return {"clues": clues, "sig": "\n".join(sig), "rolls": rolls, "uid": mine["uid"], "log": res.log, "result": res}


static func _hit_times(p: Dictionary) -> Array:
	return (p.get("hits", []) as Array).map(func(h: Array) -> int: return int(h[1]))


static func run_clue(t: TestCase) -> void:
	t.begin("P07-L1-10 · A1 线索：第 1 秒挨 16 掉 16 → 8 层，5 秒散去；快手 2、4 秒期间出手，6 秒散去后第一下；只看不改")
	var plain := _fight("a1_fast", false)
	var seen := _fight("a1_fast", true)
	t.eq(seen["clues"].size(), 1, "一场一条")
	var p: Dictionary = seen["clues"][0] if not seen["clues"].is_empty() else {}
	t.eq([p.get("src"), p.get("amount"), p.get("n"), p.get("t0"), p.get("end"), p.get("dur")],
		["hit", _fp(16.0), 8, _fp(1.0), _fp(5.0), _fp(4.0)], "来源敌方攻击、失去 16、8 层、1 秒得、5 秒散、持续 4 秒")
	t.eq(_hit_times(p), [_fp(2.0), _fp(4.0)], "这一笔还在时出手：2、4 秒")
	t.eq([p.get("gone"), p.get("next")], [true, [seen["uid"], _fp(6.0)]], "散去后第一下在 6 秒")
	var a: PackedStringArray = String(seen["sig"]).split("\n")
	var b: PackedStringArray = String(plain["sig"]).split("\n")
	var first := -1
	for i in mini(a.size(), b.size()):
		if first < 0 and a[i] != b[i]:
			first = i
	t.eq([a.size(), first, a[first] if first >= 0 else "", b[first] if first >= 0 else ""], [b.size(), -1, "", ""], "同一场：伤害、得层、出手逐条相同（线索规则只看不改）")
	t.eq(seen["rolls"], plain["rolls"], "随机抽取逐条相同")
	t.eq(plain["clues"].size(), 0, "不放线索规则：没有线索")
	var said := Text.log_text(p, func(_uid: int) -> String: return "短剑")
	t.eq(said, Text.tx("clue_log") % [Text.tx("src_hit"), "16", 8, "5"] + Text.tx("hits") % [2, "短剑", "4"]
		+ Text.tx("next") % ["短剑", "6"], "战记一句：来源、失去、层数、散去、期间出手几次与最后一下、散去后第一下")

	var short := _fight("a1_short", true)
	var ps: Dictionary = short["clues"][0] if not short["clues"].is_empty() else {}
	t.eq([_hit_times(ps), ps.get("gone"), ps.get("next")], [[_fp(2.0), _fp(4.0)], false, []], "4.5 秒提前结束：没散去，如实写")
	t.check(Text.log_text(ps, func(_uid: int) -> String: return "x").ends_with(Text.tx("ended")), "战记写「没散去战斗就结束了」")

	var slow := _fight("a1_slow", true)
	var pw: Dictionary = slow["clues"][0] if not slow["clues"].is_empty() else {}
	t.eq([_hit_times(pw), (pw.get("next", []) as Array).slice(1)], [[_fp(2.6)], [_fp(5.2)]], "慢手：期间 2.6 秒一下，散去后 5.2 秒才出手")

	var odd := _fight("a1_odd", true)
	t.eq(int((odd["clues"][0] as Dictionary).get("n", 0)) if not odd["clues"].is_empty() else 0, 5, "挨 10：5 层（奇数照记，不拆）")

	var bare := _fight("a1_bare", true)
	t.eq(bare["clues"].size(), 1, "裸怒气（没有按层增伤的牌）也写线索：只说层数和出手")


static func run_gate(t: TestCase) -> void:
	t.begin("P07-L1-10 · A1 不写线索：全挡、只一层；第二笔合格才算；怒意延绵、余怒不写；第一笔之后的不再写")
	var block := _fight("a2_block", true)
	var pb: Dictionary = block["clues"][0] if not block["clues"].is_empty() else {}
	t.eq([pb.get("t0"), pb.get("amount"), pb.get("n")], [_fp(1.4), _fp(20.0), 10], "格挡 20：1 秒那下全挡不算；1.4 秒挨 40 掉 20 → 10 层才是这一场的那一笔")
	var one := _fight("a2_one", true)
	t.eq(one["clues"].size(), 0, "只掉 2 生命得 1 层：不写")
	var second := _fight("a2_second", true)
	var p2: Dictionary = second["clues"][0] if not second["clues"].is_empty() else {}
	t.eq([p2.get("t0"), p2.get("n")], [_fp(1.4), 6], "先 1 层不占机会，1.4 秒掉 12 → 6 层那一笔才记")
	var overlap := _fight("a2_overlap", true)
	t.eq(overlap["clues"].size(), 1, "两笔都合格：只记第一笔")
	t.eq(int((overlap["clues"][0] as Dictionary).get("t0", -1)) if not overlap["clues"].is_empty() else -1, _fp(1.0), "记的是 1 秒那一笔")
	t.eq(_fight("a2_lasting", true)["clues"].size(), 0, "怒意延绵（挨打重新计时）：不写")
	t.eq(_fight("a2_linger", true)["clues"].size(), 0, "余怒（散去再给）：不写")
	var dead := _fight("a2_dead", true)
	var pd: Dictionary = dead["clues"][0] if not dead["clues"].is_empty() else {}
	t.eq([pd.get("n"), pd.get("gone")], [8, false], "2.4 秒倒下：这一笔没散去战斗就结束了")


static func _run() -> RunState:
	var run := RunState.new()
	run.run_id = "r-l110"
	run.board = GridInventory.new(Vector2i(4, 4), 1, false)
	run.selected_faith = &"brute"
	Run.start(run)
	return run


static func run_state(t: TestCase) -> void:
	t.begin("P07-L1-10 · 本局：真实战斗交来记线索（按战斗键去重）、附属位说明立即少几层与何时回来、改信、存读与坏档")
	var run := _run()
	t.eq(run.brute_delay_run.keys(), ["v", "run_key", "faith", "prefer", "clue", "clues", "offer_window", "skipped_window", "trial_run", "seen", "last", "discovered", "found"], "出发建状态")
	t.check(Run.mine(run) and not Run.active(run), "本局的；还没接受")
	var res: BattleResult = _fight("a1_fast", true)["result"]
	t.eq([run.active_faith_id(), Run.clue_wanted(run)], [&"brute", true], "奉蛮神、还要线索")
	var got := Run.receive(run, res, "b1")
	t.eq([got.get("n"), got.get("dur"), got.get("end"), got.get("hits"), got.get("gone"), got.get("next_t"), got.get("battle")],
		[8, _fp(4.0), _fp(5.0), 2, true, _fp(6.0), "b1"], "记下：8 层、持续 4 秒、5 秒散、期间 2 下、散去后 6 秒、哪一场")
	t.eq(Run.clue_line(got), Run.tx("clue_short") % [8, "5", 2], "选牌处复述")
	t.eq(Run.preview_of(got), {"now": 4, "later": 4, "due": _fp(2.0), "dur": _fp(4.0)}, "按那一笔：立即少 4 层（先有 4），2 秒后 4 层回来，再持续 4 秒")
	t.eq(Run.preview_line(got), Run.tx("preview") % [4, 4, 4, "2", "4"], "附属位那一句")
	t.eq(Run.preview_of({"n": 5, "dur": _fp(4.0)}), {"now": 3, "later": 2, "due": _fp(2.0), "dur": _fp(4.0)}, "5 层：先有 3，回来 2")
	t.eq(Run.preview_of({"n": 1, "dur": _fp(4.0)}), {}, "1 层：没有可说的")
	t.eq([run.brute_delay_run["clue"], int(run.brute_delay_run["clues"])], [got, 1], "本局记下")
	t.eq(Run.receive(run, res, "b1"), {}, "同一场再交一遍：认得，不重记")
	t.eq(int(run.brute_delay_run["clues"]), 1, "次数不变")
	t.eq(Run.receive(run, _fight("a2_one", true)["result"], "b2"), {}, "没有线索的一场：不改已记的")
	t.eq(run.brute_delay_run["clue"], got, "上次见到的还在")
	t.eq(Run.answer(run, "pick|9", true), Run.REASON_STALE, "不是附上那一刻的窗口：不认")
	t.check(not Run.active(run), "没接受")
	run.brute_delay_run["trial_run"] = run.run_id     # 测试控制：当作已接受，看改信
	run.selected_faith = &"sun"
	Run.on_faith(run)
	t.eq([Run.active(run), run.brute_delay_run["trial_run"], run.brute_delay_run["faith"]], [false, "", "sun"], "改信离开蛮神：本趟试用作废")
	t.eq(Run.receive(run, res, "b3"), {}, "不奉蛮神：不记线索")
	run.selected_faith = &"brute"
	Run.on_faith(run)
	t.check(Run.clue_wanted(run) and not Run.active(run), "改回蛮神：线索照常，试用不复活")
	var raw: Variant = JSON.parse_string(JSON.stringify(run.brute_delay_run))
	t.eq(Run.load_state(raw), run.brute_delay_run, "存读一致（JSON 一轮后）")
	t.eq([Run.load_state(null), Run.load_state({"v": 2, "run_key": "x"}), Run.load_state({"v": 1})], [{}, {}, {}], "坏档当没有")
	var odd := Run.load_state({"v": 1, "run_key": "r", "clue": {"n": "8"}, "seen": [3]})
	t.eq([int(odd["clue"]["n"]), odd["seen"]], [8, ["3"]], "类型不对：按规矩读")


static func run_rules(t: TestCase) -> void:
	t.begin("P07-L1-10 · 线索规则围住怒气规则：前一条在前、后一条在后；没有怒气规则不放")
	var rules: Array[AbilityRule] = [P.watch_rule(), P.rage_rule({"temper": 1})]
	t.check(Clue.attach(rules), "有怒气规则：放")
	var order: Array[String] = []
	for r in rules:
		var o := Clue.of(r)
		order.append("rage" if C.rage_effect(r) != null else ("look" if o != null and o.role == Clue.LOOK else ("act" if o != null else "other")))
	t.eq(order, ["other", "look", "rage", "act"] as Array[String], "前一条在怒气规则前、后一条在后")
	var none: Array[AbilityRule] = [P.watch_rule()]
	t.check(not Clue.attach(none) and none.size() == 1, "没有怒气规则：不放，规则不变")
