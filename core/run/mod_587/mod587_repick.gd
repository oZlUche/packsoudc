## MOD-587 局部重选：只对原校验里覆盖被拒的尝试，在独立副本上从拓扑齐了的图与同一随机状态起：
## 1. 先照原贪心重放（mode orig），核最终类型与拒因都和原图一致；
## 2. 最少候选优先（mrv）；
## 3. 逐个撤回一次原选点再选（undo，按选点先后，预算内）；
## 4. 完整搜索（dfs，节点预算内走完 = 真无解）。
## 每种做法都接着跑原类型分配的后续各步（相邻、撤离、材料、校准）、加传送点、跑原生成器的整套校验。
## 结果分：救回 / 转成其他拒因 / 仍失败 / 预算耗尽。共享生成器与正式配置都不动（配置只读，图与随机数都是副本）。
class_name Mod587Repick
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["large", "medium"]
const FIRST := 5301
const COUNT := 80
const UNDO_BUDGET := 40
const DFS_BUDGET := 4000
const RESCUED := "救回"
const OTHER := "转成其他拒因"
const STILL := "仍失败"
const BUDGET := "预算耗尽"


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
## 从这次尝试拓扑齐了的那一刻起，在副本上跑一遍类型分配（覆盖补位按 mode 换）+ 传送点 + 原校验
static func variant(cfg: RingMapConfig, att: Dictionary, mode: String, ban: Dictionary = {}, budget: int = DFS_BUDGET) -> Dictionary:
	var g := MapGraph.from_dict((att["topo"] as MapGraph).to_dict())
	var rng := RandomNumberGenerator.new()
	rng.seed = int(att["seed"])
	rng.state = int(att["topo_state"])
	var ty := Mod587Typer.new()
	ty.mode = mode
	ty.ban = ban
	ty.budget = budget
	var t0 := Time.get_ticks_usec()
	ty.assign(g, cfg, rng)
	var typing_us := Time.get_ticks_usec() - t0
	var lab := RingMapGenerator.new()
	lab._graph = g
	lab._cfg = cfg
	lab._rng = rng
	lab._zones_missing = int(att.get("zones_missing", 0))
	lab._add_portals()
	var v := MapValidation.new()
	lab.validate(g, v)
	var rules := rules_of(v.failures)
	var out := {"mode": mode, "ban": ban, "picks": ty.picks, "rules": rules, "ok": v.ok(), "coverage_ok": not rules.has("coverage"),
		"quota_state": int(ty.at_quota.get("state", 0)), "cov_state": int(ty.after_cov.get("state", 0)), "end_state": rng.state,
		"uncovered_at_quota": ty.at_quota.get("uncovered", {}), "uncovered_after": ty.after_cov.get("uncovered", {}),
		"cov_us": ty.cov_us, "typing_us": typing_us, "types": types_of(g), "dfs": ty.dfs_result, "dfs_nodes": ty.dfs_nodes, "brute": ty.brute_result, "brute_items": ty.brute_items, "brute_sets": ty.brute_sets, "stuck": ty.stuck,
		"quota_types": ty.at_quota.get("types", {})}
	out["outcome"] = outcome(out)
	return out


static func outcome(r: Dictionary) -> String:
	if bool(r["ok"]):
		return RESCUED
	if bool(r["coverage_ok"]):
		return OTHER
	if String(r["mode"]) == "dfs" and String(r["dfs"]) == "budget":
		return BUDGET
	return STILL


## 两串选点第一次不同的位置（-1 = 一样）
static func first_diff(a: Array, b: Array) -> int:
	for i in mini(a.size(), b.size()):
		if String(a[i]["t"]) != String(b[i]["t"]) or int(a[i]["id"]) != int(b[i]["id"]):
			return i
	return -1 if a.size() == b.size() else mini(a.size(), b.size())


static func pick_text(p: Array) -> String:
	return " ".join(p.map(func(x: Dictionary) -> String: return "%s%d" % [String(x["t"]).substr(0, 1), int(x["id"])]))
#endregion


