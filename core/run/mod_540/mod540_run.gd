## MOD-540 宿主接点。只存开关（"mod540" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod540Run
extends RefCounted

const KEY := "mod540"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "路线与换乘铺完后 _lay_zones（逐环岔出、生长、_finalize_zones），再 _link_zone_trees 把生长树与岔出边建成受保护的边，之后隔离、补连、救孤点、接孤岛、拆弧、拆交叉"},
	{"at": "core/map/generators/ring_map_generator.gd _lay_zones", "use": "从过了 start_after_progress 的那一环起逐环向内：先各区长一步，再按 spawn_chance（最内环必岔）对每片待岔的区试 _spawn_zone；最后长到停为止，_finalize_zones，记各路线存活的区"},
	{"at": "core/map/generators/ring_map_generator.gd _spawn_zone", "use": "允许岔出的路线、身上片数未满 zones_per_route；锚点在该环、非核心、非出生点、未入区、非路线尽头；首点 _zone_free 且它旁边还有锚点以外的空点；洗牌后逐个 _link(锚点, 首点, 保护, 不借道)，交叉就换下一个"},
	{"at": "core/map/generators/ring_map_generator.gd _zone_free / _spatial_neighbors", "use": "非核心、非受保护点、非出生点、未入区；邻点 = 同环两侧（跳空槽，最多跨空槽上限）+ 内外环够得着的点（按偏移、编号）"},
	{"at": "core/map/generators/ring_map_generator.gd _finalize_zones", "use": "按岔出顺序：不足下限且锚点仍空、非核心/出生点/尽头 → 吸收锚点并记生长树边；仍不足 → 成员还回去（区号、危险档清零），但岔出与生长时的保护标记和生长树记录都不撤；够数的登记，未吸收的记岔出边。少于下限片数 → 缺额（校验拒图），多于下限没长成 → 跳过"},
	{"at": "core/map/generators/ring_map_generator.gd _link_zone_trees", "use": "对全部 _zone_links（含作废区的）与 _zone_gate_links 调 _protect_edge：边已在就只记保护标记"},
	{"at": "core/map/generators/ring_map_generator.gd _isolate_zones / _break_tangentials / _fix_crossings", "use": "受保护的跨界边强制成出入口、两区之间受保护的边不删；受保护的同环边不参与随机拆；拆交叉先挑没保护的"},
	{"at": "save / load", "use": "Mod540Run.save / restore（开关）"},
]


static func save(cfg: Mod540Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod540Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod540Config.from({})
	return Mod540Config.from(m["cfg"])
