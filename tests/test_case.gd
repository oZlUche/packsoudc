## 极简断言收集器。刻意不引入第三方测试框架 —— 逻辑层是纯 RefCounted，
## 一个 SceneTree 脚本就能全部跑完，没必要为此增加依赖。
class_name TestCase
extends RefCounted

var checks: int = 0
var skips: Array[String] = []
var gaps: Array[String] = []
var failures: Array[String] = []
var _suite: String = ""
## 正在跑的这一份：没有收到 t 的摆棋盘帮手也能报失败
static var _now: TestCase = null
## 还在跑真实帧的用例数（wait_ 用例里起协程等帧时 hold()，收尾 release()；运行器等它归零再跑下一个 / 出报告）
var waiting: int = 0


func hold() -> void:
	waiting += 1


func release() -> void:
	waiting = maxi(0, waiting - 1)


func begin(suite: String) -> void:
	_now = self
	_suite = suite


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append("[%s] %s" % [_suite, msg])


## 摆法里有一件摆不下（多半是改了占格）：当场算失败，不许少一件照样往下跑
static func misplaced(what: Variant) -> void:
	if _now != null:
		_now.check(false, "摆不下 %s" % [what])
	else:
		push_error("摆不下 %s" % [what])


func eq(actual: Variant, expected: Variant, msg: String) -> void:
	checks += 1
	if actual != expected:
		failures.append("[%s] %s\n      期望: %s\n      实际: %s" % [_suite, msg, expected, actual])


func ne(actual: Variant, unexpected: Variant, msg: String) -> void:
	checks += 1
	if actual == unexpected:
		failures.append("[%s] %s\n      不应等于: %s" % [_suite, msg, unexpected])


func is_null(value: Variant, msg: String) -> void:
	check(value == null, msg + "（应为 null，实际为 %s）" % value)


func not_null(value: Variant, msg: String) -> void:
	check(value != null, msg + "（不应为 null）")


func passed() -> bool:
	return failures.is_empty() and gaps.is_empty()


## 仅用于明确允许不执行的场景。缺少必测前提用 uncovered。
func skip(reason: String) -> void:
	if reason.strip_edges().is_empty():
		uncovered("跳过未写原因")
	else:
		skips.append("[%s] %s" % [_suite, reason])


func uncovered(reason: String) -> void:
	gaps.append("[%s] %s" % [_suite, reason])
