## MOD-18 A2：从目录选一项到打开演练窗，再到关窗回目录的路由（候选宿主）。
##
## 打开服务由接线方注入（[param opener]：(宿主节点, ID) → Window；原版是马库斯两项的开窗入口，协防从 add_up、军功牌从 into_bag），
## 本层不认界面类。选到打开之间现读资格；按 ID 调一次打开服务；同一时刻只开一扇；旧按钮、马库斯被移除、缺服务、重复事件都拒绝，
## 不会错开另一项。已进窗后关掉开关仍可正常退出；恢复开关不自动重开。
## 关窗回目录：重读可见行，优先原 ID，其次同组原位置之后最近的可用项，再往前找；同组都没了 = 回上级（空串）。
class_name Mod18PracticeHost
extends RefCounted

const K := preload("res://core/run/mod_18/mod18_practice_keys.gd")
const R := preload("res://core/run/mod_18/mod18_practice_rules.gd")

const WHY_BUSY := "mod18:busy"             # 已经开着一扇
const WHY_STALE := "mod18:stale"           # 按的是这一刻目录里已经没有的行
const WHY_NO_SERVICE := "mod18:no_service" # 没注入打开服务
const WHY_NO_WINDOW := "mod18:no_window"   # 打开服务没给出窗

var flow: GameFlow = null
var cfg: Dictionary = {}
var dev: Dictionary = {}
var opener: Callable = Callable()
## ID → 打开次数
var opens: Dictionary = {}
## 现在开着的那一项（没有 = 空）
var open_id: StringName = &""
var window: Window = null
## 每次打开 / 返回的记录：[[事件, ID, 结果]]
var events: Array = []


func _init(p_flow: GameFlow, p_cfg: Dictionary = {}, p_dev: Dictionary = {}, p_opener: Callable = Callable()) -> void:
	flow = p_flow
	cfg = p_cfg.duplicate(true)
	dev = p_dev.duplicate(true)
	opener = p_opener


func res() -> Dictionary:
	return K.resolve(cfg, dev)


func visible_ids() -> Array[StringName]:
	return R.visible_ids(flow, res())


## 按目录里 [param id] 那一行。[param shown]：按下时目录里看得见的 ID（旧按钮核对用；空 = 不核）
func open(host: Node, id: StringName, shown: Array = []) -> Dictionary:
	var out := {"ok": false, "why": "", "window": null}
	if open_id != &"":
		out["why"] = WHY_BUSY
	elif not shown.is_empty() and not shown.has(id):
		out["why"] = WHY_STALE
	else:
		var a := R.allowed(flow, res(), id)
		if not bool(a["ok"]):
			out["why"] = "mod18:" + String(a["why"])
		elif not visible_ids().has(id):
			out["why"] = WHY_STALE
		elif not opener.is_valid():
			out["why"] = WHY_NO_SERVICE
		else:
			var w: Window = opener.call(host, id)
			if w == null:
				out["why"] = WHY_NO_WINDOW
			else:
				opens[id] = int(opens.get(id, 0)) + 1
				open_id = id
				window = w
				out["ok"] = true
				out["window"] = w
	events.append(["open", id, String(out["why"]) if not bool(out["ok"]) else "ok"])
	return out


## 演练窗关掉了：返回要回焦的 ID（空 = 回上级）。没开着 = 空
func close() -> StringName:
	var id := open_id
	open_id = &""
	window = null
	if id == &"":
		return &""
	var to := back_target(id)
	events.append(["back", id, String(to)])
	return to


## 关窗后回哪一行：重读可见行；原 ID → 同组之后最近 → 同组之前最近 → 空（回上级）
func back_target(id: StringName) -> StringName:
	return P07PantheonGroups.nearest(id, visible_ids())
