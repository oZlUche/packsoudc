## MOD-538 宿主接点。只存开关（"mod538" = {cfg}）；对照现算，不进存档；只读，不改宿主。
class_name Mod538Run
extends RefCounted

const KEY := "mod538"

const HOST_POINTS := [
	{"at": "core/map/generators/ring_map_generator.gd _lay_skeleton", "use": "去撤离点的路线停在 _exit_ring；同步向内推到那一环后调 _lay_exit_arc；之后按 _paths 与 _exit_tails 写 routes（node_ids、exit_ids）"},
	{"at": "core/map/generators/ring_map_generator.gd _exit_ring", "use": "撤离环间里最内的一环，至少 1；没有撤离环间就停在第 1 环"},
	{"at": "core/map/generators/ring_map_generator.gd _lay_exit_arc", "use": "从路线头所在槽向 +1、-1 两边逐槽走（_ring_next 跳空槽，最多 tangential_span_max 步，越过就截断；回到路线头就停），遇受保护点或高危区点即停，是别的路线就记相遇；_better_exit 选边；弧长上限 round((r - 1) × route_length_factor) + 1，相遇时至少给尾段留一个点；弧上点入路、尽头记 _route_ends；相遇时尾段与相遇点连保护切向边，记 _exit_tails 与 pivot_arcs，并把这一环的换乘记为已做"},
	{"at": "core/map/generators/ring_map_generator.gd _better_exit", "use": "能相遇的优先，其次空点多的；等长时保留先量的 +1 方向"},
	{"at": "core/map/generators/ring_map_generator.gd _break_tangentials / _fix_crossings / _isolate_zones", "use": "之后的拆边步骤；受保护的切向边不随机拆"},
	{"at": "save / load", "use": "Mod538Run.save / restore（开关）"},
]


static func save(cfg: Mod538Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod538Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod538Config.from({})
	return Mod538Config.from(m["cfg"])
