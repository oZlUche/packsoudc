## MOD-563 宿主接点。只存开关（"mod563" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod563Run
extends RefCounted

const KEY := "mod563"

const HOST_POINTS := [
	{"at": "ui/map/map_view.gd _zones", "use": "键 = [graph, graph.version, zoom, pan, canvas_rect, size]，键不变就返回同一份缓存；区块成员来自 graph.zones（有区时）或节点 danger（无区时），两者都不在键里"},
	{"at": "ui/map/map_view.gd _junctions", "use": "键 = 图对象 + graph.version；不含镜头（路口按画布坐标画）；成员来自非传送边与节点 tier"},
	{"at": "ui/map/map_view.gd graph setter", "use": "换图只重设布局并 fit()，不清缓存；靠键里的图对象认出换图"},
	{"at": "core/map/map_graph.gd add_node / add_edge / remove_edge / remove_node", "use": "version += 1；改节点 zone / danger / tier、改边 kind、改 graph.zones 不加版本"},
	{"at": "core/map/map_generator.gd run_without_portals", "use": "校验前删掉每条传送边、校验后加回：每条传送边让 version += 2，拓扑不变，传送边挪到 edges 末尾"},
	{"at": "ui/map_editor/map_editor.gd set_node_zone / set_node_danger", "use": "改 node.zone（并 _sync_zones 重建 graph.zones）/ node.danger，再 _touch → queue_redraw + _revalidate；不加版本"},
	{"at": "ui/map_editor/map_editor.gd toggle_edge / remove_edge / delete_node / validation", "use": "改边删点走 MapGraph 加版本；validation = validate_common + 形态生成器 validate（环图 / 格阵走 run_without_portals）"},
	{"at": "save / load", "use": "Mod563Run.save / restore（开关）"},
]


static func save(cfg: Mod563Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod563Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod563Config.from({})
	return Mod563Config.from(m["cfg"])
