## P07-L1-11 接枝实战 A1 核心（[P07NatureGraftRunClue]、[P07NatureGraftRun]、[P07NatureGraftRunText]）：
## 自然之神真实规则（演练按牌编出来的）、真实治疗与回复、借用的出手：这一场第一次至少带来两层新生的治疗或回复写一条线索
## （来源、额定、实回、本笔新生、会让出几层），一场一条；满血、只得一层、旧存量都不凑；判哪一笔和二线 L2-05 的首笔逐个相同；
## 线索规则只看不改（同一场的伤害、治疗、层数、随机抽取逐条相同）；本局状态：去重、跳过 / 接受、改信、存读与坏档。
extends RefCounted

const P := preload("res://core/run/faith/p07_nature_graft_practice.gd")
const C := preload("res://core/run/faith/p07_nature_graft.gd")
const Clue := preload("res://core/run/p07/p07_nature_graft_run_clue.gd")
const Run := preload("res://core/run/p07/p07_nature_graft_run.gd")
const Text := preload("res://core/battle/faith/p07_nature_graft_run_text.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


## 本方：借用的短剑 + 治疗（药水 / 回复）+ 按牌编出来的自然规则；[param clue] = 放线索规则
static func _me(row: Dictionary, clue: bool) -> Dictionary:
	return P._guarded(P.UID_BASE, func() -> Dictionary:
		var b := GridInventory.new(Vector2i(4, 4), 1, false)
		var nums: Array = row.get("me", [20.0, 2.0])
		b.place(ItemInstance.create(P.borrowed(float(nums[0]), float(nums[1]), int(row.get("drain", 0)))), Vector2i(0, 0), 0)
		b.place(ItemInstance.create(P.healer(row.get("heals", []), String(row.get("source", P.SOURCE_POTION)))), Vector2i(3, 0), 0)
		var rules: Array[AbilityRule] = [P.nature_rule(row.get("cards", {}))]
		if clue:
			Clue.attach(rules)
		var base := CombatantBaseline.with_hp(float(row.get("hp", P.ME_HP)))
		return {"spec": BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules)}) as Dictionary


## 一场：{clues: [载荷], sig（去掉线索那条的逐条事件）, rolls, log, result}
static func _fight(scene: String, clue: bool, tune: Dictionary = {}) -> Dictionary:
	var row := P.tuned(scene, tune)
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
	return {"clues": clues, "sig": "\n".join(sig), "rolls": rolls, "log": res.log, "result": res}


static func _first_diff(a_sig: String, b_sig: String) -> Array:
	var a := a_sig.split("\n")
	var b := b_sig.split("\n")
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			return [i, a[i], b[i]]
	return [a.size() - b.size()]


static func run_clue(t: TestCase) -> void:
	t.begin("P07-L1-11 · A1 线索：0.5 秒挨 20，1 秒药水回 10 → 实回 10、新生 10 层、会让出 5 层；一场一条；只看不改")
	var plain := _fight("a1_ten", false)
	var seen := _fight("a1_ten", true)
	t.eq(seen["clues"].size(), 1, "一场一条")
	var p: Dictionary = seen["clues"][0] if not seen["clues"].is_empty() else {}
	t.eq([p.get("reason"), p.get("rated"), p.get("actual"), p.get("n"), p.get("keep"), p.get("move")],
		["heal", _fp(10.0), _fp(10.0), 10, 5, 5], "药水、额定 10、实回 10、10 层、自留 5、让出 5")
	t.eq(_first_diff(seen["sig"], plain["sig"]), [0], "同一场：伤害、治疗、新生、枯萎逐条相同（线索规则只看不改）")
	t.eq(seen["rolls"], plain["rolls"], "随机抽取逐个相同")


