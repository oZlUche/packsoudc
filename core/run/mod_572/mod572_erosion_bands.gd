## MOD-572：侵蚀预警带与实际扩散时点。按侵蚀时钟（[method RunState.module_actions] 的 erosion 计数）和机制的时间表
## （第几点开始、每隔几点推进一档、提前几点预警、图上最内一档）独立推算：现在侵蚀到哪一档、下一档在哪个点数推进、离它还剩几点、
## 该不该预警哪一档；再和侵蚀场的状态、交给地图视图的绘制输入（eroded / warn）对，分出「无预警」与「没刷新」。只读，不改宿主。
class_name Mod572ErosionBands
extends RefCounted


## 闭式推算：侵蚀时钟 [param total] 时的状态
static func schedule(total: int, first: int, interval: int, lead: int, max_band: int) -> Dictionary:
	var step := maxi(1, interval)
	var eroded := -1
	if total >= first:
		@warning_ignore("integer_division")
		eroded = mini((total - first) / step, max_band)
	var is_total := eroded >= max_band
	var next_at := first + (eroded + 1) * step
	var left := -1 if is_total else next_at - total
	var warn := eroded + 1 if not is_total and left <= lead else -1
	return {"eroded": eroded, "next_at": next_at, "left": left, "warn": warn, "total": is_total}


## 侵蚀场此刻按推算该是什么样（停用 = 宿主不给场 → 视图该空）
static func expect(run: RunState) -> Dictionary:
	var f := run.travel.retained_erosion if run.travel != null else null
	if f == null or f.mechanic == null:
		return {"none": true}
	var clock := run.module_actions(&"erosion", run.travel.clock.total)
	var s := schedule(clock, f.mechanic.first_at_action, f.mechanic.interval_actions, f.mechanic.warn_lead_actions, f.max_band)
	s["clock"] = clock
	s["paused"] = f.paused()
	return s


## 带内节点：已侵蚀的、预警那一档的
static func nodes(graph: MapGraph, eroded: int, warn: int) -> Dictionary:
	var ero: Array[int] = []
	var wn: Array[int] = []
	for id in graph.node_ids():
		var b := graph.get_node(id).erosion_band
		if eroded >= 0 and b <= eroded:
			ero.append(id)
		if warn >= 0 and b == warn:
			wn.append(id)
	return {"eroded": ero, "warn": wn}


## 判：[param view] = 视图拿到的 erosion 字典。返回 [状态, 差异]
## 状态：停用（视图空、场停用）/ 对上 / 无预警（该不预警、也没预警）/ 没刷新（场对、视图旧）/ 场不对（场自己和推算不同）
static func judge(run: RunState, view: Dictionary, e: Dictionary) -> Array:
	var d: Array[String] = []
	if bool(e.get("none", false)):
		if not view.is_empty():
			d.append("没有侵蚀场，视图却有 %s" % view)
		return ["无侵蚀", d]
	if bool(e["paused"]):
		if not view.is_empty():
			d.append("侵蚀停用，视图仍画 %s" % view)
		return ["停用", d]
	var f := run.travel.retained_erosion
	if f.eroded_bands != int(e["eroded"]):
		d.append("场已侵蚀 %d 档，推算 %d" % [f.eroded_bands, e["eroded"]])
	if f.next_at_action != int(e["next_at"]):
		d.append("场下次推进 %d，推算 %d" % [f.next_at_action, e["next_at"]])
	if not d.is_empty():
		return ["场不对", d]
	var ve := int(view.get("eroded", -999))
	var vw := int(view.get("warn", -999))
	if ve != int(e["eroded"]) or vw != int(e["warn"]):
		d.append("视图 eroded %d / warn %d，推算 %d / %d" % [ve, vw, e["eroded"], e["warn"]])
		return ["没刷新", d]
	return ["无预警" if int(e["warn"]) < 0 else "对上", d]
