## QA-Recovery-Switch（修复线）：已经开始的追索（这一趟放了行囊）结算时按记录收尾，不看此刻的试验开关；
## 开关只管开始新的（出发放置、留新的一份）。中途关掉开关续局再结算：不再留着 active 指向已结算的局，重新打开后剩余机会可用。
extends RefCounted

const R := preload("res://tests/run/test_p06_recovery.gd")
const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const LostPack := preload("res://tests/run/test_p06_lost_pack.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")


## 存档回菜单，换开关 [param on] 再继续这一局（新流程读回）
static func _switch(c, f: GameFlow, on: bool) -> GameFlow:
	f.save()
	var g := Support.flow(c, R.PREFIX, 10000.0, null, true)
	g.settings.p06_entrust = on
	g.lost_pack_rules = f.lost_pack_rules
	return g if g.continue_run() else null


## 第二趟出发放下行囊（余 2）。返回 {f, run, def}（没放下空）
static func _placed(t: TestCase, c) -> Dictionary:
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var run := R._again(c, f)
	if run == null or P06Recovery.placed_node(run) < 0:
		t.check(false, "第二趟放下了行囊")
		return {}
	t.eq(R._status(f), ["active", 2], "放下：active、余 2")
	return {"f": f, "run": run, "def": l["def"]}


