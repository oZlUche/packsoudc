## MOD-597 小图遍举：随机造小图（第 1 环 6～11 点、链加随机边、随机危险度与固定点，开局类型里休息 / 商店超过配额），配置副本
## 覆盖 rest 2 / shop 3、第 1 环 rest 至多 2 / shop 至多 1、rest 与 rest、shop 与 shop 不许相邻。每张图：
## - 照宿主配额走一遍，逐次问覆盖能不能同时满足（完整搜索），配额结束时再用子集暴力（不同走法）核一次，两者须一致；
## - 遍举配额里每一次改型的每个合法候选（全树），看「有没有哪种配额选法之后覆盖可行」；
## - 只换首次丢覆盖那一次（其余照原），与全树比：单次替换能救回的、全树才能救回的、全树也救不回的。
## 只用这里造的图与配置副本，不碰正式配置。
class_name Mod597Small
extends RefCounted

const LEAF_CAP := 4000


static func config(base: RingMapConfig) -> RingMapConfig:
	var c: RingMapConfig = base.duplicate(true)
	c.coverage = {"rest": 2, "shop": 3}
	c.no_adjacent = [["rest", "rest"], ["shop", "shop"]]
	c.no_haven_in_danger_above = 1
	for r in range(1, c.ring_count() + 1):
		var spec := c.spec_for_ring(r)
		if spec != null:
			spec.quota = {"rest": [0, 2], "shop": [0, 1]} if r == 1 else {}
	return c


## 一张小图：n 点连成一条链再随机加几条边；危险度 0～2；1～2 个点固定；2～4 个休息、1～3 个商店（多半超配额）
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
	for k in rng.randi_range(2, 4):
		g.get_node(rng.randi_range(1, n)).type = &"rest"
	for k in rng.randi_range(1, 3):
		g.get_node(rng.randi_range(1, n)).type = &"shop"
	var fixed: Array = []
	for k in rng.randi_range(1, 2):
		fixed.append(rng.randi_range(1, n))
	return {"g": g, "fixed": fixed}


static func _run(made: Dictionary, cfg: RingMapConfig, sd: int, plan: Dictionary, check_each: bool) -> Mod597Typer:
	var g := MapGraph.from_dict((made["g"] as MapGraph).to_dict())
	var ty := Mod597Typer.new()
	ty.budget = 200000
	ty.check_each = check_each
	ty.plan = plan
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	ty.prepare(g, cfg, rng, made["fixed"])
	ty._enforce_quota()
	return ty


## 全树：每一次改型的每个合法候选都走；返回 {leaves, found, cut}
static func _tree(made: Dictionary, cfg: RingMapConfig, sd: int, plan: Dictionary, depth: int, acc: Dictionary) -> void:
	if int(acc["leaves"]) >= LEAF_CAP:
		acc["cut"] = true
		return
	var ty := _run(made, cfg, sd, plan, false)
	if depth >= ty.changes.size():
		acc["leaves"] = int(acc["leaves"]) + 1
		if String(ty.feasible()["res"]) == "found":
			acc["found"] = int(acc["found"]) + 1
		return
	for c in ty.changes[depth]["cands"]:
		var p := plan.duplicate()
		p[depth] = int(c)
		_tree(made, cfg, sd, p, depth + 1, acc)


static func one(base: RingMapConfig, sd: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var made := graph(rng)
	var cfg := config(base)
	var ty := _run(made, cfg, sd, {}, true)
	var end_q: Dictionary = ty.at_quota["feas"]
	var br := ty.brute()
	var first_loss := -1
	var prev := String(ty.at_entry["feas"]["res"])
	for c: Dictionary in ty.changes:
		if first_loss < 0 and prev == "found" and String(c["feas"]["res"]) == "none":
			first_loss = int(c["i"])
		prev = String(c["feas"]["res"])
	var single := false
	if first_loss >= 0:
		for c in ty.changes[first_loss]["cands"]:
			if int(c) == int(ty.changes[first_loss]["id"]):
				continue
			var sw := _run(made, cfg, sd, {first_loss: int(c)}, false)
			if String(sw.feasible()["res"]) == "found":
				single = true
				break
	var acc := {"leaves": 0, "found": 0, "cut": false}
	_tree(made, cfg, sd, {}, 0, acc)
	return {"seed": sd, "n": (made["g"] as MapGraph).node_count(), "changes": ty.changes.size(), "entry": String(ty.at_entry["feas"]["res"]),
		"end": String(end_q["res"]), "brute": br, "agree": br == "skipped" or (br == "found") == (String(end_q["res"]) == "found"),
		"first_loss": first_loss, "single": single, "leaves": int(acc["leaves"]), "any": int(acc["found"]) > 0, "cut": bool(acc["cut"])}


static func batch(base: RingMapConfig, first: int, count: int) -> Dictionary:
	var rows: Array = []
	var s := {"n": 0, "with_changes": 0, "end_found": 0, "end_none": 0, "entry_none": 0, "quota_lost": 0, "single_rescue": 0, "tree_only": 0, "tree_none": 0,
		"disagree": 0, "skipped": 0, "cut": 0, "tree_any_when_end_none": 0}
	for sd in range(first, first + count):
		var r := one(base, sd)
		rows.append(r)
		s["n"] += 1
		if int(r["changes"]) > 0:
			s["with_changes"] += 1
		if not bool(r["agree"]):
			s["disagree"] += 1
		if String(r["brute"]) == "skipped":
			s["skipped"] += 1
		if bool(r["cut"]):
			s["cut"] += 1
		if String(r["end"]) == "found":
			s["end_found"] += 1
			continue
		s["end_none"] += 1
		if bool(r["any"]):
			s["tree_any_when_end_none"] += 1
		if String(r["entry"]) == "none":
			s["entry_none"] += 1
		elif int(r["first_loss"]) >= 0:
			s["quota_lost"] += 1
			if bool(r["single"]):
				s["single_rescue"] += 1
			elif bool(r["any"]):
				s["tree_only"] += 1
			else:
				s["tree_none"] += 1
	return {"rows": rows, "sum": s}
