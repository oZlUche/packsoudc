## MOD-577 覆盖必败的判定：给一步之后的快照，按道路（图上的边，类型分配期间不再加边；传送点在类型之后才加、校验前摘掉）
## 从「最终还可能是 t 的点」出发走 K 步，有要覆盖的点（危险度不超过阈值）一个都够不着 = 必败，否则未决。
## 四种口径：
## - naive：只看现在的类型（对照用，后面的改型可能救回来）
## - relaxed：固定点锁定类型，其余一律当作还可能变成 t（配额、相邻、占比全放宽）—— 只依赖「固定点不再改」，判的是覆盖必败
## - rules：relaxed 再去掉两类：危险度超阈值的点（放了喘气处校验会以「高危区里有喘气处」拒）、挨着固定点且与之成禁止相邻对的点（放了校验以「相邻」拒）—— 判的是「这张图必被拒」，不只覆盖
## - writers：读原代码各写入点得到的上界（休息区、商店都是必须型）：
##   · 任何一步都不会把休息区 / 商店写到固定点、危险度超阈值的点、被高危区吸收的路线点（_can_become、_weights_for、route_mix 只动 zone 0 都这样挡）
##   · 配额之后只剩覆盖补位会新增，且只经 _can_become(id, t)：补位中各条件（配额上限、旧类型下限、必须型不动、相邻、路线占比）只会更严，
##     所以配额之后的上界 = 现有 t 加上此刻 _can_become 答应的点
##   · 覆盖补位之后再没有一步新增（相邻修正只换成非必须型，撤离点不盖喘气处，材料只改成搜索，校准不碰喘气处）：只看现在的类型
class_name Mod577Bound
extends RefCounted

const MODES := ["naive", "relaxed", "rules", "writers"]
const FAR := 1 << 20


static func needs(g: MapGraph, cfg: RingMapConfig) -> Array[int]:
	var out: Array[int] = []
	for id in g.node_ids():
		if g.get_node(id).danger <= cfg.no_haven_in_danger_above:
			out.append(id)
	return out


static func possible(g: MapGraph, cfg: RingMapConfig, snap: Dictionary, t: String, mode: String, step_at: int, absorbed: Dictionary = {}) -> Array[int]:
	var types: Dictionary = snap["types"]
	var fixed: Dictionary = snap["fixed"]
	var exact := mode == "naive" or (mode == "writers" and step_at >= Mod577Typer.STEPS.find("coverage"))
	var out: Array[int] = []
	if mode == "writers" and snap.has("can"):
		for id in g.node_ids():
			if String(types[id]) == t:
				out.append(id)
		for id in (snap["can"] as Dictionary).get(t, []):
			out.append(int(id))
		return out
	for id in g.node_ids():
		var ty := String(types[id])
		if ty == t:
			out.append(id)
			continue
		if exact or fixed.has(id):
			continue
		if mode == "writers" and (g.get_node(id).danger > cfg.no_haven_in_danger_above or absorbed.has(id)):
			continue
		if mode == "rules":
			if g.get_node(id).danger > cfg.no_haven_in_danger_above:
				continue
			var blocked := false
			for nb in g.neighbors(id):
				if fixed.has(nb) and MapNodeTypes.pair_forbidden(cfg.no_adjacent, StringName(t), StringName(types[nb])):
					blocked = true
					break
			if blocked:
				continue
		out.append(id)
	return out


## 返回 {fail, by: {t: 够不着的要覆盖点}, us}
static func judge(g: MapGraph, cfg: RingMapConfig, snap: Dictionary, mode: String, step_at: int, absorbed: Dictionary = {}) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var by := {}
	var need := needs(g, cfg)
	for t in RingTypeAssigner._sorted_keys(cfg.coverage):
		var k := int(cfg.coverage[t])
		var src := possible(g, cfg, snap, t, mode, step_at, absorbed)
		var dist := {}
		for id in src:
			dist[id] = 0
		g.spread(dist, src, {}, k)
		var miss: Array = []
		for id in need:
			if int(dist.get(id, FAR)) > k:
				miss.append(id)
		if not miss.is_empty():
			by[t] = miss
	return {"fail": not by.is_empty(), "by": by, "us": Time.get_ticks_usec() - t0}


## 固定点在之后各步里改过类型的（relaxed 的前提；应为空）
static func fixed_changed(snaps: Array) -> Array:
	var out: Array = []
	for i in snaps.size():
		var s: Dictionary = snaps[i]
		for id in s["fixed"]:
			if i > 0 and (snaps[i - 1]["fixed"] as Dictionary).has(id):
				continue
			for j in range(i + 1, snaps.size()):
				if String(snaps[j]["types"][id]) != String(s["types"][id]):
					out.append("%s 固定的 %d：%s → %s（%s）" % [s["step"], id, s["types"][id], snaps[j]["types"][id], snaps[j]["step"]])
					break
	return out
