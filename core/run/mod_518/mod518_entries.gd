## MOD-518：外环有空槽时，出生点间距能否满足。
## 独立推导：给定最外环已占槽，按同一随机状态、同一抽法重放「抽起点下标 → 轮流换起点 → 每个理想位置附近随机挑、没有就挑最近」，
## 与原 _choose_entries / _place_entries 的所选槽、入口编号、build_note、随机状态逐项比；
## 另在小环上全列全部满足环形间距的组合，看「原选法失败而确有解」的情形。成图再用 _validate_entry_gap 与独立量距复核。只读，不改宿主。
class_name Mod518Entries
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const CAP := 200000


#region 小工具
static func dist(a: int, b: int, slots: int) -> int:
	var f := posmod(a - b, slots)
	return mini(f, slots - f)


static func min_gap_of(picked: Array, slots: int) -> int:
	var best := -1
	for i in picked.size():
		for j in range(i + 1, picked.size()):
			var d := dist(int(picked[i]), int(picked[j]), slots)
			best = d if best < 0 else mini(best, d)
	return best


static func sorted_ints(a: Array) -> Array:
	var out: Array = a.map(func(x: Variant) -> int: return int(x))
	out.sort()
	return out
#endregion


#region 独立推导
## 原选法的独立重放。filled = 已占槽（任意顺序），count = 有效数，min_gap = entry_min_gap；rng 已摆到原状态
static func my_choose(filled_in: Array, slots: int, count: int, min_gap: int, rng: RandomNumberGenerator) -> Dictionary:
	var filled := sorted_ints(filled_in)
	var n := filled.size()
	var want := clampi(count, 1, n)
	var gap := maxi(1, min_gap) if want > 1 else 0
	var row := {"filled": filled, "slots": slots, "count": count, "want": want, "gap": gap, "first": -1, "tries": [],
		"picked": [], "note": ""}
	if want * gap > slots:
		row["note"] = "出生点放不下：%d 个出生点 × 间隔 %d > 最外环 %d 个槽位" % [want, gap, slots]
		return row
	var stride := float(slots) / float(want)
	var jitter := maxi(0, floori((stride - float(gap)) / 2.0))
	row["stride"] = stride
	row["jitter"] = jitter
	var first := rng.randi_range(0, n - 1)
	row["first"] = first
	var picked: Array = []
	for k in n:
		var start: int = filled[(first + k) % n]
		picked = my_place(start, filled, want, gap, slots, stride, jitter, rng)
		(row["tries"] as Array).append({"start": start, "picked": picked.duplicate()})
		if not picked.is_empty():
			break
	if picked.is_empty():
		row["note"] = "出生点放不下：空白区把最外环切得太碎，凑不出 %d 个间隔 %d 的点" % [want, gap]
		return row
	picked.sort()
	row["picked"] = picked
	return row


static func my_place(start: int, filled: Array, want: int, gap: int, slots: int, stride: float, jitter: int,
		rng: RandomNumberGenerator) -> Array:
	var picked: Array = []
	for i in want:
		var target := posmod(start + roundi(stride * i), slots)
		var near: Array = []
		var rest: Array = []
		for s: int in filled:
			var ok := true
			for p: int in picked:
				if dist(s, p, slots) < gap:
					ok = false
					break
			if not ok:
				continue
			if dist(s, target, slots) <= jitter:
				near.append(s)
			else:
				rest.append(s)
		if not near.is_empty():
			picked.append(near[rng.randi_range(0, near.size() - 1)])
		elif not rest.is_empty():
			var best: int = rest[0]
			for s: int in rest:
				if dist(s, target, slots) < dist(best, target, slots):
					best = s
			picked.append(best)
		else:
			return []
	return picked


## 全列：已占槽里选 want 个、两两环形距离 ≥ gap 的组合有几组（数到 CAP 为止），第一组是哪组
static func exhaust(filled_in: Array, slots: int, want: int, gap: int) -> Dictionary:
	var filled := sorted_ints(filled_in)
	var box := {"count": 0, "first": []}
	_walk(filled, slots, want, gap, 0, [], box)
	return {"count": int(box["count"]), "first": box["first"], "capped": int(box["count"]) >= CAP}


static func _walk(filled: Array, slots: int, want: int, gap: int, from: int, cur: Array, box: Dictionary) -> void:
	if int(box["count"]) >= CAP:
		return
	if cur.size() == want:
		if (box["first"] as Array).is_empty():
			box["first"] = cur.duplicate()
		box["count"] = int(box["count"]) + 1
		return
	for i in range(from, filled.size()):
		if filled.size() - i < want - cur.size():
			return
		var s: int = filled[i]
		var ok := true
		for p: int in cur:
			if dist(s, p, slots) < gap:
				ok = false
				break
		if ok:
			cur.append(s)
			_walk(filled, slots, want, gap, i + 1, cur, box)
			cur.pop_back()
