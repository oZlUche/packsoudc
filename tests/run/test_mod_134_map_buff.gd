## MOD-134 地图增益授予与过期（[Mod134Buffs] [Mod134Run]），真实 RunState（free_mode）与真实增益定义（「虚弱」走 5 步、一条整局的地图增益）：
## 不同来源同名连续授予都算（第二次刷新），同一来源重放不刷新；移除；最后一步到期；整局条目不走表；
## 暂停：条目在、时限不走、不生效，恢复不重授不补扣；开局关：不碰时钟、口粮与营地餐食；两轮存读。每项与不经封装的原模块对照。
extends RefCounted

const M := preload("res://core/run/mod_134/mod134_buffs.gd")
const Run := preload("res://core/run/mod_134/mod134_run.gd")

const WEAK := &"weakened"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["buffs"])


static func _start(c: TestSupport.Content, flags: Dictionary = {}) -> RunState:
	for seed_ in range(1, 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], c.buffs,
			[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: flags})
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			return s
	return null


## 一条整局的地图增益（按 id 排序取第一条）
static func _forever(c: TestSupport.Content) -> StringName:
	var ids: Array = c.buffs.keys()
	ids.sort()
	for id in ids:
		var d: RunBuffDef = c.buffs[id]
		if d.is_map() and d.duration_steps <= 0:
			return id
	return &""


static func wait(s: RunState, n: int = 1) -> void:
	s.travel.wait(n, &"event")
	s.events.waited.emit(s.current_node(), n)


## 剩几步（暂停时也读模块里的条目；不在 = 0）
static func _left(s: RunState, bid: StringName) -> int:
	var m := s.modules.get(BuffModule.ID, null) as BuffModule
	for e in (m.entries if m != null else []):
		if String(e["id"]) == String(bid):
			return int(e["left"])
	return 0


static func _k(s: RunState, book: Dictionary = {}) -> Mod134Buffs:
	var k := M.new(s, "S1", book)
	k.watch()
	return k


static func run_grant(t: TestCase) -> void:
	t.begin("MOD-134 · 两个来源同名授予都算、第二次刷新；同一来源重放不刷新；原模块对照")
	var c := _content()
	var s := _start(c)
	var ctl := _start(c)
	var k := _k(s)
	t.eq((c.buffs[WEAK] as RunBuffDef).duration_steps, 5, "weakened lasts 5 steps (data)")
	var r1 := k.grant("evt:a#1", WEAK)
	BuffModule.of(ctl).grant(WEAK)
	t.eq([r1["ok"], r1["kind"], r1["after"]], [true, "new", 5], "source A: new, 5 left")
	wait(s, 2)
	wait(ctl, 2)
	var r2 := k.grant("evt:b#1", WEAK)
	BuffModule.of(ctl).grant(WEAK)
	t.eq([r2["kind"], r2["before"], r2["after"], BuffModule.entries_of(s).size()], ["refresh", 4, 5, 1], "source B, same name: refreshed 4 → 5, one entry (a wait of 2 is one action notice)")
	wait(s, 1)
	wait(ctl, 1)
	var r3 := k.grant("evt:a#1", WEAK)
	t.eq([r3["replay"], _left(s, WEAK)], [true, 4], "source A again: replay, not refreshed (4 left)")
	BuffModule.of(ctl).grant(WEAK)
	t.eq(_left(ctl, WEAK), 5, "control: calling the original twice refreshes again")
	t.eq([k.read()["effective"], k.changes], [["weakened"], 4], "effective def + change events (2 grants, 2 ticks)")
	var bad := k.grant("evt:c#1", &"tech_pack_1")
	t.eq([bad["ok"], bad["why"]], [false, M.X_NOT_MAP], "a meta buff cannot be granted")


