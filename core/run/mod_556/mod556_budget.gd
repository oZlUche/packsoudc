## MOD-556 共用撤离点的行动预算与到达时限：每对相邻路线（RingSpec.route_pairs）两侧各用一份独立局面，
## 从撤离带首点（路线 node_ids 里第一个落在正中环 middle_rings 的点）沿合法路径走到同一个撤离点。
## 自算：有向邻接（单向路只顺着走）上的最少步数与最少行动点（边的 action_cost × 负重倍数；熟门熟路的免费步另记），
## 逐步的累计行动点、倒计时剩余（limit - 累计 × (100 + 难度多扣) / 100）、到达时是否已关（剩余 不超过 closes_at）与能否付费（余额 不少于 fee）。
## 宿主：原 RunState.start / pick_spawn / travel.start_at / step_to（真走）/ CountdownModule.left / extract_closed / try_extract。
## 净回放把路径中间的点预先标成走过（不触发点上事件）；原样回放不标，途中被事件拦下的单列。
## 正式 = 章节原配置、开局余额、时钟从入口沿路线走到首点的行动点；预算样例另给时钟与余额，与正式分开。只读，不改宿主。
class_name Mod556Budget
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const TMP_DIR := "user://mod556_tmp"

var items: ItemDatabase
var enemies: EnemyDatabase
var sets: SetDatabase
var chapter: ChapterDef


static func content() -> Mod556Budget:
	var c := Mod556Budget.new()
	c.items = ItemDatabase.new()
	c.items.load_dir()
	c.enemies = EnemyDatabase.new()
	c.enemies.load_all()
	c.sets = SetDatabase.new()
	c.sets.load_dir()
	c.chapter = load(CHAPTER)
	return c


## 5 环种子 4（MOD-545 同一张）：原生成器原样出图
static func ring5_seed4() -> MapGraph:
	return RingMapGenerator.new().generate(RingMapConfig.sample(5), 4)


## 开一局：{"seed": n} = 章节原配置随机图；{"seed": n, "graph": g} = 这张图按预设的路子载入
func start(src: Dictionary) -> RunState:
	var sd := int(src["seed"])
	if not src.has("graph"):
		return RunState.start(chapter, sd, items, enemies, sets)
	var path := "%s/g%d.json" % [TMP_DIR, sd]
	if MapPreset.save(src["graph"], path) != OK:
		return null
	var ch: ChapterDef = chapter.duplicate()
	var ms: MapSource = chapter.map_source.duplicate()
	ms.mode = MapSource.Mode.PRESET
	ms.preset_path = path
	ch.map_source = ms
	var run := RunState.start(ch, sd, items, enemies, sets)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return run


static func band(g: MapGraph) -> Array:
	return Array(RingMapConfig.middle_rings(int(g.layout_meta.get("ring_count", 0))))


static func band_head(g: MapGraph, route: Dictionary) -> int:
	var b := band(g)
	for id in route.get("node_ids", []):
		if g.has_node(int(id)) and b.has(int(g.get_node(int(id)).layout.get("ring", -1))):
			return int(id)
	return -1


static func exits(g: MapGraph) -> Array:
	var out: Array = []
	for id in g.node_ids():
		if g.get_node(id).type == &"extract":
			out.append(id)
	return out


## 有向邻接：id → [[到, 行动点], ...]（按到达点 id 升序）
static func adj(g: MapGraph, mult: int) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = []
	for e in g.edges:
		var ap := e.action_cost * maxi(1, mult)
		out[e.from_id].append([e.to_id, ap])
		if not e.directed:
			out[e.to_id].append([e.from_id, ap])
	for id in out:
		(out[id] as Array).sort_custom(func(x: Array, y: Array) -> bool: return int(x[0]) < int(y[0]))
	return out


## 最优路径：by_ap = 先比行动点再比步数，否则先比步数再比行动点；同分先到的（邻点 id 小的）留
static func best_path(g: MapGraph, from: int, to: int, mult: int, by_ap: bool) -> Dictionary:
	var a := adj(g, mult)
	var big := 100000
	var dist := {from: 0}
	var prev := {}
	var done := {}
	while true:
		var cur := -1
		for k in dist:
			if not done.has(k) and (cur < 0 or int(dist[k]) < int(dist[cur]) or (int(dist[k]) == int(dist[cur]) and int(k) < cur)):
				cur = int(k)
		if cur < 0 or cur == to:
			break
		done[cur] = true
		for nb: Array in a[cur]:
			var w := (int(nb[1]) * big + 1) if by_ap else (big + int(nb[1]))
			var nd := int(dist[cur]) + w
			if not dist.has(nb[0]) or nd < int(dist[nb[0]]):
				dist[nb[0]] = nd
				prev[nb[0]] = cur
	if not dist.has(to):
		return {}
	var path: Array = [to]
	while path[0] != from:
		path.push_front(int(prev[path[0]]))
	return {"path": path, "steps": path.size() - 1, "ap": path_ap(g, path, mult)}


