extends RefCounted
## MOD-158：局内委托进度带回营地。真实 GameFlow、真实委托（《两条回路》查验出口、《无人署名的信》交信）、真实结算

const W1 := preload("res://tests/run/test_commissions_w1_336.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const R := preload("res://core/run/mod_158/mod158_return.gd")
const TWO := &"legion_two_routes"
const LETTER := &"greylamp_unsigned_letter"


## 接两份委托、开局、（可选）走一步、在一处免费出口查验并交信
static func _ready(t: TestCase, c: TestSupport.Content, walk: bool, sw: Dictionary = {}) -> GameFlow:
	var f := W1._flow(c)
	if not sw.is_empty():
		f.settle_switch = func(key: String) -> bool: return bool(sw.get(key, true))
	f.take_commission(TWO)
	f.take_commission(LETTER)
	var s := f.begin_direct(c.chapter, 23)
	if s == null:
		t.check(false, "开局")
		return null
	var free := W1._extracts(s, true)
	if not free.is_empty():
		t.eq(s.hooks.commission_act(CommissionModule.DELIVER, free[0]).size(), 1, "交信")
		s.hooks.commission_act(CommissionModule.INSPECT, free[0])
	if walk:
		f.pick_spawn(s.map.entry_ids[0])
		f.step_to(s.map.neighbors(s.map.entry_ids[0])[0])
		S.settle(f)
	return f


static func _progress(f: GameFlow, id: StringName) -> int:
	return int(f.meta.commissions.entry(id).get("progress", 0))


static func run_formal_extract(t: TestCase) -> void:
	t.begin("MOD-158 · 正式撤离：预演差量 = 实际汇入；本趟条目与追踪顺序抄给营地；正式撤离数 +1；局内原件不动")
	var c := TestSupport.load_content("free_mode")
	var f := _ready(t, c, true)
	if f == null:
		return
	var st := R.status(f)
	t.eq([st["phase"], st["module"], st["active"], st["paused"], st["merge_on"]], ["in_run", true, true, false, true], "状态：局内、模块在、带着委托")
	t.eq((st["rows"] as Array).size(), 2, "本趟两条进度")
	var meta0 := MetaSave.to_text(f.meta)
	var p := R.preview(f, true)
	t.eq(MetaSave.to_text(f.meta), meta0, "预演只读")
	t.check(bool(p["formal"]), "走过步：正式局")
	t.check((p["delta"] as Dictionary).has(String(TWO)) and (p["delta"] as Dictionary).has(String(LETTER)), "预演：两份都有差量")
	var mod := CommissionModule.of(f.run)
	var rows0 := mod.rows.duplicate(true)
	var tracked0 := mod.tracked.duplicate(true)
	f.run.force_extract()
	var g := R.new()
	var res := g.settle(f, {"id": "s1"})
	t.check(bool(res["ok"]) and bool(res["merged"]), "结算并汇入")
	t.check(bool(res["match"]), "实际差量 = 预演")
	t.eq(_progress(f, TWO), 1, "两条回路记了一处")
	t.eq(f.meta.commissions.formal_extractions, int(p["formal_extractions_after"]), "正式撤离数 = 预演")
	t.eq(f.last_commissions["rows"], rows0, "条目抄给营地")
	t.eq(f.last_commissions["tracked"], tracked0, "追踪顺序原样")
	t.eq(mod.rows, rows0, "局内原件不动")
	t.check(bool(g.settle(f, {"id": "s1"})["reused"]), "同号：返回第一次")
	t.eq(String(g.settle(f, {"id": "s2"})["why"]), "already_settled", "局终重入：拒绝")
	f._settle_run()
	t.eq(_progress(f, TWO), 1, "宿主再结算也不重复记")
	S.cleanup(W1.PREFIX)


static func run_fail_and_no_step(t: TestCase) -> void:
	t.begin("MOD-158 · 战败：预演 = 实际（交信照算）、正式撤离数不涨；未走一步：不是正式局")
	var c := TestSupport.load_content("free_mode")
	var f := _ready(t, c, true)
	if f == null:
		return
	var fx := f.meta.commissions.formal_extractions
	var p := R.preview(f, false)
	f.run.fail(&"test")
	var res := R.new().settle(f, {"id": "f1"})
	t.check(bool(res["match"]), "战败：实际差量 = 预演")
	t.check(Commissions.is_ready(f.meta.commissions, LETTER), "交了信：败退也办成")
	t.eq(f.meta.commissions.formal_extractions, fx, "战败：正式撤离数不涨")
	t.eq(int(res["receipts"]), int(p["receipts"]), "回执条数 = 预演")
	S.cleanup(W1.PREFIX)
	var g := _ready(t, c, false)
	if g == null:
		return
	t.check(not R.formal(g, true), "没走一步：不是正式局")
	var fx2 := g.meta.commissions.formal_extractions
	g.run.force_extract()
	var r2 := R.new().settle(g, {"id": "f2"})
	t.check(bool(r2["match"]), "未走一步撤离：预演 = 实际")
	t.eq(g.meta.commissions.formal_extractions, fx2, "不计正式撤离")
	S.cleanup(W1.PREFIX)


static func run_paused(t: TestCase) -> void:
	t.begin("MOD-158 · 暂停后续玩：暂停只停新进度，已记的照汇；不补奉神；与汇入关分开")
	var c := TestSupport.load_content("free_mode")
	var f := _ready(t, c, true)
	if f == null:
		return
	t.check(f.run.set_module_enabled(CommissionModule.ID, false), "暂停委托模块")
	var st := R.status(f)
	t.check(bool(st["paused"]) and bool(st["merge_on"]), "暂停 不等于 汇入关")
	var p := R.preview(f, true)
	t.eq(String(p["why"]), "", "暂停：照样预演")
	t.eq(p["faith_rows"], [], "暂停：不补奉神")
	var exits := W1._extracts(f.run)
	if exits.size() > 1:
		f.run.hooks.commission_act(CommissionModule.INSPECT, exits[1])
	t.eq((CommissionModule.of(f.run) as CommissionModule) == null, true, "（暂停时宿主查不到模块）")
	f.run.force_extract()
	var res := R.new().settle(f, {"id": "p1"})
	t.check(bool(res["match"]), "暂停：实际 = 预演")
	t.eq(_progress(f, TWO), 1, "暂停前记的一处照汇，暂停中那处没记")
	S.cleanup(W1.PREFIX)


static func run_merge_off(t: TestCase) -> void:
	t.begin("MOD-158 · 局终禁止汇入：不汇入、委托簿与已接不动、正式撤离数照记；开回来不补；告示栏同键")
	var c := TestSupport.load_content("free_mode")
	var sw := {M.KEY_COMMISSIONS: false}
	var f := _ready(t, c, true, sw)
	if f == null:
		return
	var book0 := JSON.stringify(f.meta.commissions.entries)
	var fx := f.meta.commissions.formal_extractions
	var st := R.status(f)
	t.check(not bool(st["merge_on"]) and not bool(st["board_on"]), "汇入、告示栏都关")
	t.eq(String(R.preview(f, true)["why"]), "merge_off", "预演：merge_off")
	f.run.force_extract()
	var res := R.new().settle(f, {"id": "m1"})
	t.check(not bool(res["merged"]), "没汇入")
	t.eq(JSON.stringify(f.meta.commissions.entries), book0, "委托簿条目不动（已接照旧）")
	t.eq(f.meta.commissions.formal_extractions, fx + 1, "正式撤离数照记（别的机制要读）")
	t.check(f.last_commissions.is_empty(), "营地这局没收到")
	sw.clear()
	t.check(bool(R.status(f)["merge_on"]), "开回来")
	t.eq(String(R.new().settle(f, {"id": "m2"})["why"]), "already_settled", "开回来也不补这一局")
	f._settle_run()
	t.eq(JSON.stringify(f.meta.commissions.entries), book0, "宿主再结算也不补")
	S.cleanup(W1.PREFIX)


static func run_no_module(t: TestCase) -> void:
	t.begin("MOD-158 · 缺汇入模块：预演 no_module；结算不以空表覆盖营地委托簿")
	var c := TestSupport.load_content("free_mode")
	var f := _ready(t, c, true)
	if f == null:
		return
	f.run.modules.erase(CommissionModule.ID)
	var book0 := JSON.stringify(f.meta.commissions.entries)
	t.eq(String(R.preview(f, true)["why"]), "no_module", "预演：no_module")
	t.check(not bool(R.status(f)["module"]), "状态：模块不在")
	f.run.force_extract()
	var res := R.new().settle(f, {"id": "n1"})
	t.check(bool(res["ok"]) and not bool(res["merged"]), "结算成、没汇入")
	t.eq(JSON.stringify(f.meta.commissions.entries), book0, "营地委托簿原样")
	t.eq(String(R.new().settle(f, {})["why"]), "no_id", "无号")
	t.check((Mod158Run.dump(f)["mod158"] as Dictionary).has("status"), "导出")
	S.cleanup(W1.PREFIX)
