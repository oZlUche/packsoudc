## MOD-137 营地餐食的局内饱腹与负重宽限（[Mod137Meal] [Mod137Run]），真实 RunState（free_mode）+ 真实食材汇总（酸麦：负重 +1、饱腹 5；
## 蜜瓜：回血 +5）由 Canteen.meal_of 算出带入：出生不扣、首次进入扣 1、回头与原地耗时不扣；剩 1 提醒一次；归零结束一次，
## 回血与编译里的【回春】立即没了、负重 +1 留到下一个新点；归零前后各存读一次，接着走与不存档对照一致；
## 单关餐食：不扣、不生效，口粮与科技负重照常；恢复不重吃不补发。
extends RefCounted

const M := preload("res://core/run/mod_137/mod137_meal.gd")
const Run := preload("res://core/run/mod_137/mod137_run.gd")

const POT: Array[StringName] = [&"sour_wheat", &"honeydew"]


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["buffs"])


static func _meal(c: TestSupport.Content) -> Dictionary:
	var items: Array = []
	for id in POT:
		items.append(ItemInstance.create(c.items.get_def(id)))
	return Canteen.meal_of(items)


static func _start(c: TestSupport.Content, flags: Dictionary = {}, fed := true, meta: Array[StringName] = []) -> RunState:
	var inputs := {RunState.SWITCH_INPUT: flags}
	if fed:
		inputs[MealModule.ID] = {"meal": _meal(c), "warn_at": Canteen.load_rules().warn_at}
	for seed_ in range(1, 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], c.buffs,
			meta, null, [], null, {}, &"", inputs)
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			return s
	return null


static func _k(s: RunState, book: Dictionary = {}) -> Mod137Meal:
	var k := M.new(s, "S1", book)
	k.watch()
	return k


## 走到一个没去过的相邻点（按 id 最小）
static func fresh(s: RunState) -> bool:
	var moves := s.travel.available_moves()
	moves.sort()
	for id in moves:
		if not s.map.get_node(id).is_visited():
			s.events.pending = {}
			s.events.pending_battle = {}
			return s.step_to(id)
	return false


static func back(s: RunState) -> bool:
	s.events.pending = {}
	s.events.pending_battle = {}
	return s.step_to(s.travel.history[s.travel.history.size() - 2])


static func wait(s: RunState, n: int) -> void:
	s.travel.wait(n, &"event")
	s.events.waited.emit(s.current_node(), n)


static func _regen(s: RunState) -> int:
	return int(s.compile_player().axes.get(StatAxes.REGEN_HP, 0))


static func run_walk(t: TestCase) -> void:
	t.begin("MOD-137 · 出生、首次进入、回头、原地耗时、提醒、归零、下个新点：饱腹、提醒与结束各一次、负重卸除时机、回血编译")
	var c := _content()
	var s := _start(c)
	var bare := _start(c, {}, false)
	var k := _k(s)
	var m0 := _meal(c)
	t.eq([m0["satiety"], m0["count"], float(m0["flat"].get("carry", 0)), float(m0["flat"].get("regen_hp", 0))], [5, 2, 1.0, 5.0], "pot from real ingredients: satiety 5, carry +1, regen +5")
	var base_carry := bare.buff_context().carry_capacity_bonus
	var r := k.read()
	t.eq([r["state"], r["satiety"], r["carry_bonus"] - base_carry, _regen(s) - _regen(bare)], [M.S_FED, 5, 1, 5], "spawn: not counted, carry +1, regen axis +5")
	wait(s, 2)
	t.eq(k.read()["satiety"], 5, "wait 2 on the spot: no change")
	for i in 3:
		fresh(s)
	t.eq(k.read()["satiety"], 2, "three new points: 2 left")
	back(s)
	t.eq([k.read()["satiety"], k.book["rows"][-1]["first"]], [2, false], "walking back: no change")
	fresh(s)
	t.eq([k.read()["satiety"], k.book["warns"]], [1, 1], "1 left: warned once")
	fresh(s)
	r = k.read()
	t.eq([r["state"], r["satiety"], k.book["ends"], r["carry_bonus"] - base_carry, r["regen"], _regen(s) - _regen(bare)], [M.S_GRACE, 0, 1, 1, [0.0, 0.0], 0],
		"zero: ended once, regen gone now, carry +1 kept (grace)")
	back(s)
	t.eq([k.read()["state"], k.read()["carry_bonus"] - base_carry], [M.S_GRACE, 1], "walking back to an old point: grace stays")
	fresh(s)
	t.eq([k.read()["state"], k.read()["carry_bonus"] - base_carry], [M.S_HUNGRY, 0], "next new point: carry bonus removed")
	fresh(s)
	t.eq([k.book["warns"], k.book["ends"], k.spent(), k.book["dups"]], [1, 1, 5, 0], "more new points: still one warning, one end, 5 spent")


