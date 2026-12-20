extends RefCounted

const Ref = preload("res://core/run/mod_659/wine_axes.gd")
const AXES: Array[String] = ["crit_chance", "crit_damage"]

# 捕获开局轨迹：两次预览编译 + 两次正式编译，校验轴层数、系统层、物品数值及对照组
static func capture(run: RunState, uid: int, seed_value: int) -> Dictionary:
	var errors: Array[String] = []
	var frames: Array[Dictionary] = []
	var out: Dictionary = {"ok": false, "errors": errors, "reference": {}, "frames": frames}
	if run == null:
		errors.append("run 为空")
		return out
	var altar := AltarModule.of(run)
	if altar == null or run.rng == null:
		errors.append("缺少祭坛或随机流")
		return out
	var rng_before := run.rng.to_dict().duplicate(true)
	var sample := Ref.snapshot(run, altar.axes())
	out["reference"] = sample
	if not sample.get("matched", false):
		errors.append("独立复算与编译输入不一致或服务缺失")
		return out
	var totals: Dictionary = sample["total"]
	var prev_json: Dictionary = {}
	var modes: Array[bool] = [true, true, false, false]
	for i: int in modes.size():
		var preview: bool = modes[i]
		var spec := run.compile_player(preview)
		if spec == null:
			errors.append("编译失败")
			continue
		# 校验轴层数与参考一致
		for axis: String in AXES:
			var want: int = int(totals.get(axis, 0))
			var got: int = int(spec.axes.get(StringName(axis), 0))
			if got != want:
				errors.append("第%d次 %s 层数 %d != %d" % [i, axis, got, want])
		var item: Variant = spec.item_of(uid)
		if item == null or not (item is CompiledItem):
			errors.append("第%d次物品缺失" % i)
			continue
		var rt: CombatantRuntime = CombatantRuntime.from_spec(spec, 0)
		if rt == null:
			errors.append("第%d次运行时创建失败" % i)
			continue
		var before: Dictionary = _record(rt, uid)
		# 独立对照组：临时移除两个轴后构建
		var saved: Dictionary = spec.axes.duplicate(true)
		spec.axes.erase(&"crit_chance")
		spec.axes.erase(&"crit_damage")
		var control: CombatantRuntime = CombatantRuntime.from_spec(spec, 0)
		spec.axes = saved
		if control == null or not (control as Object).has_method("item_stat"):
			errors.append("第%d次对照组创建失败" % i)
		else:
			for axis: String in AXES:
				var sn: StringName = StringName(axis)
				var base: int = int(control.item_stat(uid, sn))
				var add: int = int(StatMath.from_float(float(int(totals.get(axis, 0))) * float(StatAxes.step_of(sn))))
				var actual: int = rt.item_stat(uid, sn)
				before[axis]["control_pct"] = StatMath.to_float(base) * 100.0
				before[axis]["compiled"] = int(saved.get(sn, 0))
				if rt.axis_system(sn) != int(totals[axis]) or actual != base + add:
					errors.append("第%d次 %s 对照不符 %d != %d" % [i, axis, actual, base + add])
		if not frames.is_empty() and before != frames[0]["before"]:
			errors.append("预览与开战编译数值不一致")
		var frame: Dictionary = {"preview": preview, "before": before}
		if not preview:
			var lrng: RandomNumberGenerator = RandomNumberGenerator.new()
			lrng.seed = seed_value
			var foe: CombatantRuntime = CombatantRuntime.from_spec(spec, 1)
			var ctx: BattleContext = BattleContext.create(rt, foe, lrng) if foe != null else null
			if ctx == null:
				errors.append("第%d次战斗上下文创建失败" % i)
			else:
				ctx.emit(BattleEvent.BATTLE_START, -1, {})
				ctx.drain()
				var after: Dictionary = _record(rt, uid)
				frame["after"] = after
				# 系统层在开战后应保持不变
				for axis: String in AXES:
					var bs: Variant = (before[axis] as Dictionary).get("system")
					var as_: Variant = (after[axis] as Dictionary).get("system")
					if bs != as_ or before[axis]["item_pct"] != after[axis]["item_pct"]:
						errors.append("第%d次 %s 系统层开战后变化" % [i, axis])
		# 连续回放必须一致
		var js: String = JSON.stringify(frame, "", true)
		if prev_json.has(preview) and String(prev_json[preview]) != js:
			errors.append("第%d次回放不一致" % i)
		prev_json[preview] = js
		frames.append(frame)
	if rng_before != run.rng.to_dict():
		errors.append("随机流变化")
	out["ok"] = errors.is_empty()
	return out

# 记录两个轴的系统层、总值与物品数值百分比
static func _record(rt: CombatantRuntime, uid: int) -> Dictionary:
	var rec: Dictionary = {}
	for axis: String in AXES:
		var sn := StringName(axis)
		var pct := StatMath.to_float(rt.item_stat(uid, sn)) * 100.0
		rec[axis] = {"system": rt.axis_system(sn), "total": rt.axis_total(sn), "item_pct": pct}
	return rec
