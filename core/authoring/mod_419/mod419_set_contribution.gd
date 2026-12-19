## MOD-419：通用武器组合的实测边际贡献 —— 沿 [method PowerBench.measure]、[method PowerBench.set_table]、[method PowerBench.set_text]，
## 用同一批种子（151 + s）把整套、去掉一件、单件逐场重跑，保留每场的原始伤害（定点）、时长、每秒伤害、随机源走完的状态；
## 逐项复算「贡献 = 整套 − 去掉它」「联动 = 贡献 − 单独」，并和 set_table 的结果、set_text 的显示舍入对照。
## 另量「去掉它但留空位」（编号不变）一版，把去掉后编号前移带来的差异和随机消费差异单独列出来。只限通用打不死木桩，不接战力估算或胜率，不调权重。
class_name Mod419SetContribution
extends RefCounted


## 一场：{seed, dealt（定点，|amount| + |absorbed| 之和）, dealt_f, duration, dps, hits, rng_end（这场跑完随机源的 state）}
static func one_run(defs: Array[ItemDef], opponent_dps: float, seconds: float, s: int, w: PowerWeights) -> Dictionary:
	var me := PowerBench._spec(defs)
	var foe := PowerBench._dummy(opponent_dps, w.hit_rate)
	var rng := RandomNumberGenerator.new()
	rng.seed = 151 + s
	var result := BattleSim.run(me, foe, rng, seconds)
	var dealt := 0
	var hits := 0
	for ev in result.log:
		if ev.name == BattleEvent.DAMAGE and ev.side == 1:
			dealt += absi(ev.get_int(&"amount")) + absi(ev.get_int(&"absorbed"))
			hits += 1
	var dur := result.duration_sec()
	return {"seed": 151 + s, "dealt": dealt, "dealt_f": StatMath.to_float(dealt), "duration": dur,
		"dps": StatMath.to_float(dealt) / maxf(0.01, dur), "hits": hits, "rng_end": rng.state}


## 几场的原始数据与平均：{runs, sum（每秒伤害之和）, seeds（分母）, mean}
static func raw(defs: Array[ItemDef], seeds: int, w: PowerWeights) -> Dictionary:
	var runs: Array = []
	var total := 0.0
	for s in seeds:
		var r := one_run(defs, w.opponent_dps, w.horizon_sec, s, w)
		runs.append(r)
		total += float(r["dps"])
	return {"runs": runs, "sum": total, "seeds": maxi(1, seeds), "mean": total / maxi(1, seeds)}


## 去掉第 [param i] 件：compact = 后面的往前挪（set_table 的做法）；hold = 留一个空位（编号不变）
static func without(group: Array[ItemDef], i: int, hold: bool) -> Array[ItemDef]:
	var rest := group.duplicate()
	if hold:
		rest[i] = null
	else:
		rest.remove_at(i)
	return rest


## 组合表重算：{rows: [{tag, id, index, size, alone, full, rest, rest_hold（raw）, contribution, contribution_hold, synergy, shifted（后面有件被挪了）,
## rng_moved（各种子去掉后随机源终态 compact 与 hold 不同的场数）}], skipped: [{tag, size}], cross: {id: [tag…]}}
static func rebuild(defs: Array[ItemDef], tags: Array[StringName], w: PowerWeights, seeds: int) -> Dictionary:
	var rows: Array = []
	var skipped: Array = []
	var seen := {}
	for tag in tags:
		var group: Array[ItemDef] = []
		for d in defs:
			if d.tags.has(tag):
				group.append(d)
		for d in group:
			if not seen.has(String(d.id)):
				seen[String(d.id)] = []
			(seen[String(d.id)] as Array).append(String(tag))
		if group.size() < 2:
			skipped.append({"tag": String(tag), "size": group.size()})
			continue
		var full := raw(group, seeds, w)
		for i in group.size():
			var alone := raw([group[i]] as Array[ItemDef], seeds, w)
			var rest := raw(without(group, i, false), seeds, w)
			var hold := raw(without(group, i, true), seeds, w)
			var moved := 0
			for s in seeds:
				if int(rest["runs"][s]["rng_end"]) != int(hold["runs"][s]["rng_end"]):
					moved += 1
			var contribution := float(full["mean"]) - float(rest["mean"])
			rows.append({"tag": String(tag), "id": String(group[i].id), "index": i, "size": group.size(), "alone": alone, "full": full, "rest": rest,
				"rest_hold": hold, "contribution": contribution, "contribution_hold": float(full["mean"]) - float(hold["mean"]),
				"synergy": contribution - float(alone["mean"]), "shifted": i < group.size() - 1, "rng_moved": moved})
	var cross := {}
	for id in seen:
		if (seen[id] as Array).size() > 1:
			cross[id] = seen[id]
	return {"rows": rows, "skipped": skipped, "cross": cross}


## 和 set_table 的结果逐行逐字段对（完全相等）：{ok, rows: [{tag, id, field, want, got}]}（只列不等的）
static func compare(rebuilt: Dictionary, table: Array[Dictionary]) -> Dictionary:
	var bad: Array = []
	var rows: Array = rebuilt["rows"]
	if rows.size() != table.size():
		bad.append({"tag": "", "id": "", "field": "行数", "want": rows.size(), "got": table.size()})
	for i in mini(rows.size(), table.size()):
		var r: Dictionary = rows[i]
		var g: Dictionary = table[i]
		for pair in [["tag", r["tag"]], ["id", r["id"]], ["alone", float(r["alone"]["mean"])], ["contribution", r["contribution"]], ["synergy", r["synergy"]]]:
			if g.get(pair[0]) != pair[1]:
				bad.append({"tag": r["tag"], "id": r["id"], "field": pair[0], "want": pair[1], "got": g.get(pair[0])})
	return {"ok": bad.is_empty(), "rows": bad}


## set_text 每行的显示（%.1f / %+.1f）和重算值照同样格式印出来比：{ok, lines, bad: [行号…]}
static func text_check(rebuilt: Dictionary, text: String) -> Dictionary:
	var lines := text.split("\n")
	var bad: Array = []
	var rows: Array = rebuilt["rows"]
	for i in rows.size():
		var r: Dictionary = rows[i]
		var want := "%s\t%s\t%.1f\t%.1f\t%+.1f" % [r["tag"], r["id"], float(r["alone"]["mean"]), r["contribution"], r["synergy"]]
		if i + 1 >= lines.size() or lines[i + 1] != want:
			bad.append(i + 1)
	return {"ok": bad.is_empty() and lines.size() == rows.size() + 1 and lines[0] == "流派\tid\t单独\t组合贡献\t联动", "lines": lines.size(), "bad": bad}


## 交换输入顺序：同一组倒过来再算一遍，按 id 对比贡献：{id: {forward, reversed, diff}}（只算 [param tag] 这一组）
static func order_swap(defs: Array[ItemDef], tag: StringName, w: PowerWeights, seeds: int) -> Dictionary:
	var fwd := rebuild(defs, [tag] as Array[StringName], w, seeds)
	var rev_defs := defs.duplicate()
	rev_defs.reverse()
	var rev := rebuild(rev_defs, [tag] as Array[StringName], w, seeds)
	var out := {}
	for r in fwd["rows"]:
		out[r["id"]] = {"forward": r["contribution"], "full_forward": float(r["full"]["mean"])}
	for r in rev["rows"]:
		if out.has(r["id"]):
			out[r["id"]]["reversed"] = r["contribution"]
			out[r["id"]]["full_reversed"] = float(r["full"]["mean"])
			out[r["id"]]["diff"] = float(r["contribution"]) - float(out[r["id"]]["forward"])
	return out