static func run_expire_remove(t: TestCase) -> void:
	t.begin("MOD-134 · 最后一步到期记一次；整局条目不走表；按来源移除与重放、本来就不在")
	var c := _content()
	var s := _start(c)
	var k := _k(s)
	var forever := _forever(c)
	t.ne(forever, &"", "a permanent map buff exists (%s)" % forever)
	k.grant("evt:w#1", WEAK)
	k.grant("evt:f#1", forever)
	for i in 4:
		wait(s)
	t.eq([_left(s, WEAK), k.book["expired"]], [1, []], "after 4 steps: 1 left, nothing expired")
	wait(s)
	var rd := k.read()
	t.eq([rd["entries"], rd["effective"], rd["expired"].map(func(e: Dictionary) -> String: return e["id"])],
		[[{"id": String(forever), "left": -1, "state": M.S_PERMANENT}], [String(forever)], ["weakened"]], "last step: weakened expires once; permanent stays")
	for i in 10:
		wait(s)
	t.eq([_left(s, forever), k.book["expired"].size()], [-1, 1], "permanent untouched by 10 more steps")
	var rm := k.remove("evt:r#1", forever)
	var rm2 := k.remove("evt:r#1", forever)
	var miss := k.remove("evt:r#2", WEAK)
	t.eq([rm["ok"], rm2["replay"], miss["why"], k.read()["entries"]], [true, true, M.X_MISSING, []], "remove by source; replay; missing one recorded")


static func run_pause(t: TestCase) -> void:
	t.begin("MOD-134 · 暂停：条目在、不走表、不生效、授予被拒；时钟、口粮与营地餐食照常；恢复不重授不补扣")
	var c := _content()
	var s := _start(c)
	var ctl := _start(c)
	var k := _k(s)
	k.grant("evt:w#1", WEAK)
	BuffModule.of(ctl).grant(WEAK)
	wait(s)
	wait(ctl)
	t.check(s.set_module_enabled(BuffModule.ID, false), "pause map buffs")
	var clock := s.travel.clock.total
	for i in 3:
		wait(s)
	var rd := k.read()
	t.eq([rd["state"], rd["entries"], rd["effective"], k.grant("evt:x#1", WEAK)["why"]], [M.S_PAUSED, [{"id": "weakened", "left": 4, "state": M.S_PAUSED}], [], M.X_PAUSED],
		"paused: entry kept at 4, not effective, new grant refused")
	t.eq([s.travel.clock.total - clock, FoodModule.of(s) != null, JSON.stringify(s.module(&"meal").to_dict() if s.module(&"meal") != null else {})],
		[3, true, JSON.stringify(ctl.module(&"meal").to_dict() if ctl.module(&"meal") != null else {})], "clock moved 3, food module on, meal state same as control")
	t.check(s.set_module_enabled(BuffModule.ID, true), "resume")
	t.eq([_left(s, WEAK), k.read()["effective"], k.book["grants"].size()], [4, ["weakened"], 1], "resume: same 4 left, effective again, no re-grant")
	wait(s)
	t.eq(_left(s, WEAK), 3, "next step after resume: one tick only")
	var off := _start(c, {"buff": false})
	var ko := _k(off)
	var oc := off.travel.clock.total
	wait(off, 2)
	t.eq([ko.state(), ko.grant("evt:w#1", WEAK)["why"], off.travel.clock.total - oc, FoodModule.of(off) != null], [M.X_OFF, M.X_OFF, 2, true], "off from the start: nothing installed, clock and food untouched")


static func run_load(t: TestCase) -> void:
	t.begin("MOD-134 · 两轮存读：条目与剩余步数、到期记录、按来源回执照旧；读档后同一来源仍是重放；接着走与对照一致")
	var c := _content()
	var s := _start(c)
	var k := _k(s)
	k.grant("evt:w#1", WEAK)
	k.grant("evt:f#1", _forever(c))
	wait(s, 2)
	var cur := s
	var kk := k
	var view := k.read()
	for rnd in 2:
		var back := RunSave.from_text(RunSave.to_text(cur), c.items, c.enemies, c.sets)
		back.buff_defs = c.buffs
		var k2 := _k(back, Run.restore(JSON.parse_string(JSON.stringify(Run.save(kk.book)))))
		t.eq(JSON.stringify(k2.read()), JSON.stringify(view), "round %d: same entries and expiry after load" % (rnd + 1))
		var again := k2.grant("evt:w#1", WEAK)
		t.eq([again["replay"], _left(back, WEAK)], [true, 4], "round %d: same source replays after load" % (rnd + 1))
		cur = back
		kk = k2
	for i in 3:
		wait(cur)
	t.eq([_left(cur, WEAK), kk.book["expired"]], [1, []], "after two loads: 1 left after 3 more notices")
	wait(cur)
	t.eq([_left(cur, WEAK), kk.book["expired"].map(func(e: Dictionary) -> String: return e["id"])], [0, ["weakened"]], "the 5th notice expires it, as without saving")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
