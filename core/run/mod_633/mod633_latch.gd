## MOD-633：右键取消左键候选（或拖动）之后的「这次按住」挡。
## 只认按键、按下 / 松开与鼠标掩码，不认界面：哪个部件用它、事件从哪来，由调用方定。
## 挡上以后，到这次左键真正放开为止，右键按下 / 松开一律吞掉，不落到点、边上。
## 放开的认法有四种，谁先到算谁：左键松开；任一鼠标事件的掩码里已没有左键（松开丢在窗外或被别处接走）；
## 回到窗口时左键已不在按着；部件隐藏、离树或换图。失焦本身不撤挡：按着切出去再切回来、左键还按着，照旧挡着。
## 中键、滚轮、移动都照常放行（平移、缩放不受影响）。
class_name Mod633Latch
extends RefCounted

const LEFT := 1     # MOUSE_BUTTON_LEFT
const RIGHT := 2
const MIDDLE := 3
const MASK_LEFT := 1

var held := false
var away := false     # 挡着时失过焦，还没回来
var swallowed := 0
var notes: Array[String] = []


## 右键刚把左键候选取消掉（调用方核过：按右键前左键候选在、按完不在）
func cancelled() -> void:
	held = true
	_note("挡上")


## 一个鼠标事件进来，先问它：返回空串 = 放行；否则是吞掉的理由。
## [param button] 0 = 移动；[param mask] = 事件自带的掩码（这一下按下 / 松开之后的）
func judge(button: int, pressed: bool, mask: int) -> String:
	if not held:
		return ""
	if button == LEFT and not pressed:
		_open("左键松开")
		swallowed += 1
		return "左键松开（取消后这一下不算）"
	if mask & MASK_LEFT == 0 and not (button == LEFT and pressed):
		_open("掩码里左键已放开")
		return ""
	if button == LEFT and pressed:
		_open("又一次左键按下")
		return ""
	if button == RIGHT:
		swallowed += 1
		return "取消后同一次按住里的右键%s" % ("按下" if pressed else "松开")
	return ""


## 失焦：只记下，不撤挡
func focus_out() -> void:
	if held:
		away = true
		_note("失焦（照旧挡着）")


## 回焦：[param left_now] = 此刻左键还按不按着（调用方读输入单例）
func focus_in(left_now: bool) -> void:
	if not held:
		return
	away = false
	if not left_now:
		_open("回焦时左键已放开")
	else:
		_note("回焦，左键仍按着（照旧挡着）")


func reset(why: String) -> void:
	if held:
		_open(why)


func _open(why: String) -> void:
	held = false
	away = false
	_note("撤挡：" + why)


func _note(s: String) -> void:
	notes.append(s)
