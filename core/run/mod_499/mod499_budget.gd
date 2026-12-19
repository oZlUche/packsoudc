## MOD-499：环图的节点预算与各环余量分配。
## 原 RingMapConfig.node_range 给整张图的点数范围（含核心），生成器在范围里抽一个总数、减掉核心交给 counts_for_total：
## 按各环 node_count（0 = 槽位数）等比缩放、取整、夹进 [1, 填充上限]，差额一个一个补给离上限最远的环 / 从最满的环减，至多 4 × 环数 + 8 步。
## 这里自己按槽位、上限、舍入和余量顺序复算（另算一份不设步数上限的作对照），与原入口逐环对照；
## 再用记录用配置跑正式环形生成，记下抽到的总数、计划的各环数与实际铺点数，找首个差异。只读，不改宿主，不改规模参数。
class_name Mod499Budget
extends RefCounted

const FREE_MODE := "res://data/chapters/free_mode.tres"


## 自己的中环：奇数环数取正中一环，偶数取中间两环（1 = 最内环）
static func my_middle(n: int) -> Array:
	if n <= 0:
		return []
	var h := int(floor(float(n) / 2.0))
	return [h + 1] if n % 2 == 1 else [h, h + 1]


static func my_slots(cfg: RingMapConfig, r: int) -> int:
	var i := cfg.rings.size() - r
	var spec: RingSpec = cfg.rings[i] if i >= 0 and i < cfg.rings.size() else null
	if spec != null and spec.slots > 0:
		return spec.slots
	var by_radius := int(floor(TAU * float(r) * cfg.radius_step / maxf(1.0, cfg.arc_per_slot) + 0.5))
	var extra := cfg.mid_ring_extra_slots if my_middle(cfg.rings.size()).has(r) else 0
	return maxi(maxi(1, cfg.min_slots), by_radius) + extra


## 自己的填充上限：严格小于槽位、不超过 fill_cap；下限是内环的 min_slots - 1（但不过上限）
static func my_fill(cfg: RingMapConfig, slots: int, factor: float) -> int:
	var cap := mini(slots - 1, int(floor(float(slots) * cfg.fill_cap)))
	var lo := mini(cap, cfg.min_slots - 1)
	var hi := maxi(1, cap)
	return clampi(int(floor(float(slots) * factor + 0.5)), lo, hi)


## 自己复算分配。limit < 0 = 不设步数上限
static func my_counts(cfg: RingMapConfig, total: int, limit: int = -1) -> Dictionary:
	var n := cfg.rings.size()
	var base: Array = []
	var caps: Array = []
	var slots: Array = []
	for i in n:
		var s := my_slots(cfg, n - i)
		slots.append(s)
		base.append(cfg.rings[i].node_count if cfg.rings[i].node_count > 0 else s)
		caps.append(my_fill(cfg, s, 1.0))
	var base_sum := 0
	for b in base:
		base_sum += int(b)
	if base_sum <= 0 or total <= 0:
		return {"out": base.duplicate(), "base": base, "caps": caps, "slots": slots, "scaled": base.duplicate(), "steps": [], "why": "不缩放（总数或基准为 0）"}
	var out: Array = []
	for i in n:
		out.append(clampi(int(floor(float(base[i]) * float(total) / float(base_sum) + 0.5)), 1, int(caps[i])))
	var scaled := out.duplicate()
	var steps: Array = []
	var why := "凑齐"
	while true:
		var sum := 0
		for x in out:
			sum += int(x)
		if sum == total:
			break
		if limit >= 0 and steps.size() >= limit:
			why = "步数用完"
			break
		var pick := -1
		if sum < total:
			var best := 0
			for i in n:
				var room := int(caps[i]) - int(out[i])
				if room > best:
					best = room
					pick = i
			if pick < 0:
				why = "各环都到上限"
				break
			out[pick] = int(out[pick]) + 1
			steps.append("+%d" % (n - pick))
		else:
			var most := 1
			for i in n:
				if int(out[i]) > most:
					most = int(out[i])
					pick = i
			if pick < 0:
				why = "各环都只剩 1"
				break
			out[pick] = int(out[pick]) - 1
			steps.append("-%d" % (n - pick))
	return {"out": out, "base": base, "caps": caps, "slots": slots, "scaled": scaled, "steps": steps, "why": why}


static func _sum(a: Array) -> int:
	var s := 0
	for x in a:
		s += int(x)
	return s


## 小表：配置怎么改（rings 下标从最外环 0 起）
static func scenes() -> Array:
	return [
		{"name": "自由模式 下限", "cfg": "free", "total": -1},
		{"name": "自由模式 中点", "cfg": "free", "total": -2},
		{"name": "自由模式 上限", "cfg": "free", "total": -3},
		{"name": "样例五环 预算等于基准合计", "cfg": 5, "total": 37},
		{"name": "作者写密一环", "cfg": 5, "set": {"node_count": {1: 11}}, "total": 37},
		{"name": "显式槽位覆盖", "cfg": 5, "set": {"slots": {0: 24}}, "total": 37},
		{"name": "总数超过各环上限之和", "cfg": 5, "total": 80},
		{"name": "总数少于环数", "cfg": 5, "total": 3},
		{"name": "总数为 0", "cfg": 5, "total": 0},
		{"name": "余量并列", "cfg": 4, "set": {"node_count": {0: 4, 1: 4, 2: 4, 3: 4}, "slots": {0: 12, 1: 12, 2: 12, 3: 12}}, "total": 22},
		{"name": "基准偏到一环", "cfg": 5, "set": {"node_count": {0: 100, 1: 1, 2: 1, 3: 1, 4: 1}}, "total": 50},
		{"name": "七环 中点", "cfg": 7, "total": -2},
		{"name": "七环 基准偏到一环（步数上限先用完）", "cfg": 7, "set": {"node_count": {0: 100, 1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1}}, "total": 70},
	]