static func _reload(cur: RunState, c: TestSupport.Content, kk: Mod137Meal) -> Array:
	var back_run := RunSave.from_text(RunSave.to_text(cur), c.items, c.enemies, c.sets)
	back_run.buff_defs = c.buffs
	var k2 := _k(back_run, Run.restore(JSON.parse_string(JSON.stringify(Run.save(kk.book)))))
	return [back_run, k2]


static func run_load(t: TestCase) -> void:
	t.begin("MOD-137 · 归零前、宽限中各存读一次（各两轮）：饱腹、提醒、宽限与生效加成照旧，不重算不重扣；接着走与不存档一致")
	var c := _content()
	var s := _start(c)
	var ctl := _start(c)
	var k := _k(s)
	var kc := _k(ctl)
	for x in [s, ctl]:
		for i in 4:
			fresh(x)
	var cur := s
	var kk := k
	for stage in ["before zero", "in grace"]:
		for rnd in 2:
			var view := kk.read()
			var pair := _reload(cur, c, kk)
			cur = pair[0]
			kk = pair[1]
			t.eq([kk.read(), kk.book["warns"], kk.book["ends"]], [view, kc.book["warns"], kc.book["ends"]], "%s, round %d: same state after load" % [stage, rnd + 1])
		fresh(cur)
		fresh(ctl)
		t.eq(kk.read(), kc.read(), "%s: the next new point matches the unsaved run" % stage)
	t.eq([kk.read()["state"], kk.book["ends"]], [M.S_HUNGRY, 1], "after two load stages: hungry, ended once")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")


static func run_pause(t: TestCase) -> void:
	t.begin("MOD-137 · 单关餐食：不扣、不生效；口粮照吃、科技负重照常；恢复不重吃不补发；开局关不碰口粮与科技")
	var c := _content()
	var tech: Array[StringName] = [&"tech_hauling_1"]
	var s := _start(c, {}, true, tech)
	var k := _k(s)
	fresh(s)
	var tech_only := _start(c, {}, false, tech).buff_context().carry_capacity_bonus
	t.check(s.set_module_enabled(MealModule.ID, false), "pause meal")
	var r := k.read()
	t.eq([r["state"], r["satiety"], r["fed"], r["regen"], r["carry_bonus"]], [M.S_PAUSED, 4, false, [0.0, 0.0], tech_only], "paused: 4 kept, no bonus, tech carry still on")
	fresh(s)
	fresh(s)
	t.eq(k.read()["satiety"], 4, "two new points while paused: nothing spent")
	var food := ItemInstance.create(c.items.get_def(&"honeydew"))
	t.check(FoodModule.of(s) != null and s.board.try_add(food, true) and FoodModule.can_eat(s, food), "rations can still be eaten while the meal is paused")
	t.check(s.set_module_enabled(MealModule.ID, true), "resume")
	t.eq([k.read()["state"], k.read()["satiety"], k.read()["carry_bonus"] - tech_only, k.book["start"]["satiety"]], [M.S_FED, 4, 1, 5], "resume: 4 left, not re-eaten, carry back")
	fresh(s)
	t.eq([k.read()["satiety"], k.spent()], [3, 2], "next new point: one more, no catch-up")
	var off := _start(c, {"meal": false}, true, tech)
	var ko := _k(off)
	fresh(off)
	t.eq([ko.state(), FoodModule.of(off) != null, off.buff_context().carry_capacity_bonus], [M.S_OFF, true, tech_only], "meal off from the start: food on, tech carry same")
