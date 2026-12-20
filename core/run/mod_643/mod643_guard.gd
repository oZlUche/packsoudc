## MOD-643 隔离副本：顶层叠层（店、营地、事件……）开着时，拦下会漏到底下地图屏的 N（重开这个点）与 1（缩放 1 倍并聚焦、记进设置）。
## 地图屏 `_unhandled_key_input` 收 N / 1 时不问上面有没有叠层：N 走 reopen → flow.reopen_node，1 直接改镜头并存设置。
## 副本挂在游戏根上、**紧跟在地图屏后面**：未处理按键从后往前派，叠层（排在更后）先收到，它自己用了（营地的数字键选项）就到不了这里；
## 叠层没用的才轮到副本，副本只在「这一刻顶层归叠层」时拦，地图就收不到。只拦按下与长按重复，松开放过。
## 回到地图后（顶层归地图）一律放行，正常的节点重开与手动聚焦照旧。
class_name Mod643Guard
extends Node

## 这一刻顶层归谁："map" = 地图自己；"-" = 地图被盖死；别的 = 叠层名（由驱动回答）
var owner_of: Callable = Callable()
var codes: Array[int] = [KEY_N, KEY_1]
## 拦下的：[{key, echo, owner, frame}]
var blocked: Array[Dictionary] = []
## 看过、放过的按下：[{key, why}]
var passed: Array[Dictionary] = []
var on := true


static func make(p_owner: Callable, p_codes: Array = []) -> Mod643Guard:
	var g := Mod643Guard.new()
	g.name = "Mod643Guard"
	g.owner_of = p_owner
	if not p_codes.is_empty():
		g.codes.clear()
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
	var who := String(owner_of.call()) if owner_of.is_valid() else "map"
	if who == "map" or who == "":
		return "map_owns"
	if who == "-":
		return "map_closed"     # 地图被盖死、本来就收不到：不拦也不记
	return "block"


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	var why := decide(k)
	if why == "block":
		blocked.append({"key": code_of(k), "echo": k.echo, "owner": String(owner_of.call()), "frame": Engine.get_process_frames()})
		get_viewport().set_input_as_handled()
	elif k != null and k.pressed:
		passed.append({"key": code_of(k), "why": why})
