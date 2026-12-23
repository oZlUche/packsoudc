## P07-L1-12 让手实战 A1 核心（[P07SkillYieldRun]）：线索只读战记（有效叠过连击、两把不同武器各自正常自主出手），
## 和 L2-06 演练自己数出来的出手与连击逐个相同；只有一件出手、额外攻击、没叠连击都不给；本局状态：跳过 / 接受、改信作废计划、存读与坏档。
extends RefCounted

const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")
const Run := preload("res://core/run/p07/p07_skill_yield_run.gd")


static func _result(out: Dictionary) -> BattleResult:
	var res := BattleResult.new()
	for e in out["log"]:
		res.log.append(e)
	return res


## 演练自己记的账：{uid: 自主出手次数}、{uid: 首次}、最高连击
static func _want(out: Dictionary) -> Dictionary:
	var fires := {}
	var first := {}
	for row in out["turns"]:
		var r := row as Array
		if String(r[2]) == "fired" and String(r[3]) == String(RuleEngine.KIND_AUTO):
			fires[int(r[1])] = int(fires.get(int(r[1]), 0)) + 1
			if not first.has(int(r[1])):
				first[int(r[1])] = int(r[0])
	var combo := 0
	for c in out["combo"]:
		combo = maxi(combo, int((c as Array)[2]))
	return {"fires": fires, "first": first, "combo": combo}


static func run_clue(t: TestCase) -> void:
	t.begin("P07-L1-12 · A1 线索：演练样本的真实技巧规则与出手，线索记的两件、次数、首次出手与最高连击和演练自己的账逐个相同")
	var rows: Array = []
	var want: Array = []
	var gave := 0
	for scene in ["a1_five", "a1_seven", "a1_one", "a1_three", "a2_second", "a2_third"]:
		var out := P.run(scene, P.MODE_BASE)
		var uids: Array = (out["uids"] as Dictionary).values()
		var c := Run.clue_of(_result(out), func(uid: int) -> bool: return uids.has(uid))
		var w := _want(out)
		var fires: Dictionary = w["fires"]
		var expect := {}
		if int(w["combo"]) > 0 and fires.size() >= 2:
			var ids := fires.keys()
			ids.sort_custom(func(x: int, y: int) -> bool: return int(fires[x]) > int(fires[y]) or (int(fires[x]) == int(fires[y]) and int(w["first"][x]) < int(w["first"][y])))
			var two := [int(ids[0]), int(ids[1])]
			two.sort_custom(func(x: int, y: int) -> bool: return int(w["first"][x]) < int(w["first"][y]))
			expect = {"a": [two[0], fires[two[0]], w["first"][two[0]]], "b": [two[1], fires[two[1]], w["first"][two[1]]], "combo": w["combo"]}
			gave += 1
		var got := {}
		if not c.is_empty():
			got = {"a": [c["a"]["uid"], c["a"]["fires"], c["a"]["first"]], "b": [c["b"]["uid"], c["b"]["fires"], c["b"]["first"]], "combo": c["combo"]}
		rows.append([scene, got])
		want.append([scene, expect])
	t.eq(rows, want, "六个样本逐个相同")
	t.check(gave >= 1 and gave < 6, "其中有给线索的，也有不给的（%d / 6）" % gave)


static func run_refuse(t: TestCase) -> void:
	t.begin("P07-L1-12 · A1 线索不给：只有一件出手、出手不是武器、额外攻击、没叠连击")
	var out := P.run("a2_second", P.MODE_BASE)
	var res := _result(out)
	var uids := out["uids"] as Dictionary
	var knife := int(uids["knife"])
	t.eq(Run.clue_of(res, func(uid: int) -> bool: return uid == knife), {}, "只认一件是武器：不给")
	t.eq(Run.clue_of(res, func(_uid: int) -> bool: return false), {}, "都不是武器：不给")
	var no_combo := BattleResult.new()
	var extra := BattleResult.new()
	for raw in res.log:
		var e := raw as BattleEvent
		if not (e.name == BattleEvent.STATUS_STACKED and e.get_name(&"buff") == SkillMomentum.BUFF_ID):
			no_combo.log.append(e)
		if e.name == BattleEvent.ITEM_FIRED and e.get_int(&"uid") == int(uids["sword"]):
			var x := BattleEvent.new()
			x.name = e.name
			x.side = e.side
			x.time = e.time
			x.payload = e.payload.duplicate()
			x.payload["kind"] = String(RuleEngine.KIND_EXTRA)
			extra.log.append(x)
		else:
			extra.log.append(e)
	var all_weapons := func(uid: int) -> bool: return uids.values().has(uid)
	t.eq(Run.clue_of(no_combo, all_weapons), {}, "没叠连击：不给")
	t.eq(Run.clue_of(extra, all_weapons), {}, "另一件只是额外攻击：不给")
	t.check(not Run.clue_of(res, all_weapons).is_empty(), "原样一场：给")


static func _run() -> RunState:
	var run := RunState.new()
	run.run_id = "yield_run_test"
	run.board = GridInventory.new(Vector2i(4, 4), 1, false)
	run.selected_faith = &"skill"
	Run.start(run)
	return run


static func run_state(t: TestCase) -> void:
	t.begin("P07-L1-12 · A1 本局状态：跳过 / 接受、过期窗口、改信作废试用与计划、存读与坏档")
	var run := _run()
	t.eq(run.skill_yield_run.keys(), ["v", "run_key", "faith", "prefer", "clue", "clues", "offer_window", "skipped_window", "trial_run", "seen", "plan", "armed", "last", "discovered", "found"], "出发建状态")
	t.check(Run.clue_on(run) and not Run.active(run), "奉技巧、还没接受")
	run.skill_yield_run["offer_window"] = "w1"
	t.eq(Run.answer(run, "w0", true), Run.REASON_STALE, "过期窗口：不认")
	t.eq([Run.answer(run, "w1", false), run.skill_yield_run["skipped_window"], Run.active(run)], [Run.REASON_SKIPPED, "w1", false], "跳过：记下时机、不生效")
	run.skill_yield_run["offer_window"] = "w2"
	t.eq([Run.answer(run, "w2", true), Run.active(run)], [Run.REASON_ACCEPTED, true], "接受：本趟有效")
	run.skill_yield_run["clue"] = {"a": {"uid": 3, "def": "knife", "fires": 4, "first": 6000}, "b": {"uid": 5, "def": "shortsword", "fires": 2, "first": 10000}, "combo": 6, "battle": "b1"}
	run.skill_yield_run["plan"] = {"yielder": {"uid": 3, "def": "knife", "at": [0, 0], "rot": 0}, "receiver": {"uid": 5, "def": "shortsword", "at": [1, 0], "rot": 0}}
	t.eq(Run.load_state(JSON.parse_string(JSON.stringify(run.skill_yield_run))), run.skill_yield_run, "存成 JSON 再读：一样")
	t.eq([Run.load_state(null), Run.load_state({"v": 2, "run_key": "x"}), Run.load_state({"v": 1, "run_key": 3})], [{}, {}, {}], "坏档当没有")
	t.eq(Run.plan_now(run), {}, "背包里没有那两件：计划不算数")
	run.selected_faith = &"sun"
	Run.on_faith(run)
	t.eq([Run.active(run), run.skill_yield_run["trial_run"], run.skill_yield_run["plan"]], [false, "", {}], "改信离开技巧：试用与计划作废")
	t.eq(Run.set_plan(run, 3, 5), Run.REASON_NOT_SKILL, "没接受：定不了")