static func run_rated(t: TestCase) -> void:
	t.begin("P07-L1-11 · A1 额定与实回：只缺 3 时喝 10 → 额定 10、实回 3、新生 3 层、让出 1；只缺 1 → 不写；满血 → 不写")
	var short := _fight("a1_ten", true, {"blows": [[0.5, 3.0]]})
	var p: Dictionary = short["clues"][0] if short["clues"].size() == 1 else {}
	t.eq([p.get("rated"), p.get("actual"), p.get("n"), p.get("keep"), p.get("move")], [_fp(10.0), _fp(3.0), 3, 2, 1], "超出满血的 7 只算额定，不凑新生")
	t.eq(_fight("a1_one", true)["clues"].size(), 0, "只缺 1：只得一层，不写")
	t.eq(_fight("a1_full", true)["clues"].size(), 0, "满血喝药：没有实回，不写")
	var five := _fight("a1_five", true)
	var q: Dictionary = five["clues"][0] if five["clues"].size() == 1 else {}
	t.eq([q.get("n"), q.get("keep"), q.get("move")], [5, 3, 2], "5 层：自留 3、让出 2")
	var later := _fight("a1_later", true)
	var r: Dictionary = later["clues"][0] if later["clues"].size() == 1 else {}
	t.eq([later["clues"].size(), r.get("actual"), r.get("n")], [1, _fp(10.0), 10], "第一口只回 1 不占这一场，第二口回 10 才写")


## 判哪一笔、几层、让出几层：和二线 L2-05 接枝的首笔（graft 那条）逐个相同；没接枝的场也没有线索
static func run_same_as_l2(t: TestCase) -> void:
	t.begin("P07-L1-11 · A1 与 L2-05 同一个首笔：五个样本 × 药水 / 回复 × 无 / 护佑 / 收割，线索的来源、层数、让出与接枝那一笔逐个相同")
	var rows: Array = []
	var want: Array = []
	for scene in P.A1_SCENES:
		for source in P.SOURCES:
			for sit in P.SITUATIONS:
				var tune := P.tune_of(scene, source, sit)
				var seen := _fight(scene, true, tune)
				var g: Dictionary = (P.run(scene, P.MODE_GRAFT, P.SEED, tune)["account"] as Dictionary)["graft"]
				var p: Dictionary = seen["clues"][0] if not seen["clues"].is_empty() else {}
				rows.append([scene, source, sit, seen["clues"].size(), p.get("reason"), p.get("actual"), p.get("n"), p.get("move")])
				want.append([scene, source, sit, 0 if g.is_empty() else 1, g.get("reason"), g.get("heal"), g.get("n"), g.get("move")])
	t.eq(rows, want, "30 组逐个相同")
	var any_regen := rows.any(func(row: Array) -> bool: return row[1] == P.SOURCE_REGEN and int(row[3]) == 1)
	var any_none := rows.any(func(row: Array) -> bool: return int(row[3]) == 0)
	t.check(any_regen and any_none, "其中有回复写线索的，也有整场不写的")


static func run_text(t: TestCase) -> void:
	t.begin("P07-L1-11 · A1 战记与选牌复述：中英都写来源、额定、实回、层数与让出")
	var p := {"effect": Text.CLUE_KEY, "reason": "regen", "rated": _fp(10.0), "actual": _fp(3.0), "n": 3, "keep": 2, "move": 1}
	var old := UiText.lang
	UiText.lang = "zh"
	var zh := Text.log_text(p)
	var zh_box := Run.preview_line(p)
	UiText.lang = "en"
	var en := Text.log_text(p)
	var en_box := Run.preview_line(p)
	UiText.lang = old
	t.eq([zh, en], ["回复：额定 10，实回 3，本笔新生 3 层。接枝会让出 1 层。", "Regeneration: rated 10, restored 3, 3 Rebirth from it. Graft would give 1 away."], "战记一句")
	t.eq([zh_box, en_box], ["按那一笔算：自留 2 层新生，1 层作为枯萎交给对手。", "For that heal: you keep 2 Rebirth and the foe gets 1 as Wither."], "选牌按那一笔算")
	t.eq([Text.log_text({"effect": "x"}), Run.preview_line({}), Run.preview_line({"n": 1})], ["", "", ""], "别的战记、没有线索、只一层：都不写")



