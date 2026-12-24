## MARK-01 在图上做记号（docs/plans/2026-12-24-map-marks.md）：小旗，和自己画的「打算走的路」。
##
## 一张图一支，跟着存档走，换图就没了。只有玩家自己做的记号，不推荐路线、不标哪条好。
## 路要花的行动钟全问 [ActionPreview]，这里不另算一套；会变的事（船身、天候、超重）都照现在的，变了重算
class_name MapPen
extends RefCounted

const FLAGS := 6
const STEPS := 12
## 旗的样子有几种。没有名字，意思由玩家自己定
const KINDS := 3

## 点编号 → 第几种旗
var flags := {}
## 画的路：头一个是从哪儿起步，后面是要走的点。空 = 没画
var route: Array[int] = []
## 接下来插哪一种
var kind := 0


func is_empty() -> bool:
	return flags.is_empty() and route.is_empty()


#region 旗
## 插一面；已经有的拔掉。满了不插，返回 false
func toggle_flag(id: int) -> bool:
	if flags.erase(id):
		return true
	if flags.size() >= FLAGS:
		return false
	flags[id] = kind
	return true
#endregion


#region 路
## 从 [param at] 重新起笔
func start(at: int) -> void:
	route = [at]


func steps() -> int:
	return maxi(0, route.size() - 1)


## 往后接一个点。接不上（没有路、满了）返回 false
func add(graph: MapGraph, id: int) -> bool:
	if route.is_empty() or steps() >= STEPS or not graph.has_node(id) or not _joined(graph, route[-1], id):
		return false
	route.append(id)
	return true


## 擦掉最后一步；只剩起点就整条没了
func back() -> void:
	route.pop_back()
	tidy()


func erase_route() -> void:
	route.clear()


## 只有起点、一步都没画的不算路
func tidy() -> void:
	if route.size() < 2:
		route.clear()


## 走到了 [param id]：路上走过的一段擦掉。走岔了剩下的留着，之后从哪儿走回路上，就从哪儿接着
func walked(id: int) -> void:
	var at := route.find(id, 1)
	if at > 0:
		route = route.slice(at)
		tidy()


static func _joined(graph: MapGraph, a: int, b: int) -> bool:
	var step := MapNavigator.resolve_step(graph, a, b)
	return step != null and step.action_cost >= 0
#endregion


#region 算钟
## 照现在的样子把画的路走一遍：
## `timed` = 有没有倒计时；`clock` = 走到每一步一共花掉几点倒计时（没有倒计时就是行动点），走不通的那一步起没有；
## `dash` = 从第几步起钟不够或者走不通（都走得到 = 步数）；`locks` = 到的时候已经关了的撤离点。
## 人不在起点上（走岔了）就不算，返回空
func bill(run: RunState) -> Dictionary:
	if route.size() < 2 or run == null or run.travel == null or run.travel.current_id != route[0]:
		return {}
	var cd := CountdownModule.of(run)
	var timed := cd != null and cd.has_countdown() and not cd.paused
	var out := {"timed": timed, "clock": [] as Array[int], "dash": steps(), "locks": [] as Array[int]}
	for i in range(1, route.size()):
		var p := ActionPreview.of(run, route.slice(1, i + 1))
		if p.is_empty():
			out["dash"] = mini(int(out["dash"]), i - 1)
			break
		var spent := int(p[ActionPreview.COUNTDOWN if timed else ActionPreview.ACTIONS])
		(out["clock"] as Array[int]).append(spent)
		if not timed:
			continue
		if cd.left() - spent <= 0 and int(out["dash"]) == steps() and not _last_step(run, cd, out["clock"]):
			out["dash"] = i - 1
		var node := run.map.get_node(route[i])
		if cd.closed_at(node, cd.left() - spent) and not Weather.hidden(run, node.id) and not (out["locks"] as Array[int]).has(node.id):
			(out["locks"] as Array[int]).append(node.id)
	return out


## 【没有针的钟】（[method CountdownModule._spare_step]）：头一次归零的那一步还走得到
static func _last_step(run: RunState, cd: CountdownModule, clock: Array[int]) -> bool:
	return Relics.has(run.meta, Relics.CLOCK) and cd.last_step.is_empty() and (clock.size() < 2 or cd.left() - clock[-2] > 0)
#endregion


#region 存档
func to_dict() -> Dictionary:
	var rows: Array = []
	for id: int in flags:
		rows.append([id, flags[id]])
	return {"flags": rows, "route": route.duplicate(), "kind": kind}


static func from_save(raw: Variant, graph: MapGraph) -> MapPen:
	var pen := MapPen.new()
	if not raw is Dictionary or graph == null:
		return pen
	var d: Dictionary = raw
	pen.kind = clampi(_int(d.get("kind")), 0, KINDS - 1)
	for row: Variant in d["flags"] if d.get("flags") is Array else []:
		if row is Array and (row as Array).size() == 2 and graph.has_node(_int(row[0])) and pen.flags.size() < FLAGS:
			pen.flags[_int(row[0])] = clampi(_int(row[1]), 0, KINDS - 1)
	for id: Variant in d["route"] if d.get("route") is Array else []:
		if not graph.has_node(_int(id)) or pen.route.size() > STEPS:
			break
		pen.route.append(_int(id))
	pen.tidy()
	return pen


static func _int(v: Variant) -> int:
	return int(v) if v is int or v is float else -1
#endregion
