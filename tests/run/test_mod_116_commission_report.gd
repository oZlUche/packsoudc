## MOD-116 委托交货与当场结案（[Mod116Report] [Mod116Run]），真实 GameFlow、委托服务与仓库：
## 指定交货、分几次交、同名替换、重复 UID、撤单后旧预览、最后一步当场结案、写入中断；逐笔对照扣件、阶段、奖励与设施授权；
## 关委托不新推阶段，进度与已有领取权留着；结案后不再调 claim。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const G342 := preload("res://tests/meta/test_growers_342b3.gd")
const R342 := preload("res://tests/meta/test_reputation_342.gd")
const M := preload("res://core/run/mod_116/mod116_report.gd")
const Run := preload("res://core/run/mod_116/mod116_run.gd")

const HAND := &"legion_check_materials"     # 交三件金属
const CAMP := &"cartographers_redraw"       # 营地报到，当场结案、开 bias


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, "mod116_" + tag)
	Support.pass_tutorials(f)
	f.meta.funds = 1000
	f.meta.market_seed = 77
	G342._open(f)
	R342._open_legion(f.meta.commissions)
	NoticeBoard.first_fill(f.meta)
	for id in [HAND, CAMP]:
		f.meta.commissions.entries[String(id)] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "times": 0, "pick": "", "seq": 90}
	return f


static func _clean(tag: String) -> void:
	Support.cleanup("mod116_" + tag)


## 仓库里放 n 件合格的金属（同一种），返回 uid
static func _metal(f: GameFlow, n: int) -> Array:
	var st := Commissions.def(HAND).stages[0]
	var pick: ItemDef = null
	for id in ["iron_ore", "copper_ore", "iron_ingot", "copper_ingot", "silver_ingot"]:
		var d := f.items.get_def(StringName(id))
		if d != null and Commissions.hand_in_fits(st, d):
			pick = d
			break
	var out: Array = []
	for i in n:
		var inst := ItemInstance.create(pick, 0)
		inst.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(inst)
		out.append(inst.uid)
	return out


static func _e(f: GameFlow, id: StringName) -> Array:
	var e := f.meta.commissions.entry(id)
	return [String(e.get("state", "")), int(e.get("stage", 0)), int(e.get("progress", 0))]


static func run_hand_in_and_close(t: TestCase) -> void:
	t.begin("MOD-116 · 指定交货分两次：第一次只推进度，最后一次当场结案，奖励随交货交回；与原 report 一致；结案后不再 claim")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "ha")
	var ua := _metal(a, 4)
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "hb")
	var ub := _metal(b, 4)
	t.eq(ua, ub, "same uids both sides")
	var desk := M.new(b, K.snapshot({}), "S1")
	var q1 := desk.quote(HAND, [ub[0]])
	t.eq([q1["why"], q1["take"], int(q1["sim"]["after"]["progress"])], ["", [ub[0]], 1], "preview: one piece, progress 1")
	t.eq([b.meta.warehouse.get_item(ub[0]) != null, _e(b, HAND)], [true, [CommissionBook.TAKEN, 0, 0]], "preview moves nothing")
	var r1 := desk.confirm(q1, "q1")
	var o1 := a.report_commission(HAND, [ua[0]])
	t.eq([r1["ok"], _e(b, HAND), b.meta.warehouse.get_item(ub[0])], [true, _e(a, HAND), null], "step 1 same as original report")
	var q2 := desk.quote(HAND, [ub[1], ub[2], ub[3]])
	t.eq([(q2["take"] as Array).size(), q2["skip"]], [2, {str(ub[3]): M.SKIP_OVER}], "preview: need 2, third skipped")
	var r2 := desk.confirm(q2, "q2")
	var o2 := a.report_commission(HAND, [ua[1], ua[2], ua[3]])
	t.eq([r2["ok"], r2["receipt"]["done"], b.meta.commissions.state_of(HAND), b.meta.funds], [true, true, a.meta.commissions.state_of(HAND), a.meta.funds], "closed on the spot like original")
	t.eq(JSON.stringify(r2["receipt"]["got"]), JSON.stringify(JSON.parse_string(JSON.stringify(o2.get("got", {})))), "reward same as original")
	t.eq(b.meta.warehouse.get_item(ub[3]) != null, true, "over-need piece stays")
	t.eq(Commissions.claim(b.meta, Commissions.def(HAND), b.items)["ok"], false, "no second claim possible")
	t.check(bool(o1.get("ok", false)), "original step ok")
	_clean("ha")
	_clean("hb")