#endregion


#region 宿主（合成槽表）
static func synth_cfg(slots: int, count: int, min_gap: int) -> RingMapConfig:
	var cfg := RingMapConfig.new()
	var spec := RingSpec.new()
	spec.slots = slots
	cfg.rings = [spec] as Array[RingSpec]
	cfg.entry_count = count
	cfg.entry_min_gap = min_gap
	return cfg


## 槽号 s 上放节点编号 100 + s
static func host_choose(filled: Array, slots: int, count: int, min_gap: int, sd: int) -> Dictionary:
	var gen := RingMapGenerator.new()
	gen._cfg = synth_cfg(slots, count, min_gap)
	var map := {}
	for s in filled:
		map[int(s)] = 100 + int(s)
	gen._ring_slots = [{}, map]
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	gen._rng = rng
	gen.build_note = ""
	var ids := Array(gen._choose_entries())
	return {"ids": ids, "note": gen.build_note, "rng_after": rng.state}


## 一格：原选法 + 独立重放 + 全列，逐项比
static func check(filled: Array, slots: int, count: int, min_gap: int, sd: int) -> Dictionary:
	var h := host_choose(filled, slots, count, min_gap, sd)
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var mine := my_choose(filled, slots, count, min_gap, rng)
	var ex := exhaust(filled, slots, int(mine["want"]), int(mine["gap"]))
	var bad: Array = []
	var mine_ids: Array = (mine["picked"] as Array).map(func(s: Variant) -> int: return 100 + int(s))
	if str(h["ids"]) != str(mine_ids):
		bad.append("入口：原 %s，独立 %s" % [h["ids"], mine_ids])
	if String(h["note"]) != String(mine["note"]):
		bad.append("build_note：原「%s」，独立「%s」" % [h["note"], mine["note"]])
	if int(h["rng_after"]) != rng.state:
		bad.append("随机状态不同")
	var got: Array = (h["ids"] as Array).map(func(i: Variant) -> int: return int(i) - 100)
	var gap_now := min_gap_of(got, slots)
	if got.size() > 1 and gap_now < int(mine["gap"]):
		bad.append("所选槽 %s 最小间距 %d < %d" % [got, gap_now, mine["gap"]])
	var missed := got.is_empty() and int(ex["count"]) > 0 and String(mine["note"]).begins_with("出生点放不下：空白区")
	return {"filled": mine["filled"], "slots": slots, "count": count, "want": mine["want"], "gap": mine["gap"],
		"seed": sd, "first": mine["first"], "tries": mine["tries"], "picked": got, "ids": h["ids"], "min_gap": gap_now,
		"note": h["note"], "solutions": ex["count"], "example": ex["first"], "missed": missed, "bad": bad}
#endregion


