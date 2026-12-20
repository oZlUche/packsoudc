extends SceneTree

# 独立的 JSON 收集器：每个种子运行两次，并比较完整的 frames
const Suite := preload("res://tests/run/test_mod_657_food_details.gd")
const SEEDS: Array[int] = [657, 658]
const KEYS: Array[String] = ["name", "status", "order", "sources", "rows", "compiled"]

var _finished: bool = false

func _initialize() -> void:
	var ok: bool = true
	var errors: Array = []
	var runs: Array = []
	for s: int in SEEDS:
		var a: Dictionary = Suite.collect(s)
		var b: Dictionary = Suite.collect(s)
		var fa: Array = _arr(a, "frames")
		var fb: Array = _arr(b, "frames")
		# 合并两轮的错误信息
		for e: Variant in _arr(a, "errors"):
			errors.append("seed %d round1: %s" % [s, str(e)])
		for e: Variant in _arr(b, "errors"):
			errors.append("seed %d round2: %s" % [s, str(e)])
		var a_ok: bool = a.get("ok", false) == true
		var b_ok: bool = b.get("ok", false) == true
		var shape_ok: bool = true
		for f: Variant in fa:
			# 校验每一帧的结构
			if not (f is Dictionary) or not (f as Dictionary).has_all(KEYS):
				shape_ok = false
		var diff: Variant = null
		for i: int in range(maxi(fa.size(), fb.size())):
			var x: Variant = fa[i] if i < fa.size() else null
			var y: Variant = fb[i] if i < fb.size() else null
			if x != y:
				diff = {"index": i, "first": x, "second": y}
				break
		var seed_ok: bool = a_ok and b_ok and shape_ok and diff == null and not fa.is_empty() and fa.size() >= 9
		if not seed_ok:
			ok = false
		if fa.size() < 9:
			errors.append("seed %d: frames < 9 (%d)" % [s, fa.size()])
		if not shape_ok:
			errors.append("seed %d: frame missing keys" % s)
		if diff != null:
			errors.append("seed %d: rounds differ" % s)
		runs.append({"seed": s, "ok": seed_ok, "ok_round1": a_ok, "ok_round2": b_ok,
			"frame_count": fa.size(), "first_round": a, "first_diff": diff})
	print(JSON.stringify({"ok": ok, "seeds": runs, "errors": errors}))
	_finished = true
	quit(0 if ok else 1)

# 若 _initialize 被中断，则回退退出码 2
func _process(_delta: float) -> bool:
	if not _finished:
		_finished = true
		print(JSON.stringify({"ok": false, "errors": ["interrupted _initialize"]}))
		quit(2)
	return true

# 安全读取数组字段
func _arr(d: Dictionary, k: String) -> Array:
	var v: Variant = d.get(k, [])
	if v is Array:
		return v as Array
	return []