static func run_bad_picks(t: TestCase) -> void:
	t.begin("MOD-116 · 重复 UID 拒；同名替换不代交；撤单后旧预览拒；别处推进后旧预览过期")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "bad")
	var u := _metal(f, 3)
	var desk := M.new(f, K.snapshot({}), "S1")
	t.eq(desk.quote(HAND, [u[0], u[0]])["why"], M.X_DUP_UID, "dup uid")
	var q := desk.quote(HAND, [u[0]])
	var inst := f.meta.warehouse.remove(u[0])
	var twin := ItemInstance.create(inst.def, 0)
	twin.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(twin)
	var r := desk.confirm(q, "q1")
	t.eq([r["ok"], _e(f, HAND), f.meta.warehouse.get_item(twin.uid) != null], [false, [CommissionBook.TAKEN, 0, 0], true], "same-name replacement not handed (%s)" % r["why"])
	var q2 := desk.quote(HAND, [u[1]])
	Commissions.report(f.meta, Commissions.def(HAND), f.items, [u[2]])
	t.eq([desk.confirm(q2, "q2")["why"], f.meta.warehouse.get_item(u[1]) != null], [M.X_STALE, true], "progress moved elsewhere: stale")
	var q3 := desk.quote(HAND, [u[1]])
	f.meta.commissions.entries.erase(String(HAND))     # 剧情委托不能放弃：直接撤掉条目，等同撤单
	t.eq([desk.confirm(q3, "q3")["why"], f.meta.warehouse.get_item(u[1]) != null], [M.X_NOT_TAKEN, true], "withdrawn: old preview refused")
	_clean("bad")


static func run_camp_report(t: TestCase) -> void:
	t.begin("MOD-116 · 营地报到当场结案：奖励与设施授权一起交回；办成等领的只读，交 MOD-112")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "ca")
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "cb")
	var desk := M.new(b, K.snapshot({}), "S1")
	var q := desk.quote(CAMP)
	t.eq([q["why"], q["sim"]["done"], b.meta.commissions.grants.has("bias")], ["", true, false], "preview: closes on the spot, nothing granted yet")
	var r := desk.confirm(q, "q1")
	var o := a.report_commission(CAMP)
	t.eq([r["ok"], b.meta.commissions.state_of(CAMP), b.meta.funds], [true, a.meta.commissions.state_of(CAMP), a.meta.funds], "same as original")
	t.eq([r["receipt"]["grants"], b.meta.commissions.grants.has("bias")], [["bias"], true], "facility grant in receipt")
	t.eq(JSON.stringify(r["receipt"]["got"]), JSON.stringify(JSON.parse_string(JSON.stringify(o.get("got", {})))), "reward same")
	t.eq(Commissions.claim(b.meta, Commissions.def(CAMP), b.items)["ok"], false, "no claim after")
	(b.meta.commissions.entries[String(HAND)] as Dictionary)["state"] = CommissionBook.READY
	var funds := b.meta.funds
	t.eq([desk.quote(HAND)["why"], b.meta.funds, b.meta.commissions.state_of(HAND)], [M.X_READY, funds, CommissionBook.READY], "ready one: read only")
	_clean("ca")
	_clean("cb")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-116 · 关委托：不新推阶段，进度与领取权留着")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "off")
	var u := _metal(f, 1)
	Commissions.report(f.meta, Commissions.def(HAND), f.items, [u[0]])
	var e := _e(f, HAND)
	var u2 := _metal(f, 1)
	var desk := M.new(f, K.snapshot({K.COMMISSIONS: false}), "S1")
	var q := desk.quote(HAND, [u2[0]])
	t.eq([desk.confirm(q, "q1")["why"], _e(f, HAND), f.meta.warehouse.get_item(u2[0]) != null], [M.X_OFF, e, true], "off: no new progress")
	(f.meta.commissions.entries[String(CAMP)] as Dictionary)["state"] = CommissionBook.READY
	t.eq(Commissions.is_ready(f.meta.commissions, CAMP), true, "claim right kept")
	_clean("off")


static func run_write_and_replay(t: TestCase) -> void:
	t.begin("MOD-116 · 写入中断：退回、可重发；同号回原回执，同号换单拒；两轮存读后仍只交一次")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "wr")
	var u := _metal(f, 3)
	var desk := M.new(f, K.snapshot({}), "S1")
	desk.writer = func() -> bool: return false
	var q := desk.quote(HAND, [u[0]])
	var r := desk.confirm(q, "q1")
	t.eq([r["why"], _e(f, HAND), f.meta.warehouse.get_item(u[0]) != null, desk.book["reqs"]], [M.X_WRITE, [CommissionBook.TAKEN, 0, 0], true, {}], "write failed: rolled back")
	desk.writer = func() -> bool: return true
	var ok := desk.confirm(q, "q1")
	t.eq([ok["ok"], _e(f, HAND)], [true, [CommissionBook.TAKEN, 0, 1]], "retry ok")
	var book := desk.book
	for i in 2:
		book = Run.restore(JSON.parse_string(JSON.stringify(Run.save(book))))
		f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
		var d := M.new(f, K.snapshot({}), "S1", book)
		t.eq([d.confirm(q, "q1")["why"], _e(f, HAND)], [M.X_REPLAY, [CommissionBook.TAKEN, 0, 1]], "load %d: replay, no second hand-in" % i)
		t.eq(d.confirm(d.quote(CAMP), "q1")["why"], M.X_REQ_CLASH, "load %d: same req other commission refused" % i)
	t.eq(M.new(f, K.snapshot({}), "S2", book).confirm(desk.quote(HAND, [u[1]]), "q9")["why"], M.X_SAVE, "ticket of another save")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty")
	_clean("wr")
