## MOD-597 配额改型丢覆盖：冻结同一拓扑（Mod597Gen 存的拓扑齐了那一刻的图与随机状态），在独立副本上：
## 1. 照宿主重放（不换），核最终类型与拒因和原图一致；配额前与每次改型后各问一次「休息与商店还能不能同时覆盖」；
## 2. 找首次让它从能变不能的那次改型；在独立副本上只把那一次换成别的合法候选（随机数照抽），后面全照宿主走完、加传送点、跑原整套校验；
## 3. 分四类：进入配额前已无解 / 配额选点影响 / 覆盖贪心遗漏 / 其他拒因；完整搜索超预算的列「未知」。
## 共享生成器与正式配置都不动（配置只读，图与随机数都是副本）。
class_name Mod597Loss
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const BEFORE := "进入配额前已无解"
const QUOTA := "配额选点影响"
const GREEDY := "覆盖贪心遗漏"
const OTHER := "其他拒因"
const UNKNOWN := "未知（超预算）"
const RESCUED := "救回"
const OTHER_RULE := "转成其他拒因"
const STILL := "仍失败"
## 首次丢覆盖那一次，最多试几个替换候选
const SWAP_CAP := 12


static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func rules_of(fails: Array) -> Array:
	var out := {}
	for f: Dictionary in fails:
		out[String(f["rule"])] = true
	var ks: Array = out.keys()
	ks.sort()
	return ks


static func types_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = String(g.get_node(id).type)
	return out


#region 一种做法
## 从拓扑齐了那一刻起在副本上跑一遍类型分配（配额可换一次）+ 传送点 + 原校验
static func variant(cfg: RingMapConfig, att: Dictionary, check_each: bool, swap_at: int = -1, swap_to: int = -1, budget: int = 4000, plan: Dictionary = {}) -> Dictionary:
	var g := MapGraph.from_dict((att["topo"] as MapGraph).to_dict())
	var rng := RandomNumberGenerator.new()
	rng.seed = int(att["seed"])
	rng.state = int(att["topo_state"])
	var ty := Mod597Typer.new()
	ty.check_each = check_each
	ty.swap_at = swap_at
	ty.swap_to = swap_to
	ty.budget = budget
	ty.plan = plan
	ty.inject = att.get("inject", {})
	ty.quota_feas = not plan.is_empty()
	var t0 := Time.get_ticks_usec()
	ty.assign(g, cfg, rng)
	var typing_us := Time.get_ticks_usec() - t0 - ty.check_us
	var lab := RingMapGenerator.new()
	lab._graph = g
	lab._cfg = cfg
	lab._rng = rng
	lab._zones_missing = int(att.get("zones_missing", 0))
	lab._add_portals()
	var v := MapValidation.new()
	lab.validate(g, v)
	var rules := rules_of(v.failures)
	var out := {"swap_at": swap_at, "swap_to": swap_to, "swapped": ty.swapped, "refused": ty.swap_refused, "changes": ty.changes,
		"rules": rules, "ok": v.ok(), "coverage_ok": not rules.has("coverage"), "entry": ty.at_entry, "quota": ty.at_quota,
		"cov_unc": ty.after_cov.get("uncovered", {}), "end_unc": ty.at_end.get("uncovered", {}), "end_state": rng.state,
		"quota_us": ty.quota_us, "cov_us": ty.cov_us, "typing_us": typing_us, "check_us": ty.check_us, "types": types_of(g)}
	out["outcome"] = RESCUED if bool(out["ok"]) else (OTHER_RULE if bool(out["coverage_ok"]) else STILL)
	return out


static func unc_empty(unc: Dictionary) -> bool:
	for t in unc:
		if not (unc[t] as Array).is_empty():
			return false
	return true


## 两份最终类型第一次不同的点（按 id）与不同的点数
static func type_diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var ids: Array = a.keys()
	ids.sort()
	var first := -1
	var n := 0
	var list: Array = []
	for id in ids:
		if String(a[id]) != String(b.get(id, "")):
			n += 1
			if first < 0:
				first = int(id)
			if list.size() < 6:
				list.append("%d:%s→%s" % [int(id), a[id], b.get(id, "")])
	return {"first": first, "n": n, "list": list}
#endregion