#region 情形
## 槽表：已占槽；count = 有效数；gap = entry_min_gap
static func scenes() -> Array:
	return [
		{"name": "跨零槽相邻", "slots": 8, "filled": [0, 1, 6, 7], "count": 2, "gap": 3, "seed": 5181},
		{"name": "刚好放满", "slots": 6, "filled": [0, 1, 2, 3, 4, 5], "count": 3, "gap": 2, "seed": 5182},
		{"name": "碎片空槽", "slots": 12, "filled": [0, 1, 3, 4, 6, 7, 9, 10], "count": 4, "gap": 3, "seed": 5183},
		{"name": "换起点有解", "slots": 6, "filled": [0, 1, 2, 3], "count": 2, "gap": 3, "seed": 5180},
		{"name": "请求多于实点", "slots": 12, "filled": [0, 4, 8], "count": 5, "gap": 2, "seed": 5184},
		{"name": "单入口", "slots": 8, "filled": [2, 3, 5], "count": 1, "gap": 5, "seed": 5185},
		{"name": "确无解·个数乘间距超槽数", "slots": 10, "filled": [0, 2, 4, 6, 8], "count": 4, "gap": 3, "seed": 5186},
		{"name": "确无解·碎片凑不出", "slots": 12, "filled": [0, 1, 2], "count": 2, "gap": 4, "seed": 5187},
		{"name": "有解却失败", "slots": 8, "filled": [0, 1, 7], "count": 2, "gap": 2, "seed": 4},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


static func run_scene(s: Dictionary) -> Dictionary:
	var c := check(s["filled"], int(s["slots"]), int(s["count"]), int(s["gap"]), int(s["seed"]))
	c["name"] = s["name"]
	return c


## 成图校验：最外环 slots 个槽，出生点放在 orders 上，要求间距 need
static func validate_case(slots: int, orders: Array, need: int) -> Dictionary:
	var g := MapGraph.new()
	g.layout_kind = &"ring"
	g.layout_meta = {"ring_count": 1, "ring_slots": {1: slots}}
	var ring_of := {}
	for i in orders.size():
		var n := MapNode.new()
		n.id = 100 + i
		n.layout = {"ring": 1, "order": int(orders[i])}
		g.add_node(n)
		g.entry_ids.append(n.id)
		ring_of[n.id] = 1
	var gen := RingMapGenerator.new()
	gen._cfg = synth_cfg(slots, orders.size(), need)
	var v := MapValidation.new()
	gen._validate_entry_gap(g, v, ring_of)
	var mine := min_gap_of(orders, slots)
	var host_ok := not v.rules().has(&"entry_gap")
	var my_ok := orders.size() < 2 or mine >= need
	return {"slots": slots, "orders": orders, "need": need, "min_gap": mine, "host_ok": host_ok, "my_ok": my_ok,
		"bad": [] if host_ok == my_ok else ["校验：原 %s，独立 %s" % [host_ok, my_ok]]}


const VALIDATE := [[8, [0, 7], 2], [8, [0, 6], 2], [8, [1, 5], 4], [12, [0, 4, 8], 4], [12, [0, 4, 7], 4], [6, [3], 9]]
#endregion


#region 正式环图
static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	if scale == "":
		return cfg
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


## 一次 _choose_entries 调用的重放与全列
static func replay(c: Dictionary) -> Dictionary:
	var map: Dictionary = c["map"]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c["rng"]["seed"])
	rng.state = int(c["rng"]["state"])
	var mine := my_choose(map.keys(), int(c["slots"]), int(c["effective"]), int(c["min_gap"]), rng)
	var ids: Array = (mine["picked"] as Array).map(func(s: Variant) -> int: return int(map[s]))
	var bad: Array = []
	if str(ids) != str(c["ids"]):
		bad.append("入口：原 %s，独立 %s" % [c["ids"], ids])
	if String(mine["note"]) != String(c["note"]):
		bad.append("build_note：原「%s」，独立「%s」" % [c["note"], mine["note"]])
	if rng.state != int(c["rng_after"]):
		bad.append("随机状态不同")
	var ex := exhaust(map.keys(), int(c["slots"]), int(mine["want"]), int(mine["gap"]))
	var missed := (c["ids"] as Array).is_empty() and int(ex["count"]) > 0 and String(mine["note"]).begins_with("出生点放不下：空白区")
	return {"slots": c["slots"], "filled": mine["filled"], "count": c["count"], "effective": c["effective"], "want": mine["want"],
		"gap": mine["gap"], "first": mine["first"], "starts": (mine["tries"] as Array).size(), "picked": mine["picked"],
		"ids": c["ids"], "min_gap": min_gap_of(mine["picked"], int(c["slots"])), "note": c["note"],
		"solutions": ex["count"], "missed": missed, "bad": bad}


static func real(sd: int, scale: String = "") -> Dictionary:
	var gen := Mod518Gen.new()
	var made := gen.generate(config(scale), sd)
	if gen.calls.is_empty():
		return {"seed": sd, "scale": scale, "made": false, "bad": ["没跑到选出生点"]}
	var rows: Array = []
	var bad: Array = []
	for c: Dictionary in gen.calls:
		var r := replay(c)
		rows.append(r)
		bad.append_array(r["bad"])
	# 成图：入口编号 = 最后一次所选；每个入口在最外环、layout.order 就是所选槽；原校验与独立量距一致
	var last: Dictionary = gen.calls.back()
	var mapping: Array = []
	if made != null:
		if str(Array(made.entry_ids)) != str(last["ids"]):
			bad.append("成图入口 %s != 最后所选 %s" % [Array(made.entry_ids), last["ids"]])
		var slot_of := {}
		for s in last["map"]:
			slot_of[int(last["map"][s])] = int(s)
		var orders: Array = []
		var ring_of := {}
		for id in made.node_ids():
			ring_of[id] = int(made.get_node(id).layout.get("ring", -1))
		for id in made.entry_ids:
			var n := made.get_node(id)
			var ring := int(n.layout.get("ring", -1))
			var order := int(n.layout.get("order", -1))
			mapping.append({"id": id, "slot": slot_of.get(id, -1), "ring": ring, "order": order})
			if ring != int(last["outer"]) or order != int(slot_of.get(id, -2)):
				bad.append("入口 %d：所选槽 %s，成图在第 %d 环第 %d 槽" % [id, slot_of.get(id, -1), ring, order])
			orders.append(order)
		if RingSpec.slots_of(made, int(last["outer"]), 0) != int(last["slots"]):
			bad.append("成图最外环槽数 %d != %d" % [RingSpec.slots_of(made, int(last["outer"]), 0), last["slots"]])
		var v := MapValidation.new()
		gen._validate_entry_gap(made, v, ring_of)
		var host_ok := not v.rules().has(&"entry_gap")
		var my_ok := orders.size() < 2 or min_gap_of(orders, int(last["slots"])) >= int(last["min_gap"])
		if host_ok != my_ok:
			bad.append("成图校验：原 %s，独立 %s" % [host_ok, my_ok])
	return {"seed": sd, "scale": scale, "made": made != null, "attempts": gen.attempts_used, "calls": gen.calls.size(),
		"rows": rows, "mapping": mapping, "bad": bad}
