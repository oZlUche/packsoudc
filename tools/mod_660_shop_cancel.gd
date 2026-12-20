extends SceneTree

# 商店取消模组 660 的确定性校验工具（无 UI、无文件、无存档）
# 输入方式：direct transfer_auto，并非真实输入
# 缺失 case 的行使用合成键，仅为合成标记

const Suite = preload("res://tests/run/test_mod_660_shop_cancel.gd")

const SEEDS: Array[int] = [660, 661]
const RUNS_PER_SEED: int = 2
const WATCHDOG_SEC: float = 10.0
const MISSING_CASE_KEY: String = "missing"
const INPUT_MODE_LABEL: String = "direct transfer_auto (not real input)"
const MISSING_CASE_LABEL: String = "case missing synthetic only"

var _started: bool = false
var _finished: bool = false
var _printed: bool = false
var _collect_failed: bool = false
var _elapsed: float = 0.0


func _initialize() -> void:
	# 延迟到首帧后执行，保证场景树已就绪
	call_deferred("_run")


func _process(delta: float) -> bool:
	# 看门狗：收集失败或超时未完成时以退出码 2 结束
	if _finished:
		return false
	_elapsed += delta
	if _collect_failed or _elapsed > WATCHDOG_SEC:
		_finished = true
		if not _printed:
			var report: Dictionary = {
				"tool": "mod_660_shop_cancel",
				"status": "collect_failed",
				"input_mode": INPUT_MODE_LABEL,
				"missing_case_label": MISSING_CASE_LABEL,
				"reason": "watchdog_timeout" if not _collect_failed else "collect_failed",
				"started": _started,
				"elapsed_sec": _elapsed,
			}
			_emit(report)
		quit(2)
		return true
	return false


func _run() -> void:
	_started = true
	var errors: Array[String] = []
	var seeds_out: Array = []

	for s: int in SEEDS:

		var runs_norm: Array = []
		var runs_info: Array = []
		var seed_ok: bool = true

		for r: int in range(RUNS_PER_SEED):
			var res_v: Variant = Suite.collect(s)
			if typeof(res_v) != TYPE_DICTIONARY:
				# 收集失败：输出一次 JSON，交由看门狗以退出码 2 退出
				errors.append("seed %d run %d: collect 未返回 Dictionary" % [s, r])
				_collect_failed = true
				_emit({
					"tool": "mod_660_shop_cancel",
					"status": "collect_failed",
					"input_mode": INPUT_MODE_LABEL,
					"missing_case_label": MISSING_CASE_LABEL,
					"seed": s,
					"run": r,
					"errors": errors,
				})
				return
			var res: Dictionary = (res_v as Dictionary).duplicate(true)

			var run_errors: Array[String] = []
			# 校验 ok 字段
			var ok_v: Variant = res.get("ok", false)
			var ok: bool = typeof(ok_v) == TYPE_BOOL and bool(ok_v)
			if not ok:
				run_errors.append("ok 不为 true")
			# 套件自身报告的错误
			var suite_errs_v: Variant = res.get("errors", [])
			if typeof(suite_errs_v) == TYPE_ARRAY:
				var suite_errs: Array = suite_errs_v
				for e: Variant in suite_errs:
					run_errors.append("suite: " + str(e))
			else:
				run_errors.append("errors 字段不是 Array")
			# 校验 seed 回显
			var seed_v: Variant = res.get("seed", null)
			if typeof(seed_v) != TYPE_INT or int(seed_v) != s:
				run_errors.append("seed 回显不一致: " + str(seed_v))
			# 校验 rows
			var rows: Array = []
			var rows_v: Variant = res.get("rows", null)
			if typeof(rows_v) == TYPE_ARRAY:
				rows = (rows_v as Array).duplicate(true)
			else:
				run_errors.append("rows 字段不是 Array")
			if rows.is_empty():
				run_errors.append("rows 为空")
			for i: int in range(rows.size()):
				var row_v: Variant = rows[i]
				if typeof(row_v) != TYPE_DICTIONARY:
					run_errors.append("row %d 不是 Dictionary" % i)
			# first_diff 仅记录
			var first_diff: Dictionary = {}
			var fd_v: Variant = res.get("first_diff", {})
			if typeof(fd_v) == TYPE_DICTIONARY:
				first_diff = fd_v
			else:
				run_errors.append("first_diff 字段不是 Dictionary")

			# 深拷贝后仅归一化 uid
			var missing_rows: Array[int] = []
			var norm: Array = _normalize_rows(rows, missing_rows)

			if not run_errors.is_empty():
				seed_ok = false
				for e: String in run_errors:
					errors.append("seed %d run %d: %s" % [s, r, e])


			runs_norm.append(norm)
			runs_info.append({
				"run": r,
				"ok": ok,
				"row_count": rows.size(),
				"errors": run_errors,
				"first_diff": first_diff,
				"missing_case": {
					"label": MISSING_CASE_LABEL,
					"synthetic_key": MISSING_CASE_KEY,
					"rows": missing_rows,
				},
				"raw_rows": rows,
			})

		# 比较两次运行的归一化结果，定位首个分歧行
		var norm_a: Array = runs_norm[0]
		var norm_b: Array = runs_norm[1]
		var div_index: int = _first_divergence(norm_a, norm_b)
		var deterministic: bool = div_index < 0
		var divergence: Dictionary = {}
		if not deterministic:
			seed_ok = false
			var row_a: Variant = norm_a[div_index] if div_index < norm_a.size() else null
			var row_b: Variant = norm_b[div_index] if div_index < norm_b.size() else null
			divergence = {
				"row_index": div_index,
				"case": _row_field(row_a, row_b, "case"),
				"stage": _row_field(row_a, row_b, "stage"),
				"run0_normalized": row_a,
				"run1_normalized": row_b,
				"run0_row_count": norm_a.size(),
				"run1_row_count": norm_b.size(),
			}
			errors.append("seed %d: 非确定性，首个分歧行 %d" % [s, div_index])

		seeds_out.append({
			"seed": s,
			"ok": seed_ok,
			"deterministic": deterministic,
			"first_divergence_row": div_index,
			"divergence": divergence,
			"runs": runs_info,
		})

	var report: Dictionary = {
		"tool": "mod_660_shop_cancel",
		"status": "pass" if errors.is_empty() else "fail",
		"input_mode": INPUT_MODE_LABEL,
		"missing_case_label": MISSING_CASE_LABEL,
		"uid_normalization": "per case, order of first appearance, roles sorted",
		"seeds": seeds_out,
		"errors": errors,
	}
	_finished = true
	_emit(report)
	quit(0 if errors.is_empty() else 1)


