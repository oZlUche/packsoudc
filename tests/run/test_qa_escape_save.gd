## QA-Action-Ledger#escape-13dd（L1-16 脱身保存与同号请求）：逃跑 / 溜走成功后写档没成功 —— 不回地图、不算逃掉，
## 待战、停留点、次数账、技能次数和这次请求放回原样；挡写撤去后原样再交，按原条件真正执行一次（随机按这次接敌固定，不换结果）。
## 同一个请求号换了动作、遭遇号或页版本：不借第一次的结果；原样重发照常回放。
extends RefCounted

const T := preload("res://tests/run/test_p07_encounter_actions.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")


static func _block(t: TestCase, f: GameFlow) -> String:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局内档的写入")
	return tmp


static func _unblock(t: TestCase, tmp: String) -> void:
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去挡写")


## 盘上那一局：读回来还等着这一场、没站在原点
static func _disk_waits(f: GameFlow) -> bool:
	var back := RunSave.read(f.run.items, f.run.enemies, f.run.sets, f.save_path)
	return back != null and not back.events.pending_battle.is_empty() and int(back.encounter_actions.get("stay", -1)) < 0


static func _state(f: GameFlow) -> Array:
	var run := f.run
	return [run.encounter_actions.duplicate(true), run.events.pending_battle.duplicate(true), run.skills.uses_left.duplicate(true),
		run.skills.spent.duplicate(true), f.screen]


static func run_free_save_fail(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-16 免费必逃：写档失败 = 没逃掉，原样放回；撤去挡写后原样再交才真正逃掉")
	var c := T._content()
	var f := T._begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var node := T._point(f.run)
	T._arrive(f, node)
	t.check(f.save(), "到点先存一次（盘上是待战）")
	var v := f.escape_view()
	var before := _state(f)
	var tmp := _block(t, f)
	var res := f.escape_battle(v)
	t.eq([bool(res["ok"]), String(res["why"]), String(res["outcome"]), bool(res["replay"])],
		[false, P07EncounterActions.X_SAVE, "", false], "写档失败：不报成功")
	t.eq(_state(f), before, "待战、次数账、停留点、技能次数、页面都放回原样")
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "仍在战前屏")
	t.check(_disk_waits(f), "盘上仍是待战")
	var again := f.escape_battle(v)
	t.eq([bool(again["ok"]), String(again["why"])], [false, P07EncounterActions.X_SAVE], "仍挡着再交：照样没逃掉，不回放成功")
	t.eq(_state(f), before, "照样原样")
	_unblock(t, tmp)
	var ok := f.escape_battle(v)
	t.eq([bool(ok["ok"]), String(ok["outcome"]), bool(ok["replay"])], [true, L.O_STAY, false], "撤去后原样再交：真正逃掉（不是回放）")
	t.eq([f.screen, P07EncounterActions.stay_node(f.run)], [GameFlow.Screen.MAP, node], "回地图、站在原点")
	t.check(not _disk_waits(f), "盘上也逃掉了")
	var rep := f.escape_battle(v)
	t.eq([bool(rep["ok"]), bool(rep["replay"]), String(rep["outcome"])], [true, true, L.O_STAY], "之后再交：回放第一次")


static func run_slip_save_fail(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-16 付费溜走：写档失败不扣那 1 次；撤去后再交才扣，且只扣一次")
	var c := T._content()
	var f := T._begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var A := P07EncounterActions.AMBUSH
	T._arrive(f, T._point(f.run))
	T._hand(f.run, L.IN_HIT, "s:1")
	P07EncounterActions.took(f.run)
	P07EncounterActions.tidied(f.run)
	var v := f.escape_view()
	t.eq([String(v["act"]), int(v["cost"])], [L.A_SLIP, 1], "偷过：溜走耗 1")
	t.check(f.save(), "先存一次")
	var uses := f.run.skills.uses_of(A)
	var spent := f.run.skills.spent_of(A)
	var before := _state(f)
	var tmp := _block(t, f)
	var res := f.escape_battle(v)
	t.eq([bool(res["ok"]), String(res["why"])], [false, P07EncounterActions.X_SAVE], "写档失败：不报成功")
	t.eq([f.run.skills.uses_of(A), f.run.skills.spent_of(A), int(_ledger_left(f))], [uses, spent, int(before[0]["ledger"]["left"])],
		"次数、实付、账上剩余都没动")
	t.eq(_state(f), before, "整份放回")
	t.check(_disk_waits(f), "盘上仍待战")
	_unblock(t, tmp)
	var ok := f.escape_battle(v)
	t.eq([bool(ok["ok"]), String(ok["outcome"]), f.run.skills.uses_of(A), f.run.skills.spent_of(A)], [true, L.O_STAY, uses - 1, spent + 1],
		"撤去后再交：溜走，扣 1 次")
	var rep := f.escape_battle(v)
	t.eq([bool(rep["replay"]), f.run.skills.uses_of(A)], [true, uses - 1], "再交回放：不再扣")


static func _ledger_left(f: GameFlow) -> int:
	return int(P07EncounterActions.ledger(f.run)["left"])


static func run_flee_same_roll(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-16 其他角色按概率：写档失败后原条件再交，掷数不变")
	var c := T._content()
	var f := T._begin(c, &"brutus")
	if f == null:
		t.check(false, "开得了局")
		return
	T._flee(f.run, 1.4)
	T._arrive(f, T._point(f.run))
	t.check(f.save(), "先存一次")
	var v := f.escape_view()
	var tmp := _block(t, f)
	var res := f.escape_battle(v)
	var r1 := int(res["roll"])
	t.check(r1 >= 0 and r1 < 95, "这一掷（%d）在 95%% 内" % r1)
	t.eq([bool(res["ok"]), String(res["why"])], [false, P07EncounterActions.X_SAVE], "写档失败：没逃掉")
	t.check(not f.run.events.pending_battle.is_empty(), "待战还在")
	_unblock(t, tmp)
	var ok := f.escape_battle(v)
	t.eq([bool(ok["ok"]), String(ok["outcome"]), int(ok["roll"]), bool(ok["replay"])], [true, L.O_STAY, r1, false], "再交：同一掷，逃掉")


static func run_same_req_changed(t: TestCase) -> void:
	t.begin("QA-Action-Ledger · L1-16 同号请求：换动作、遭遇号或页版本不借第一次的成功；原样重发回放")
	var c := T._content()
	var f := T._begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	T._arrive(f, T._point(f.run))
	var v := f.escape_view()
	t.eq(String(f.escape_battle(v)["outcome"]), L.O_STAY, "第一次：逃掉")
	var before := f.run.encounter_actions.duplicate(true)
	var cases := {"act": L.A_SLIP, "enc": int(v["enc"]) + 1, "ver": int(v["ver"]) + 1}
	for k in cases.keys():
		var w := v.duplicate()
		w[k] = cases[k]
		var r := f.escape_battle(w)
		t.eq([bool(r["ok"]), String(r["why"]), bool(r["replay"])], [false, L.X_STALE, false], "同号换了 %s：过期，不回放成功" % k)
	var w2 := v.duplicate()
	w2["act"] = L.A_FLEE
	t.eq(String(f.escape_battle(w2)["why"]), L.X_STALE, "同号换成按概率逃：也过期")
	t.eq(f.run.encounter_actions, before, "这些都没改账")
	var same := f.escape_battle(v.duplicate())
	t.eq([bool(same["ok"]), bool(same["replay"]), String(same["outcome"])], [true, true, L.O_STAY], "原样重发（同一份内容）：回放")
