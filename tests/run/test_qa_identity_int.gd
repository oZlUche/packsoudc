## QA-Recovery-Identity 整合候选（修复线；Codex 12-15 裁定）：拾取记录（#1428）+ 重建资格（P06-5）+ 扣次凭据（#1436）合在一起。
## 到期要每一趟扣过的远征都有结算时「确实没取回」的凭据；取回后卖掉 / 消耗 / 托付都终止旧键、不给资格；
## 旧记录（没有凭据）按未确认：原终态不动、不恢复、不补发，只限这一键，不挡新的遗失。
extends RefCounted

const R := preload("res://tests/run/test_p06_recovery.gd")
const QA := preload("res://tests/run/test_qa_recovery.gd")
const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


## 同章再走一趟：放下了就不取、战败。返回这一趟的结算 recovery
static func _leave_trip(c, f: GameFlow) -> String:
	var run := R._again(c, f)
	if run == null:
		return "no_run"
	run.fail(&"qa_identity")
	f.resume()
	var why := f.result.recovery
	f.finish_result()
	return why


static func run_three_left_proven(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 整合：三趟都放下、都没取、都战败 → 到期，三条凭据对上三趟扣次 → expired；存读、归档后同一判定")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	for trip in 3:
		t.eq(_leave_trip(c, f), "left", "第 %d 趟：没取回" % (trip + 1))
	var rec: Dictionary = f.meta.lost_pack if not f.meta.lost_pack.is_empty() else (f.meta.lost_book[-1] if not f.meta.lost_book.is_empty() else {})
	t.eq(String(rec.get("status", "")), P06Recovery.EXPIRED, "到期")
	t.eq(rec.get("left_runs", []), rec.get("charged_runs", null), "三条凭据 = 三趟扣次")
	t.eq(P06Rebuild.loss_state(rec, c.items), P06Recovery.EXPIRED, "有凭据：expired")
	var back := MetaSave.from_text(MetaSave.to_text(f.meta), c.items)
	var rows := P06Rebuild.report(back, c.items, [String(rec["def"])])
	var row: Dictionary = {}
	for r: Dictionary in rows:
		if String(r["key"]) == String(rec["key"]):
			row = r
	t.eq(String((row.get("snapshot", {}) as Dictionary).get("loss_state", "")), P06Recovery.EXPIRED, "存读后资格说明里同一判定")
	Support.cleanup(R.PREFIX)


static func run_picked_then_disposed(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 整合：取回后卖掉（离开背包）、撤离 → 取回、终止；后两趟不再放、不扣、不到期，资格不给")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var key := String(l["key"])
	var p := QA._pick_and_reload(c, f)
	if p.is_empty():
		t.check(false, "取进背包、存读")
		Support.cleanup(R.PREFIX)
		return
	var g: GameFlow = p["f"]
	g.run.board.remove(int(p["uid"]))     # 卖掉 / 熔铸消耗都是离开背包、哪都找不到
	g.run.force_extract()
	g.resume()
	t.eq([g.result.recovery, R._status(g)[0]], ["picked", "recovered"], "取回、终止")
	g.finish_result()
	for trip in 2:
		var again := R._again(c, g)
		t.check(again != null and P06Recovery.placed_node(again) < 0, "第 %d 趟：不再放" % (trip + 3))
		if again == null:
			break
		again.fail(&"qa_identity")
		g.resume()
		g.finish_result()
	var rows := P06Rebuild.report(g.meta, c.items, [String(l["def"].id)])
	var hit := rows.filter(func(r: Dictionary) -> bool: return String(r["key"]) == key)
	t.check(not hit.is_empty() and not bool(hit[0]["eligible"]), "旧键：不给重建资格（%s）" % (String(hit[0]["reason"]) if not hit.is_empty() else "?"))
	t.check(hit.is_empty() or String((hit[0]["snapshot"] as Dictionary)["loss_state"]) != P06Recovery.EXPIRED, "旧键不是到期")
	Support.cleanup(R.PREFIX)


static func run_legacy_expired(t: TestCase) -> void:
	t.begin("QA-Recovery-Identity 整合：旧代码结的到期（扣次齐全、没有凭据）→ 未确认、不给资格；原终态不动、不恢复追索；新的遗失照常成新键")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var key := String(l["key"])
	f.meta.lost_pack["status"] = P06Recovery.EXPIRED
	f.meta.lost_pack["remaining"] = 0
	f.meta.lost_pack["active_run"] = ""
	f.meta.lost_pack["charged_runs"] = ["run-old-1", "run-old-2", "run-old-3"]
	f.meta.lost_pack.erase("left_runs")
	var old := f.meta.lost_pack.duplicate(true)
	t.eq(P06Rebuild.loss_state(old, c.items), P06Rebuild.UNCONFIRMED, "没有凭据：未确认（完整扣次不够）")
	var partial := old.duplicate(true)
	partial["left_runs"] = ["run-old-1", "run-old-2"]
	t.eq(P06Rebuild.loss_state(partial, c.items), P06Rebuild.UNCONFIRMED, "只有两趟凭据：未确认")
	var foreign := old.duplicate(true)
	foreign["left_runs"] = ["run-old-1", "run-old-2", "run-other"]
	t.eq(P06Rebuild.loss_state(foreign, c.items), P06Rebuild.UNCONFIRMED, "凭据里有别的远征：未确认")
	var dup := old.duplicate(true)
	dup["left_runs"] = ["run-old-1", "run-old-1", "run-old-2"]
	t.eq(P06Rebuild.loss_state(dup, c.items), P06Rebuild.UNCONFIRMED, "凭据重复：未确认")
	var verdict := P06Rebuild.evaluate(P06Rebuild.snapshot(f.meta, c.items, [String(old["def"])], null, f.meta.lost_pack))
	t.check(not bool(verdict["eligible"]), "资格：不给（%s）" % String(verdict["reason"]))
	var again := R._again(c, f)
	t.check(again != null and P06Recovery.placed_node(again) < 0, "不恢复追索：不放")
	var mine: Dictionary = f.meta.lost_pack if String(f.meta.lost_pack.get("key", "")) == key else {}
	for r in f.meta.lost_book:
		if r is Dictionary and String((r as Dictionary).get("key", "")) == key:
			mine = r
	t.eq([String(mine.get("status", "")), mine.get("charged_runs", [])], ["expired", ["run-old-1", "run-old-2", "run-old-3"]], "原终态与扣次原样")
	Support.cleanup(R.PREFIX)
