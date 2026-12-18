## MOD-181：旧委托暂缓与放弃的独立提交（影响清单只在副本上算，凭据绑档 / 委托 / 当前阶段，落盘失败回退）
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const C336 := preload("res://tests/meta/test_commissions_336.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const PREFIX := "mod181_"
const TPL := &"t181_regular"
const TPL2 := &"t181_regular_b"


static func _flow(tag: String) -> GameFlow:
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.sync_commissions()
	f.meta.commissions.rep["legion"] = 200
	f.meta.commissions.rep["society"] = 200
	f.save_meta()
	return f


## 测试用的常规（模板）单：内容里没有模板单（常规都走告示栏纸条），临时登记，用完撤掉
static func _with_regular() -> void:
	Commissions.defs()
	for id in [TPL, TPL2]:
		if Commissions.def(id) == null:
			Commissions._defs.append(C336._def(id, &"legion", CommissionDef.TEMPLATE))


static func _drop_regular() -> void:
	for d in Commissions._defs.duplicate():
		if d.id == TPL or d.id == TPL2:
			Commissions._defs.erase(d)


static func _note(f: GameFlow, nid: String, pin: int) -> void:
	var book := f.meta.commissions
	while book.pins.size() < 6:
		book.pins.append("")
	book.pins[pin] = nid
	book.note_seq = maxi(book.note_seq, int(nid.trim_prefix(NoticeBoard.PREFIX)))
	book.notes[nid] = {"faction": "legion", "goal": "hand_in", "params": {"material": "metal"}, "count": 2, "band": 0, "left": 3,
		"rep": 3, "pay": 10}


static func run_regular_pause_abandon(t: TestCase) -> void:
	_with_regular()
	var f := _flow("reg")
	t.eq(f.take_commission(TPL), "", "实跑接下普通单")
	var book := f.meta.commissions
	book.entries[String(TPL)]["stage"] = 0
	book.entries[String(TPL)]["progress"] = 1
	book.entries[String(TPL)]["times"] = 0
	f.save_meta()
	var before := Mod181Exit.meta_file(f)
	var dict_before := JSON.stringify(book.to_dict())
	var lk := Mod181Exit.look(f, TPL, Mod181Exit.PAUSE)
	t.check(bool(lk["ok"]), "暂缓可行")
	t.eq(JSON.stringify(book.to_dict()), dict_before, "看清单不动真簿")
	t.eq(Mod181Exit.meta_file(f), before, "看清单不写盘")
	t.check(Commissions.active == book, "副本用完 Commissions.active 还原")
	t.eq(String((lk["after"]["entry"] as Dictionary)["state"]), CommissionBook.PAUSED, "清单：改后暂缓")
	t.eq(int((lk["after"]["entry"] as Dictionary)["progress"]), 1, "清单：进度保留")
	var r := Mod181Exit.confirm(f, lk["ticket"])
	t.check(bool(r["ok"]) and int(r["calls"]) == 1 and bool(r["wrote"]), "暂缓提交：原入口一次、落盘")
	t.eq(book.state_of(TPL), CommissionBook.PAUSED, "已暂缓")
	t.eq(int(book.entry(TPL)["progress"]), 1, "进度留着")
	t.eq(Mod181Exit.meta_file(f), MetaSave.to_text(f.meta), "盘上与内存一致")
	# 已暂缓：再暂缓拒绝、无写入
	var file1 := Mod181Exit.meta_file(f)
	var lk2 := Mod181Exit.look(f, TPL, Mod181Exit.PAUSE)
	t.eq(String(lk2["why"]), Mod181Exit.WHY_ALREADY, "已暂缓不再暂缓")
	var r2 := Mod181Exit.confirm(f, lk2["ticket"])
	t.check(not bool(r2["ok"]) and int(r2["calls"]) == 0, "拒绝不调原入口")
	t.eq(Mod181Exit.meta_file(f), file1, "拒绝无写入")
	# 已暂缓的放弃：进度清掉，没完成过 = 整条删
	var lk3 := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	t.check(bool(lk3["ok"]) and (lk3["after"]["entry"] as Dictionary).is_empty(), "清单：放弃后条目删去")
	var r3 := Mod181Exit.confirm(f, lk3["ticket"])
	t.check(bool(r3["ok"]) and book.state_of(TPL) == "", "放弃已暂缓的单")
	Support.cleanup(PREFIX + "reg")
	_drop_regular()


static func run_repeat_done_keeps_times(t: TestCase) -> void:
	_with_regular()
	var f := _flow("times")
	var book := f.meta.commissions
	book.entries[String(TPL)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 2, "pick": "", "seq": 0}
	t.eq(f.take_commission(TPL), "", "完成过两次的普通单再接")
	book.entries[String(TPL)]["progress"] = 1
	var lk := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	var times_row: Array = (lk["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["what"] == "times")
	t.eq(int(times_row[0]["to"]), 2, "清单：完成次数保留")
	var r := Mod181Exit.confirm(f, lk["ticket"])
	t.check(bool(r["ok"]), "放弃")
	t.eq(book.state_of(TPL), CommissionBook.DONE, "回到办过的状态")
	t.eq(int(book.entry(TPL)["times"]), 2, "普通单次数保留")
	t.eq(int(book.entry(TPL)["progress"]), 0, "进度清掉")
	Support.cleanup(PREFIX + "times")
	_drop_regular()


static func run_story_ready_refused(t: TestCase) -> void:
	var f := _flow("story")
	var book := f.meta.commissions
	var sid: StringName = book.taken()[0]
	t.check(Commissions.is_story(Commissions.def(sid)), "手上有剧情单")
	var file0 := Mod181Exit.meta_file(f)
	var d0 := JSON.stringify(book.to_dict())
	for op in Mod181Exit.OPS:
		var lk := Mod181Exit.look(f, sid, op)
		t.eq(String(lk["why"]), Mod181Exit.WHY_STORY, "剧情单不%s" % op)
		var r := Mod181Exit.confirm(f, lk["ticket"])
		t.check(not bool(r["ok"]) and int(r["calls"]) == 0, "剧情 %s 不调原入口" % op)
	book.entries[String(sid)]["state"] = CommissionBook.READY
	f.save_meta()
	file0 = Mod181Exit.meta_file(f)
	d0 = JSON.stringify(book.to_dict())
	for op in Mod181Exit.OPS:
		var lk := Mod181Exit.look(f, sid, op)
		t.check(not bool(lk["ok"]), "办成待领的不%s" % op)
		Mod181Exit.confirm(f, lk["ticket"])
	t.eq(JSON.stringify(book.to_dict()), d0, "拒绝的操作簿不变")
	t.eq(Mod181Exit.meta_file(f), file0, "拒绝的操作盘不变")
	var unk := Mod181Exit.look(f, &"no_such_181", Mod181Exit.ABANDON)
	t.eq(String(unk["why"]), Mod181Exit.WHY_UNKNOWN, "没有这份委托")
	t.eq(String(Mod181Exit.look(f, sid, "drop")["why"]), Mod181Exit.WHY_BAD_OP, "坏操作")
	Support.cleanup(PREFIX + "story")


static func run_note_abandon_not_back(t: TestCase) -> void:
	var f := _flow("note")
	_note(f, "note_1", 0)
	_note(f, "note_2", 1)
	f.save_meta()
	t.eq(f.take_commission(&"note_1"), "", "实跑接下纸条")
	var book := f.meta.commissions
	t.eq(String(book.pins[0]), "", "接下后钉位空出")
	var pl := Mod181Exit.look(f, &"note_1", Mod181Exit.PAUSE)
	t.eq(String(pl["why"]), Mod181Exit.WHY_NOTE_PAUSE, "纸条不暂缓")
	var lk := Mod181Exit.look(f, &"note_1", Mod181Exit.ABANDON)
	t.check(bool(lk["ok"]), "纸条可放弃")
	t.check(not bool(lk["after"]["note"]) and (lk["after"]["pins"] as Array)[0] == "", "清单：纸条撤掉、钉位不补")
	var posted0 := NoticeBoard.posted(book)
	var r := Mod181Exit.confirm(f, lk["ticket"])
	t.check(bool(r["ok"]), "放弃纸条")
	t.check(not book.notes.has("note_1") and not book.pins.has("note_1") and book.state_of(&"note_1") == "", "放弃的不回栏上")
	t.eq(NoticeBoard.posted(book), posted0, "栏上其余纸条不动、不补贴")
	Support.cleanup(PREFIX + "note")


static func run_switch_off_keeps_old(t: TestCase) -> void:
	_with_regular()
	for mode in ["off", "invalid"]:
		var f := _flow("off_" + mode)
		t.eq(f.take_commission(TPL), "", "开着时接下")
		t.eq(f.take_commission(TPL2), "", "再接一份")
		var raw: Variant = "nope"
		if mode == "off":
			raw = false
		f.module_switches = {K.COMMISSIONS: raw}
		var book := f.meta.commissions
		var taken0 := book.taken().size()
		var lk := Mod181Exit.look(f, TPL, Mod181Exit.PAUSE)
		t.eq(String(lk["switch"]["state"]), mode, "键状态 %s" % mode)
		t.check(bool(lk["ok"]), "%s：旧单仍可暂缓" % mode)
		t.check(bool(Mod181Exit.confirm(f, lk["ticket"])["ok"]), "%s：暂缓提交" % mode)
		t.eq(book.taken().size(), taken0 - 1, "%s：空出位不自动接、不补位" % mode)
		var ab := Mod181Exit.look(f, TPL2, Mod181Exit.ABANDON)
		t.check(bool(Mod181Exit.confirm(f, ab["ticket"])["ok"]), "%s：旧单仍可放弃" % mode)
		t.eq(book.state_of(TPL2), "", "%s：已放弃" % mode)
		if mode == "off":
			t.eq(f.take_commission(TPL2), UiText.t("camp.off"), "关时不开新接")
		Support.cleanup(PREFIX + "off_" + mode)
	_drop_regular()


static func run_stale(t: TestCase) -> void:
	_with_regular()
	var f := _flow("stale")
	t.eq(f.take_commission(TPL), "", "接下")
	var book := f.meta.commissions
	var lk := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	book.entries[String(TPL)]["progress"] = 1     # 看完之后进度动了（阶段变化）
	var file0 := Mod181Exit.meta_file(f)
	var r := Mod181Exit.confirm(f, lk["ticket"])
	t.eq(String(r["why"]), Mod181Exit.WHY_STALE, "阶段变了：过期")
	t.check(int(r["calls"]) == 0 and book.state_of(TPL) == CommissionBook.TAKEN, "过期不调原入口、单还在")
	t.eq(Mod181Exit.meta_file(f), file0, "过期无写入")
	# 切档：同一份凭据换了档位
	var lk2 := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	var old_path := f.meta_path
	f.meta_path = Support.paths(PREFIX + "stale_b")["meta"]
	t.eq(String(Mod181Exit.confirm(f, lk2["ticket"])["why"]), Mod181Exit.WHY_STALE, "切档：过期")
	f.meta_path = old_path
	# 放弃后重接：旧凭据不会删新单
	var lk3 := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	t.check(bool(Mod181Exit.confirm(f, lk3["ticket"])["ok"]), "放弃")
	t.eq(f.take_commission(TPL), "", "重接")
	t.eq(String(Mod181Exit.confirm(f, lk3["ticket"])["why"]), Mod181Exit.WHY_STALE, "旧凭据对新单过期")
	t.eq(book.state_of(TPL), CommissionBook.TAKEN, "新单还在")
	t.eq(String(Mod181Exit.confirm(f, {"id": "x"})["why"]), Mod181Exit.WHY_BAD_TICKET, "坏凭据")
	Support.cleanup(PREFIX + "stale")
	_drop_regular()


static func run_write_failed_rolls_back(t: TestCase) -> void:
	_with_regular()
	var f := _flow("wf")
	t.eq(f.take_commission(TPL), "", "接下")
	var book := f.meta.commissions
	var d0 := JSON.stringify(book.to_dict())
	var good := f.meta_path
	var blocker: String = Support.paths(PREFIX + "wf_block")["meta"]
	var fa := FileAccess.open(blocker, FileAccess.WRITE)
	fa.store_string("x")
	fa.close()
	f.meta_path = blocker + "/meta.json"     # 父路径是文件：写不进去
	var lk := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	t.check(bool(lk["ok"]), "能放弃")
	var r := Mod181Exit.confirm(f, lk["ticket"])
	t.eq(String(r["why"]), Mod181Exit.WHY_WRITE_FAILED, "落盘失败")
	t.check(bool(r["rolled_back"]), "回退")
	t.eq(JSON.stringify(book.to_dict()), d0, "本次变动撤回：簿同改前")
	t.eq(book.state_of(TPL), CommissionBook.TAKEN, "单还在")
	t.check(Commissions.active == book, "回退后 active 仍是这本簿")
	f.meta_path = good
	# 只读档（更新版本的存档）：一开始就拒，不调原入口
	f.newer_slot = 1
	var ro := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	t.eq(String(ro["why"]), Mod181Exit.WHY_READ_ONLY, "只读档")
	t.eq(int(Mod181Exit.confirm(f, ro["ticket"])["calls"]), 0, "只读档不调原入口")
	f.newer_slot = 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocker))
	Support.cleanup(PREFIX + "wf")
	_drop_regular()


static func run_replay_and_restart(t: TestCase) -> void:
	_with_regular()
	var f := _flow("rid")
	t.eq(f.take_commission(TPL), "", "接下")
	var m := Mod181Run.attach(f)
	var lk := m.look(TPL, Mod181Exit.ABANDON)
	var r1 := m.confirm(lk["ticket"], "rid-1")
	t.check(bool(r1["ok"]), "放弃")
	t.eq(f.take_commission(TPL), "", "重接新单")
	var r2 := m.confirm(lk["ticket"], "rid-1")
	t.check(bool(r2.get("replay", false)) and int(r2["calls"]) == 0, "重复通知 = 回放，不调原入口")
	t.eq(f.meta.commissions.state_of(TPL), CommissionBook.TAKEN, "重复通知不删重接的新单")
	var saved: Variant = JSON.parse_string(JSON.stringify(m.to_dict()))
	var c := TestSupport.load_content("free_mode", ["events"])
	var g := Support.flow(c, PREFIX + "rid", 10000.0, null, true)     # 重启：从盘上读回
	var m2 := Mod181Run.from_dict(g, saved)
	t.eq(g.meta.commissions.state_of(TPL), CommissionBook.TAKEN, "读回的档里新单在")
	var r3 := m2.confirm(lk["ticket"], "rid-1")
	t.check(bool(r3.get("replay", false)) and bool(r3["ok"]), "重启后同号 = 回放")
	t.eq(g.meta.commissions.state_of(TPL), CommissionBook.TAKEN, "重启后新单不误删")
	var r4 := m2.confirm(lk["ticket"], "rid-2")
	t.eq(String(r4["why"]), Mod181Exit.WHY_STALE, "新号用旧凭据：过期")
	t.check(m2.book.has(m2.key_of("rid-2")), "过期也记账（不算成功）")
	var lk5 := m2.look(TPL, Mod181Exit.ABANDON)
	var r5 := m2.confirm(lk5["ticket"], "rid-2")
	t.check(bool(r5.get("replay", false)) and String(r5["why"]) == Mod181Exit.WHY_STALE, "同号重看后再交：仍回放过期，不调原入口")
	t.eq(g.meta.commissions.state_of(TPL), CommissionBook.TAKEN, "同号不放弃")
	t.check(bool(m2.confirm(lk5["ticket"], "rid-3")["ok"]), "重看后用新请求号才放弃")
	t.check(Mod181Run.HOST_POINTS.has("pause") and Mod181Run.HOST_POINTS.has("abandon"), "接线点列明")
	Support.cleanup(PREFIX + "rid")
	_drop_regular()


static func run_no_reward_redo(t: TestCase) -> void:
	_with_regular()
	var f := _flow("rew")
	t.eq(f.take_commission(TPL), "", "接下")
	var book := f.meta.commissions
	book.add_receipt({"id": "x", "kind": "done", "stage": 0, "run": 1})
	f.save_meta()
	var funds := f.meta.funds
	var rep := JSON.stringify(book.rep)
	var rc := book.receipts.size()
	var lk := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	t.check(bool(lk["no_refill"]) and bool(lk["no_reward"]), "清单声明不补位、不发奖")
	t.check(bool(Mod181Exit.confirm(f, lk["ticket"])["ok"]), "放弃")
	t.eq(f.meta.funds, funds, "钱不变")
	t.eq(JSON.stringify(book.rep), rep, "声望不变")
	t.eq(book.receipts.size(), rc, "回执不加")
	Support.cleanup(PREFIX + "rew")
	_drop_regular()


static func run_buttons(t: TestCase) -> void:
	_with_regular()
	var f := _flow("btn")
	var sid: StringName = f.meta.commissions.taken()[0]
	t.eq(Mod181Exit.buttons(f, sid), {"pause": false, "abandon": false}, "剧情：两个键都不出")
	_note(f, "note_1", 0)
	f.take_commission(&"note_1")
	t.eq(Mod181Exit.buttons(f, &"note_1"), {"pause": false, "abandon": true}, "纸条：不出暂缓，可放弃")
	t.eq(f.take_commission(TPL), "", "接普通单")
	t.eq(Mod181Exit.buttons(f, TPL), {"pause": true, "abandon": true}, "普通单：按原资格两个都出")
	Mod181Exit.confirm(f, Mod181Exit.look(f, TPL, Mod181Exit.PAUSE)["ticket"])
	t.eq(Mod181Exit.buttons(f, TPL), {"pause": false, "abandon": true}, "已暂缓：不再出暂缓")
	t.eq(Mod181Run.attach(f).buttons(TPL), Mod181Exit.buttons(f, TPL), "接线层同一查询")
	Support.cleanup(PREFIX + "btn")
	_drop_regular()


static func run_revert_only_this(t: TestCase) -> void:
	_with_regular()
	var f := _flow("only")
	t.eq(f.take_commission(TPL), "", "接下 A")
	t.eq(f.take_commission(TPL2), "", "接下 B")
	var book := f.meta.commissions
	var before := Mod181Exit._touched(book, String(TPL))
	Commissions.abandon(book, TPL)                       # 这一次
	book.entries[String(TPL2)]["progress"] = 1           # 同时别处的写入
	book.rep["legion"] = 77
	Mod181Exit._revert(book, String(TPL), before)
	t.eq(book.state_of(TPL), CommissionBook.TAKEN, "只撤本次：A 回来")
	t.eq(int(book.entry(TPL2)["progress"]), 1, "别处的写入不被冲掉")
	t.eq(book.rep_of(&"legion"), 77, "声望的别处写入保留")
	_note(f, "note_3", 2)
	t.eq(f.take_commission(&"note_3"), "", "接纸条")
	var nb := Mod181Exit._touched(book, "note_3")
	Commissions.abandon(book, &"note_3")
	Mod181Exit._revert(book, "note_3", nb)
	t.check(book.notes.has("note_3") and book.state_of(&"note_3") == CommissionBook.TAKEN, "纸条只撤本次：纸条与条目回来")
	Support.cleanup(PREFIX + "only")
	_drop_regular()


static func run_reconcile(t: TestCase) -> void:
	_with_regular()
	var f := _flow("rec")
	t.eq(f.take_commission(TPL), "", "接下")
	f.save_meta()
	var lk := Mod181Exit.look(f, TPL, Mod181Exit.ABANDON)
	t.eq(Mod181Exit.reconcile(f, String(TPL), lk["before"], lk["after"]), "before", "盘上是改前")
	var copy := MetaState.from_dict(f.meta.to_dict(), f.items, f.meta_rules)
	Commissions.abandon(copy.commissions, TPL)
	MetaSave.write(copy, f.meta_path)
	Commissions.active = f.meta.commissions
	t.eq(Mod181Exit.reconcile(f, String(TPL), lk["before"], lk["after"]), "after", "盘上已是这次的结果")
	var fa := FileAccess.open(f.meta_path, FileAccess.WRITE)
	fa.store_string("{broken")
	fa.close()
	t.eq(Mod181Exit.reconcile(f, String(TPL), lk["before"], lk["after"]), "unknown", "盘上读不出：不明")
	Support.cleanup(PREFIX + "rec")
	_drop_regular()
