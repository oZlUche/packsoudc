## MOD-355：校准样本去重与跨局误归类。对照 [method DataAudit.run] / [method DataAudit.identity] / DataAudit._chains：
## 原审计逐文件按行判坏行、完全重复、排除、筛掉、有效，只给计数；同标识冲突时留先读到的那行；记录链只看快照和对局，
## 战斗行（系数假设）不归局；没写局标识的老行不进记录链；同一局跨了几个构建也看不出。
## 这里照原规则逐行重判一遍，每行记下结论、原因、标识、它和哪一行重复或冲突；再把留下的行按局归拢（战斗行按 run_id、
## 退而按 battle_id 的局前缀），列出归不回局的行、同种子多局、缺结局、同局跨构建；分组分母按构建与来源分别数。
## 最后与原审计逐项对账，并核输入文件前后一字未改。只读，不改记录器、不改原审计。
class_name Mod355SampleAdmission
extends RefCounted

## 每行结论
const KEPT := "kept"
const BAD := "bad_line"
const DUP := "duplicate"
const EXCLUDED := "excluded"
const FILTERED := "filtered"

## 归局结果
const BY_RUN := "run_id"            # 行里写了 run_id
const BY_BATTLE := "battle_prefix"   # 没写 run_id，battle_id 形如「局:序号」，取局
const NO_RUN := "no_run"            # 归不回任何局


## 文件指纹：{文件名 → md5}，没有的不列
static func fingerprint(dir: String) -> Dictionary:
	var out := {}
	for kind in DataAudit.KINDS:
		var p := dir.path_join(kind + ".jsonl")
		if FileAccess.file_exists(p):
			out[kind] = FileAccess.get_file_as_string(p).md5_text()
	return out


## 逐行重判一个文件：[{line, verdict, reason, identity, run, seed, group, source, same_as, row}]。
## [code]same_as[/code] = 重复时第一次出现的行号 / 冲突时先留下的那行行号；规则与顺序同原 _audit_file
static func lines_of(path: String, kind: String, opts: Dictionary, items: ItemDatabase) -> Array:
	var out: Array = []
	if not FileAccess.file_exists(path):
		return out
	var seen := {}
	var by_id := {}
	var n := 0
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		n += 1
		var text := raw.strip_edges()
		if text == "":
			continue
		var rec := {"line": n, "verdict": BAD, "reason": "", "identity": "", "run": "", "seed": null, "group": "", "source": "", "same_as": 0, "row": {}}
		out.append(rec)
		var parsed: Variant = JSON.parse_string(text)
		if not (parsed is Dictionary):
			continue
		var row := parsed as Dictionary
		rec["row"] = row
		rec["run"] = String(row.get(ExperimentManifest.K_RUN, ""))
		rec["seed"] = row.get("seed")
		rec["group"] = DataAudit.group_of(row)
		rec["source"] = DataAudit.source_of(row)
		var canon := JSON.stringify(row, "", true)
		if seen.has(canon):
			rec["verdict"] = DUP
			rec["same_as"] = seen[canon]
			continue
		seen[canon] = n
		var reason := _exclusion(row, kind, items)
		if reason == "":
			var key := DataAudit.identity(row, kind)
			rec["identity"] = key
			if key != "":
				if by_id.has(key):
					reason = DataAudit.R_CONFLICT
					rec["same_as"] = by_id[key]
				else:
					by_id[key] = n
		if reason != "":
			rec["verdict"] = EXCLUDED
			rec["reason"] = reason
			continue
		if not DataAudit._passes(row, opts):
			rec["verdict"] = FILTERED
			continue
		rec["verdict"] = KEPT
	return out


