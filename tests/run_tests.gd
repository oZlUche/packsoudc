## 无头测试入口。
##
##     "E:/Godot/Godot_v4.7.1-stable_win64_console.exe" --headless --path . --script res://tests/run_tests.gd
##
## 全部通过退出码为 0，有失败为 1，便于将来接 CI。
extends SceneTree

## GDScript 的运行时错误会中断 _initialize，使 quit() 永远执行不到，
## 无头进程就会一直挂着（CI 里表现为超时而不是失败）。
## 这个标志让第一帧 _process 兜底退出。
var _finished: bool = false

## 两个阶段：
##
## - `run_*(t)` 在 _initialize 里跑，纯逻辑用例都在这一档；
## - `frame_*(t, root)` 在**第一帧**跑，需要节点进场景树的用例在这一档 ——
##   `_ready` 要等进入帧循环才派发，在 _initialize 里 add_child 之后立刻用，
##   控件全是 null。
##
## 分两档而不是把所有用例都挪到帧里：绝大多数用例不需要场景树，
## 让它们等一帧只是白等，而且出错时的栈更难读。
var _phase1_ok: bool = false
var _case: TestCase = null
var _started: int = 0

## 102：套件不再手写登记 —— `tests/**/test_*.gd` 扫出来（路径排序），新套件放进目录里就跑。
## 过滤：`--script res://tests/run_tests.gd -- safe` 只跑路径或用例标题里含 `safe` 的套件（`tools/test.sh safe` 透传）
const SUITE_ROOT := "res://tests"
## 不是套件的：断言收集器自己
const NOT_SUITES := ["test_case.gd"]

var _suites: Array = []
## 383：frame_ 用例跑到第几个套件（一帧一个）
var _stats := {}
var _frame_at := 0
## 真实帧用例（wait_*）每个最多等几帧
const WAIT_FRAMES := 600
var _waited := 0
var _wait_queue: Array = []
var _wait_built := false
## 正在等的 wait_ 用例的结算起点（[method _start]）
var _wait_at: Dictionary = {}


## 扫出所有套件脚本（含子目录；路径排序 —— 要先后关系就按文件名排）
static func discover(p_root: String = SUITE_ROOT) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(p_root)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.begins_with("test_") and f.ends_with(".gd") and not NOT_SUITES.has(f):
			out.append(p_root.path_join(f))
	for sub in dir.get_directories():
		out.append_array(discover(p_root.path_join(sub)))
	out.sort()
	return out


## 这个套件要不要跑：空模式全跑；否则路径或某个用例标题（`t.begin("…")`）里含这个词（不分大小写）
static func matches(path: String, pattern: String) -> bool:
	if pattern == "":
		return true
	var needle := pattern.to_lower()
	if path.to_lower().contains(needle):
		return true
	var text := FileAccess.get_file_as_string(path)
	for line in text.split("\n"):
		if line.contains("t.begin(") and line.to_lower().contains(needle):
			return true
	return false


## 多个词取并集，每个词都必须命中，套件只执行一次。
func _load_suites() -> void:
	var hits := {}
	for arg in OS.get_cmdline_user_args():
		hits[arg.strip_edges()] = false
	for path in discover():
		var selected := hits.is_empty()
		for pattern in hits:
			if pattern != "" and matches(path, pattern):
				hits[pattern] = true
				selected = true
		if selected:
			var script := load(path) as Script
			if script == null or not script.can_instantiate():
				_case.uncovered("加载失败 " + path)
				continue
			_suites.append(script)
			_stats[path] = {"path": path, "usec": 0, "checks": 0, "methods": {}}
	for pattern in hits:
		if not hits[pattern]:
			_case.uncovered("过滤词未命中「%s」" % pattern)
	if not hits.is_empty():
		print("只跑含「%s」的套件：%d 个" % ["、".join(hits.keys()), _suites.size()])


func _invoke(suite: Script, method: String, frame: bool) -> void:
	_settle(_start(suite, method, frame))


