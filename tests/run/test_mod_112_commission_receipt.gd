## MOD-112 委托领取与奖励入账共用回执（[Mod112Claim] [Mod112Run]），真实 GameFlow、委托服务与告示栏：
## 同号换单、同单换号、跨档、可重复委托的不同轮次、写入失败再读、提交回调重入；关着领已办成旧单一次，未办成不发奖；
## 奖励明细、仓库差异与告示栏前后与原领取一致；不自动接单、不补信。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const T100 := preload("res://tests/run/test_mod_100_board_cycle.gd")
const B := preload("res://core/run/mod_100/mod100_board.gd")
const M := preload("res://core/run/mod_112/mod112_claim.gd")
const Run := preload("res://core/run/mod_112/mod112_run.gd")
const PREFIX := "mod112_"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	return T100._flow(c, "112" + tag)


static func _clean(tag: String) -> void:
	Support.cleanup("mod100_112" + tag)


static func _ready_two(f: GameFlow) -> Array:
	var cb := f.meta.commissions
	var ids := cb.taken()
	for id in ids:
		(cb.entries[String(id)] as Dictionary)["state"] = CommissionBook.READY
	return Array(ids)


static func run_parity_and_off(t: TestCase) -> void:
	t.begin("MOD-112 · 关着领手上办成的旧单：与原领取一致，一次交回明细；不接单、不补信")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "pa")
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "pb")
	var ids := _ready_two(a)
	_ready_two(b)
	if ids.is_empty():
		t.skip("no taken commission")
		return
	var id: StringName = ids[0]
	var want := a.claim_commission(id)
	var desk := M.new(b, T100.off(), "S1")
	var pins := JSON.stringify(b.meta.commissions.pins)
	var taken := b.meta.commissions.taken().size()
	var r := desk.claim(desk.quote(id), "q1")
	t.eq([r["ok"], b.meta.funds, b.meta.commissions.state_of(id)], [true, a.meta.funds, a.meta.commissions.state_of(id)], "funds and state same as original claim")
	t.eq(JSON.stringify(r["receipt"]["got"]), JSON.stringify(JSON.parse_string(JSON.stringify(want["got"]))), "reward detail same")
	t.eq(int(r["receipt"]["funds"]), int(want["got"]["funds"]), "funds diff in receipt")
	t.eq(String(r["receipt"]["board_before"]["state"]), CommissionBook.READY, "board before: ready")
	t.eq(String(r["receipt"]["board_after"]["state"]), CommissionBook.DONE, "board after: done")
	t.eq([JSON.stringify(b.meta.commissions.pins), b.meta.commissions.taken().size()], [pins, taken], "no new note, no auto take")
	_clean("pa")
	_clean("pb")


static func run_req_and_inst(t: TestCase) -> void:
	t.begin("MOD-112 · 同号同单回原回执；同号换单、同单换号、跨档都拒；未办成不发奖")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "req")
	var ids := _ready_two(f)
	if ids.size() < 2:
		t.skip("need two taken commissions")
		return
	var desk := M.new(f, T100.on(), "S1")
	var qa := desk.quote(ids[0])
	var qb := desk.quote(ids[1])
	var r := desk.claim(qa, "q1")
	var funds := f.meta.funds
	t.eq(r["ok"], true, "claimed A")
	var re := desk.claim(qa, "q1")
	t.eq([re["why"], re["receipt"], f.meta.funds], [M.X_REPLAY, r["receipt"], funds], "same req same inst: replay")
	t.eq([desk.claim(qb, "q1")["why"], f.meta.funds], [M.X_REQ_CLASH, funds], "same req other commission: refused")
	t.eq([desk.claim(qa, "q2")["why"], f.meta.funds], [M.X_CLAIMED, funds], "same inst other req: refused")
	var other := M.new(f, T100.on(), "S2", desk.book)
	t.eq([other.claim(qb, "q3")["why"], f.meta.funds], [M.X_SAVE, funds], "ticket from another save: refused")
	(f.meta.commissions.entries[String(ids[1])] as Dictionary)["state"] = CommissionBook.TAKEN
	t.eq([desk.claim(desk.quote(ids[1]), "q4")["why"], f.meta.funds], [M.X_NOT_READY, funds], "not done: no reward")
	t.eq(desk.claim({}, "q5")["why"], M.X_BAD, "bad ticket")
	_clean("req")