static func path_ap(g: MapGraph, path: Array, mult: int) -> int:
	var s := 0
	for i in range(1, path.size()):
		var best := -1
		for e in g.edges:
			var fwd: bool = e.from_id == int(path[i - 1]) and e.to_id == int(path[i])
			var back: bool = not e.directed and e.to_id == int(path[i - 1]) and e.from_id == int(path[i])
			if (fwd or back) and (best < 0 or e.action_cost < best):
				best = e.action_cost
		s += best * maxi(1, mult)
	return s


## 入口沿路线走到首点花的行动点（正式口径的起始时钟）
static func prefix_ap(g: MapGraph, route: Dictionary, head: int, mult: int) -> int:
	var ids: Array = route.get("node_ids", [])
	var k := ids.find(head)
	return path_ap(g, ids.slice(0, k + 1), mult) if k > 0 else 0


static func my_left(limit: int, total: int, pct: int) -> int:
	if limit <= 0:
		return -1
	@warning_ignore("integer_division")
	return maxi(0, limit - total * (100 + maxi(0, pct)) / 100)


## 一侧一个出口的真实回放。sample = {"clock": 起始累计行动点, "funds": 余额}（缺 = 正式口径）
func replay(src: Dictionary, route_i: int, exit_id: int, path: Array, sample: Dictionary, clean: bool) -> Dictionary:
	var run := start(src)
	var g := run.map
	var route: Dictionary = g.routes[route_i]
	var entry := int(route.get("entry_id", -1))
	var head := int(path[0])
	var mult := run.travel.action_cost_mult
	run.events.pause_before_battle = true     # 与正式游戏同：开打前先停在战前准备屏（game_flow 也这么设）
	run.pick_spawn(entry)
	run.travel.start_at(head)
	if clean:
		for k in range(1, path.size() - 1):
			g.get_node(int(path[k])).state = MapNode.State.VISITED
	var clock0 := int(sample.get("clock", prefix_ap(g, route, head, mult)))
	run.travel.clock.total = clock0
	if sample.has("funds") and run.wallet != null:
		var d := int(sample["funds"]) - run.wallet.balance
		if d > 0:
			run.wallet.earn(d, &"mod556")
		elif d < 0:
			run.wallet.spend(-d, &"mod556")
	var cd := CountdownModule.of(run)
	var limit := cd.limit() if cd != null else 0
	var pct := run.difficulty.countdown_percent if run.difficulty != null else 0
	var ex := g.get_node(exit_id)
	var closes := PaidExtracts.closes_at(ex)
	var fee := PaidExtracts.fee_of(ex)
	var rows: Array = []
	var bad: Array = []
	var total := clock0
	var stop := {}
	for k in range(1, path.size()):
		var to := int(path[k])
		var before := run.travel.clock.total
		if not run.step_to(to):
			stop = {"at": run.travel.current_id, "to": to, "why": "pending" if not run.events.pending_battle.is_empty() else "refused"}
			break
		total += path_ap(g, [path[k - 1], to], mult)
		var r := {"to": to, "ap": run.travel.clock.total - before, "total": run.travel.clock.total,
			"left": cd.left() if cd != null else -1, "my_left": my_left(limit, total, pct),
			"closed": cd.extract_closed(ex) if cd != null else false}
		if int(r["total"]) != total or int(r["left"]) != int(r["my_left"]):
			bad.append("第 %d 步账不符" % k)
		rows.append(r)
		if run.travel.is_holding():
			stop = {"at": to, "to": to, "why": "held"}
			break
		if k < path.size() - 1 and not run.events.pending_battle.is_empty():
			stop = {"at": to, "to": int(path[k + 1]), "why": "pending"}
			break
	var arrived := run.travel.current_id == exit_id and stop.is_empty()
	var left := my_left(limit, total, pct)
	var closed := limit > 0 and closes >= 0 and left <= closes
	var bal := run.wallet.balance if run.wallet != null else 0
	var afford := fee <= 0 or bal >= fee
	var want := arrived and not closed and afford
	var got := run.try_extract() if arrived else false
	if arrived and got != want:
		bad.append("撤离判定：自算 %s / try_extract %s" % [want, got])
	if got and run.wallet != null and run.wallet.balance != bal - maxi(0, fee):
		bad.append("付费后余额不符")
	return {"route": route_i, "entry": entry, "head": head, "exit": exit_id, "path": path, "clock0": clock0, "funds": bal,
		"limit": limit, "closes_at": closes, "fee": fee, "rows": rows, "stop": stop, "arrived": arrived,
		"arrive_total": total, "arrive_left": left, "closed": closed, "afford": afford, "want": want, "got": got, "bad": bad, "mult": mult,
		"free_every": run.travel.free_step_every}


