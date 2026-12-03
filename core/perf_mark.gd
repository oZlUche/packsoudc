## 测速记号（报告 428 第 7 条）：性能探针（`tools/perf_probe.gd`）量一次切屏时，靠它把时间分到「读资源 / 存盘」这些段里。
## 平时关着（[member on] 假）：[method begin] / [method end] 各只多一次判断，不记东西，也不改任何行为。
## 段可以套着：里层花的时间从外层扣掉，所以各段加起来正好是最外层那一段的总时长。
class_name PerfMark
extends RefCounted

const LOAD := &"load"
const SAVE := &"save"

static var on := false
## 各段自己花的微秒（套在里面的段不算）
static var spent: Dictionary = {}
## 开着的段：每项 [开始微秒, 里层一共花的微秒]
static var _open: Array = []


## 从头记（探针每量一次切屏之前调）；[param p_on] 假 = 关掉
static func reset(p_on: bool) -> void:
	on = p_on
	spent = {}
	_open = []


static func begin() -> void:
	if on:
		_open.append([Time.get_ticks_usec(), 0])


## 收掉最近开的那一段，记到 [param kind] 名下
static func end(kind: StringName) -> void:
	if not on or _open.is_empty():
		return
	var top: Array = _open.pop_back()
	var whole := Time.get_ticks_usec() - int(top[0])
	spent[kind] = int(spent.get(kind, 0)) + whole - int(top[1])
	if not _open.is_empty():
		_open.back()[1] += whole
