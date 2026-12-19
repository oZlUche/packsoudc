## MOD-552：只穿走过的点的简单路径。独立枚举从脚下到目标、中间点全是走过的点的所有简单路径（终点可以是新点），
## 每条算两种价：路费折算（每条路至少算 1，与连走寻路同一口径）与实际行动点（路上写的 × 负重倍数，熟门熟路的免费步照算）。
## 并列「路费最短」「实际最省」「隔壁直达」三组，再与原界面给的那条路对照；实走只在图与旅程的副本上做，原账不动。
class_name Mod552Paths
extends RefCounted

const LIMIT := 2000


## 旅程此刻的计费参数
static func params(travel: MapTravel) -> Dictionary:
	return {"at": travel.current_id, "mult": travel.action_cost_mult, "free_every": travel.free_step_every, "paid": travel.paid_steps}


## 一条路（不含脚下）的两种价；走不通返回 {}
static func price(g: MapGraph, p: Dictionary, path: Array) -> Dictionary:
	var at := int(p.at)
	var paid := int(p.paid)
	var ui := 0
	var actual := 0
	var steps: Array = []
	for to in path:
		var cost := -1
		for e in g.edges_of(at):
			if e.other(at) == int(to) and e.passable_from(at):
				cost = e.action_cost
				break
		if cost < 0:
			return {}
		ui += maxi(1, cost)
		var free := int(p.free_every) > 0 and paid >= int(p.free_every)
		var spend := 0 if free else cost * maxi(1, int(p.mult))
		paid = 0 if free else paid + 1
		actual += spend
		steps.append(spend)
		at = int(to)
	return {"ui": ui, "actual": actual, "steps": steps}


## 全部只穿走过的点的简单路径（不含脚下）
static func enumerate(g: MapGraph, p: Dictionary, target: int) -> Array:
	var out: Array = []
	var from := int(p.at)
	if not g.has_node(target) or target == from:
		return out
	var stack: Array = [[from, [] as Array]]
	while not stack.is_empty() and out.size() < LIMIT:
		var top: Array = stack.pop_back()
		var at: int = top[0]
		var path: Array = top[1]
		for nb in g.neighbors(at):
			if nb == from or path.has(nb):
				continue
			var next := path.duplicate()
			next.append(nb)
			if nb == target:
				out.append(next)
			elif g.get_node(nb).is_visited():
				stack.append([nb, next])
	return out


static func compare(g: MapGraph, p: Dictionary, target: int, host: Array, raw: Variant = {}) -> Dictionary:
	var cfg := Mod552Keys.resolve(raw)
	if not cfg.on:
		return {"own": "off", "why": cfg.why}
	var rows: Array = []
	for path in enumerate(g, p, target):
		var pr := price(g, p, path)
		rows.append({"path": path, "ui": pr.ui, "actual": pr.actual, "steps": pr.steps})
	rows.sort_custom(func(a, b): return int(a.ui) < int(b.ui) or (int(a.ui) == int(b.ui) and str(a.path) < str(b.path)))
	var best_ui := -1
	var best_act := -1
	for r in rows:
		if best_ui < 0 or int(r.ui) < best_ui:
			best_ui = int(r.ui)
		if best_act < 0 or int(r.actual) < best_act:
			best_act = int(r.actual)
	var ui_set: Array = rows.filter(func(r): return int(r.ui) == best_ui).map(func(r): return r.path)
	var act_set: Array = rows.filter(func(r): return int(r.actual) == best_act).map(func(r): return r.path)
	var direct: Array = rows.filter(func(r): return (r.path as Array).size() == 1).map(func(r): return r.path)
	var hp := price(g, p, host) if not host.is_empty() else {}
	var why := ""
	if int(p.at) == target:
		why = "here"
	elif rows.is_empty():
		why = "none"
	var out := {"own": "on", "target": target, "at": p.at, "rows": rows, "ui_best": ui_set, "actual_best": act_set, "direct": direct,
		"host": host, "host_price": hp, "why": why}
	out.host_in_ui_best = ui_set.has(host)
	out.host_in_actual_best = act_set.has(host)
	out.extra_actual = int(hp.actual) - best_act if not hp.is_empty() and best_act >= 0 else -1
	out.direct_first = not direct.is_empty() and host == direct[0] and not act_set.has(host)
	return out


## 在图与旅程的副本上按这条路实走，返回每步实扣；原图与原旅程不动
static func walk_copy(g: MapGraph, travel: MapTravel, path: Array) -> Dictionary:
	var g2 := MapGraph.from_dict(g.to_dict())
	var t2 := MapTravel.from_dict(travel.to_dict(), g2)
	t2.action_cost_mult = travel.action_cost_mult
	t2.free_step_every = travel.free_step_every
	t2.paid_steps = travel.paid_steps
	t2.on_node_event = func(n: MapNode) -> void: n.state = MapNode.State.VISITED
	var spent: Array = []
	var first: Dictionary = {}
	for to in path:
		var intent := MapNavigator.resolve_step(g2, t2.current_id, int(to))
		if intent == null:
			return {"ok": false, "spent": spent, "first": first}
		if first.is_empty():
			first = {"kind": String(intent.kind), "from": intent.from_id, "to": intent.to_id, "cost": intent.action_cost}
		if not t2.apply(intent):
			return {"ok": false, "spent": spent, "first": first}
		spent.append(t2.last_cost)
	t2.on_node_event = Callable()
	return {"ok": true, "spent": spent, "first": first, "total": spent.reduce(func(a, b): return a + b, 0)}
