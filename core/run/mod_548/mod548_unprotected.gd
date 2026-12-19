## MOD-548 构造：与 [Mod548PivotTrace] 一样记账，只多一件事 —— 换道全部完成后，把换乘直连与换乘弧上的保护键摘掉
## （边还在，只是后面的断边、隔离、去交叉不再绕开它们）。用来看「没有保护时，哪一道工序最先让换乘走不通」。
## 只在本卡的对照里用，正式生成不经过这里。
class_name Mod548Unprotected
extends "res://core/run/mod_548/mod548_pivot_trace.gd"

## 摘掉了几条保护键
var unprotected := 0


func _lay_pivots() -> void:
	super._lay_pivots()
	var keys := {}
	for l in (_graph.layout_meta.get("pivot_links", []) as Array):
		keys[MapJunctions.edge_key(int(l[0]), int(l[1]))] = true
	for arc in (_graph.layout_meta.get("pivot_arcs", []) as Array):
		var ids: Array = arc.get("node_ids", [])
		for n in range(1, ids.size()):
			keys[MapJunctions.edge_key(int(ids[n - 1]), int(ids[n]))] = true
	unprotected = 0
	for key in keys:
		if _protected_edges.erase(key):
			unprotected += 1
