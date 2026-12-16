## P07-L1-10 压怒实战 A2 核心（[P07BruteDelayRun] 的账与发现、[P07BruteDelayRunText] 压怒几条战记、[BattleNarrator] 生效那一刻）：
## 压怒本身用二线 L2-04 的 [P07BruteDelayEffect]（演练样本 = 真实怒气规则、真实伤害结算、借用的节拍）。
## 第 1 秒得 8 层、持续 4 秒：2、4、6 秒原 8、8、0 → 4、8、4；6 秒那一击按层多算且对手没倒 = 发现；
## 提前结束、延后前倒下、对手被那一击打倒、没拆都不算发现；战记只写一次「暂存的 N 层怒气生效」，那一刻不另写获得；
## 本局 last / discovered、账号 commit / 偏好、存读。
extends RefCounted

const P := preload("res://core/run/faith/p07_brute_delay_practice.gd")
const Run := preload("res://core/run/p07/p07_brute_delay_run.gd")
const Text := preload("res://core/battle/faith/p07_brute_delay_run_text.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _result(scene: String, tune: Dictionary = {}) -> BattleResult:
	var out := P.run(scene, P.MODE_HELD, P.SEED, tune)
	var r := BattleResult.new()
	r.log = out["log"]
	return r


## 战记里 [param at] 这一刻提到怒气的行（不算压怒自己那几句）
static func _rage_lines_at(res: BattleResult, at: int) -> Array[String]:
	var rage := Names.of(BruteRage.buff_def())
	var out: Array[String] = []
	for l in BattleNarrator.lines(res, ["a", "b"], [{}, {}]):
		var said := BattleNarrator.plain(l)
		if int(l["time"]) == at and said.contains(rage) and not said.ends_with(Text.tx("enter") % 4):
			out.append(said)
	return out


static func _said(res: BattleResult) -> Array[String]:
	var out: Array[String] = []
	for l in BattleNarrator.lines(res, ["a", "b"], [{}, {}]):
		out.append(BattleNarrator.plain(l))
	return out


static func _has(lines: Array[String], tail: String) -> bool:
	for s in lines:
		if s.ends_with(tail):
			return true
	return false


static func run_account(t: TestCase) -> void:
	t.begin("P07-L1-10 · A2 账：拆 8 → 4 + 4，3 秒进；6 秒那一击按层多算、对手没倒 = 发现；短战、倒下、打倒对手、没拆都不算")
	var fast := Run.account(_result("a1_fast"))
	t.eq([fast.get("n"), fast.get("now"), fast.get("later"), fast.get("entered"), fast.get("lapse")], [8, 4, 4, true, ""], "8 层：即时 4、延后 4，进来了")
	t.eq([fast.get("found"), fast.get("at"), fast.get("delta")], [true, _fp(6.0), _fp(0.8)], "6 秒那一击按层多算 0.8、对手没倒：发现")
	var slow := Run.account(_result("a1_slow"))
	t.eq([slow.get("found"), slow.get("at")], [true, _fp(5.2)], "慢手：5.2 秒那一击")
	var short := Run.account(_result("a1_short"))
	t.eq([short.get("entered"), short.get("found")], [true, false], "4.5 秒提前结束：进来了，原到期前就结束，不算")
	var dead := Run.account(_result("a2_dead"))
	t.eq([dead.get("entered"), dead.get("lapse"), dead.get("found")], [false, "dead", false], "2.4 秒倒下：延后层没来得及进")
	var ended := Run.account(_result("a2_end"))
	t.eq(ended.get("found", false), false, "对手只剩 40：那一击打倒对手，去掉延后层也可能一样打倒，不算")
	t.eq(Run.account(_result("a2_one")), {}, "只得 1 层：没拆，没有账")
	t.eq(Run.account(_result("a2_lasting")), {}, "怒意延绵：没开始，没有账")
	var bare := Run.account(_result("a1_bare"))
	t.eq([bare.get("later"), bare.get("found")], [4, false], "裸怒气：层数照拆，没有按层增伤，不算发现")
	var odd := Run.account(_result("a1_odd"))
	t.eq([odd.get("now"), odd.get("later")], [3, 2], "5 层：即时 3、延后 2")


static func run_log(t: TestCase) -> void:
	t.begin("P07-L1-10 · A2 战记：压下一句、暂存的生效一句（那一刻不另写获得）、改变的那一击、没来得及与没开始的原因")
	var held := _result("a1_fast")
	var base := BattleResult.new()
	base.log = P.run("a1_fast", P.MODE_BASE)["log"]
	var said := _said(held)
	t.check(_has(said, Text.tx("split") % [8, 4, 4, "3"]), "压下：8 层先给 4，4 层暂存到 3 秒")
	t.check(_has(said, Text.tx("enter") % 4), "暂存的 4 层怒气生效")
	var refill := held.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == 0 and e.time == _fp(3.0) \
		and String(e.get_name(&"buff")) == Text.RAGE_BUFF)
	t.eq(refill.map(func(e: BattleEvent) -> int: return e.get_int(&"delta")), [4], "3 秒怒气规则自己补上 4 层（有一条叠层事件）")
	t.eq([_rage_lines_at(held, _fp(3.0)), _rage_lines_at(base, _fp(3.0))], [[], []], "3 秒暂存的生效那一刻：除了「生效」一句，不另写获得")
	t.check(not _rage_lines_at(held, _fp(1.0)).is_empty(), "1 秒原始获得那句照写")
	var parts := Text.tx("found").split("%s")
	t.check(said.any(func(line: String) -> bool: return line.contains(parts[0]) and line.ends_with(parts[1] + "0.8" + parts[2])), "改变的那一击写按层多算 0.8")
	var dead := _said(_result("a2_dead"))
	t.check(_has(dead, Text.tx("lapse_dead") % 4), "倒下：暂存的 4 层没来得及生效")
	var lasting := _said(_result("a2_lasting"))
	t.check(_has(lasting, Text.tx("closed") % Text.tx("w_refresh")), "怒意延绵：没有开始，写原因")
	t.eq(Text.log_text({"effect": Text.DELAY_KEY, "act": "hit", "uid": 1}, func(_u: int) -> String: return "x"), "", "逐击对照不写")
	t.eq(Text.log_text({"effect": Text.DELAY_KEY, "act": "held_end"}, func(_u: int) -> String: return "x"), "", "暂存分离、散去不写")


