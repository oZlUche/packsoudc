## MOD-590：侵蚀预告里可命中物品与到限损毁的可能性。小集合枚举所有命中次序对推导；真实对局逐项对 ActionPreview；
## 真实落点另跑（多个随机流种子，只看落点在不在推导的范围里，不用它推断必然）；重复预览前后背包、层数、随机流不变。
extends RefCounted

const L := preload("res://core/run/mod_590/mod590_loss_range.gd")
const A9 := preload("res://tests/run/test_ten_ascensions_320.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


static func run_enumerate(t: TestCase) -> void:
	t.begin("MOD-590 · 小集合枚举所有命中次序：落层数唯一，最少 / 最多毁几件与推导一致")
	var sets := [[], [1], [3], [1, 1], [2, 3], [1, 2, 3], [3, 3, 1], [2, 2], [1, 1, 3]]
	var total := 0
	for s in sets:
		var lefts: Array[int] = []
		lefts.assign(s)
		for hits in range(0, 8):
			var e := L.enumerate(lefts, hits)
			var lost: Array = e["lost"]
			var land: Array = e["landed"]
			total += int(e["orders"])
			t.eq(land.size(), 1, "%s 打 %d：落层数与次序无关" % [str(s), hits])
			t.eq(int(land[0]), L.landed(lefts, hits), "%s 打 %d：落层" % [str(s), hits])
			t.eq(int(lost[0]), L.min_lost(lefts, hits), "%s 打 %d：最少毁" % [str(s), hits])
			t.eq(int(lost[lost.size() - 1]), L.max_lost(lefts, hits), "%s 打 %d：最多毁" % [str(s), hits])
			for k in range(int(lost[0]), int(lost[lost.size() - 1]) + 1):
				t.check(lost.has(k), "%s 打 %d：%d 件这个数确实有次序走得到" % [str(s), hits, k])
	t.check(total > 500, "枚举的次序条数 %d" % total)


## 一局进阶九，背包只留包，再放 [param counts] 件（同一个定义，层数各是多少；-1 = 钉住不合格）。
## 起点挪到一个够深的点，旁边一个也够深：{run, path, def}
static func make(c, counts: Array, seed_: int = 7) -> Dictionary:
	var run: RunState = A9._a9_run(c, seed_)
	if run == null or run.travel.erosion == null:
		return {}
	if run.phase == RunState.Phase.PICK_SPAWN:
		run.pick_spawn(run.map.entry_ids[0])
	for inst in run.board.items():
		if not (inst as ItemInstance).def.is_bag:
			run.board.remove((inst as ItemInstance).uid)
	if run.board.items().is_empty():
		for id in c.items.ids():
			var bd: ItemDef = c.items.get_def(id)
			if bd.is_bag and run.board.try_add(ItemInstance.create(bd, 0), true):
				break
	var def: ItemDef = A9._plain_def(c)
	for n in counts:
		var inst := ItemInstance.create(def, 0)
		if int(n) > 0:
			inst.state[ItemErosion.KEY] = int(n)
			inst.state[ItemErosion.LIMIT_KEY] = 3
		if not run.board.try_add(inst, true):
			return {}
		if int(n) < 0:
			inst.state[ItemInstance.PINNED_KEY] = true     # 放上去之后再钉（钉住的放不进 try_add）
	var field := run.travel.erosion
	field.eroded_bands = field.max_band
	field.next_at_action = 1 << 30
	var need := _layer_effect(run).from_depth
	for id in run.map.node_ids():
		var a := run.map.get_node(id)
		if field.depth_of(a) < need:
			continue
		for nb in run.map.neighbors(id):
			if field.depth_of(run.map.get_node(nb)) >= need:
				run.travel.current_id = id
				return {"run": run, "path": [nb] as Array[int], "back": [nb, id] as Array[int], "def": def}
	return {}


static func _layer_effect(run: RunState) -> ErodeItemLayer:
	for e in run.travel.erosion.mechanic.effects:
		if e is ErodeItemLayer:
			return e
	return null


static func _check(t: TestCase, tag: String, run: RunState, path: Array[int], layer: StringName, loss: StringName, want_diff: Array) -> Dictionary:
	var mine := L.of(run, path)
	var pv := ActionPreview.of(run, path)
	t.eq(String(mine["layer_class"]), String(layer), "%s：层 %s" % [tag, L.LABEL[layer]])
	t.eq(String(mine["loss_class"]), String(loss), "%s：毁 %s" % [tag, L.LABEL[loss]])
	var diffs := L.compare(mine, pv)
	var kinds: Array = diffs.map(func(d: Dictionary) -> String: return String(d["kind"]))
	t.eq(str(kinds), str(want_diff), "%s：与预告的差异 %s" % [tag, str(kinds)])
	return mine


static func run_preview_cases(t: TestCase) -> void:
	t.begin("MOD-590 · 真实对局逐项对 ActionPreview：空池、全不合格、唯一差一层、混合余量、同定义不同实例、损毁后候选变化")
	var c = NodeScreens._content()
	var d := make(c, [])
	if d.is_empty():
		t.check(false, "进阶九开局、找到够深的相邻两点")
		return
	_check(t, "空池", d["run"], d["path"], L.NONE, L.NONE, ["合格池空，预告仍说侵蚀"])
	d = make(c, [-1, -1])
	_check(t, "全不合格（钉住）", d["run"], d["path"], L.NONE, L.NONE, ["合格池空，预告仍说侵蚀"])
	d = make(c, [2])
	var m := _check(t, "唯一差一层", d["run"], d["path"], L.SURE, L.SURE, ["累层到限，预告不提损毁"])
	t.eq(str(m["cumulative"]), str([1, 1]), "唯一差一层：必毁 1 件")
	d = make(c, [0, 1, 2])
	m = _check(t, "混合余量", d["run"], d["path"], L.SURE, L.MAYBE, ["累层到限，预告不提损毁"])
	t.eq(str(m["cumulative"]), str([0, 1]), "混合余量：0～1 件")
	d = make(c, [0, 0])
	m = _check(t, "同定义两件都没层", d["run"], d["path"], L.SURE, L.NONE, [])
	var uids: Array = (m["pool"] as Array).map(func(s: Dictionary) -> int: return int(s["uid"]))
	t.check(uids.size() == 2 and uids[0] != uids[1], "同定义不同实例各算一件")
	d = make(c, [2, 2])
	m = _check(t, "同定义两件都差一层", d["run"], d["path"], L.SURE, L.SURE, ["累层到限，预告不提损毁"])
	d = make(c, [2, 1])
	m = _check(t, "走两步：损毁后候选变化", d["run"], d["back"], L.SURE, L.SURE, ["累层到限，预告不提损毁"])
	t.eq(str(m["cumulative"]), str([1, 1]), "两击、差 1 和差 2：正好毁 1 件（第二击落在剩下那件上不够毁）")
	d = make(c, [1, 1])
	m = _check(t, "两件各差两层走两步", d["run"], d["back"], L.SURE, L.MAYBE, ["累层到限，预告不提损毁"])
	t.eq(str(m["cumulative"]), str([0, 1]), "两击各打一件就不毁，同打一件就毁")
	d = make(c, [2])
	m = L.of(d["run"], [] as Array[int], 3)
	t.eq(String(m["layer_class"]), String(L.NONE), "原地耗时：待着不算走进")
	t.eq(L.compare(m, ActionPreview.waiting(d["run"], 3)).size(), 0, "原地耗时与预告一致")


static func run_gates(t: TestCase) -> void:
	t.begin("MOD-590 · 概率小于 1 记可能；直接损毁和累层同路记信息不足；侵蚀暂停一个点都不结算")
	var c = NodeScreens._content()
	var d := make(c, [2])
	if d.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = d["run"]
	var mech := run.travel.erosion.mechanic.duplicate() as ErosionMechanic     # 机制是难度定义里共用的，改副本
	run.travel.erosion.mechanic = mech
	var copy := _layer_effect(run).duplicate() as ErodeItemLayer
	copy.chance = 0.5
	var effects: Array[ErosionEffect] = []
	for e in mech.effects:
		effects.append(copy if e is ErodeItemLayer else e)
	mech.effects = effects
	_check(t, "概率 0.5", run, d["path"], L.MAYBE, L.MAYBE, ["累层到限，预告不提损毁"])
	var dmg := ErodeDamageItem.new()
	dmg.pick = ErodeDamageItem.Pick.RANDOM
	effects.append(dmg)
	mech.effects = effects
	var m := _check(t, "加一条直接损毁", run, d["path"], L.UNKNOWN, L.SURE, ["信息不足"])
	t.eq(str(m["direct"]), str([1, 1]), "直接损毁：棋盘上有东西，必毁 1 件")
	d = make(c, [2])
	run = d["run"]
	run.set_module_enabled(&"erosion", false)
	if run.travel.erosion == null:
		_check(t, "关掉侵蚀模块（侵蚀场拿掉了）", run, d["path"], L.NONE, L.NONE, [])
	elif run.travel.erosion.paused():
		_check(t, "侵蚀暂停", run, d["path"], L.NONE, L.NONE, ["侵蚀暂停，预告仍说侵蚀"])
	else:
		t.check(false, "关侵蚀模块没有效果")


static func run_unchanged(t: TestCase) -> void:
	t.begin("MOD-590 · 重复预览：背包、层数、地上、随机流计数、所在点、行动点前后不变")
	var c = NodeScreens._content()
	var d := make(c, [2, 1, 0])
	if d.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = d["run"]
	run.rng.next(&"erosion")
	var before := L.snap(run)
	var first := L.of(run, d["back"])
	for i in 3:
		ActionPreview.of(run, d["back"])
		var again := L.of(run, d["back"])
		t.eq(str(again["cumulative"]), str(first["cumulative"]), "第 %d 次重复结果一样" % (i + 2))
	t.eq(str(L.snap(run)), str(before), "预览前后状态一样")


## 真实落点：同样的局面，换随机流种子真走，看毁的件数、落的层数在推导范围里
static func real_landing(c, counts: Array, use_back: bool, trials: int) -> Dictionary:
	var hist := {}
	var lands := {}
	var range_ := []
	var layer_range := []
	var outside := 0
	for k in trials:
		var d := make(c, counts)
		if d.is_empty():
			return {}
		var run: RunState = d["run"]
		run.rng = RunRNG.new(9000 + k)
		var path: Array[int] = d["back"] if use_back else d["path"]
		var mine := L.of(run, path)
		range_ = mine["cumulative"]
		layer_range = mine["layer"]
		var layers0 := 0
		for s in mine["pool"]:
			layers0 += int(s["count"])
		var lost := [0]
		run.item_destroyed.connect(func(_i: ItemInstance, _why: StringName): lost[0] += 1)
		var at := run.travel.current_id
		for to in path:
			run.travel.apply(MapNavigator.resolve_step(run.map, at, to))
			at = to
		var layers1 := 0
		for s in L.slots(run, 3):
			layers1 += int(s["count"])
		var landed: int = layers1 - layers0 + lost[0] * 3     # 毁掉的件：之前的层在 layers0 里，加上的层 = 上限 − 之前
		hist[lost[0]] = int(hist.get(lost[0], 0)) + 1
		lands[landed] = true
		if lost[0] < int(range_[0]) or lost[0] > int(range_[1]):
			outside += 1
		run.dispose()
	return {"hist": hist, "range": range_, "layer": layer_range, "lands": lands.keys(), "outside": outside}


## 真实落点的几种局面：[层数, 走两步?]
const CASES := [[[2, 1], true], [[0, 1, 2], false], [[2, 2], true], [[1, 1], true], [[2, 0], true]]


static func run_real_landing(t: TestCase) -> void:
	t.begin("MOD-590 · 真实落点另跑：10 个随机流种子真走，毁的件数在推导范围里；有限种子不推断必然")
	var c = NodeScreens._content()
	for row in CASES:
		var r := real_landing(c, row[0], row[1], 10)
		if r.is_empty():
			t.check(false, "%s 开局" % str(row[0]))
			continue
		t.eq(int(r["outside"]), 0, "%s：落点全在 %s 里（分布 %s）" % [str(row[0]), str(r["range"]), str(r["hist"])])
		t.eq(str(r["lands"]), str([int(r["layer"][0])]), "%s：落层与推导一致" % str(row[0]))