## 跑一个方法，返回结算要用的起点（断言数、跳过数、未覆盖数、起始时刻）
func _start(suite: Script, method: String, frame: bool) -> Dictionary:
	ItemFavorites.attach(null)
	KeyWalk.uninstall()
	var label := "%s::%s" % [suite.resource_path, method]
	_case.begin(label)
	var at := {"suite": suite, "method": method, "label": label, "before": _case.checks, "skipped": _case.skips.size(),
		"gaps": _case.gaps.size(), "start": Time.get_ticks_usec()}
	if frame:
		suite.call(method, _case, root)
	else:
		suite.call(method, _case)
	return at


## 结算一个方法：这段时间里多出来的断言都记在它名下（wait_ 用例等它收尾或超时之后才结算 —— QA-Wait-Stats）
func _settle(at: Dictionary) -> void:
	var elapsed: int = Time.get_ticks_usec() - int(at["start"])
	var count: int = _case.checks - int(at["before"])
	if count == 0 and int(at["skipped"]) == _case.skips.size() and int(at["gaps"]) == _case.gaps.size():
		_case.uncovered(String(at["label"]) + " 未执行断言")
	var row: Dictionary = _stats[(at["suite"] as Script).resource_path]
	row.methods[String(at["method"])] = count
	row.checks += count
	row.usec += elapsed


func _summary(elapsed: int) -> void:
	var rows := _stats.values()
	rows.sort_custom(func(a, b): return a.usec > b.usec)
	for row in rows:
		if row.methods.is_empty():
			_case.uncovered("没有可运行的方法 " + row.path)
	if _case.checks == 0:
		_case.uncovered("本次没有执行任何断言")
	# QA-Wait-Stats：各套件断言数之和 = 总数（异步用例的断言不能漏记或记到别处）
	var sum := 0
	for row in rows:
		sum += int(row.checks)
	if sum != _case.checks:
		_case.uncovered("统计对不上：各套件断言和 %d ≠ 总数 %d" % [sum, _case.checks])
	var path := OS.get_environment("PACKSDC_TEST_STATS")
	if path != "":
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			_case.uncovered("统计写入失败 " + path)
		else:
			file.store_string(JSON.stringify({"elapsed_ms": elapsed, "checks": _case.checks,
				"failures": _case.failures, "skips": _case.skips, "gaps": _case.gaps, "suites": rows}, "\t"))
			file.close()
	print("最慢套件（仅计方法执行时间）")
	for row in rows.slice(0, 5):
		print("  %.1f ms  %d 项  %s" % [row.usec / 1000.0, row.checks, row.path])
	print("跳过 %d，未覆盖 %d" % [_case.skips.size(), _case.gaps.size()])
	for reason in _case.skips:
		print("  跳过 " + reason)
	for gap in _case.gaps:
		print("  未覆盖 " + gap)


func _initialize() -> void:
	_case = TestCase.new()
	_started = Time.get_ticks_msec()
	# 复测 10-21 第 3 条：不读玩家真实的 user://settings.json（本机切了英文跑全套会红）—— 默认路径改到一份测试专用的、每次从默认值开始
	GameSettings.redirect = "user://test_default_settings.json"
	GameSettings.remove()
	CalibrationRecorder.source_override = ExperimentManifest.TEST     # 平衡检测方案 §4.1：测试写进校准目录的行标成 test，审计时和真人分开
	BattleArchive.enabled = false     # 117：几百场测试战斗不写战斗日志；测日志的套件自己开、自己关
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")     # 258：按某一档字号跑一遍（默认中档）：PACKSDC_TEXT_SIZE=large bash tools/test.sh
	if tier != "":
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
		print("字号档：%s" % tier)
	UiTheme.install()     # 121：和游戏一样装上界面主题（frame_ 用例进树的控件下一帧起都继承到）
	GameDirector.preloads_allowed = false     # 203：用例里不起后台预读（要测它的套件自己开）
	Pace.for_new_saves = false     # PACE-01：各套件测的是东西露面以后的样子；测分批的套件自己打开
	Weather.enabled = true     # 天候先关着（作者 12-24）：各套件测的是开着的样子，关着的样子在 test_closed_mechanics.gd
	Stagger.enabled = true     # 错峰装填也一样
	GameDirector.fades_allowed = false     # 157：换屏不淡入，屏幕用例的时序和以前一样
	_load_suites()

	# 套件用 run / run_xxx 拆分多组用例，这里自动发现并调用。
	# run 也走自动发现而不是写死调用 —— 只有 frame_ 用例的套件没有 run，
	# 写死会让它一加进来就崩。
	for suite in _suites:
		for m in suite.get_script_method_list():
			var n: String = m["name"]
			if (n == "run" or n.begins_with("run_")) and m["args"].size() == 1:
				_invoke(suite, n, false)

	_phase1_ok = true


