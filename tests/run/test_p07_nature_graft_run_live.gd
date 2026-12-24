## P07-L1-11 接枝实战 A2 核心（[P07NatureGraftRun] 接上 L2-05 的 [P07NatureGraftEffect]）：
## 接受后编进玩家的是接枝两条、不是线索规则；一场的账（转出、自留、对手接住几层）照 L2-05 的战记；
## 只有对手实际接住正层数才记发现（没接住、没有对象、只一层都不算），只记第一次；结算记进账号、偏好只能在发现后开；
## 战记写转出、没接住、没有对象，其余不写。
extends RefCounted

const P := preload("res://core/run/faith/p07_nature_graft_practice.gd")
const C := preload("res://core/run/faith/p07_nature_graft.gd")
const Clue := preload("res://core/run/p07/p07_nature_graft_run_clue.gd")
const Run := preload("res://core/run/p07/p07_nature_graft_run.gd")
const Text := preload("res://core/battle/faith/p07_nature_graft_run_text.gd")


static func _result(scene: String, mode: String) -> BattleResult:
	var r := P.run(scene, mode)
	var res := BattleResult.new()
	for e in r["log"]:
		res.log.append(e)
	return res


static func _run() -> RunState:
	var run := RunState.new()
	run.run_id = "graft_live_test"
	run.board = GridInventory.new(Vector2i(4, 4), 1, false)
	run.selected_faith = &"nature"
	Run.start(run)
	run.nature_graft_run["trial_run"] = run.run_id
	return run


static func run_compile(t: TestCase) -> void:
	t.begin("P07-L1-11 · A2 编译：接受后自然规则前后接 L2-05 两条、没有线索规则；接枝本身的战记键与 L2-05 相同")
	var run := _run()
	var rules: Array[AbilityRule] = [P.nature_rule({})]
	t.check(Run.around_nature(rules, run), "放了")
	var kinds: Array = []
	for r in rules:
		kinds.append("graft" if P07NatureGraftEffect.of(r) != null else ("clue" if Clue.of(r) != null else ("nature" if C.nature_effect(r) != null else "?")))
	t.eq(kinds, ["graft", "nature", "graft"], "接枝 · 自然 · 接枝")
	t.eq(Text.GRAFT_KEY, C.KEY, "战斗层认的键 = L2-05 的键")


static func run_account(t: TestCase) -> void:
	t.begin("P07-L1-11 · A2 一场的账：转出、自留、接住几层；没接住 / 没对象 / 只一层不记发现；没接枝规则 = 空")
	var twice := Run.account(_result("a2_twice", P.MODE_GRAFT))
	var want := P.run("a2_twice", P.MODE_GRAFT)
	var g: Dictionary = (want["account"] as Dictionary)["graft"]
	t.eq([twice.get("n"), twice.get("keep"), twice.get("move"), twice.get("landed"), twice.get("found")],
		[10, 5, 5, int(g.get("landed", -1)), true], "挨 20 回 10：10 层，自留 5、转 5、对手接住 %d 层 → 发现" % int(g.get("landed", -1)))
	t.check(int(twice["landed"]) > 0, "对手确实接住了正层数")
	var im := Run.account(_result("a2_immune", P.MODE_GRAFT))
	t.eq([im.get("move"), im.get("landed"), im.get("found"), im.get("why")], [0, 0, false, C.E_IMMUNE], "对手免疫枯萎：不转、不记发现")
	var none := Run.account(_result("a2_no_target", P.MODE_GRAFT))
	t.eq([none.get("move"), none.get("found")], [0, false], "没有对象：不转、不记")
	var one := Run.account(_result("a1_one", P.MODE_GRAFT))
	t.eq([one.get("move"), one.get("found"), one.get("why")], [0, false, C.E_ONE], "只得一层：不转、不记")
	t.eq(Run.account(_result("a2_twice", P.MODE_BASE)), {}, "没接枝规则的一场：空")


