## MOD-379：科技前置深度与显示层级。对照 [method TechService.depth_of] / [method TechService.cycle_members] /
## [method TechService.row_of] / [method TechService.layout]：独立按最长前置链算深度与层，把列号、逐层 lift、前置是否满足分列，
## 用闭合路径（强连通分量）分出直接成环的节点与只是被牵连的下游，列出负深度、漏画与位置偏差。
## 只核位置与依赖，不提交材料、不升级、不改原实现。
class_name Mod379TechLayout
extends RefCounted

const ROLE_NONE := "none"
const ROLE_MEMBER := "member"       # 自己在一条闭合路径上（含自己要求自己）
const ROLE_AFFECTED := "affected"   # 不在环上，但前置链走得到环


## 按 id 取第一份定义（与 [method TechService.find] 一样，同 id 后来的那份查不到）
static func first_of(defs: Array) -> Dictionary:
	var out := {}
	for d in defs:
		var def := d as TechDef
		if def != null and not out.has(def.id):
			out[def.id] = def
	return out


## 前置里查得到的那几个 id（按写的顺序，去重）
static func found_reqs(def: TechDef, by_id: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for r in def.requires:
		if by_id.has(r) and not out.has(r):
			out.append(r)
	return out


## 闭合路径：强连通分量里两个以上的、或自己要求自己的，返回 [组…]（每组 id 按名排）
static func closed_paths(defs: Array) -> Array:
	var by_id := first_of(defs)
	var st := {"index": 0, "idx": {}, "low": {}, "stack": [], "on": {}, "groups": []}
	for id in by_id:
		if not st.idx.has(id):
			_strong(id, by_id, st)
	var out: Array = []
	for g in st.groups:
		var group: Array = g
		var one: StringName = group[0]
		if group.size() > 1 or (by_id[one] as TechDef).requires.has(one):
			group.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
			out.append(group)
	out.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
	return out


static func _strong(id: StringName, by_id: Dictionary, st: Dictionary) -> void:
	st.idx[id] = st.index
	st.low[id] = st.index
	st.index += 1
	(st.stack as Array).append(id)
	st.on[id] = true
	for r in found_reqs(by_id[id], by_id):
		if not st.idx.has(r):
			_strong(r, by_id, st)
			st.low[id] = mini(st.low[id], st.low[r])
		elif st.on.get(r, false):
			st.low[id] = mini(st.low[id], st.idx[r])
	if st.low[id] == st.idx[id]:
		var group: Array = []
		while true:
			var w: StringName = (st.stack as Array).pop_back()
			st.on[w] = false
			group.append(w)
			if w == id:
				break
		(st.groups as Array).append(group)


## 每个 id 的角色：环上 / 被牵连 / 无关
static func roles(defs: Array) -> Dictionary:
	var by_id := first_of(defs)
	var out := {}
	for id in by_id:
		out[id] = ROLE_NONE
	for g in closed_paths(defs):
		for id in g:
			out[id] = ROLE_MEMBER
	var changed := true
	while changed:
		changed = false
		for id in by_id:
			if out[id] != ROLE_NONE:
				continue
			for r in found_reqs(by_id[id], by_id):
				if out[r] != ROLE_NONE:
					out[id] = ROLE_AFFECTED
					changed = true
					break
	return out


## 独立算深度（最长前置链，查不到的前置跳过，环上与被牵连的 −1）
static func depths(defs: Array) -> Dictionary:
	var by_id := first_of(defs)
	var role := roles(defs)
	var out := {}
	for id in by_id:
		_depth(id, by_id, role, out)
	return out


static func _depth(id: StringName, by_id: Dictionary, role: Dictionary, memo: Dictionary) -> int:
	if memo.has(id):
		return memo[id]
	if role[id] != ROLE_NONE:
		memo[id] = -1
		return -1
	var d := 0
	for r in found_reqs(by_id[id], by_id):
		d = maxi(d, _depth(r, by_id, role, memo) + 1)
	memo[id] = d
	return d


## 独立算层：base = 查得到的前置里最高那层 + 1（根 0），再加 lift；clamped = 原实现的 max(0, lift)，raw = 照写的 lift
static func rows(defs: Array) -> Dictionary:
	var by_id := first_of(defs)
	var role := roles(defs)
	var memo := {}
	for id in by_id:
		_row(id, by_id, role, memo)
	return memo


static func _row(id: StringName, by_id: Dictionary, role: Dictionary, memo: Dictionary) -> Dictionary:
	if memo.has(id):
		return memo[id]
	var def: TechDef = by_id[id]
	if role[id] != ROLE_NONE:
		memo[id] = {"base": -1, "row": -1, "raw": -1}
		return memo[id]
	var base := 0
	var reqs := found_reqs(def, by_id)
	if not reqs.is_empty():
		var top := -1
		for r in reqs:
			var pr: Dictionary = _row(r, by_id, role, memo)
			top = maxi(top, int(pr.row))
		base = top + 1
	memo[id] = {"base": base, "row": base + maxi(0, def.lift), "raw": base + def.lift}
	return memo[id]


## 一张对照表：每份定义一行（同 id 的第二份也列，标 dup）；[param meta] 给了就列前置是否满足
static func table(defs: Array, meta: MetaState = null) -> Array:
	var by_id := first_of(defs)
	var role := roles(defs)
	var dep := depths(defs)
	var row := rows(defs)
	var lay := TechService.layout(defs)
	var cells := {}
	var seen := {}
	var out: Array = []
	for d in defs:
		var def := d as TechDef
		if def == null:
			continue
		var dup: bool = seen.has(def.id)
		seen[def.id] = true
		var missing: Array[StringName] = []
		for r in def.requires:
			if not by_id.has(r):
				missing.append(r)
		var cell: Vector2i = lay.get(def.id, Vector2i(-1, -1))
		(cells.get_or_add(cell, []) as Array).append(def.id)
		var r: Dictionary = row.get(def.id, {})
		var own_row: int = int(r.get("row", -1))
		var orig_row := TechService.row_of(def, defs)
		var orig_depth := TechService.depth_of(def, defs)
		var at := {"id": def.id, "tree": def.tree, "order": def.order, "column": def.column, "lift": def.lift, "lift_used": maxi(0, def.lift),
			"requires": def.requires.duplicate(), "missing": missing, "role": role.get(def.id, ROLE_NONE), "dup": dup,
			"depth": orig_depth, "own_depth": int(dep.get(def.id, -1)), "row": orig_row, "own_row": own_row, "raw_row": int(r.get("raw", -1)),
			"base_row": int(r.get("base", -1)), "cell": cell, "met": null, "met_why": ""}
		if dup:
			# 第二份：原实现按自己的前置算 depth / row，但 layout 只留一个格位
			at.own_depth = -2
		if meta != null:
			at.met = TechService.prereqs_met(meta, def)
			var low: Array[String] = []
			for q in def.requires:
				if TechService.level(meta, q) < 1:
					low.append(String(q) + ("（查不到）" if not by_id.has(q) else ""))
			at.met_why = "，".join(low)
		at["drift"] = cell.y != own_row
		at["same_depth"] = orig_depth == int(at.own_depth) or dup
		at["same_row"] = orig_row == own_row or dup
		out.append(at)
	for at in out:
		var others: Array = (cells[at.cell] as Array).filter(func(x: StringName) -> bool: return x != at.id)
		at["shares"] = others
	return out


## 问题清单：负深度、位置偏差（环被挪到第 0 层）、负 lift、缺前置（连线漏画、当根）、同 id 覆盖、同格并排、与原实现不一致
static func problems(rows_: Array) -> Array:
	var out: Array = []
	for at in rows_:
		var id := String(at.id)
		if at.dup:
			out.append({"id": id, "kind": "dup", "note": "同 id 第二份：layout 只留一个格位，两份画在同一格"})
			continue
		if at.depth < 0:
			out.append({"id": id, "kind": "negative_depth", "note": "环上" if at.role == ROLE_MEMBER else "被环牵连"})
		if at.drift:
			out.append({"id": id, "kind": "drift", "note": "layout 画在第 %d 层，独立算 %d" % [at.cell.y, at.own_row]})
		if at.lift < 0:
			out.append({"id": id, "kind": "negative_lift", "note": "lift %d 当 0 用；照写会在第 %d 层（前置最高层 + 1 = %d）" % [at.lift, at.raw_row, at.base_row]})
		if not at.missing.is_empty():
			out.append({"id": id, "kind": "missing_prereq", "note": "查不到 %s：不画这条线、按查得到的前置排层" % ",".join(at.missing)})
		if not at.shares.is_empty():
			out.append({"id": id, "kind": "shared_cell", "note": "与 %s 同格并排" % ",".join(at.shares)})
		if not at.same_depth or not at.same_row:
			out.append({"id": id, "kind": "mismatch", "note": "原 depth %d / row %d，独立 %d / %d" % [at.depth, at.row, at.own_depth, at.own_row]})
	return out


## 交换定义顺序复核：倒序后逐 id 比 depth、row、cell、role（同 id 的不比，它本来就看顺序）
static func order_check(defs: Array) -> Dictionary:
	var a := table(defs)
	var rev := defs.duplicate()
	rev.reverse()
	var b := table(rev)
	var dup_ids := {}
	for at in a:
		if at.dup:
			dup_ids[at.id] = true
	var key_b := {}
	for at in b:
		if not at.dup:
			key_b[at.id] = at
	var diffs: Array = []
	for at in a:
		if at.dup or dup_ids.has(at.id):
			continue
		var o: Dictionary = key_b[at.id]
		for k in ["depth", "row", "cell", "role", "own_depth", "own_row"]:
			if at[k] != o[k]:
				diffs.append("%s.%s：%s → %s" % [String(at.id), k, str(at[k]), str(o[k])])
	return {"same": diffs.is_empty(), "diffs": diffs, "dup_ids": dup_ids.keys()}
