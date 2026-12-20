extends SceneTree

# 套件脚本（仅作参考数据来源，不修改宿主）
const Suite = preload("res://tests/run/test_mod_659_wine_axes.gd")

# 需要检查的种子
const SEEDS: Array[int] = [659, 660]
# 每个结果必须包含的帧行数
const EXPECTED_ROWS: int = 8
# 看门狗超时时间（秒）
const WATCHDOG_SECONDS: float = 30.0

var _done: bool = false
var _collection_failed: bool = false
var _elapsed: float = 0.0


func _initialize() -> void:
	# 延迟执行，确保场景树初始化完成
	call_deferred("_run")


func _process(delta: float) -> bool:
	# 后备看门狗：收集失败或超时则以退出码 2 结束
	if _done:
		return false
	_elapsed += delta
	if _collection_failed or _elapsed > WATCHDOG_SECONDS:
		_done = true
		var info: Dictionary = {
			"suite": "mod_659_wine_axes",
			"ok": false,
			"watchdog": true,
			"collection_failed": _collection_failed,
			"elapsed": _elapsed,
		}
		print(JSON.stringify(info, "", true))
		quit(2)
	return false


# 调用套件收集；返回 null 表示收集失败
func _collect(seed_value: int) -> Variant:
	var res: Variant = Suite.collect(seed_value)
	if typeof(res) != TYPE_DICTIONARY:
		return null
	return res


# 检查结果结构与内容，返回错误列表
func _validate(res: Dictionary, seed_value: int, tag: String) -> Array[String]:
	var errs: Array[String] = []
	var ok_v: Variant = res.get("ok", false)
	if typeof(ok_v) != TYPE_BOOL or not bool(ok_v):
		errs.append("%s seed %d: ok != true" % [tag, seed_value])
	var rows_v: Variant = res.get("rows", null)
	if typeof(rows_v) != TYPE_ARRAY:
		errs.append("%s seed %d: rows 不是数组" % [tag, seed_value])
	else:
		var rows: Array = rows_v
		if rows.size() != EXPECTED_ROWS:
			errs.append("%s seed %d: rows=%d, 期望 %d" % [tag, seed_value, rows.size(), EXPECTED_ROWS])
	var errors_v: Variant = res.get("errors", null)
	if typeof(errors_v) != TYPE_ARRAY:
		errs.append("%s seed %d: errors 不是数组" % [tag, seed_value])
	else:
		var se: Array = errors_v
		for e: Variant in se:
			errs.append("%s seed %d: 套件错误 %s" % [tag, seed_value, str(e)])
	var fd_v: Variant = res.get("first_diff", null)
	if typeof(fd_v) != TYPE_STRING:
		errs.append("%s seed %d: first_diff 不是字符串" % [tag, seed_value])
	var seed_v: Variant = res.get("seed", null)
	if typeof(seed_v) != TYPE_INT or int(seed_v) != seed_value:
		errs.append("%s seed %d: seed 字段不匹配" % [tag, seed_value])
	return errs


# 找出两次结果首个不同的行索引；完全一致返回 -1
func _first_divergence(a: Dictionary, b: Dictionary) -> int:
	var ra_v: Variant = a.get("rows", [])
	var rb_v: Variant = b.get("rows", [])
	var ra: Array = ra_v if typeof(ra_v) == TYPE_ARRAY else []
	var rb: Array = rb_v if typeof(rb_v) == TYPE_ARRAY else []
	var n: int = mini(ra.size(), rb.size())
	for i: int in range(n):
		var x: Variant = ra[i]
		var y: Variant = rb[i]
		if JSON.stringify(x, "", true) != JSON.stringify(y, "", true):
			return i
	if ra.size() != rb.size():
		return n
	return -1


func _same(a: Dictionary, b: Dictionary) -> bool:
	# 深度比较完整结果（排序键后序列化）
	return a == b and JSON.stringify(a, "", true) == JSON.stringify(b, "", true)


func _run() -> void:
	var all_errors: Array[String] = []
	var seed_reports: Array[Dictionary] = []

	for seed_value: int in SEEDS:
		var first_v: Variant = _collect(seed_value)
		var second_v: Variant = _collect(seed_value)
		if first_v == null or second_v == null:
			# 收集失败，交由看门狗以退出码 2 结束
			_collection_failed = true
			return
		var first: Dictionary = first_v
		var second: Dictionary = second_v

		all_errors.append_array(_validate(first, seed_value, "第一次"))
		all_errors.append_array(_validate(second, seed_value, "第二次"))

		var deterministic: bool = _same(first, second)
		var div_index: int = -1
		if not deterministic:
			div_index = _first_divergence(first, second)
			all_errors.append("seed %d: 结果不确定，首个分歧行 %d" % [seed_value, div_index])

		var report: Dictionary = {
			"seed": seed_value,
			"deterministic": deterministic,
			"first_divergence_row": div_index,
			"first": first,
		}
		if not deterministic:
			report["second"] = second
		seed_reports.append(report)

	var success: bool = all_errors.is_empty()
	var output: Dictionary = {
		"suite": "mod_659_wine_axes",
		"labels": ["direct eat", "artificial altar"],
		"scope": "BATTLE_START only",
		"full_battle": false,
		"real_input": false,
		"expected_rows": EXPECTED_ROWS,
		"ok": success,
		"errors": all_errors,
		"seeds": seed_reports,
	}
	print(JSON.stringify(output, "", true))
	_done = true
	quit(0 if success else 1)