#region 一次尝试
## 原重放 + mrv + 撤回一次（逐个原选点）+ 完整搜索；local = 局部重选按「先 mrv，不行再逐个撤回」走到第一个救回为止
static func study(cfg: RingMapConfig, att: Dictionary, undo_budget: int = UNDO_BUDGET, dfs_budget: int = DFS_BUDGET) -> Dictionary:
	var orig := variant(cfg, att, "orig")
	var aligned := str(orig["types"]) == str(att["final_types"]) and str(orig["rules"]) == str(rules_of(att["fails"]))
	var mrv := variant(cfg, att, "mrv")
	mrv["diff"] = first_diff(orig["picks"], mrv["picks"])
	var undos: Array = []
	var cut := false
	for i in (orig["picks"] as Array).size():
		if undos.size() >= undo_budget:
			cut = true
			break
		var p: Dictionary = orig["picks"][i]
		var u := variant(cfg, att, "undo", {String(p["t"]): int(p["id"])})
		u["at"] = i
		u["diff"] = first_diff(orig["picks"], u["picks"])
		undos.append(u)
	var dfs := variant(cfg, att, "dfs", {}, dfs_budget)
	dfs["diff"] = first_diff(orig["picks"], dfs["picks"])
	var brute := variant(cfg, att, "brute")
	# 局部重选：mrv → 撤回一次（按原选点先后）→ 第一个救回即止
	var local := {"by": "", "outcome": "", "us": int(mrv["typing_us"]), "tried": 1}
	if String(mrv["outcome"]) == RESCUED:
		local["by"] = "mrv"
		local["outcome"] = RESCUED
	else:
		local["outcome"] = String(mrv["outcome"])
		for u: Dictionary in undos:
			local["tried"] = int(local["tried"]) + 1
			local["us"] = int(local["us"]) + int(u["typing_us"])
			if String(u["outcome"]) == RESCUED:
				local["by"] = "undo@%d" % int(u["at"])
				local["outcome"] = RESCUED
				break
			if String(u["outcome"]) == OTHER and String(local["outcome"]) == STILL:
				local["outcome"] = OTHER
		if String(local["outcome"]) != RESCUED and cut:
			local["outcome"] = BUDGET if String(local["outcome"]) == STILL else String(local["outcome"])
	var best_undo := STILL
	for u: Dictionary in undos:
		if String(u["outcome"]) == RESCUED:
			best_undo = RESCUED
			break
		if String(u["outcome"]) == OTHER:
			best_undo = OTHER
	if best_undo == STILL and cut:
		best_undo = BUDGET
	return {"aligned": aligned, "orig": orig, "mrv": mrv, "undos": undos, "undo_cut": cut, "undo_best": best_undo, "dfs": dfs, "brute": brute, "local": local,
		"orig_rules": rules_of(att["fails"])}
#endregion


#region 一根种子
## 原版 generate 与 Mod587Gen 各一次（对齐），覆盖被拒的尝试逐个 study；再看局部重选接上后这根种子在第几次成图
static func run_root(cfg: RingMapConfig, sd: int, undo_budget: int = UNDO_BUDGET, dfs_budget: int = DFS_BUDGET) -> Dictionary:
	var o := RingMapGenerator.new()
	var og := o.generate(cfg, sd)
	var m := Mod587Gen.new()
	var mg := m.generate(cfg, sd)
	var same := (str(og.to_dict()) if og != null else "") == (str(mg.to_dict()) if mg != null else "") and o.attempts_used == m.attempts_used
	var rows: Array = []
	var local_at := -1
	var dfs_at := -1
	for i in m.tries.size():
		var att: Dictionary = m.tries[i]
		var rules := rules_of(att["fails"])
		if rules.is_empty() and bool(att["built"]):
			if local_at < 0:
				local_at = i
			if dfs_at < 0:
				dfs_at = i
			continue
		if not bool(att["reached_typing"]) or not rules.has("coverage"):
			continue
		var s := study(cfg, att, undo_budget, dfs_budget)
		s["i"] = i
		s["seed"] = sd
		rows.append(s)
		if local_at < 0 and String(s["local"]["outcome"]) == RESCUED:
			local_at = i
		if dfs_at < 0 and String(s["dfs"]["outcome"]) == RESCUED:
			dfs_at = i
	var orig_at := m.attempts_used - 1 if mg != null else -1
	return {"seed": sd, "same": same, "attempts": m.attempts_used, "orig_at": orig_at, "local_at": local_at, "dfs_at": dfs_at, "rows": rows,
		"orig_graph": mg}
#endregion
