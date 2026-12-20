extends RefCounted

# 测试：酒类食物对暴击轴（crit_chance / crit_damage）的影响与 opening_trace 对照
const H = preload("res://tests/run/test_event_layer.gd")
const F = preload("res://tests/run/test_food_eat_458.gd")
const Trace = preload("res://core/run/mod_659/opening_trace.gd")
const Ref = preload("res://core/run/mod_659/wine_axes.gd")

const AXES: Array[String] = ["crit_chance", "crit_damage"]
const BASE: Dictionary = {"crit_chance": 2, "crit_damage": 3}
const FOOD_PER: Dictionary = {"crit_chance": 5, "crit_damage": 4}
const PCT_PER: Dictionary = {"crit_chance": 5, "crit_damage": 20}
const MAX_TICKS: int = 64


# 测试入口
static func run_wine(t: TestCase) -> void:
	t.begin("mod_659_wine_axes")
	var r: Dictionary = collect(659)
	t.check(bool(r.get("ok", false)), "wine axes: %s" % str(r.get("first_diff", "")))
	var rows: Array = r.get("rows", []) as Array
	t.check(rows.size() >= 8, "wine axes 行数不足: %d" % rows.size())


# 收集全部阶段结果
static func collect(seed_value: int) -> Dictionary:
	var ctx: Dictionary = {"errors": [], "rows": []}
	var run: RunState = H._start(H._content(), seed_value)
	if run == null:
		(ctx["errors"] as Array).append("run 创建失败")
	else:
		if run.phase == RunState.Phase.PICK_SPAWN and not run.map.entry_ids.is_empty():
			run.pick_spawn(run.map.entry_ids[0])
		_body(ctx, run, seed_value)
		# 所有路径统一释放
		run.dispose()
	var errors: Array = ctx["errors"] as Array
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"rows": ctx["rows"],
		"first_diff": str(errors[0]) if not errors.is_empty() else "",
		"seed": seed_value,
	}


# 主体流程，失败时提前返回，由 collect 负责释放
static func _body(ctx: Dictionary, run: RunState, seed_value: int) -> void:
	# 保留背包格，清掉其余装备
	var existing: Array = run.board.items().duplicate()
	for inst_v: Variant in existing:
		var inst: ItemInstance = inst_v as ItemInstance
		if inst != null and not run.board.acts_as_bag(inst.def):
			run.board.remove(inst.uid)
	var sword: ItemInstance = F._add(run, &"shortsword")
	var wine: ItemInstance = F._add(run, &"fruit_wine")
	if sword == null or wine == null:
		_err(ctx, "添加物品失败")
		return
	if not run.board.has_item(sword.uid) or not run.board.has_item(wine.uid):
		_err(ctx, "棋盘缺少新增物品")
		return
	# 人工来源：基础暴击轴
	var altar := AltarModule.of(run)
	if altar == null or FoodModule.of(run) == null:
		_err(ctx, "缺少进食或祭坛服务")
		return
	altar.shift_axis(&"crit_chance", 2)
	altar.shift_axis(&"crit_damage", 3)

	# 参考快照的保护性检查
	_ref_checks(ctx, run, "food_on")

	# 阶段：仅携带，不生效
	_stage(ctx, run, sword.uid, seed_value, "carrying", 0)

	# 阶段：吃下第一杯
	var food: FoodModule = FoodModule.of(run)
	var res1: Variant = food.eat(wine)
	if not (res1 is Dictionary):
		_err(ctx, "eat 未返回 Dictionary")
		return
	if run.board.has_item(wine.uid):
		_err(ctx, "eat 后酒仍在棋盘")
	var ents: Array = _entries(run)
	if ents.is_empty():
		_err(ctx, "eat 后无食物条目")
		return
	var left0: int = _left(ents[0])
	if left0 < 5 or left0 > 7:
		_err(ctx, "entries[0].left 越界: %d" % left0)
	_stage(ctx, run, sword.uid, seed_value, "eat_1", 1)

	# 阶段：推进 3 次
	for i: int in 3:
		food.tick()
	_stage(ctx, run, sword.uid, seed_value, "tick_3", 1)

	# 阶段：吃下第二杯新酒
	var wine2: ItemInstance = F._add(run, &"fruit_wine")
	if wine2 == null or not run.board.has_item(wine2.uid):
		_err(ctx, "第二杯酒添加失败")
		return
	var res2: Variant = food.eat(wine2)
	if not (res2 is Dictionary):
		_err(ctx, "第二次 eat 未返回 Dictionary")
		return
	if run.board.has_item(wine2.uid):
		_err(ctx, "第二次 eat 后酒仍在棋盘")
	if _entries(run).size() != 2:
		_err(ctx, "应有两个生效条目: %d" % _entries(run).size())
	_stage(ctx, run, sword.uid, seed_value, "eat_2", 2)

	# 阶段：禁用食物模块，条目保留但不计入
	var held := food.entries.duplicate(true)
	run.set_module_enabled(&"food", false)
	if not food.paused or held != food.entries:
		_err(ctx, "暂停状态或条目异常")
	if _entries(run).size() != 2:
		_err(ctx, "禁用后条目未保留: %d" % _entries(run).size())
	_stage(ctx, run, sword.uid, seed_value, "disabled", 0)
	_ref_checks(ctx, run, "food_off")

	# 阶段：重新启用
	run.set_module_enabled(&"food", true)
	if _entries(run).size() != 2:
		_err(ctx, "重新启用后条目数异常: %d" % _entries(run).size())
	_stage(ctx, run, sword.uid, seed_value, "reenabled", 2)

	# 阶段：推进到第一条过期
	food = FoodModule.of(run)
	var guard: int = 0
	while _entries(run).size() >= 2 and guard < MAX_TICKS:
		food.tick()
		guard += 1
	if _entries(run).size() != 1:
		_err(ctx, "首条过期后条目数异常: %d" % _entries(run).size())
		return
	_stage(ctx, run, sword.uid, seed_value, "first_expired", 1)

	# 阶段：推进到全部过期
	guard = 0
	while not _entries(run).is_empty() and guard < MAX_TICKS:
		food.tick()
		guard += 1
	if not _entries(run).is_empty():
		_err(ctx, "条目未全部过期: %d" % _entries(run).size())
		return
	_stage(ctx, run, sword.uid, seed_value, "all_expired", 0)