static func run_receive(t: TestCase) -> void:
	t.begin("P07-L1-11 · A2 本局与账号：接住才记发现、只记第一次、去重；结算记账号；偏好发现后才能开、下一趟开局拍下")
	var run := _run()
	var miss := Run.receive(run, _result("a2_immune", P.MODE_GRAFT), "b1")
	t.eq([miss.get("found"), run.nature_graft_run["discovered"], run.nature_graft_run["last"].get("battle")], [false, false, "b1"], "没接住：记了账、不记发现")
	var meta := MetaState.new()
	t.eq([Run.commit(meta, run), meta.nature_share], [false, {}], "没发现：结算不记账号")
	t.check(not Run.set_prefer(meta, true), "没发现：偏好开不了")
	Run.receive(run, _result("a2_twice", P.MODE_GRAFT), "b2")
	t.eq([run.nature_graft_run["discovered"], run.nature_graft_run["found"]], [true, "b2"], "接住了：发现，记在这一场")
	Run.receive(run, _result("a2_twice", P.MODE_GRAFT), "b3")
	t.eq(run.nature_graft_run["found"], "b2", "再接住：仍记第一次")
	t.eq(Run.receive(run, _result("a2_twice", P.MODE_GRAFT), "b3"), {}, "同一战斗键：不重记")
	t.eq(Run.load_state(JSON.parse_string(JSON.stringify(run.nature_graft_run))), run.nature_graft_run, "存成 JSON 再读：一样")
	t.eq([Run.commit(meta, run), meta.nature_share], [true, {"discovered": true, "prefer": false}], "结算记账号（偏好默认关）")
	t.eq(Run.commit(meta, run), false, "账号已有：不重记")
	t.check(Run.set_prefer(meta, true) and Run.prefer(meta), "发现后能开偏好")
	var next := RunState.new()
	next.run_id = "graft_next"
	next.board = GridInventory.new(Vector2i(4, 4), 1, false)
	next.selected_faith = &"nature"
	Run.start(next, meta)
	t.check(Run.preferred(next) and not Run.active(next), "下一趟开局拍下偏好，还要在选牌处选用")
	var back := MetaState.from_dict(meta.to_dict(), ItemDatabase.new())
	t.eq(back.nature_share, {"discovered": true, "prefer": true}, "账号存读")


static func run_text(t: TestCase) -> void:
	t.begin("P07-L1-11 · A2 战记：转出、没接住、没有对象、对手不受枯萎写一句；开场、收尾、只一层不写；真实一场里写出转出那句")
	var old := UiText.lang
	UiText.lang = "zh"
	var said := [Text.log_text({"effect": C.KEY, "act": "graft", "n": 10, "keep": 5, "move": 5}),
		Text.log_text({"effect": C.KEY, "act": "not_taken", "move": 5}), Text.log_text({"effect": C.KEY, "act": "skip", "why": "no_target"}),
		Text.log_text({"effect": C.KEY, "act": "skip", "why": "immune"})]
	var quiet := [Text.log_text({"effect": C.KEY, "act": "open"}), Text.log_text({"effect": C.KEY, "act": "end", "why": "found"}),
		Text.log_text({"effect": C.KEY, "act": "skip", "why": "one_stack"}), Text.log_text({"effect": C.KEY, "act": "found", "move": 5, "landed": 5})]
	var lines: Array = []
	for l in BattleNarrator.lines(_result("a2_twice", P.MODE_GRAFT), ["a", "b"], [{}, {}]):
		lines.append(BattleNarrator.plain(l))
	UiText.lang = old
	t.eq(said, ["接枝：本笔新生 10 层，自留 5 层，5 层转给对手化作枯萎。", "对手没有接住转去的 5 层枯萎。", "接枝没有对象：新生照常留下。", "对手不受枯萎，接枝没有转出。"], "四句")
	t.eq(quiet, ["", "", "", ""], "其余不写")
	t.check(lines.any(func(x: String) -> bool: return x.ends_with(said[0])), "真实一场的战记里写出转出那句")