static func run_repeat_rounds(t: TestCase) -> void:
	t.begin("MOD-112 · 可重复委托：不同轮次是不同实例，各领一次；旧报价换轮后过期")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "rep")
	var ids := _ready_two(f)
	if ids.is_empty():
		t.skip("no taken commission")
		return
	var id: StringName = ids[0]
	var desk := M.new(f, T100.on(), "S1")
	var q1 := desk.quote(id)
	t.eq(desk.claim(q1, "r1")["ok"], true, "round 1")
	var e: Dictionary = f.meta.commissions.entries[String(id)]
	e["state"] = CommissionBook.READY
	var q2 := desk.quote(id)
	t.check(String(q2["inst"]) != String(q1["inst"]), "round 2 is another instance")
	t.eq(desk.claim(q1, "r9")["why"], M.X_CLAIMED, "round 1 ticket with new req: claimed")
	var funds := f.meta.funds
	var r2 := desk.claim(q2, "r2")
	t.eq([r2["ok"], f.meta.funds > funds or int(r2["receipt"]["funds"]) == 0], [true, true], "round 2 claimed once")
	t.eq(desk.claim(q2, "r2")["why"], M.X_REPLAY, "round 2 replay")
	(f.meta.commissions.entries[String(id)] as Dictionary)["state"] = CommissionBook.READY
	t.eq(desk.claim(q2, "r3")["why"], M.X_CLAIMED, "round 2 ticket after round 3 opened: still claimed key")
	var r3 := desk.claim(desk.quote(id), "r3")
	t.eq([r3["ok"], r3["why"]], [true, ""], "round 3 with fresh quote")
	_clean("rep")


static func run_write_fail_and_reload(t: TestCase) -> void:
	t.begin("MOD-112 · 写入失败：存档退回、不记回执；两轮存读后同号重发只领一次；旧回执不猜配")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "wr")
	var ids := _ready_two(f)
	if ids.is_empty():
		t.skip("no taken commission")
		return
	var id: StringName = ids[0]
	var desk := M.new(f, T100.on(), "S1")
	desk.writer = func() -> bool: return false
	var q := desk.quote(id)
	var funds := f.meta.funds
	var items := M.items_of(f.meta)
	var bad := desk.claim(q, "q1")
	t.eq([bad["why"], f.meta.funds, f.meta.commissions.state_of(id), M.items_of(f.meta), desk.book["reqs"]], [M.X_WRITE, funds, CommissionBook.READY, items, {}], "write failed: rolled back")
	var book := desk.book
	for i in 2:
		f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
		book = Run.restore(JSON.parse_string(JSON.stringify(Run.save(book))))
		t.eq(f.meta.commissions.state_of(id), CommissionBook.READY, "after load %d: still ready" % i)
	var again := M.new(f, T100.on(), "S1", book)
	var ok := again.claim(q, "q1")
	t.eq(ok["ok"], true, "retry same req after loads: claimed")
	book = again.book
	var paid := f.meta.funds
	for i in 2:
		f.meta = MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
		book = Run.restore(JSON.parse_string(JSON.stringify(Run.save(book))))
		var d := M.new(f, T100.on(), "S1", book)
		t.eq([d.claim(q, "q1")["why"], f.meta.funds], [M.X_REPLAY, paid], "after claim, load %d: replay only" % i)
	# 旧 MOD-100 回执：核不出存档和实例
	var old := B.fresh_book()
	(old["claims"] as Dictionary)["q9"] = {"id": String(id), "got": {}}
	var mixed: Dictionary = Run.save(book)
	mixed["mod100"] = old
	var lb := Run.restore(JSON.parse_string(JSON.stringify(mixed)))
	t.eq((lb["legacy"] as Dictionary).has("q9"), true, "legacy kept")
	if ids.size() > 1:
		var d2 := M.new(f, T100.on(), "S1", lb)
		t.eq(d2.claim(d2.quote(ids[1]), "q9")["why"], M.X_UNVERIFIED, "legacy req not matched to anything")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty")
	_clean("wr")


static func run_reentry(t: TestCase) -> void:
	t.begin("MOD-112 · 提交回调重入：同号回原回执，换号拒，不多发")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "re")
	var ids := _ready_two(f)
	if ids.is_empty():
		t.skip("no taken commission")
		return
	var desk := M.new(f, T100.on(), "S1")
	var q := desk.quote(ids[0])
	var seen: Array = []
	desk.on_commit = func(_rc: Dictionary) -> void:
		seen.append(desk.claim(q, "q1")["why"])
		seen.append(desk.claim(q, "q2")["why"])
		seen.append(f.meta.funds)
	var r := desk.claim(q, "q1")
	t.eq([r["ok"], seen], [true, [M.X_REPLAY, M.X_CLAIMED, f.meta.funds]], "reentry: replay and claimed, funds once")
	_clean("re")