static func run_left_off_defeat(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch：放下后没取、关掉开关续局战败 → 记录回 waiting（余 2，不再指着旧局）、不留新的一份；重新打开后下一趟照常放、扣一次；关着出发不放不扣")
	var c = NodeScreens._content()
	var p := _placed(t, c)
	if p.is_empty():
		Support.cleanup(R.PREFIX)
		return
	var g := _switch(c, p["f"], false)
	t.not_null(g, "关掉开关、续局")
	if g == null:
		Support.cleanup(R.PREFIX)
		return
	var old_run := g.run.run_id
	var key := String(g.meta.lost_pack["key"])
	g.run.fail(&"qa_switch")
	g.resume()
	t.check(g.meta.settled_runs.has(old_run), "这一局记为结算过")
	t.eq([g.result.recovery, R._status(g), String(g.meta.lost_pack.get("active_run", "?"))], ["left", ["waiting", 2], ""], "没取：回 waiting、余 2、不再指着旧局")
	t.eq(String(g.meta.lost_pack["key"]), key, "还是那一份（全程关着不留新的一份）")
	g.finish_result()
	var off := R._again(c, g)
	t.eq([g.last_recovery, R._status(g), P06Recovery.placed_node(off) if off != null else -2], ["", ["waiting", 2], -1], "开关关着出发：不放、不扣")
	off.fail(&"qa_switch")
	g.resume()
	g.finish_result()
	t.eq([R._status(g), String(g.meta.lost_pack["key"])], [["waiting", 2], key], "关着再败：不扣、不换成新的一份")
	var h := Support.flow(c, R.PREFIX, 10000.0, null, true)
	h.settings.p06_entrust = true
	h.lost_pack_rules = g.lost_pack_rules
	var again := R._again(c, h)
	t.check(again != null and P06Recovery.placed_node(again) >= 0, "重新打开：下一趟放下了")
	t.eq(R._status(h), ["active", 1], "放下才扣：余 1")
	Support.cleanup(R.PREFIX)


static func run_left_off_extract(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch：放下后没取、关掉开关续局撤离 → 回 waiting、余 2；重复读局外档不重扣")
	var c = NodeScreens._content()
	var p := _placed(t, c)
	if p.is_empty():
		Support.cleanup(R.PREFIX)
		return
	var g := _switch(c, p["f"], false)
	if g == null:
		t.check(false, "续局")
		Support.cleanup(R.PREFIX)
		return
	g.run.force_extract()
	g.resume()
	t.eq([g.result.recovery, R._status(g)], ["left", ["waiting", 2]], "撤离没取：waiting、余 2")
	g.finish_result()
	var m := Support.flow(c, R.PREFIX, 10000.0, null, true)
	t.eq([String(m.meta.lost_pack.get("status", "")), int(m.meta.lost_pack.get("remaining", -1)), String(m.meta.lost_pack.get("active_run", "?"))], ["waiting", 2, ""], "读局外档：一样")
	t.check(not m.continue_run(), "没有可续的局（不会再结一次）")
	Support.cleanup(R.PREFIX)


static func run_picked_off(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch：取进背包后关掉开关续局 —— 撤离：取回、终止、局外多一件；战败：取回、终止，那件按普通损失、关着不留新的一份")
	var c = NodeScreens._content()
	for way in ["extract", "defeat"]:
		var p := _placed(t, c)
		if p.is_empty():
			Support.cleanup(R.PREFIX)
			return
		var f: GameFlow = p["f"]
		var inst := R._reach(f)
		t.check(inst != null and R._take(f.run, inst), "%s：走到点上取进背包" % way)
		var g := _switch(c, f, false)
		if g == null:
			t.check(false, "续局")
			Support.cleanup(R.PREFIX)
			return
		var def: ItemDef = p["def"]
		var before := LostPack._count(g.meta, def.id)
		if way == "extract":
			g.run.force_extract()
		else:
			g.run.fail(&"qa_switch")
		g.resume()
		t.eq([g.result.recovery, R._status(g)[0]], ["picked", "recovered"], "%s：取回、记录终止" % way)
		if way == "extract":
			t.eq(LostPack._count(g.meta, def.id), before + 1, "撤离：局外多这一件")
		else:
			t.eq(String(g.meta.lost_pack.get("status", "")), "recovered", "战败：关着不留新的一份（记录还是那份终态）")
		g.finish_result()
		Support.cleanup(R.PREFIX)


static func run_entrusted_off(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch：取进背包、远程托付后关掉开关续局战败 → 取回、终止，那件走托付")
	var c = NodeScreens._content()
	var l := R._lose(c)
	var f: GameFlow = l["f"]
	var run := R._again(c, f)
	var bag: ItemInstance = null
	for raw in run.storage.items():
		if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
			bag = raw
	var worn := bag != null and Protect._wear(run, bag)
	var inst := R._reach(f)
	if inst == null or not worn or not R._take(run, inst):
		t.check(false, "背上信使背囊、取进背包")
		Support.cleanup(R.PREFIX)
		return
	var plan := f.remote_entrust_plan(inst.uid)
	t.eq(String(plan.get("why", "?")), "", "能远程托付")
	if String(plan.get("why", "?")) != "":
		Support.cleanup(R.PREFIX)
		return
	t.eq(f.remote_entrust(inst.uid, String(plan["key"])), "", "托付出去")
	var uid := inst.uid
	var g := _switch(c, f, false)
	if g == null:
		t.check(false, "续局")
		Support.cleanup(R.PREFIX)
		return
	g.run.fail(&"qa_switch")
	g.resume()
	t.eq([g.result.recovery, R._status(g)[0], R._target(g, uid)], ["picked", "recovered", "entrusted"], "取回、终止、那件走托付")
	Support.cleanup(R.PREFIX)


static func run_all_off(t: TestCase) -> void:
	t.begin("QA-Recovery-Switch：全程关着 —— 地上的名单装备战败不留试验行囊")
	var c = NodeScreens._content()
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	f.settings.p06_entrust = false
	_on_ground(s["run"], LostPack._gear(c)[0])
	f.lost_pack_rules = {"eligible": [String(LostPack._gear(c)[0].id)], "chances": 3}
	(s["run"] as RunState).fail(&"qa_switch")
	f.resume()
	t.check(f.meta.lost_pack.is_empty(), "没有行囊记录")
	Support.cleanup(Protect.PREFIX)


static func _on_ground(run: RunState, def: ItemDef) -> void:
	(preload("res://tests/run/test_p06_entrust.gd"))._on_ground(run, def)