static func make_cfg(s: Dictionary) -> RingMapConfig:
	var c: RingMapConfig
	if String(str(s["cfg"])) == "free":
		c = (load(FREE_MODE).map_source.generator_config as RingMapConfig).duplicate(true)
	else:
		c = RingMapConfig.sample(int(s["cfg"]))
	var set_: Dictionary = s.get("set", {})
	for field in set_:
		for i in set_[field]:
			c.rings[int(i)].set(String(field), int(set_[field][i]))
	return c


## 原入口的总数（不含核心）：-1 / -2 / -3 = 规模范围下限 / 中点 / 上限各减核心
static func budget_of(c: RingMapConfig, total: int) -> Dictionary:
	var lim := c.node_range()
	if total >= 0:
		return {"with_core": total + 1, "budget": total, "range": lim}
	var pick := lim.x if total == -1 else (lim.y if total == -3 else int(floor(float(lim.x + lim.y) / 2.0)))
	return {"with_core": pick, "budget": pick - 1, "range": lim}


static func row(s: Dictionary) -> Dictionary:
	var c := make_cfg(s)
	var b := budget_of(c, int(s["total"]))
	var total := int(b["budget"])
	var got := Array(c.counts_for_total(total))
	var n := c.rings.size()
	var guarded := my_counts(c, total, 4 * n + 8)
	var free := my_counts(c, total)
	var bad: Array = []
	var notes: Array = []
	if str(got) != str(guarded["out"]):
		bad.append("分配：原 %s，独立 %s" % [got, guarded["out"]])
	for r in range(1, n + 1):
		if c.slots_for_ring(r) != my_slots(c, r):
			bad.append("第 %d 环槽位：原 %d，独立 %d" % [r, c.slots_for_ring(r), my_slots(c, r)])
		if c.fill_count(c.slots_for_ring(r), 1.0) != my_fill(c, my_slots(c, r), 1.0):
			bad.append("第 %d 环上限不同" % r)
	if str(guarded["out"]) != str(free["out"]):
		notes.append("步数上限 %d 先用完：分配 %s（合计 %d），不设上限可到 %s（合计 %d）" % [4 * n + 8, guarded["out"], _sum(guarded["out"]), free["out"], _sum(free["out"])])
	if total > 0 and _sum(got) != total:
		notes.append("合计 %d != 预算 %d（%s）" % [_sum(got), total, guarded["why"]])
	return {"name": s["name"], "rings": n, "range": b["range"], "with_core": b["with_core"], "budget": total, "got": got,
		"mine": guarded, "free": free, "bad": bad, "notes": notes}


## 正式环形生成：记录用配置跑 generate，取命中那轮的总数与计划，数实际各环的点
static func real(cfg: RingMapConfig, sd: int) -> Dictionary:
	var spy := Mod499Spy.of(cfg)
	var gen := RingMapGenerator.new()
	var g := gen.generate(spy, sd)
	var n := spy.ring_count()
	var bad: Array = []
	if g == null or spy.calls.is_empty():
		return {"seed": sd, "bad": ["没有生成出图"], "calls": spy.calls.size()}
	var hit: Dictionary = spy.calls[spy.calls.size() - 1]
	var plan: Array = hit["out"]
	var mine := my_counts(spy, int(hit["total"]), 4 * n + 8)
	if str(plan) != str(mine["out"]):
		bad.append("计划：原 %s，独立 %s" % [plan, mine["out"]])
	var actual: Array = []
	actual.resize(n)
	actual.fill(0)
	var core := 0
	for id in g.node_ids():
		var r := int(g.get_node(id).layout.get("ring", 0))
		if r >= 1 and r <= n:
			actual[n - r] = int(actual[n - r]) + 1
		else:
			core += 1
	var first := ""
	for i in n:
		if int(actual[i]) != int(plan[i]):
			first = "第 %d 环（由内数）：计划 %d，实际 %d" % [n - i, plan[i], actual[i]]
			break
	var lim := spy.node_range()
	if int(hit["total"]) + 1 < lim.x or int(hit["total"]) + 1 > lim.y:
		bad.append("抽到的总数 %d（含核心）不在范围 %s" % [int(hit["total"]) + 1, lim])
	return {"seed": sd, "attempts": gen.attempts_used, "calls": spy.calls.size(), "range": lim, "with_core": int(hit["total"]) + 1, "budget": hit["total"],
		"plan": plan, "actual": actual, "core": core, "nodes": g.node_ids().size(), "first": first, "bad": bad}


static func reals() -> Array:
	var out: Array = []
	var fm := load(FREE_MODE).map_source.generator_config as RingMapConfig
	for sd in [4991, 4992, 4993]:
		var r := real(fm, sd)
		r["name"] = "自由模式 种子 %d" % sd
		out.append(r)
	var r5 := real(RingMapConfig.sample(5), 4994)
	r5["name"] = "样例五环 种子 4994"
	out.append(r5)
	return out


static func look(cfg: Mod499Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod499Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var rows: Array = []
	for s: Dictionary in scenes():
		rows.append(row(s))
	return {"rows": rows, "real": reals()}