## 原 _exclusion 的同一套判定（原函数是私有的，这里照抄顺序：格式 → 缺字段 → 非有限 → 种子 → 道具与棋盘）
static func _exclusion(row: Dictionary, kind: String, items: ItemDatabase) -> String:
	if row.has(ExperimentManifest.K_SCHEMA):
		var sv: Variant = row[ExperimentManifest.K_SCHEMA]
		if not (sv is float or sv is int) or int(sv) > ExperimentManifest.ROW_SCHEMA or int(sv) < 1:
			return DataAudit.R_UNKNOWN_SCHEMA
	for k in DataAudit.REQUIRED[kind]:
		if not row.has(k) or row[k] == null:
			return DataAudit.R_MISSING
	if not DataAudit._finite(row):
		return DataAudit.R_NON_FINITE
	var s: Variant = row.get("seed")
	if not (s is float or s is int) or float(s) != floorf(float(s)):
		return DataAudit.R_BAD_SEED
	if kind == DataAudit.SNAPSHOTS and items != null:
		var keep_uid := ItemInstance._next_uid
		var why := DataAudit.layout_problem(row, items)
		ItemInstance._next_uid = keep_uid
		return why
	return ""


## 一行归哪一局：{run, by}
static func run_of(row: Dictionary) -> Dictionary:
	var r := String(row.get(ExperimentManifest.K_RUN, ""))
	if r != "":
		return {"run": r, "by": BY_RUN}
	var b := String(row.get(ExperimentManifest.K_BATTLE, ""))
	var cut := b.rfind(":")
	if cut > 0:
		return {"run": b.substr(0, cut), "by": BY_BATTLE}
	return {"run": "", "by": NO_RUN}


