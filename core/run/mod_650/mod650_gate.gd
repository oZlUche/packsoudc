## MOD-650 副本：地图左键「按下记目标、松开仍命中原目标才提交」。
## 挂在实局地图视图的 gui_input 信号上（信号先于视图自己的 _gui_input）：左键按下记下按下点、当时指针下的节点（空白记 -1）、
## 地图实例与版本；左键松开、视图仍认为这是一下点击时，按此刻的镜头重查两处 —— 视图将要提交的按下点、松开点 ——
## 任一处不再是原目标、或地图换了实例 / 版本，就拦下这一下（视图的点击状态照「这一下不算」清掉），否则照原入口提交。
## 视图不改、镜头跟随策略不改；拖动、右键取消、中键、滚轮都照原样走视图自己的逻辑。
## 视图不写类型（核心层不认界面类名），只用它公开的 node_at / to_canvas / cancel_left / offscreen_rect / graph 与按下状态
class_name Mod650Gate
extends RefCounted

var view = null
## 当前这一下：{at, id, graph, version}；空 = 没按着
var held: Dictionary = {}
## 每次松开的判定：{at, release, want, at_now, release_now, graph_same, pass, why}
var rows: Array = []
var blocked := 0
var passed := 0


func attach(p_view) -> Mod650Gate:
	view = p_view
	view.gui_input.connect(_on_input)
	return self


func detach() -> void:
	if view != null and view.gui_input.is_connected(_on_input):
		view.gui_input.disconnect(_on_input)
	view = null


## 屏幕点 [param p] 此刻在视图里压着的节点（-1 = 空白）
func target_at(p: Vector2) -> int:
	return int(view.node_at(view.to_canvas(p)))


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT or view.graph == null:
		return
	if mb.pressed:
		if (view.offscreen_rect() as Rect2).has_point(mb.position):
			held = {}
			return
		held = {"at": mb.position, "id": target_at(mb.position), "graph": view.graph, "version": int(view.graph.version)}
		return
	var click: bool = bool(view.get("_left_down")) and not bool(view.get("_dragging"))
	if not click or held.is_empty():
		held = {}
		return
	var at: Vector2 = view.get("_left_from")
	var row := {"at": at, "release": mb.position, "want": int(held["id"]), "at_now": target_at(at), "release_now": target_at(mb.position),
		"graph_same": held["graph"] == view.graph and int(held["version"]) == int(view.graph.version)}
	var why := ""
	if not row["graph_same"]:
		why = "地图换了"
	elif int(row["at_now"]) != int(row["want"]):
		why = "按下点下面换了目标"
	elif int(row["release_now"]) != int(row["want"]):
		why = "松开点不在原目标上"
	row["pass"] = why == ""
	row["why"] = why
	rows.append(row)
	held = {}
	if why == "":
		passed += 1
		return
	blocked += 1
	view.cancel_left()
	view.accept_event()