static func run_text_rebirth(t: TestCase) -> void:
	t.begin("QA-Nature-Graft · L1-11 英文：新生一律 Rebirth（不与回春的 Renewal 混用），层数不写 stacks，1 层也通顺")
	var rows: Array = []
	for d in [Text.TEXT, Run.TEXT]:
		for k in (d as Dictionary).keys():
			var e: Dictionary = d[k]
			var zh := String(e.get("zh", ""))
			var en := String(e.get("en", ""))
			if en.contains("Renewal") or en.contains("stack") or (zh.contains("新生") and not en.contains("Rebirth")):
				rows.append([k, en])
	t.eq(rows, [], "接枝英文：没有 Renewal / stacks，凡是写新生的都写 Rebirth")
	var old := UiText.lang
	UiText.lang = "en"
	var one := [
		Text.log_text({"effect": Text.GRAFT_KEY, "act": "graft", "n": 2, "keep": 1, "move": 1}),
		Text.log_text({"effect": Text.GRAFT_KEY, "act": "not_taken", "move": 1}),
		Text.log_text({"effect": Text.GRAFT_KEY, "act": "skip", "why": "no_target"}),
		Run.preview_line({"n": 2, "keep": 1, "move": 1}),
	]
	UiText.lang = old
	t.eq(one, ["Graft: of 2 Rebirth, you keep 1 and the foe gets 1 as Wither.", "The foe took none of the 1 Wither.",
		"Graft had no one to take it: the Rebirth stays.", "For that heal: you keep 1 Rebirth and the foe gets 1 as Wither."], "转出、没接住、没有对象、预览（1 层）")

static func _run(faith: StringName) -> RunState:
	var run := RunState.new()
	run.run_id = "graft_run_test"
	run.board = GridInventory.new(Vector2i(4, 4), 1, false)
	run.selected_faith = faith
	return run


static func _result(payloads: Array) -> BattleResult:
	var res := BattleResult.new()
	for p in payloads:
		var e := BattleEvent.new()
		e.name = BattleEvent.EFFECT_RESOLVED
		e.side = 0
		e.payload = p
		res.log.append(e)
	return res


static func run_state(t: TestCase) -> void:
	t.begin("P07-L1-11 · A1 本局状态：只认自然、按战斗键去重、接受后不再记线索、改信作废、存读与坏档")
	var run := _run(&"nature")
	t.eq([Run.clue_on(run), Run.receive(run, _result([]), "b1")], [false, {}], "没建状态：原路")
	Run.start(run)
	t.check(Run.clue_on(run) and not Run.active(run) and Run.clue_wanted(run), "奉自然、还没接受：要线索")
	var p := {"effect": Text.CLUE_KEY, "reason": "heal", "rated": _fp(10.0), "actual": _fp(8.0), "n": 8, "keep": 4, "move": 4, "guard": true}
	var got := Run.receive(run, _result([p]), "b1")
	t.eq([got.get("n"), got.get("battle"), int(run.nature_graft_run["clues"])], [8, "b1", 1], "记下这场的线索")
	t.eq(Run.receive(run, _result([p]), "b1"), {}, "同一战斗键再收：不重记")
	t.eq(Run.receive(run, _result([]), "b2"), {}, "没有线索的一场：不改")
	t.eq(int(run.nature_graft_run["clues"]), 1, "次数不变")
	var back := Run.load_state(JSON.parse_string(JSON.stringify(run.nature_graft_run)))
	t.eq(back, run.nature_graft_run, "存成 JSON 再读：一样")
	t.eq([Run.load_state(null), Run.load_state({"v": 2, "run_key": "x"}), Run.load_state({"v": 1, "run_key": 3})], [{}, {}, {}], "坏档当没有")
	run.nature_graft_run["trial_run"] = run.run_id
	t.check(Run.active(run) and not Run.clue_wanted(run), "接受后：不再要线索")
	t.eq(Run.receive(run, _result([p]), "b3"), {}, "接受后的一场不记线索")
	run.selected_faith = &"sun"
	Run.on_faith(run)
	t.eq([Run.active(run), Run.clue_on(run), run.nature_graft_run["trial_run"]], [false, false, ""], "改信离开自然：试用作废")
	var rules: Array[AbilityRule] = [P.nature_rule({})]
	t.eq([Run.around_nature(rules, run), rules.size()], [false, 1], "不奉自然：不放线索规则")
	run.selected_faith = &"nature"
	Run.on_faith(run)
	t.eq([Run.around_nature(rules, run), rules.size(), Clue.of(rules[1]) != null], [true, 2, true], "回到自然、没接受：自然规则正后面放一条")
	var none: Array[AbilityRule] = []
	t.eq(Clue.attach(none), false, "没有自然规则：不放")