## 第二阶段 + 兜底。
##
## 兜底：若 _initialize 被脚本错误中断，这里会把进程结束掉，
## 而不是让无头进程挂到超时。退出码 2 专表示“测试自身崩了”。
func _process(_delta: float) -> bool:
	if not _phase1_ok:
		push_error("run_tests: _initialize 未正常完成，往上看脚本错误")
		print("")
		print("======================================================")
		print("中断  测试未跑完（脚本错误），请检查上方 SCRIPT ERROR")
		print("======================================================")
		quit(2)
		return true

	# 需要场景树的用例：到这里 _ready 才派发得了。
	# 383：一帧只跑一个套件 —— 原来全塞在一帧里，各屏建控件排进消息队列的延迟调用要等这一帧结束才清，
	# 套件一多就把消息队列（默认 32 MB）撑爆，进程在退出时崩掉（断言其实都过了）。分帧以后每帧末清一次
	if _frame_at < _suites.size():
		var suite = _suites[_frame_at]
		_frame_at += 1
		for m in suite.get_script_method_list():
			var n: String = m["name"]
			if n.begins_with("frame_") and m["args"].size() == 2:
				_invoke(suite, n, true)
		return false

	# 真实帧用例 `wait_*(t, root)`：所有套件跑完以后一个一个跑（不和别的套件抢语言、字号、场景），
	# 用例里起协程等帧时 t.hold()，收尾 t.release()；每个最多等 WAIT_FRAMES 帧，超了记未覆盖
	if not _wait_built:
		_wait_built = true
		for suite in _suites:
			for m in suite.get_script_method_list():
				if String(m["name"]).begins_with("wait_") and m["args"].size() == 2:
					_wait_queue.append([suite, String(m["name"])])
	if _case.waiting > 0 and _waited < WAIT_FRAMES:
		_waited += 1
		return false
	if _case.waiting > 0:
		_case.begin("运行器")
		_case.uncovered("%d 个真实帧用例 %d 帧内没收尾" % [_case.waiting, WAIT_FRAMES])
		_case.waiting = 0
	if not _wait_at.is_empty():
		_settle(_wait_at)     # 等完（或超时）才结算这个 wait_ 用例
		_wait_at = {}
	if not _wait_queue.is_empty():
		var w: Array = _wait_queue.pop_front()
		_waited = 0
		_wait_at = _start(w[0], w[1], true)
		return false

	_report()
	return true


func _report() -> void:
	var elapsed := Time.get_ticks_msec() - _started
	_summary(elapsed)
	print("")
	print("======================================================")
	if _case.passed():
		print("通过  %d 项断言，%d 个套件，耗时 %d ms" % [_case.checks, _suites.size(), elapsed])
		print("======================================================")
		_finished = true
		quit(0)
		return

	print("失败  %d / %d 项断言未通过，另有 %d 项未覆盖" % [_case.failures.size(), _case.checks, _case.gaps.size()])
	print("------------------------------------------------------")
	for f in _case.failures:
		print("  ✗ " + f)
	print("======================================================")
	_finished = true
	quit(1)