#region 一次尝试
## 分类 + 首次丢覆盖 + 那一次的替换候选
static func study(cfg: RingMapConfig, att: Dictionary, budget: int = 4000, swap_cap: int = SWAP_CAP) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	var orig := variant(cfg, att, true, -1, -1, budget)
	var aligned := str(orig["types"]) == str(att["final_types"]) and str(orig["rules"]) == str(rules_of(att["fails"]))
	var entry: Dictionary = orig["entry"]["feas"]
	var end_q: Dictionary = orig["quota"]["feas"]
	# 逐次可行性：首次从 found 变 none 的那一次；途中有 budget 记未知
	var trace: Array = [String(entry["res"])]
	var first_loss := -1
	var unknown := String(entry["res"]) == "budget"
	var prev := String(entry["res"])
	for c: Dictionary in orig["changes"]:
		var res := String(c["feas"]["res"])
		trace.append(res)
		if res == "budget":
			unknown = true
		if first_loss < 0 and prev == "found" and res == "none":
			first_loss = int(c["i"])
		prev = res
	var kind := ""
	if bool(orig["ok"]):
		kind = "通过"
	elif bool(orig["coverage_ok"]):
		kind = OTHER
	elif String(end_q["res"]) == "found":
		kind = GREEDY
	elif String(end_q["res"]) == "budget":
		kind = UNKNOWN
	elif String(entry["res"]) == "none":
		kind = BEFORE
	elif String(entry["res"]) == "budget":
		kind = UNKNOWN
	elif first_loss >= 0:
		kind = QUOTA
	else:
		kind = UNKNOWN      # 进配额前能、配额后不能、中间却没有一次从能变不能 —— 中间有超预算
	# 覆盖贪心做完时两类都盖住了、最后校验却说覆盖不达标 = 之后的步骤（相邻、撤离等）把喘气处改掉：算其他拒因，单记
	var late := not bool(orig["coverage_ok"]) and unc_empty(orig["cov_unc"])
	if late:
		kind = OTHER
	var swaps: Array = []
	var best := ""
	if kind == QUOTA:
		var ch: Dictionary = orig["changes"][first_loss]
		var tried := 0
		for c in ch["cands"]:
			if int(c) == int(ch["id"]):
				continue
			if tried >= swap_cap:
				break
			tried += 1
			var sw := variant(cfg, att, false, first_loss, int(c), budget)
			var row := {"to": int(c), "outcome": String(sw["outcome"]), "rules": sw["rules"], "quota_feas": String((sw["quota"].get("feas", {}) as Dictionary).get("res", "")),
				"diff": type_diff(orig["types"], sw["types"]), "end_state": int(sw["end_state"]), "typing_us": int(sw["typing_us"]),
				"changes": (sw["changes"] as Array).size(), "first_change_diff": _first_change_diff(orig["changes"], sw["changes"])}
			swaps.append(row)
			if row["outcome"] == RESCUED:
				best = RESCUED
			elif best == "" or (best == STILL and row["outcome"] == OTHER_RULE):
				best = String(row["outcome"])
	# 全树：配额里每一次改型的每个合法候选都试（叶子至多 TREE_CAP 个），看有没有哪种配额选法之后覆盖可行；超上限列未知
	var tree := {"leaves": 0, "found": 0, "budget": 0, "cut": false, "rescued": 0}
	if not bool(orig["coverage_ok"]) and not late:
		_tree(cfg, att, budget, {}, 0, orig, tree)
	# 配额前就不可行，但换某些配额选点之后可行：也是配额选点影响（不是首次丢的那一种）
	if kind == BEFORE and int(tree["found"]) > 0:
		kind = QUOTA
	var conflict: Array = []
	if first_loss >= 0:
		conflict = orig["changes"][first_loss]["feas"]["stuck"]
	elif String(end_q["res"]) == "none":
		conflict = end_q["stuck"]
	return {"aligned": aligned, "kind": kind, "late": late, "unknown": unknown, "trace": trace, "first_loss": first_loss,
		"loss": orig["changes"][first_loss] if first_loss >= 0 else {}, "tree": tree, "conflict": conflict, "swaps": swaps, "swap_best": best,
		"entry_feas": entry, "quota_feas": end_q, "entry_why": orig["entry"].get("why", []), "quota_why": orig["quota"].get("why", []), "orig": orig, "rules": rules_of(att["fails"]), "us": Time.get_ticks_usec() - t0}


const TREE_CAP := 48


## 全树：v 是这条枝（plan）跑出来的结果；从第 depth 次改型起，每个合法候选各开一枝（同原选点的不另跑）
static func _tree(cfg: RingMapConfig, att: Dictionary, budget: int, plan: Dictionary, depth: int, v: Dictionary, acc: Dictionary) -> void:
	var ch: Array = v["changes"]
	if depth >= ch.size():
		_leaf(v, acc)
		return
	for c in ch[depth]["cands"]:
		if int(acc["leaves"]) >= TREE_CAP:
			acc["cut"] = true
			return
		if int(c) == int(ch[depth]["id"]):
			_tree(cfg, att, budget, plan, depth + 1, v, acc)
			continue
		var p := plan.duplicate()
		p[depth] = int(c)
		_tree(cfg, att, budget, p, depth + 1, variant(cfg, att, false, -1, -1, budget, p), acc)


