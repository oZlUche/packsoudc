## MOD-529：格阵稀疏层选点和跨层补位的核对。
##
## 只读宿主：按形状的允许列、填充率、跨层斜度，独立重放 [method LatticeMapGenerator._place_nodes] 建边之前的选点，
## 逐层记下初选列、强制列、为下层补的落脚点、超过初始目标的原因、首个失败层列与 build_note；
## 再跑真实的 _place_nodes / build，对照每层列集、失败说明与随机状态。三个小判定（有没有底、够不够得着、最近可补列）另写一遍交叉对照。
class_name Mod529LatticeRows
extends RefCounted


## 用现成形状直接造图的格阵生成器（单测与工具用）
class ShapeGen extends LatticeMapGenerator:
	var fixed: LatticeShape = null

	func shape(_cfg: Resource) -> LatticeShape:
		return fixed

	func default_config() -> Resource:
		return null


static func reach_at(s: LatticeShape, r: int) -> int:
	return 0 if s.is_straight(r) or s.is_straight(r - 1) else s.forward_reach


static func within(s: LatticeShape, c: int, cols: Array, r: int) -> bool:
	var reach := reach_at(s, r)
	for o in cols:
		if absi(int(o) - c) <= reach:
			return true
	return false


static func backing(s: LatticeShape, c: int, below: Array, r: int) -> bool:
	return r == 0 or within(s, c, below, r)


## 最近的可补列（并列取列号小的）；没有 -1
static func nearest(s: LatticeShape, c_below: int, allowed: Array, picked: Array, r: int) -> int:
	var reach := reach_at(s, r)
	var cands: Array = []
	for c in allowed:
		if not picked.has(c) and absi(int(c) - c_below) <= reach:
			cands.append(int(c))
	if cands.is_empty():
		return -1
	cands.sort_custom(func(a: int, b: int) -> bool: return absi(a - c_below) < absi(b - c_below) or (absi(a - c_below) == absi(b - c_below) and a < b))
	return cands[0]


## 独立重放。返回 {rows: [每层一行], ok, fail: {row, col, stage}, note, state}
static func replay(s: LatticeShape, rng: RandomNumberGenerator) -> Dictionary:
	var last := s.row_count() - 1
	var chosen: Array = []
	var rows: Array = []
	var out := {"rows": rows, "ok": false, "fail": {}, "note": ""}
	for r in s.row_count():
		var allowed: Array = (s.rows[r]["cols"] as Array).duplicate()
		allowed.sort()
		var forced: Array = []
		for rr in [r - 1, r + 1]:
			if s.is_straight(rr):
				for c in s.rows[rr]["cols"]:
					if not forced.has(int(c)):
						forced.append(int(c))
		if r == last:
			for c in s.goal_cols():
				if not forced.has(c):
					forced.append(c)
		var full := ""
		if r == 0:
			full = "第 0 层"
		elif r == last:
			full = "最后一层"
		elif s.is_straight(r):
			full = "直上层"
		elif s.is_straight(r - 1) or s.is_straight(r + 1):
			full = "直上层相邻"
		var row := {"r": r, "allowed": allowed, "fill": float(s.rows[r]["fill"]), "full": full, "want": allowed.size(),
			"forced": forced, "initial": [], "fixes": [], "picked": [], "over": []}
		rows.append(row)
		var picked: Array = []
		if full != "":
			picked = allowed.duplicate()
			row["initial"] = picked.duplicate()
		else:
			var want := clampi(roundi(float(allowed.size()) * float(s.rows[r]["fill"])), 1, allowed.size())
			row["want"] = want
			var pool := MapRng.shuffled(allowed, rng)
			for c in pool:
				if forced.has(int(c)) and not picked.has(int(c)):
					picked.append(int(c))
			var n_forced := picked.size()
			var below: Array = chosen[r - 1] if r > 0 else []
			for c in pool:
				if picked.size() >= want:
					break
				if not picked.has(int(c)) and backing(s, int(c), below, r):
					picked.append(int(c))
			row["initial"] = picked.duplicate()
			if n_forced > want:
				(row["over"] as Array).append("强制列 %d 个多于目标 %d" % [n_forced, want])
			if r > 0:
				for c_below in below:
					if within(s, int(c_below), picked, r):
						continue
					var fix := nearest(s, int(c_below), allowed, picked, r)
					if fix < 0:
						out["fail"] = {"row": r - 1, "col": int(c_below), "stage": "补点失败"}
						out["note"] = "第 %d 层的 %d 列向上没路可连" % [r - 1, c_below]
						row["picked"] = picked.duplicate()
						return out
					var tie := false
					for c in allowed:
						if int(c) != fix and not picked.has(int(c)) and absi(int(c) - int(c_below)) == absi(fix - int(c_below)):
							tie = true
					(row["fixes"] as Array).append({"below": int(c_below), "at": fix, "tie": tie})
					picked.append(fix)
				if not (row["fixes"] as Array).is_empty():
					(row["over"] as Array).append("为下层补 %d 个" % (row["fixes"] as Array).size())
			picked.sort()
		row["picked"] = picked
		chosen.append(picked)
	for r in range(1, s.row_count()):
		if s.is_straight(r):
			for c in s.rows[r]["cols"]:
				if not (chosen[r - 1] as Array).has(int(c)):
					out["fail"] = {"row": r, "col": int(c), "stage": "线段口缺格"}
					out["note"] = "第 %d 层的 %d 列是线段口，下面那层却没点" % [r, c]
					return out
			continue
		for c_below in chosen[r - 1]:
			if not within(s, int(c_below), chosen[r], r):
				out["fail"] = {"row": r - 1, "col": int(c_below), "stage": "复查够不着"}
				out["note"] = "第 %d 层的 %d 列向上没路可连" % [r - 1, c_below]
				return out
	for r in s.row_count():
		for c in chosen[r]:
			rng.randi()     # 建点：每个点一颗 content_seed
	out["ok"] = true
	return out


