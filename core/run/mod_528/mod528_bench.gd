## MOD-528：环图区块生长的候选抢占与停止条件。真实生成器（RingMapConfig.sample(N)，可调软上限与最小规模）第一次尝试的种子。
## 宿主：记录版生成器（Mod528Gen）记下的每次生长与收尾前后的区块表。独立账：按每次生长时已有的成员与各点的空间近邻表
## （宿主几何，作为输入）自己列候选（只要区外、非核心、非出生点、非受保护点；同一个候选只记第一个指过来的成员），
## 按当时的随机数状态打乱，逐个试连（交叉判定是几何，照抄宿主每次连边的成败），得出这次占到哪个点或为什么停；
## 收尾按最小规模独立判定吸收岔出点、整片作废或保留，再与宿主的最终区块表对照。
class_name Mod528Bench
extends RefCounted

var cfg: Dictionary
var seed_ := 1
var opts: Dictionary = {}
var gen: Mod528Gen = null
var graph: MapGraph = null


## p_opts：{rings（默认 5）, soft_cap, min_size, max_size}
static func make(p_seed: int, p_opts: Dictionary = {}, raw: Variant = {}) -> Mod528Bench:
	var b := Mod528Bench.new()
	b.cfg = Mod528Keys.resolve(raw)
	b.seed_ = p_seed
	b.opts = p_opts.duplicate()
	return b


func config() -> RingMapConfig:
	var c := RingMapConfig.sample(int(opts.get("rings", 5)))
	if opts.has("soft_cap"):
		c.zone_soft_cap = int(opts.soft_cap)
	if opts.has("min_size") or opts.has("max_size"):
		var r := ZoneRules.new()
		r.min_size = int(opts.get("min_size", r.min_size))
		r.max_size = int(opts.get("max_size", r.max_size))
		c.zone_rules = r
	return c


func host() -> Dictionary:
	gen = Mod528Gen.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(seed_, 0)
	graph = gen.build(config(), rng)
	var fails := {}
	if graph != null:
		var v := MapValidation.new()
		gen.validate(graph, v)
		fails = v.tally()
	return {"built": graph != null, "note": gen.build_note, "grows": gen.grows.map(func(g): return _brief(g)),
		"before": gen.heads_before, "after": gen.heads_after, "zones": gen.zones_after, "fails": fails}


static func _brief(g: Dictionary) -> Dictionary:
	return {"head": g.head, "from": g.from, "size": (g.members as Array).size(), "cap": g.cap,
		"tries": (g.tries as Array).map(func(x): return [x[0], x[1]]), "ok": (g.tries as Array).map(func(x): return x[2]), "claimed": g.claimed, "grew": g.grew}


#region 独立账
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	if gen == null:
		return {"none": true}
	var rows: Array = []
	var mem := {}
	var contested: Array = []
	var shared_from: Array = []
	var pass_front := {}
	var mismatch: Array = []
	for g in gen.grows:
		var h: int = g.head
		if not mem.has(h):
			mem[h] = (g.members as Array).duplicate()
		elif mem[h] != g.members:
			mismatch.append({"head": h, "want_members": mem[h], "got": g.members})
			mem[h] = (g.members as Array).duplicate()
		var members: Array = mem[h]
		var row := {"head": h, "from": g.from, "size": members.size(), "cap": g.cap, "tries": [], "ok": [], "claimed": -1, "grew": false}
		if members.size() >= int(g.cap):
			row.why = "cap"
			rows.append(row)
			continue
		var prot := {}
		for p in g.protected:
			prot[int(p)] = true
		var frontier: Array = []
		var came := {}
		var pointers := {}
		for id in members:
			for n in gen.nbrs[id]:
				var free: bool = n != 0 and not prot.has(n) and not gen.entries.has(n) and int(g.zone[n]) == 0
				if not free:
					continue
				pointers[n] = int(pointers.get(n, 0)) + 1
				if not frontier.has(n):
					frontier.append(n)
					came[n] = id
		for n in pointers:
			if int(pointers[n]) > 1:
				shared_from.append({"head": h, "from": g.from, "cand": n, "members": pointers[n], "came": came[n]})
		row.frontier = frontier.duplicate()
		if String(g.from).begins_with("pass"):
			for n in frontier:
				var key := "%s:%d" % [g.from, n]
				if pass_front.has(key) and int(pass_front[key]) != h:
					contested.append({"from": g.from, "cand": n, "heads": [pass_front[key], h]})
				pass_front[key] = h
		if frontier.is_empty():
			row.why = "no_frontier"
			rows.append(row)
			continue
		var r := RandomNumberGenerator.new()
		r.state = int(g.state)
		var host_ok: Array = (g.tries as Array).map(func(x): return x[2])
		var j := 0
		for i in MapRng.shuffled_range(frontier.size(), r):
			var pick: int = frontier[i]
			(row.tries as Array).append([came[pick], pick])
			var ok: bool = j < host_ok.size() and bool(host_ok[j])
			(row.ok as Array).append(ok)
			j += 1
			if ok:
				row.claimed = pick
				row.grew = true
				members.append(pick)
				break
		row.why = "grew" if row.grew else "blocked"
		rows.append(row)
	for c in contested:
		c.taken_by = -1
		for r in rows:
			if int(r.claimed) == int(c.cand):
				c.taken_by = r.head
	# 收尾
	var fin: Array = []
	var zones := {}
	for hb in gen.heads_before:
		var members: Array = (hb.members as Array).duplicate()
		var f := {"head": hb.id, "size": members.size(), "absorbed": false, "kept": false}
		if members.size() < gen.min_size and int(hb.anchor_zone) == 0 and int(hb.anchor) != 0 and not hb.anchor_entry and not hb.anchor_end:
			members.append(int(hb.anchor))
			f.absorbed = true
		if members.size() >= gen.min_size:
			f.kept = true
			members.sort()
			zones[int(hb.id)] = members
		f.final = members.size()
		fin.append(f)
	return {"rows": rows, "finalize": fin, "zones": zones, "contested": contested, "shared_from": shared_from, "mismatch": mismatch}
#endregion


## 去掉独立账多记的候选表与停止原因再比
static func trim(rows: Array) -> Array:
	return rows.map(func(r):
		var c: Dictionary = (r as Dictionary).duplicate(true)
		c.erase("frontier")
		c.erase("why")
		return c)


## 最终每个点只属于一片：各区成员不重叠，且图上节点的区号一致
func unique() -> Dictionary:
	var seen := {}
	var dup: Array = []
	var wrong: Array = []
	for z in gen.zones_after:
		for id in gen.zones_after[z]:
			if seen.has(id):
				dup.append(id)
			seen[id] = z
	for id in seen:
		if int(gen.zone_final[id]) != int(seen[id]):
			wrong.append(id)
	var stray: Array = []
	for id in gen.zone_final:
		if int(gen.zone_final[id]) != 0 and not seen.has(id):
			stray.append(id)
	return {"dup": dup, "wrong": wrong, "stray": stray}