# 归一化：按 case 分组，依首次出现顺序把 uid 映射为 0,1,2...
func _normalize_rows(rows: Array, missing_rows: Array[int]) -> Array:
	var out: Array = rows.duplicate(true)
	var maps: Dictionary = {}
	for i: int in range(out.size()):
		var row_v: Variant = out[i]
		if typeof(row_v) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = row_v
		var case_key: String = MISSING_CASE_KEY
		if row.has("case"):
			case_key = str(row["case"])
		if case_key == MISSING_CASE_KEY:
			missing_rows.append(i)
		if not maps.has(case_key):
			maps[case_key] = {}
		var umap: Dictionary = maps[case_key]
		var items_v: Variant = row.get("items", null)
		if typeof(items_v) != TYPE_DICTIONARY:
			continue
		var items: Dictionary = items_v
		# 角色键排序，保证遍历顺序稳定
		var roles: Array = items.keys()
		roles.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
		for role: Variant in roles:
			var it_v: Variant = items[role]
			if typeof(it_v) != TYPE_DICTIONARY:
				continue
			var it: Dictionary = it_v
			if not it.has("uid"):
				continue
			var raw_uid: Variant = it["uid"]
			var raw_key: String = var_to_str(raw_uid)
			if not umap.has(raw_key):
				umap[raw_key] = umap.size()
			it["uid"] = int(umap[raw_key])
	return out


# 返回首个分歧行下标，无分歧返回 -1
func _first_divergence(a: Array, b: Array) -> int:
	var n: int = maxi(a.size(), b.size())
	for i: int in range(n):
		if i >= a.size() or i >= b.size():
			return i
		if not _deep_eq(a[i], b[i]):
			return i
	return -1


# 严格递归比较（类型必须一致）
func _deep_eq(x: Variant, y: Variant) -> bool:
	if typeof(x) != typeof(y):
		return false
	match typeof(x):
		TYPE_DICTIONARY:
			var dx: Dictionary = x
			var dy: Dictionary = y
			if dx.size() != dy.size():
				return false
			for k: Variant in dx.keys():
				if not dy.has(k):
					return false
				if not _deep_eq(dx[k], dy[k]):
					return false
			return true
		TYPE_ARRAY:
			var ax: Array = x
			var ay: Array = y
			if ax.size() != ay.size():
				return false
			for i: int in range(ax.size()):
				if not _deep_eq(ax[i], ay[i]):
					return false
			return true
		_:
			return x == y


# 取分歧行的字段（优先 run0）
func _row_field(a: Variant, b: Variant, key: String) -> Variant:
	if typeof(a) == TYPE_DICTIONARY and (a as Dictionary).has(key):
		return (a as Dictionary)[key]
	if typeof(b) == TYPE_DICTIONARY and (b as Dictionary).has(key):
		return (b as Dictionary)[key]
	return MISSING_CASE_KEY if key == "case" else null


# 转换为 JSON 安全结构
func _emit(report: Dictionary) -> void:
	if _printed:
		return
	_printed = true
	print(JSON.stringify(report))
