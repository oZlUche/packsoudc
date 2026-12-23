## P07-L1-12 让手实战 A2 核心（[P07SkillYieldRun]）：L2-06 演练的真实战斗（真实技巧规则、出手与耐力）交到本局，
## 本局记的账（双方实际扣费、让出方下一次就绪、连击、追加）和演练自己的账逐个相同；接手方实付并自主出手才记一次发现；
## 费用 2 和 5、耐力 5 时剩 0，7、1、3 都不让；时间差一步、第二次相遇、预备加稳手、残心照记；去重、结算、偏好、改信、存读。
extends RefCounted

const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")
const C := preload("res://core/run/faith/p07_skill_yield.gd")
const Run := preload("res://core/run/p07/p07_skill_yield_run.gd")


static func _result(out: Dictionary) -> BattleResult:
	var res := BattleResult.new()
	for e in out["log"]:
		res.log.append(e)
	return res


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


## 演练自己记的：让出那一刻之前（含）最后的连击层数、那一刻的追加出手次数
static func _at_yield(out: Dictionary, at: int) -> Array:
	var combo := -1
	for c in out["combo"]:
		if int((c as Array)[0]) <= at:
			combo = int((c as Array)[2])
	var extra := 0
	for row in out["turns"]:
		var r := row as Array
		if int(r[0]) == at and String(r[2]) == "fired" and String(r[3]) != String(RuleEngine.KIND_AUTO):
			extra += 1
	return [combo, extra]


static func run_account(t: TestCase) -> void:
	t.begin("P07-L1-12 · A2 账：演练的十三个样本交到本局，开 / 没开、让出那一刻、双方需求、接手实付与剩余、下一次就绪、连击与追加和演练逐个相同")
	var rows: Array = []
	var want: Array = []
	var found := []
	for scene in P.A1_SCENES + P.A2_SCENES:
		var y: Dictionary = P.play(scene)["yield"]
		var acc := Run.account_of(_result(y), int(y["yielder"]), int(y["receiver"]))
		var a: Dictionary = y["account"]
		var yl := C.line_of(y["lines"], C.A_YIELD)
		var at := int(a["yield_at"])
		var ce := _at_yield(y, at) if at >= 0 else [-1, 0]
		rows.append([scene, acc["opened"], acc["closed"], acc["yield_at"], acc["found"], acc["missed"], acc["paid"], acc["left"], acc["end_why"], acc["together"],
			acc["have"], acc["ny"], acc["nr"], acc["next"], acc["combo"], acc["extra"]])
		want.append([scene, a["opened"], a["closed"], a["yield_at"], a["found"], a["missed"], a["paid"], a["left"], a["end_why"], a["together"],
			int(yl.get("have", -1)), int(yl.get("ny", -1)), int(yl.get("nr", -1)), int(yl.get("next", -1)), ce[0], ce[1]])
		if bool(acc["found"]):
			found.append(scene)
	t.eq(rows, want, "十三个样本逐个相同")
	t.check(found.has("a1_five") and not found.has("a1_seven") and not found.has("a1_one") and not found.has("a1_three"), "发现的样本：%s" % [found])
	var five := Run.account_of(_result(P.play("a1_five")["yield"]), 0, 0)
	t.eq([five["paid"], five["left"], five["ny"], five["nr"], five["next"]], [_fp(5.0), 0, _fp(2.0), _fp(5.0), _fp(2.0)], "费用 2 和 5、耐力 5：接手实付 5、剩 0，让出方 2 秒再就绪")
	for row in [["a1_seven", C.R_BOTH], ["a1_one", C.R_SHORT_YIELDER], ["a1_three", C.R_SHORT_RECEIVER], ["a2_third", C.R_THIRD], ["a2_zero", C.R_ZERO]]:
		var acc := Run.account_of(_result(P.play(String(row[0]))["yield"]), 0, 0)
		t.eq([acc["yield_at"], acc["found"], acc["end_why"]], [-1, false, String(row[1])], "%s：不让，原因 %s" % [row[0], row[1]])
	var step := Run.account_of(_result(P.play("a2_step")["yield"]), 0, 0)
	t.eq([step["yield_at"], step["found"]], [-1, false], "时间差一步：不算同刻，不让")
	var second := P.play("a2_second")["yield"] as Dictionary
	var sacc := Run.account_of(_result(second), 0, 0)
	t.check(int(sacc["together"]) >= 2 and int(sacc["yield_at"]) >= 0, "第二次相遇：同时就绪 %d 次，只让一次（%s）" % [int(sacc["together"]), sacc["end_why"]])
	for scene in ["a2_steady", "a2_zanshin"]:
		var acc := Run.account_of(_result(P.play(scene)["yield"]), 0, 0)
		t.check(int(acc["combo"]) >= 0 or int(acc["yield_at"]) < 0, "%s：照记连击 %d、追加 %d（%s）" % [scene, int(acc["combo"]), int(acc["extra"]), acc["end_why"]])


