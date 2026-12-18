## MOD-86：返程落地的实际安置与落地演出分开（L2-08 原演练 [P07ScavengerReturnPractice]：_land / _settle 放进地面，
## land_plan 同时给位置、延迟与掉落）。本层：
## - [method placement]（只读）= 存放：每个节点地面上的 UID、位置与来路（落地 / 补放 / 放回 / 读档），等位队列（原顺序），
##   背包 UID、移动负重、地点标记；全部从真实容器读，不看批次的 landed 字样，也不含任何演出字段；
## - [method show]（只读）= 演出：只收已结清（state landed）的批次，按模式 normal / reduced / none 由原 land_plan 给延迟与掉落；
##   只为此刻确实在该点地面上的件出演出；关演出（none）、减动效都不改存放、标记和队列；重播不重建物品、不动 uid 计数；
## - [method audit]（只读）= 实物归属核对：每件的记录去向与真实容器逐件对照（地面 / 等位 / 背包 / 已去），
##   重复归属、记录说在地上而地上没有、批次说落了而实物不在都列出，不按整批 landed 推断；
## - [method pick] / [method put]：原取放（发现开关不管取放），回执带这一步补放了哪几件（原顺序）；本层补放簿记每件补放次数。
class_name Mod86Place
extends RefCounted

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")

const NORMAL := "normal"
const REDUCED := "reduced"
const NONE := "none"
const MODES: Array[String] = [NORMAL, REDUCED, NONE]

const X_NOT_SETTLED := "mod86:not_settled"   # 批次还没结清（待选 / 遭遇里）
const X_NO_BATCH := "mod86:no_batch"


## 演出模式：没写 = normal；写了不认识的值 = 只停演出（none，原因 invalid）
static func mode_of(raw: Variant) -> Dictionary:
	if raw == null:
		return {"mode": NORMAL, "reason": ""}
	if raw is String and MODES.has(String(raw)):
		return {"mode": String(raw), "reason": ""}
	return {"mode": NONE, "reason": "invalid"}


static func new_state() -> Dictionary:
	return {"settled": {}}


#region storage (read only)
static func _via(row: Dictionary, node: int) -> String:
	var path: Array = row.get("path", [])
	var at := "ground:%d" % node
	var i := path.rfind(at)
	if i <= 0:
		return "load"
	var prev := String(path[i - 1])
	if prev.begins_with("waiting:"):
		return "settle"
	if prev == "bag":
		return "put"
	return "land"


## 存放：{grounds {node: [{uid, spot, via}]}, waiting {node: [uid…]}, bag [uid…], weight, marks}
static func placement(p: P07ScavengerReturnPractice) -> Dictionary:
	var trace: Dictionary = p.record["trace"]
	var grounds := {}
	var nodes: Array = p.grounds.keys()
	nodes.sort()
	for node in nodes:
		var g: ItemStash = p.grounds[node]
		var rows: Array = []
		for inst in g.items():
			var u := (inst as ItemInstance).uid
			var s := g.spot_of(u)
			rows.append({"uid": u, "spot": [snappedf(s.x, 0.0001), snappedf(s.y, 0.0001)],
				"via": _via(trace.get(str(u), {}), int(node)) if trace.has(str(u)) else "own"})
		if not rows.is_empty():
			grounds[str(node)] = rows
	var waiting := {}
	for k in p.record["waiting"]:
		waiting[String(k)] = (p.record["waiting"][k] as Array).map(func(x: Variant) -> int: return int(x))
	var bag: Array = []
	for inst in p.bag.items():
		bag.append((inst as ItemInstance).uid)
	return {"grounds": grounds, "waiting": waiting, "bag": bag, "weight": p.move_weight(), "marks": (p.record["marks"] as Array).duplicate()}
#endregion