## 一张图的全部路线对：每侧每个出口，最少步数与最少行动点两条路径；最少行动点那条做净回放（判可用），原样回放列拦截
func pairs(src: Dictionary, sample: Dictionary = {}, raw: bool = true) -> Dictionary:
	var run := start(src)
	if run == null:
		return {"made": false}
	var g := run.map
	var mult := run.travel.action_cost_mult
	var out: Array = []
	var side_cache := {}
	for pr: Array in RingSpec.route_pairs(g.routes.size()):
		var sides: Array = []
		for ri: int in pr:
			if not side_cache.has(ri):
				var head := band_head(g, g.routes[ri])
				var per := {}
				for ex: int in exits(g):
					var by_ap := best_path(g, head, ex, mult, true) if head >= 0 else {}
					var by_steps := best_path(g, head, ex, mult, false) if head >= 0 else {}
					if by_ap.is_empty():
						per[ex] = {"reach": false}
						continue
					var rp := replay(src, ri, ex, by_ap["path"], sample, true)
					var row := {"reach": true, "steps": by_steps["steps"], "steps_ap": by_steps["ap"], "ap": by_ap["ap"], "ap_steps": by_ap["steps"],
						"path": by_ap["path"], "replay": rp}
					if raw:
						var rr := replay(src, ri, ex, by_ap["path"], sample, false)
						row["raw_stop"] = rr["stop"]
					per[ex] = row
				side_cache[ri] = {"route": ri, "head": head, "per": per}
			sides.append(side_cache[ri])
		var both: Array = []
		for ex: int in exits(g):
			var ok := true
			for s: Dictionary in sides:
				var p: Dictionary = s["per"].get(ex, {})
				if not bool(p.get("reach", false)) or not bool(p["replay"]["got"]):
					ok = false
			if ok:
				both.append(ex)
		out.append({"pair": pr, "sides": sides, "both": both})
	return {"made": true, "pairs": out, "exits": exits(g), "routes": g.routes.size(), "band": band(g),
		"fees": exits(g).map(func(x: int) -> int: return PaidExtracts.fee_of(g.get_node(x))),
		"closes": exits(g).map(func(x: int) -> int: return PaidExtracts.closes_at(g.get_node(x))),
		"limit": CountdownModule.of(run).limit() if CountdownModule.of(run) != null else 0, "funds": run.wallet.balance if run.wallet != null else 0}


## 近路贵：在某侧到某出口的最少步数路径上，逐条把边的 action_cost 改成 5，直到最少行动点路径换了一条；返回改过的图与说明
static func costly_shortcut(base: MapGraph) -> Dictionary:
	for ri in base.routes.size():
		var head := band_head(base, base.routes[ri])
		for ex: int in exits(base):
			var st := best_path(base, head, ex, 1, false)
			if st.is_empty() or int(st["steps"]) < 1:
				continue
			var path: Array = st["path"]
			for k in range(1, path.size()):
				var g := MapGraph.from_dict(base.to_dict())
				var e := g.edge_between(int(path[k - 1]), int(path[k]))
				if e == null:
					e = g.edge_between(int(path[k]), int(path[k - 1]))
				e.action_cost = 5
				var a := best_path(g, head, ex, 1, true)
				var b := best_path(g, head, ex, 1, false)
				if not a.is_empty() and str(a["path"]) != str(b["path"]):
					return {"graph": g, "route": ri, "exit": ex, "edge": [int(path[k - 1]), int(path[k])], "steps_path": b, "ap_path": a}
	return {}


## 途中拦截：首点先绕到一个战斗点再去出口；原样回放（不预标走过）看在哪儿被拦下
func detour(src: Dictionary, route_i: int, ex: int) -> Dictionary:
	var run := start(src)
	var g := run.map
	var head := band_head(g, g.routes[route_i])
	var best := {}
	for id in g.node_ids():
		if g.get_node(id).type != &"battle" or id == head:
			continue
		var p1 := best_path(g, head, id, 1, true)
		var p2 := best_path(g, id, ex, 1, true)
		if p1.is_empty() or p2.is_empty() or (p1["path"] as Array).has(ex):
			continue
		var n := int(p1["steps"]) + int(p2["steps"])
		if best.is_empty() or n < int(best["n"]):
			var path: Array = (p1["path"] as Array).duplicate()
			path.append_array((p2["path"] as Array).slice(1))
			best = {"n": n, "via": id, "path": path}
	if best.is_empty():
		return {}
	var raw := replay(src, route_i, ex, best["path"], {}, false)
	var clean := replay(src, route_i, ex, best["path"], {}, true)
	return {"via": best["via"], "path": best["path"], "raw": raw, "clean": clean}


static func bad_of(r: Dictionary) -> Array:
	var out: Array = []
	for pr: Dictionary in r.get("pairs", []):
		for s: Dictionary in pr["sides"]:
			for ex in s["per"]:
				var p: Dictionary = s["per"][ex]
				if p.has("replay"):
					out.append_array(p["replay"]["bad"])
	return out


static func look(c: Mod556Config) -> Dictionary:
	if c.why() != "":
		return {"shown": false, "why": c.why()}
	return {"shown": true}
