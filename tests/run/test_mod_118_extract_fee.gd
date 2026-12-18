## MOD-118 撤离收费与关门时点核对（[Mod118Extract] [Mod118Run]），真实 RunState（free_mode 种子 7：22 号免费、倒计时剩 30 关门，35 号收 50）：
## 收费与免费点、钱差一枚、报价后越过关门、关倒计时、关收费、换点重发、结算重入；对照钱包流水、阶段与结束次数；
## 首领胜利直撤不走收费入口；拒绝时不清会话。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_118/mod118_extract.gd")
const Run := preload("res://core/run/mod_118/mod118_run.gd")

const SEED := 7
const FREE := 22
const PAID := 35


static func _run(c: Dictionary, raw: Dictionary = {}) -> RunState:
	var res := Mod06Run.start(T06._ch("free_mode"), SEED, c.items, c.enemies, c.sets, Mod06Config.from(raw))
	var run: RunState = res.run
	run.pick_spawn(run.map.entry_ids[0])
	return run


static func _at(run: RunState, id: int, coins: int) -> void:
	run.travel.current_id = id
	run.wallet.balance = coins


static func run_paid_and_free(t: TestCase) -> void:
	t.begin("MOD-118 · 收费点预览不扣款，确认扣一次，与原 try_extract 同；免费点不动钱；同号回原回执，结束后新号拒")
	var c := T06._content()
	var a := _run(c)
	var b := _run(c)
	_at(a, PAID, 50)
	_at(b, PAID, 50)
	var desk := M.new(b, "S1")
	var q := desk.look()
	t.eq([q["why"], q["fee"], q["after"], q["row_coins"], b.wallet.balance], ["", 50, 0, 50, 50], "preview: fee 50 = row coins, nothing spent")
	var r := desk.go(q, "r1")
	t.check(a.try_extract(), "original extracts")
	t.eq([r["ok"], b.wallet.balance, b.phase, String(b.end_reason)], [true, a.wallet.balance, a.phase, String(a.end_reason)], "same as original")
	t.eq([(r["receipt"]["spent"] as Array).size(), r["receipt"]["spent"][0][1], (r["receipt"]["ends"] as Array).size()], [1, "extract", 1], "one charge, one end")
	t.eq([desk.go(q, "r1")["why"], b.wallet.balance], [M.X_REPLAY, 0], "same req: replay, no second charge")
	t.eq(desk.go(desk.look(), "r2")["why"], M.X_OVER, "new req after end: over")
	var f := _run(c)
	_at(f, FREE, 0)
	var df := M.new(f, "S1")
	var rf := df.go(df.look(), "f1")
	t.eq([rf["ok"], f.wallet.balance, rf["receipt"]["spent"], f.phase], [true, 0, [], RunState.Phase.EXTRACTED], "free point: no money moved")


static func run_short_and_stale(t: TestCase) -> void:
	t.begin("MOD-118 · 钱差一枚拒、会话与待拾取不清；报价后钱包变了拒；换点重发拒，在新点重新报价才行")
	var c := T06._content()
	var run := _run(c)
	_at(run, PAID, 49)
	var loot := GridInventory.new(Vector2i(2, 2), 990, false)
	run.pending_loot = loot
	var desk := M.new(run, "S1")
	var q := desk.look()
	t.eq([q["why"], desk.go(q, "s1")["why"]], [M.X_SHORT, M.X_SHORT], "one coin short")
	t.eq([run.pending_loot == loot, run.phase, run.wallet.balance], [true, RunState.Phase.ON_MAP, 49], "refusal keeps sessions, loot and coins")
	run.wallet.balance = 50
	var q2 := desk.look()
	run.wallet.earn(1)
	t.eq(desk.go(q2, "s2")["why"], M.X_STALE, "wallet changed after quote: stale")
	var q3 := desk.look()
	run.travel.current_id = FREE
	t.eq([desk.go(q3, "s3")["why"], run.wallet.balance], [M.X_MOVED, 51], "moved to another extract: refused")
	var r := desk.go(desk.look(), "s4")
	t.eq([r["ok"], r["receipt"]["node"], run.wallet.balance], [true, FREE, 51], "re-quote at the new point")


static func run_closing(t: TestCase) -> void:
	t.begin("MOD-118 · 报价后越过关门时点拒；关倒计时不关门；关收费走免费路径、倒计时关门照旧")
	var c := T06._content()
	var run := _run(c)
	_at(run, FREE, 0)
	run.travel.clock.total = 29
	var desk := M.new(run, "S1")
	var q := desk.look()
	t.eq([q["why"], q["left"], q["closes_at"]], ["", 31, 30], "open: 31 left")
	run.travel.clock.total = 30
	t.eq([desk.go(q, "c1")["why"], run.phase], [M.X_CLOSED, RunState.Phase.ON_MAP], "passed closing after quote: closed")
	t.eq(run.try_extract(), false, "original refuses too")
	var off := _run(c, {"map.countdown": false})
	_at(off, FREE, 0)
	off.travel.clock.total = 59
	var d2 := M.new(off, "S1")
	t.eq([d2.look()["why"], d2.look()["countdown"]], ["", false], "countdown off: never closes")
	var nofee := _run(c, {"map.paid_extract": false})
	_at(nofee, PAID, 0)
	var d3 := M.new(nofee, "S1")
	var q3 := d3.look()
	t.eq([q3["why"], q3["fee"]], ["", 0], "paid extract off: free")
	nofee.travel.current_id = FREE
	nofee.travel.clock.total = 30
	t.eq(d3.look()["why"], M.X_CLOSED, "paid extract off: countdown closing kept")
	nofee.travel.current_id = PAID
	t.eq([d3.go(d3.look(), "c2")["ok"], nofee.wallet.balance], [true, 0], "free path through original")


static func run_reentry_and_boss(t: TestCase) -> void:
	t.begin("MOD-118 · 结算回调里重入：忙、不重扣；存读后同号回原回执；首领胜利直撤不经收费入口")
	var c := T06._content()
	var run := _run(c)
	_at(run, PAID, 120)
	var desk := M.new(run, "S1")
	var q := desk.look()
	var inner: Array = []
	run.phase_changed.connect(func(_p: int, _r: StringName) -> void: inner.append(desk.go(q, "e1")["why"]))
	var r := desk.go(q, "e1")
	t.eq([r["ok"], inner, run.wallet.balance], [true, [M.X_BUSY], 70], "reentry busy, one charge")
	var back := Run.restore(Run.save(desk.book))
	var d2 := M.new(run, "S1", back)
	var again := d2.go(q, "e1")
	t.eq([again["why"], JSON.stringify(again["receipt"])], [M.X_REPLAY, JSON.stringify(r["receipt"])], "replay after save/load")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
	var boss := _run(c)
	_at(boss, PAID, 50)
	boss.boss_cleared = true
	t.check(boss.extract_after_boss(), "boss win extracts")
	t.eq([boss.wallet.balance, M.new(boss, "S1").look()["why"]], [50, M.X_OVER], "boss extraction charged nothing; fee entry says over")
	var mid := _run(c)
	_at(mid, 0, 50)
	t.eq(M.new(mid, "S1").look()["why"], M.X_NOT_EXTRACT, "not on an extract")