#endregion


## 每档扫 span 个种子：调用次数、失败次数、有解却失败、两种 build_note、配置数被夹、对照不一致
static func scan(scale: String, start: int, span: int) -> Dictionary:
	var out := {"scale": scale, "maps": 0, "made": 0, "calls": 0, "failed": 0, "missed": 0, "note_over": 0, "note_split": 0,
		"clamped": 0, "short": 0, "hopped": 0, "bad": 0, "missed_at": []}
	for sd in range(start, start + span):
		var r := real(sd, scale)
		out["maps"] += 1
		if r.get("made", false):
			out["made"] += 1
		out["bad"] += (r["bad"] as Array).size()
		for c: Dictionary in r.get("rows", []):
			out["calls"] += 1
			if (c["ids"] as Array).is_empty():
				out["failed"] += 1
			if c["missed"]:
				out["missed"] += 1
				if (out["missed_at"] as Array).size() < 5:
					(out["missed_at"] as Array).append({"seed": sd, "slots": c["slots"], "filled": c["filled"], "want": c["want"], "gap": c["gap"]})
			if String(c["note"]).contains("×"):
				out["note_over"] += 1
			elif String(c["note"]) != "":
				out["note_split"] += 1
			if int(c["count"]) != int(c["effective"]):
				out["clamped"] += 1
			if int(c["starts"]) > 1:
				out["hopped"] += 1
			if int(c["want"]) < int(c["effective"]):
				out["short"] += 1
	return out


## 小环全列：slots 从 lo 到 hi，全部已占槽组合 × 个数 2～4 × 间距 1～4（个数 × 间距不超槽数）× 种子 1～seeds；
## 数有解的槽表、原选法至少一个种子失败的槽表、全部种子都失败的槽表，以及对照不一致
static func sweep(lo: int, hi: int, seeds: int) -> Array:
	var out: Array = []
	for slots in range(lo, hi + 1):
		var row := {"slots": slots, "tables": 0, "solvable": 0, "missed": 0, "always": 0, "runs": 0, "missed_runs": 0, "bad": 0, "first": []}
		for mask in range(1, 1 << slots):
			var filled: Array = []
			for s in slots:
				if mask & (1 << s):
					filled.append(s)
			for want in range(2, 5):
				if want > filled.size():
					continue
				for gap in range(1, 5):
					if want * gap > slots:
						continue
					row["tables"] += 1
					var solvable := int(exhaust(filled, slots, want, gap)["count"]) > 0
					if solvable:
						row["solvable"] += 1
					var fails := 0
					for sd in range(1, seeds + 1):
						var c := check(filled, slots, want, gap, sd)
						row["runs"] += 1
						row["bad"] += (c["bad"] as Array).size()
						if c["missed"]:
							fails += 1
							if (row["first"] as Array).is_empty():
								row["first"] = [{"filled": filled, "want": want, "gap": gap, "seed": sd, "example": c["example"]}]
					row["missed_runs"] += fails
					if fails > 0:
						row["missed"] += 1
					if fails == seeds:
						row["always"] += 1
		out.append(row)
	return out


static func look(cfg: Mod518Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod518Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(run_scene(s))
	var vals: Array = []
	for p: Array in VALIDATE:
		vals.append(validate_case(int(p[0]), p[1], int(p[2])))
	var real_rows: Array = []
	for p: Array in REAL:
		real_rows.append(real(int(p[0]), String(p[1])))
	return {"rows": rows, "validate": vals, "real": real_rows}


const REAL := [[5181, ""], [5182, "small"], [5183, "medium"], [5184, "large"]]
