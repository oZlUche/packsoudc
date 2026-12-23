## 预设地图：一张存成 JSON 的 [MapGraph]（架构文档 5.3.1）。
##
## 文件内容就是 `MapGraph.to_dict()` 外加一个名字 —— 不另发明格式。
## 编辑器存、[MapSource] 读；生成出来的图与手改过的图在这里没有区别。
class_name MapPreset
extends RefCounted

## 预设地图放在哪。编辑器的「载入」列表扫的就是这个目录
const DIR := "res://data/maps"
## 476：只给测试用的固定地图。和游戏用的分开放，不进章节、不随游戏发布
const TEST_DIR := "res://tests/fixtures/maps"


static func path_for(preset_name: String, dir: String = DIR) -> String:
	return "%s/%s.json" % [dir, preset_name]


## 目录里全部预设的名字（不带扩展名），升序。
static func list(dir: String = DIR) -> Array[String]:
	return ContentPaths.ids_in(dir)


## 476：去掉制作器的棋盘大小，并把节点挪到贴着左上角 —— 存盘用，返回的是副本。没有棋盘的图原样返回
static func without_board(graph: MapGraph) -> MapGraph:
	if graph == null or not graph.layout_meta.has("board"):
		return graph
	var out := MapGraph.from_dict(graph.to_dict())
	out.layout_meta.erase("board")
	var lo := Vector2i(1 << 20, 1 << 20)
	for id in out.node_ids():
		var at := out.get_node(id).layout
		lo = Vector2i(mini(lo.x, int(at.get("col", 0))), mini(lo.y, int(at.get("row", 0))))
	for id in out.node_ids():
		var at := out.get_node(id).layout
		var n := out.get_node(id)     # 按列的默认档位跟着挪，手改过的不动
		if n.tier == int(at.get("col", 0)):
			n.tier -= lo.x
		if n.erosion_band == int(at.get("col", 0)):
			n.erosion_band -= lo.x
		at["col"] = int(at.get("col", 0)) - lo.x
		at["row"] = int(at.get("row", 0)) - lo.y
	return out


static func save(graph: MapGraph, path: String) -> Error:
	if graph == null:
		return ERR_INVALID_PARAMETER
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(graph.to_dict(), "\t") + "\n")
	f.close()
	return OK


## 读一张预设。文件不在、不是 JSON、或者不是一张图，都返回 null 并说明是哪一种。
static func load_graph(path: String) -> MapGraph:
	if not FileAccess.file_exists(path):
		push_error("MapPreset: 找不到预设地图 %s" % path)
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not (parsed as Dictionary).has("nodes"):
		push_error("MapPreset: %s 不是一张地图（要一个带 nodes 的 JSON 对象）" % path)
		return null
	return MapGraph.from_dict(parsed)
