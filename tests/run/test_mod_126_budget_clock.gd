## MOD-126 带入预算与倒计时共用一份步数（[Mod126Clock] [Mod126Run]），真实 RunState（free_mode 种子 7，默认规模 60 步，过半关 22 号）：
## 预算用 free_mode 的副本另配 500（现有章节都不设预算）：刚好达标、差一点、超一档、超多档；预览与开局实扣一致；
## 真走与原地耗时、一步落在关门点、多步跨过半程、到零只结一次；关预算保留倒计时，关倒计时不关点、不罚步、不超时、时钟照走；存读。
extends RefCounted

const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_126/mod126_clock.gd")
const Run := preload("res://core/run/mod_126/mod126_run.gd")

const SEED := 7
const BUDGET := 500


static func budget_chapter() -> ChapterDef:
	var ch := T06._ch("free_mode").duplicate(false) as ChapterDef
	ch.carry_budget = BUDGET
	return ch


static func _start(c: Dictionary, ch: ChapterDef, value: int, raw: Dictionary = {}) -> RunState:
	var res := Mod06Run.start(ch, SEED, c.items, c.enemies, c.sets, Mod06Config.from(raw), {"module_inputs": {CountdownModule.ID: {"carry_value": value}}})
	var run: RunState = res.run
	run.pick_spawn(run.map.entry_ids[0])
	return run


static func _clock(run: RunState, raw: Dictionary = {}, save: String = "S1", book: Dictionary = {}) -> Mod126Clock:
	return M.new(run, Mod06Config.from(raw), save, book)


## 原地耗时，照 NodeEvents 的做法：先走时钟，再发 waited（RunState 接成 stepped）
static func wait(run: RunState, n: int) -> void:
	run.travel.wait(n, &"event")
	run.events.waited.emit(run.current_node(), n)


static func run_preview(t: TestCase) -> void:
	t.begin("MOD-126 · 预览：刚好达标、差一点、超一档、超多档；与开局实扣一致；关预算只把有效值归零、倒计时留着")
	var c := T06._content()
	var ch := budget_chapter()
	for row in [[BUDGET, 0, 60], [BUDGET + 49, 0, 60], [BUDGET + 50, 1, 59], [900, 8, 52]]:
		var v: int = row[0]
		var p := M.preview(ch, &"", v, Mod06Config.from({}))
		t.eq([p["penalty"], p["limit"], p["closes_at"]], [row[1], row[2], int(row[2]) >> 1], "value %d: penalty %d" % [v, row[1]])
		var run := _start(c, ch, v)
		var k := _clock(run)
		k.bind(v, p)
		var chk := k.check()
		t.eq([chk["ok"], chk["diffs"], chk["read"]["limit"], chk["read"]["closes_at"]], [true, [], row[2], int(row[2]) >> 1], "value %d: started run matches preview" % v)
	var off := M.preview(ch, &"", 900, Mod06Config.from({"map.budget": false}))
	t.eq([off["real"], off["effective"], off["penalty"], off["limit"]], [900, 0, 0, 60], "budget off: real kept, effective 0, countdown kept")
	var r_off := _start(c, ch, 900, {"map.budget": false})
	var ko := _clock(r_off, {"map.budget": false})
	ko.bind(900, off)
	t.eq([ko.check()["ok"], ko.read()["real"], ko.read()["effective"], ko.read()["limit"]], [true, 900, 0, 60], "budget off run: real 900 on record, module sees 0")
	var none := M.preview(ch, &"", 900, Mod06Config.from({"map.countdown": false}))
	t.eq([none["countdown"], none["limit"], none["penalty"], none["closes_at"]], [false, 0, 0, -1], "countdown off: no limit, no penalty, no closing")


static func run_walk(t: TestCase) -> void:
	t.begin("MOD-126 · 真走与原地耗时按累计取整扣步；落在关门点提醒一次、跨过不提醒；到零只结一次")
	var c := T06._content()
	var run := _start(c, T06._ch("free_mode"), 0)
	var k := _clock(run)
	k.watch()
	var moves := run.travel.available_moves()
	t.check(not moves.is_empty() and run.step_to(moves[0]), "real step (RunState.step_to)")
	wait(run, 2)
	t.eq([k.rows.size(), k.rows[0]["clock"], k.rows[1]["clock"], k.rows[1]["left"], k.read()["spent"]], [2, 1, 3, 57, 3], "one step + wait 2: spent 3, left 57")
	run.travel.clock.total = 29
	wait(run, 1)
	t.eq([k.read()["left"], k.read()["closed"], k.notices], [30, true, 1], "landing on 30: closed, notice once")
	var c2 := _start(c, T06._ch("free_mode"), 0)
	var k2 := _clock(c2)
	k2.watch()
	c2.travel.clock.total = 27
	wait(c2, 1)
	wait(c2, 4)
	t.eq([k2.rows[-1]["crossed"], k2.read()["closed"], k2.notices], [true, true, 0], "jump 32 → 28 over the half: closed, but the original notice is skipped")
	wait(c2, 40)
	wait(c2, 5)
	t.eq([k2.ends, String(c2.end_reason)], [[[RunState.Phase.DEFEATED, "time_out"]], "time_out"], "reaching zero ends the run once")
	var rows := k2.rows.size()
	wait(c2, 3)
	t.eq([k2.ends.size(), k2.rows.size() - rows], [1, 1], "more waiting after the end: no second end")
	k.unwatch()
	k2.unwatch()


static func run_off(t: TestCase) -> void:
	t.begin("MOD-126 · 关倒计时：不装模块、不关点、不罚步、不超时，行动时钟照走；关预算：带多少都不罚步")
	var c := T06._content()
	var ch := budget_chapter()
	var run := _start(c, ch, 900, {"map.countdown": false})
	var k := _clock(run, {"map.countdown": false})
	k.watch()
	for i in 10:
		wait(run, 10)
	var r := k.read()
	t.eq([r["installed"], r["countdown"], r["clock"], r["closing"], r["left"], k.ends, run.phase], [false, false, 100, -1, -1, [], RunState.Phase.ON_MAP],
		"countdown off: 100 actions, nothing closes, no time out")
	var b := _start(c, ch, 900, {"map.budget": false})
	var kb := _clock(b, {"map.budget": false})
	t.eq([kb.read()["limit"], kb.read()["effective"], kb.read()["closes_at"]], [60, 0, 30], "budget off: full 60, closing at 30")
	k.unwatch()


static func run_load(t: TestCase) -> void:
	t.begin("MOD-126 · 跨档恢复：已扣步数、剩余与已标关门点照旧；真实带入值随账本；同一趟换值拒")
	var c := T06._content()
	var ch := budget_chapter()
	var run := _start(c, ch, 900)
	var k := _clock(run)
	k.bind(900, M.preview(ch, &"", 900, Mod06Config.from({})))
	wait(run, 7)
	var before := k.read()
	var snap: Dictionary = run.module_inputs[Mod06Run.INPUT]
	var back := RunState.from_dict(run.to_dict(), ch, c.items, c.enemies, c.sets)
	Mod06Run.restore(back, snap)
	var k2 := _clock(back, {}, "S1", Run.restore(Run.save(k.book)))
	var after := k2.read()
	for key in ["clock", "spent", "left", "limit", "effective", "real", "closing", "closes_at", "would_mark", "closed"]:
		t.eq(after[key], before[key], "after load: %s" % key)
	t.eq([k2.check()["ok"], k2.bind(900, {})["why"], k2.bind(800, {})["why"]], [true, "", M.X_BOUND], "same trip: same value replays, other value refused")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