## 整个目录：{files: {kind → {lines, counts, original, same}}, runs, orphans, seeds_shared, no_outcome, mixed_runs, groups, sources,
## exit_code, original_exit, unchanged}
static func scan(dir: String, opts: Dictionary = {}, items: ItemDatabase = null) -> Dictionary:
	var before := fingerprint(dir)
	var keep_uid := ItemInstance._next_uid
	var orig := DataAudit.run(dir, opts, items)
	var files := {}
	var kept := {}
	for kind in DataAudit.KINDS:
		var path := dir.path_join(kind + ".jsonl")
		if not FileAccess.file_exists(path):
			kept[kind] = []
			continue
		var lines := lines_of(path, kind, opts, items)
		var counts := {BAD: 0, DUP: 0, EXCLUDED: 0, FILTERED: 0, KEPT: 0, "reasons": {}}
		for l in lines:
			counts[l["verdict"]] = int(counts[l["verdict"]]) + 1
			if String(l["verdict"]) == EXCLUDED:
				counts["reasons"][l["reason"]] = int(counts["reasons"].get(l["reason"], 0)) + 1
		var of: Dictionary = orig["files"].get(kind, {})
		var same := not of.is_empty() and int(of["bad_lines"]) == int(counts[BAD]) and int(of["duplicates"]) == int(counts[DUP]) \
			and int(of["excluded_total"]) == int(counts[EXCLUDED]) and int(of["filtered"]) == int(counts[FILTERED]) and int(of["valid"]) == int(counts[KEPT]) \
			and JSON.stringify(of["excluded"], "", true) == JSON.stringify(counts["reasons"], "", true)
		files[kind] = {"lines": lines, "counts": counts, "same": same, "total": lines.size()}
		kept[kind] = lines.filter(func(l): return String(l["verdict"]) == KEPT)
	# 按局归拢
	var runs := {}
	var orphans: Array = []
	for kind in DataAudit.KINDS:
		for l in kept[kind]:
			var at := run_of(l["row"])
			if String(at["by"]) == NO_RUN:
				orphans.append({"kind": kind, "line": l["line"]})
				continue
			var r: Dictionary = runs.get_or_add(String(at["run"]), {DataAudit.SNAPSHOTS: 0, DataAudit.RUNS: 0, DataAudit.ASSUMPTIONS: 0, "groups": {}, "seeds": {}, "by_battle": 0})
			r[kind] = int(r[kind]) + 1
			r["groups"][l["group"]] = true
			if l["seed"] != null:
				r["seeds"][str(int(l["seed"]))] = true
			if String(at["by"]) == BY_BATTLE:
				r["by_battle"] = int(r["by_battle"]) + 1
	var by_seed := {}
	var no_outcome: Array = []
	var no_snap: Array = []
	var mixed_runs: Array = []
	var battles_unattached: Array = []
	var ids: Array = runs.keys()
	ids.sort()
	for id in ids:
		var r: Dictionary = runs[id]
		for s in r["seeds"]:
			(by_seed.get_or_add(s, []) as Array).append(id)
		if int(r[DataAudit.RUNS]) == 0 and int(r[DataAudit.SNAPSHOTS]) > 0:
			no_outcome.append(id)
		if int(r[DataAudit.RUNS]) > 0 and int(r[DataAudit.SNAPSHOTS]) == 0:
			no_snap.append(id)
		if (r["groups"] as Dictionary).size() > 1:
			mixed_runs.append(id)
		if int(r[DataAudit.ASSUMPTIONS]) > 0 and int(r[DataAudit.SNAPSHOTS]) == 0 and int(r[DataAudit.RUNS]) == 0:
			battles_unattached.append(id)
	var shared := {}
	for s in by_seed:
		if (by_seed[s] as Array).size() > 1:
			shared[s] = by_seed[s]
	# 分母：按构建、按来源数留下的行；按构建数有完整记录链（快照 + 结局）的局
	var groups := {}
	var sources := {}
	for kind in DataAudit.KINDS:
		for l in kept[kind]:
			var g: Dictionary = groups.get_or_add(String(l["group"]), {DataAudit.SNAPSHOTS: 0, DataAudit.RUNS: 0, DataAudit.ASSUMPTIONS: 0, "complete_runs": 0})
			g[kind] = int(g[kind]) + 1
			var sc: Dictionary = sources.get_or_add(String(l["source"]), {DataAudit.SNAPSHOTS: 0, DataAudit.RUNS: 0, DataAudit.ASSUMPTIONS: 0})
			sc[kind] = int(sc[kind]) + 1
	for id in ids:
		var r: Dictionary = runs[id]
		if int(r[DataAudit.SNAPSHOTS]) > 0 and int(r[DataAudit.RUNS]) > 0 and (r["groups"] as Dictionary).size() == 1:
			var g: String = (r["groups"] as Dictionary).keys()[0]
			groups[g]["complete_runs"] = int(groups[g]["complete_runs"]) + 1
	var ch: Dictionary = orig.get("chains", {})
	var chains_same := int(ch.get("snapshots_without_result", -1)) == _orig_no_result(kept) \
		and int(ch.get("result_without_snapshots", -1)) == no_snap.size()
	ItemInstance._next_uid = keep_uid
	return {"files": files, "runs": runs, "orphans": orphans, "seeds_shared": shared, "no_outcome": no_outcome, "no_snapshots": no_snap,
		"mixed_runs": mixed_runs, "battles_unattached": battles_unattached, "groups": groups, "sources": sources,
		"exit_code": orig["exit_code"], "severe": orig["severe"], "warnings": orig["warnings"], "original_chains": ch, "chains_same": chains_same,
		"unchanged": fingerprint(dir) == before}


## 原 _chains 只数写了 run_id 的快照：照那个口径数「有快照没结局」的局
static func _orig_no_result(kept: Dictionary) -> int:
	var snap := {}
	for l in kept[DataAudit.SNAPSHOTS]:
		var r := String((l["row"] as Dictionary).get(ExperimentManifest.K_RUN, ""))
		if r != "":
			snap[r] = true
	var res := {}
	for l in kept[DataAudit.RUNS]:
		var r := String((l["row"] as Dictionary).get(ExperimentManifest.K_RUN, ""))
		if r != "":
			res[r] = true
	var n := 0
	for r in snap:
		if not res.has(r):
			n += 1
	return n