# 参考模块的空输入与跳过检查
static func _ref_checks(ctx: Dictionary, run: RunState, tag: String) -> void:
	var a: Variant = Ref.snapshot(null, {})
	if not (a is Dictionary) or bool((a as Dictionary).get("ok", true)):
		_err(ctx, "[%s] snapshot(null) 应 ok=false" % tag)
	var b: Variant = Ref.snapshot(run, {}, false)
	if not (b is Dictionary) or not bool((b as Dictionary).get("skipped", false)):
		_err(ctx, "[%s] snapshot(run,{},false) 应 skipped" % tag)


# 捕获单个阶段并核对数值
static func _stage(ctx: Dictionary, run: RunState, uid: int, seed_value: int, stage: String, n: int) -> void:
	var cap_v: Variant = Trace.capture(run, uid, seed_value)
	if not (cap_v is Dictionary):
		_err(ctx, "[%s] capture 非 Dictionary" % stage)
		return
	var cap: Dictionary = cap_v as Dictionary
	var ref_v: Variant = cap.get("reference", {})
	var reference: Dictionary = (ref_v as Dictionary) if ref_v is Dictionary else {}
	var frames_v: Variant = cap.get("frames", [])
	var frames: Array = (frames_v as Array) if frames_v is Array else []
	# 行数据不含 UID
	(ctx["rows"] as Array).append({
		"stage": stage,
		"n": n,
		"ok": bool(cap.get("ok", false)),
		"errors": (cap.get("errors", []) as Array).duplicate(true) if cap.get("errors", []) is Array else [],
		"reference": reference.duplicate(true),
		"frame_count": frames.size(), "frames": frames.duplicate(true),
		"entries": _entries(run).size(),
	})
	if not bool(cap.get("ok", false)):
		_err(ctx, "[%s] capture ok=false: %s" % [stage, str(cap.get("errors", []))])
	if frames.size() != 4:
		_err(ctx, "[%s] frames=%d 应为 4" % [stage, frames.size()])
	for axis: String in AXES:
		var ax: Dictionary = {}
		for field: String in ["base", "food", "total", "delta_pct"]:
			ax[field] = reference.get(field, {}).get(axis, null)
		var base: float = float(BASE[axis])
		var fd: float = float(int(FOOD_PER[axis]) * n)
		var pct: float = float(int(PCT_PER[axis]) * n)
		_num(ctx, stage, axis, "base", ax.get("base", null), base)
		_num(ctx, stage, axis, "food", ax.get("food", null), fd)
		_num(ctx, stage, axis, "total", ax.get("total", null), base + fd)
		_num(ctx, stage, axis, "delta_pct", ax.get("delta_pct", null), pct)
		if not bool(reference.get("matched", false)):
			_err(ctx, "[%s] %s matched=false" % [stage, axis])


# 数值比对
static func _num(ctx: Dictionary, stage: String, axis: String, key: String, got: Variant, want: float) -> void:
	if not (got is int or got is float):
		_err(ctx, "[%s] %s.%s 非数值: %s" % [stage, axis, key, str(got)])
		return
	if not is_equal_approx(float(got), want):
		_err(ctx, "[%s] %s.%s=%s 期望 %s" % [stage, axis, key, str(got), str(want)])


# 读取食物条目
static func _entries(run: RunState) -> Array:
	var food := run.modules.get(FoodModule.ID) as FoodModule
	if food == null:
		return []
	return food.entries


# 读取条目剩余回合
static func _left(e: Variant) -> int:
	if e is Dictionary:
		return int((e as Dictionary).get("left", -1))
	if e is Object:
		var l: Variant = (e as Object).get("left")
		return int(l) if l != null else -1
	return -1


# 记录错误
static func _err(ctx: Dictionary, msg: String) -> void:
	(ctx["errors"] as Array).append(msg)
