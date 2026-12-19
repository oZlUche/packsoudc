## MOD-587 小图遍举：随机造几十个小图（6～11 点、随机连边、随机危险度与固定点、带禁止相邻与一环配额），
## 同一张图分别用完整搜索（dfs）与子集暴力（brute，不同走法）判有没有满足两类覆盖的选法，两者必须一致；
## 再看原贪心、最少候选优先在这些图上漏掉了几张有解的。只用这里造的图与配置副本，不碰正式配置。
class_name Mod587Small
extends RefCounted


## 配置副本：两类覆盖 rest 2 / shop 3；第 1 环 rest 至多 3、shop 至多 2；rest 与 rest、shop 与 shop 不许相邻；危险度 2 的点不放、也不算
static func config(base: RingMapConfig) -> RingMapConfig:
	var c: RingMapConfig = base.duplicate(true)
	c.coverage = {"rest": 2, "shop": 3}
	c.no_adjacent = [["rest", "rest"], ["shop", "shop"]]
	c.no_haven_in_danger_above = 1
	var spec := c.spec_for_ring(1)
	if spec != null:
		spec.quota = {"rest": [0, 3], "shop": [0, 2]}     # 小图都在第 1 环：rest 至多 3、shop 至多 2
	return c


## 一张小图：n 点连成一条链再随机加几条边；危险度 0～2；1～2 个点固定
static func graph(rng: RandomNumberGenerator) -> Dictionary:
	var g := MapGraph.new()
	var n := rng.randi_range(6, 11)
	for i in n:
		var nd := MapNode.new()
		nd.id = i + 1
		nd.type = &"battle"
		nd.danger = 2 if rng.randf() < 0.15 else 0
		nd.layout = {"ring": 1}
		g.add_node(nd)
	for i in range(1, n):
		g.connect_nodes(i, i + 1)
	for k in rng.randi_range(0, 3):
		var a := rng.randi_range(1, n)
		var b := rng.randi_range(1, n)
		if a != b and g.edge_between(a, b) == null:
			g.connect_nodes(a, b)
	var fixed: Array = []
	for k in rng.randi_range(1, 2):
		fixed.append(rng.randi_range(1, n))
	return {"g": g, "fixed": fixed}


static func one(base: RingMapConfig, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var made := graph(rng)
	var cfg := config(base)
	var out := {"seed": sd, "n": (made["g"] as MapGraph).node_count()}
	for m in ["dfs", "brute", "orig", "mrv"]:
		var g := MapGraph.from_dict((made["g"] as MapGraph).to_dict())
		var ty := Mod587Typer.new()
		ty.brute_cap = 22
		ty.budget = 200000
		ty.prepare(g, cfg, RandomNumberGenerator.new(), made["fixed"])
		var ok := ty.solve(m)
		out[m] = ok
		if m == "dfs":
			out["dfs_result"] = ty.dfs_result
			out["dfs_nodes"] = ty.dfs_nodes
		if m == "brute":
			out["brute_result"] = ty.brute_result
			out["brute_items"] = ty.brute_items
	out["agree"] = String(out["brute_result"]) == "skipped" or bool(out["dfs"]) == bool(out["brute"])
	return out


static func batch(base: RingMapConfig, first: int, count: int) -> Dictionary:
	var rows: Array = []
	var s := {"n": 0, "solvable": 0, "none": 0, "skipped": 0, "disagree": 0, "orig_miss": 0, "mrv_miss": 0, "budget": 0}
	for sd in range(first, first + count):
		var r := one(base, sd)
		rows.append(r)
		s["n"] += 1
		if String(r["brute_result"]) == "skipped":
			s["skipped"] += 1
		if String(r["dfs_result"]) == "budget":
			s["budget"] += 1
		if not bool(r["agree"]):
			s["disagree"] += 1
		if bool(r["dfs"]):
			s["solvable"] += 1
			if not bool(r["orig"]):
				s["orig_miss"] += 1
			if not bool(r["mrv"]):
				s["mrv_miss"] += 1
		elif String(r["dfs_result"]) == "none":
			s["none"] += 1
	return {"rows": rows, "sum": s}