static func _leaf(v: Dictionary, acc: Dictionary) -> void:
	acc["leaves"] = int(acc["leaves"]) + 1
	var res := String((v["quota"].get("feas", {}) as Dictionary).get("res", ""))
	if res == "found":
		acc["found"] = int(acc["found"]) + 1
	elif res == "budget":
		acc["budget"] = int(acc["budget"]) + 1
	if bool(v["ok"]):
		acc["rescued"] = int(acc["rescued"]) + 1


## 两串改型第一次不同的位置（-1 = 一样）
static func _first_change_diff(a: Array, b: Array) -> int:
	for i in mini(a.size(), b.size()):
		if int(a[i]["id"]) != int(b[i]["id"]) or String(a[i]["to"]) != String(b[i]["to"]):
			return i
	return -1 if a.size() == b.size() else mini(a.size(), b.size())
#endregion


#region 构造：真实拓扑上让休息超配额
## 在这次尝试的冻结拓扑上先照宿主跑到配额前（副本），挑一环：已有休息、且有非固定的战斗点与休息不相邻；
## 把 id 最小的那个战斗点改成休息（配额前写入），配额就得在这一环的两个休息里随机降一个。返回带 inject 的尝试副本；挑不到返回空
static func with_extra_rest(cfg: RingMapConfig, att: Dictionary) -> Dictionary:
	var g := MapGraph.from_dict((att["topo"] as MapGraph).to_dict())
	var rng := RandomNumberGenerator.new()
	rng.seed = int(att["seed"])
	rng.state = int(att["topo_state"])
	var ty := Mod597Typer.new()
	ty.assign(g, cfg, rng)
	var entry: Dictionary = ty.at_entry["types"]
	var rings := {}
	for id in entry:
		var r := int(g.get_node(int(id)).layout.get("ring", 0))
		if String(entry[id]) == "rest":
			rings[r] = int(rings.get(r, 0)) + 1
	var ids: Array = entry.keys()
	ids.sort()
	# 先挑原休息不是固定点的环（这样配额在两个休息之间真有得选），没有再退到任意一环
	var loose := {}
	for id in entry:
		if String(entry[id]) == "rest" and not ty._fixed.has(int(id)):
			loose[int(g.get_node(int(id)).layout.get("ring", 0))] = true
	var order: Array = []
	for r in range(cfg.ring_count(), 0, -1):
		if loose.has(r):
			order.append(r)
	for r in range(cfg.ring_count(), 0, -1):
		if not loose.has(r):
			order.append(r)
	for r in order:
		if int(rings.get(r, 0)) != 1:
			continue
		for id in ids:
			var n := g.get_node(int(id))
			if int(n.layout.get("ring", 0)) != r or String(entry[id]) != "battle" or g.goal_ids.has(int(id)) or n.danger > cfg.no_haven_in_danger_above:
				continue
			var near_rest := false
			for o in g.neighbors(int(id)):
				if String(entry.get(o, "")) == "rest":
					near_rest = true
			if near_rest:
				continue
			var out := att.duplicate()
			out["inject"] = {int(id): "rest"}
			out["inject_ring"] = r
			out["inject_loose"] = loose.has(r)
			return out
	return {}
#endregion


#region 一根种子
## 原版 generate 与 Mod597Gen 各一次（对齐）；逐次尝试分类；能救回的尝试若早于原成图那一次 = 同种子成图会变
static func run_root(cfg: RingMapConfig, sd: int, budget: int = 4000, only_cov := true, swap_cap: int = SWAP_CAP) -> Dictionary:
	var o := RingMapGenerator.new()
	var og := o.generate(cfg, sd)
	var m := Mod597Gen.new()
	var mg := m.generate(cfg, sd)
	var same := (str(og.to_dict()) if og != null else "") == (str(mg.to_dict()) if mg != null else "") and o.attempts_used == m.attempts_used
	var rows: Array = []
	var rescue_at := -1
	var orig_at := m.attempts_used - 1 if mg != null else -1
	for i in m.tries.size():
		var att: Dictionary = m.tries[i]
		if not bool(att["reached_typing"]):
			continue
		var rules := rules_of(att["fails"])
		if only_cov and not rules.has("coverage") and not rules.is_empty():
			continue
		var s := study(cfg, att, budget, swap_cap)
		s["i"] = i
		s["seed"] = sd
		s["att_seed"] = int(att["seed"])
		s["ok_orig"] = rules.is_empty()
		rows.append(s)
		if rescue_at < 0 and (rules.is_empty() or String(s["swap_best"]) == RESCUED):
			rescue_at = i
	return {"seed": sd, "same": same, "attempts": m.attempts_used, "orig_at": orig_at, "rescue_at": rescue_at, "rows": rows,
		"map_changes": rescue_at >= 0 and rescue_at != orig_at, "tries": m.tries}
#endregion