#region show (read only)
## 批次 [param n] 的落地演出：{why, node, rows [{uid, spot, delay, fall}], status {uid: 现在在哪}}
static func show(p: P07ScavengerReturnPractice, n: int, mode: String = NORMAL) -> Dictionary:
	var b := p.batch(n)
	if b.is_empty():
		return {"why": X_NO_BATCH, "node": -1, "rows": [], "status": {}}
	if String(b.get("state", "")) != "landed":
		return {"why": X_NOT_SETTLED, "node": int(b["node"]), "rows": [], "status": {}}
	var node := int(b["node"])
	var g: ItemStash = p.grounds.get(node, null)
	var status := {}
	var on: Array = []
	for u in b["uids"]:
		var uid := int(u)
		status[str(uid)] = _where_now(p, uid)
		if g != null and g.has_item(uid):
			on.append(uid)
	var rows: Array = []
	if mode != NONE:
		var landed: Array = (b.get("landed", []) as Array).map(func(x: Dictionary) -> int: return int(x["uid"]))
		var shown: Array = on.filter(func(u: int) -> bool: return landed.has(u))
		var plan := R.land_plan(shown.size(), g.cell_norm.x if g != null else 0.0, mode == REDUCED)
		for i in shown.size():
			var s := g.spot_of(int(shown[i]))
			rows.append({"uid": int(shown[i]), "spot": [snappedf(s.x, 0.0001), snappedf(s.y, 0.0001)],
				"delay": float(plan[i]["delay"]), "fall": bool(plan[i]["fall"])})
	return {"why": "", "node": node, "rows": rows, "status": status}


static func _where_now(p: P07ScavengerReturnPractice, uid: int) -> String:
	for node in p.grounds:
		if (p.grounds[node] as ItemStash).has_item(uid):
			return "ground:%d" % int(node)
	for k in p.record["waiting"]:
		if (p.record["waiting"][k] as Array).has(uid):
			return "waiting:%s" % String(k)
	if p.bag.has_item(uid):
		return "bag"
	return "gone"
#endregion


#region ownership
## 逐件核对：[{uid, record, real, why}]，空 = 全部对得上
static func audit(p: P07ScavengerReturnPractice) -> Array:
	var out: Array = []
	var seen := {}
	for node in p.grounds:
		for inst in (p.grounds[node] as ItemStash).items():
			var u := (inst as ItemInstance).uid
			seen[u] = int(seen.get(u, 0)) + 1
	for inst in p.bag.items():
		var u := (inst as ItemInstance).uid
		seen[u] = int(seen.get(u, 0)) + 1
	for k in p.record["waiting"]:
		for u in p.record["waiting"][k]:
			seen[int(u)] = int(seen.get(int(u), 0)) + 1
	for u in seen:
		if int(seen[u]) > 1:
			out.append({"uid": int(u), "record": "", "real": "x%d" % int(seen[u]), "why": "twice"})
	var trace: Dictionary = p.record["trace"]
	for k in trace:
		var u := int(String(k))
		var rec := String(trace[k]["where"])
		if rec.begins_with("gone:") or rec.begins_with("left:"):
			continue
		var real := _where_now(p, u)
		if rec.begins_with("found:"):
			continue     # 还在待选 / 遭遇里，未结清
		if rec != real:
			out.append({"uid": u, "record": rec, "real": real, "why": "mismatch"})
	for b in p.record["batches"]:
		if String(b.get("state", "")) != "landed":
			continue
		for row in b.get("landed", []):
			var u := int(row["uid"])
			var real := _where_now(p, u)
			if real == "gone" and String(trace.get(str(u), {}).get("where", "")).begins_with("ground:"):
				out.append({"uid": u, "record": "landed", "real": real, "why": "landed_missing"})
	return out
#endregion


#region pick / put (the original; discovery switches do not touch them)
static func _queue(p: P07ScavengerReturnPractice) -> Dictionary:
	var out := {}
	for k in p.record["waiting"]:
		out[String(k)] = (p.record["waiting"][k] as Array).duplicate()
	return out


static func _settled(p: P07ScavengerReturnPractice, st: Dictionary, before: Dictionary) -> Array:
	var out: Array = []
	for k in before:
		for u in before[k]:
			if not (p.record["waiting"] as Dictionary).get(k, []).has(u) and _where_now(p, int(u)).begins_with("ground:"):
				out.append(int(u))
				st["settled"][str(int(u))] = int(st["settled"].get(str(int(u)), 0)) + 1
	return out


## 取：{why, settled [uid…]（这一步补放的，原顺序）}
static func pick(p: P07ScavengerReturnPractice, st: Dictionary, uid: int) -> Dictionary:
	var before := _queue(p)
	var why := p.pick(uid)
	return {"why": why, "settled": _settled(p, st, before) if why == P.X_OK else []}


static func put(p: P07ScavengerReturnPractice, st: Dictionary, uid: int) -> Dictionary:
	var before := _queue(p)
	var why := p.put(uid)
	return {"why": why, "settled": _settled(p, st, before) if why == P.X_OK else []}
#endregion
