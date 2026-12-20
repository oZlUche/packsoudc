## MOD-634 隔离副本：商店开着时，拦下会漏到底下地图屏的按键（地图屏 `_unhandled_key_input` 不问上面有没有叠层）。
## 只在「未处理按键」这一层拦，比地图早（挂在游戏根的最后一个子节点上）：
## 顶层（店屏、拖拽层、聚焦控件、导演的确认键 / Esc / 全屏键）在更早的阶段或更晚的导演自己那里照常收到，不吞。
## 只拦按下与长按重复；松开一律放过（地图松开空格解锁镜头那一下要能到），所以店里按下、离店后松开不会留下锁定。
## 拦不拦只看这一刻顶层是不是店屏（[member top] 回答），离店那一刻起就放行，回图后一次生效。
class_name Mod634Guard
extends Node

## 这一刻顶层是不是店屏
var top: Callable = Callable()
## 拦哪些键（按 keycode，没有就看 physical_keycode）
var codes: Array[int] = []
## 拦下的：[{key, echo, frame}]
var blocked: Array[Dictionary] = []
## 看过、放过的按下：[{key, why}]
var passed: Array[Dictionary] = []
var on := true


static func make(p_top: Callable, p_codes: Array) -> Mod634Guard:
	var g := Mod634Guard.new()
	g.name = "Mod634Guard"
	g.top = p_top
	for c in p_codes:
		g.codes.append(int(c))
	return g


static func code_of(k: InputEventKey) -> int:
	return int(k.keycode) if k.keycode != KEY_NONE else int(k.physical_keycode)


## 这一下拦不拦（纯判断，测试直接调）
func decide(k: InputEventKey) -> String:
	if not on:
		return "off"
	if k == null:
		return "not_key"
	if not k.pressed:
		return "release"
	if not codes.has(code_of(k)):
		return "other_key"
	if not top.is_valid() or not bool(top.call()):
		return "not_shop"
	return "block"


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	var why := decide(k)
	if why == "block":
		blocked.append({"key": code_of(k), "echo": k.echo, "frame": Engine.get_process_frames()})
		get_viewport().set_input_as_handled()
	elif k != null and k.pressed:
		passed.append({"key": code_of(k), "why": why})