static func copy_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = rng.seed
	g.state = rng.state
	return g


## 真实 _place_nodes（只到建点，不建边）：每层列集、build_note、随机状态
static func real_place(gen: LatticeMapGenerator, s: LatticeShape, rng: RandomNumberGenerator) -> Dictionary:
	gen._shape = s
	gen._rng = rng
	gen._graph = MapGraph.new()
	gen.build_note = ""
	var ok := gen._place_nodes()
	var cols: Array = []
	for table in gen._cells:
		var k: Array = (table as Dictionary).keys()
		k.sort()
		cols.append(k)
	return {"ok": ok, "cols": cols, "note": gen.build_note, "state": rng.state}


## 对照：独立重放 vs 真实 _place_nodes（同一随机起点的两份拷贝）
static func check(gen: LatticeMapGenerator, s: LatticeShape, p_seed: int) -> Dictionary:
	var base := RandomNumberGenerator.new()
	base.seed = p_seed
	var a := copy_rng(base)
	var b := copy_rng(base)
	var want := replay(s, a)
	var got := real_place(gen, s, b)
	var diffs: Array[String] = []
	if bool(want["ok"]) != bool(got["ok"]):
		diffs.append("成败 %s / %s" % [want["ok"], got["ok"]])
	if String(want["note"]) != String(got["note"]):
		diffs.append("说明「%s」/「%s」" % [want["note"], got["note"]])
	if bool(want["ok"]):
		for r in (want["rows"] as Array).size():
			if (want["rows"][r]["picked"] as Array) != (got["cols"][r] as Array):
				diffs.append("第 %d 层 %s / %s" % [r, str(want["rows"][r]["picked"]), str(got["cols"][r])])
				break
		if a.state != b.state:
			diffs.append("随机状态不同")
	return {"want": want, "got": got, "diffs": diffs}


## 整图：形状拒绝 / 补点失败 / 类型失败 / 造出来但校验不过 / 通过；造出来的图每层列集（去掉另加的轴点）
static func full_build(gen: LatticeMapGenerator, cfg: Resource, p_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	gen.build_note = ""
	var g := gen.build(cfg, rng)
	var res := {"stage": "", "note": gen.build_note, "cols": []}
	if g == null:
		if gen._shape == null or gen._shape.problem() != "":
			res["stage"] = "形状拒绝"
		elif gen.build_note.begins_with("类型分配失败"):
			res["stage"] = "类型失败"
		else:
			res["stage"] = "补点失败"
		return res
	var v := MapValidation.new()
	gen.validate(g, v)
	res["stage"] = "通过" if v.ok() else "校验不过"
	res["validation"] = v.to_text() if not v.ok() else ""
	var by_row := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		if n.layout.has("axis"):
			continue
		var r := int(n.layout.get("row", -1))
		if not by_row.has(r):
			by_row[r] = []
		(by_row[r] as Array).append(int(n.layout.get("col", -1)))
	for r in gen._shape.row_count():
		var c: Array = by_row.get(r, [])
		c.sort()
		(res["cols"] as Array).append(c)
	return res