static func _run() -> RunState:
	var run := RunState.new()
	run.run_id = "r-l110-a2"
	run.board = GridInventory.new(Vector2i(4, 4), 1, false)
	run.selected_faith = &"brute"
	Run.start(run)
	return run


static func run_state(t: TestCase) -> void:
	t.begin("P07-L1-10 · A2 本局与账号：接受后交来的一场记账与发现（只记一次）、结算记进账号、偏好开局拍下给「选用」、存读")
	var run := _run()
	run.brute_delay_run["trial_run"] = run.run_id     # 测试控制：当作已在选牌处接受（接受走 answer 的路线在界面测试里）
	t.check(Run.active(run), "接受了")
	var rules: Array[AbilityRule] = [P.rage_rule({"temper": 1})]
	t.check(Run.around_rage(rules, run), "接受后编进：怒气规则前后接压怒")
	t.eq([rules.size(), P07BruteDelayEffect.of(rules[0]) != null, P07BruteDelayEffect.of(rules[2]) != null], [3, true, true], "前一条、怒气、后一条")
	var short := Run.receive(run, _result("a1_short"), "b1")
	t.eq([short.get("found"), run.brute_delay_run["discovered"], (run.brute_delay_run["last"] as Dictionary).get("battle")], [false, false, "b1"], "短战：记账，不算发现")
	t.eq(Run.last_line(run), Run.tx("last") % [4, Run.tx("last_in")], "上一场一句：按时生效")
	var fast := Run.receive(run, _result("a1_fast"), "b2")
	t.eq([fast.get("found"), run.brute_delay_run["discovered"], run.brute_delay_run["found"]], [true, true, "b2"], "接上了一击：发现，记哪一场")
	t.eq(Run.receive(run, _result("a1_fast"), "b2"), {}, "同一场再交：认得，不重记")
	Run.receive(run, _result("a1_slow"), "b3")
	t.eq(run.brute_delay_run["found"], "b2", "只记第一次")
	var raw: Variant = JSON.parse_string(JSON.stringify(run.brute_delay_run))
	t.eq(Run.load_state(raw), run.brute_delay_run, "存读一致（含账与发现）")
	var meta := MetaState.new()
	t.check(not Run.set_prefer(meta, true), "账号没发现：开不了偏好")
	t.check(Run.commit(meta, run), "结算：记进账号")
	t.eq(meta.brute_share, {"discovered": true, "prefer": false}, "只记发现，不动偏好")
	t.check(not Run.commit(meta, run), "已记过不重记")
	t.check(Run.set_prefer(meta, true) and Run.prefer(meta), "发现后能开偏好")
	t.eq(MetaState.earth_share_of(JSON.parse_string(JSON.stringify(meta.brute_share))), meta.brute_share, "账号那一格存读一致")
	var next := RunState.new()
	next.run_id = "r-next"
	next.board = GridInventory.new(Vector2i(4, 4), 1, false)
	next.selected_faith = &"brute"
	Run.start(next, meta)
	t.check(Run.preferred(next) and not Run.active(next), "下一趟开局拍下偏好；没接受前不生效")
	var none := _run()
	t.check(not Run.preferred(none), "没给账号：不拍偏好")
