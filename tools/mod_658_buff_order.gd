extends SceneTree

# 独立 SceneTree 脚本：检查 mod 658 增益顺序的确定性
const Suite = preload("res://tests/run/test_mod_658_buff_order.gd")
const SEEDS: Array[int] = [658, 659]
const WATCHDOG_SEC: float = 30.0

var _done: bool = false
var _elapsed: float = 0.0

func _initialize() -> void:
	# 延迟执行，确保场景树就绪
	call_deferred("_run")

func _process(delta: float) -> bool:
	# 看门狗：若收集过程因错误中断导致未完成，则以 2 退出
	if _done:
		return false
	_elapsed += delta
	if _elapsed > WATCHDOG_SEC:
		_done = true
		print(JSON.stringify({"ok": false, "error": "watchdog_timeout_collection_aborted", "code": 2}))
		quit(2)
	return false

func _collect(seed_value: int) -> Dictionary:
	# 调用测试套件并规范化结果
	var r: Variant = Suite.collect(seed_value)
	if typeof(r) != TYPE_DICTIONARY:
		return {"ok": false, "errors": ["collect_returned_non_dictionary"], "seed": seed_value, "rows": [], "first_diff": {}}
	return r as Dictionary

func _run() -> void:
	var all_ok: bool = true
	var seeds_out: Array = []
	for s: int in SEEDS:
		var a: Dictionary = _collect(s)
		var b: Dictionary = _collect(s)
		# 完整比较（包括 rows）
		var same: bool = a == b
		var ok_a: Variant = a.get("ok", false)
		var ok_b: Variant = b.get("ok", false)
		var both_ok: bool = typeof(ok_a) == TYPE_BOOL and typeof(ok_b) == TYPE_BOOL and bool(ok_a) and bool(ok_b)
		var entry: Dictionary = {
			"seed": s,
			"ok": both_ok,
			"deterministic": same,
			"first": a,
		}
		if not same:
			entry["second"] = b
		seeds_out.append(entry)
		if not (both_ok and same):
			all_ok = false
	# first_diff 仅为证据，不视为失败；事件为注入的普通事件，而非自然发生
	var out: Dictionary = {
		"tool": "mod_658_buff_order",
		"events": "injected_ordinary",
		"natural": false,
		"first_diff_is_evidence_not_failure": true,
		"ok": all_ok,
		"seeds": seeds_out,
	}
	if _done:
		return
	_done = true
	print(JSON.stringify(out))
	quit(0 if all_ok else 1)