static func _run() -> RunState:
	var run := RunState.new()
	run.run_id = "yield_live_test"
	run.board = GridInventory.new(Vector2i(4, 4), 1, false)
	run.selected_faith = &"skill"
	Run.start(run)
	run.skill_yield_run["trial_run"] = run.run_id
	return run


static func run_record(t: TestCase) -> void:
	t.begin("P07-L1-12 · A2 本局：锁定才记账、接手实付并出手才发现（只记第一次）、同一结果不重收、结算记进账号一次、偏好只是建议、改信与读档")
	var five: Dictionary = P.play("a1_five")["yield"]
	var seven: Dictionary = P.play("a1_seven")["yield"]
	var run := _run()
	t.check(Run.active(run), "接受了")
	t.eq(Run.receive(run, _result(five), "k0"), {}, "没锁定：不记账")
	t.eq([run.skill_yield_run["last"], run.skill_yield_run["discovered"]], [{}, false], "没锁定：没有账、没有发现")
	run.skill_yield_run["armed"] = {"yielder": int(five["yielder"]), "receiver": int(five["receiver"])}
	Run.receive(run, _result(seven), "k1")
	t.eq([run.skill_yield_run["last"].get("battle"), run.skill_yield_run["last"].get("end_why"), run.skill_yield_run["discovered"]], ["k1", String(C.R_BOTH), false], "耐力 7：记账、不发现")
	Run.receive(run, _result(five), "k2")
	t.eq([run.skill_yield_run["last"].get("found"), run.skill_yield_run["discovered"], run.skill_yield_run["found"]], [true, true, "k2"], "耐力 5：接手实付并出手 → 本局发现")
	var last: Dictionary = run.skill_yield_run["last"].duplicate(true)
	Run.receive(run, _result(seven), "k2")
	t.eq(run.skill_yield_run["last"], last, "同一结果再收：不重记")
	Run.receive(run, _result(five), "k3")
	t.eq(run.skill_yield_run["found"], "k2", "再发现一次：只记第一次")
	t.eq(Run.load_state(JSON.parse_string(JSON.stringify(run.skill_yield_run))), run.skill_yield_run, "存成 JSON 再读：账、锁定、发现一样")
	Run.disarm(run)
	t.eq(run.skill_yield_run["armed"], {}, "打完：锁定作废")
	var meta := MetaState.new()
	t.eq([Run.set_prefer(meta, true), meta.skill_share], [false, {}], "账号没发现：偏好改不了")
	t.eq([Run.commit(meta, run), meta.skill_share], [true, {"discovered": true, "prefer": false}], "结算：记进账号，偏好默认关")
	t.eq(Run.commit(meta, run), false, "再结算：不重记")
	t.eq([Run.set_prefer(meta, true), Run.prefer(meta)], [true, true], "偏好打开")
	var next := RunState.new()
	next.run_id = "yield_live_next"
	next.selected_faith = &"skill"
	Run.start(next, meta)
	t.eq([Run.preferred(next), Run.active(next)], [true, false], "下一趟：偏好拍下，只是在选牌处给出，不自动生效")
	var lost := _run()
	lost.skill_yield_run["armed"] = {"yielder": int(seven["yielder"]), "receiver": int(seven["receiver"])}
	Run.receive(lost, _result(seven), "k9")
	t.eq(Run.commit(MetaState.new(), lost), false, "没发现的一局：结算不记")
	run.selected_faith = &"sun"
	Run.on_faith(run)
	t.eq([Run.active(run), Run.armed(run), Run.arm(run)], [false, {}, {}], "改信离开技巧：没有锁定、锁不上")
