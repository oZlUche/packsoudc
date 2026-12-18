## MOD-347 集中受伤时段与回放实际观看范围。只读：原 BattleExperience.decisive_window / analyze 照走一次，
## 这里用独立枚举（逐对起止，不用双指针）重算败方挨伤至少一半的最短时段，对照原结果；
## 再从观看记录的事件流逐段还原回放实际走过的模拟区间、各段倍速、拖动与跳过造成的缺段。
## 只列可见证据：不写「败因」，不据此断言唯一原因。
class_name Mod347Window
extends RefCounted

const SHARE := 0.5
const EPS := 0.000001
const CLAIM := "只列可见证据：集中受伤时段不等于唯一败因"


## 败方挨的伤害（按日志顺序）：[{t, a}]；取消的、0 的不算。没有胜方返回 {loser:-1}
static func hits(result: BattleResult) -> Dictionary:
	if result == null or (result.winner != 0 and result.winner != 1):
		return {"loser": -1, "hits": [], "total": 0.0, "cancelled": 0, "zero": 0}
	var loser := 1 - result.winner
	var rows: Array = []
	var total := 0.0
	var cancelled := 0
	var zero := 0
	for e in result.log:
		if e.name != BattleEvent.DAMAGE or e.side != loser:
			continue
		if e.payload.get("cancelled", false):
			cancelled += 1
			continue
		var a := StatMath.to_float(absi(e.get_int(&"amount")))
		if a <= 0.0:
			zero += 1
			continue
		rows.append({"t": StatMath.to_float(e.time), "a": a})
		total += a
	return {"loser": loser, "hits": rows, "total": total, "cancelled": cancelled, "zero": zero}


## 独立枚举：每一对 (i, k) 起止，按时刻范围收齐同刻的全部伤害，装得下一半的里取最短；并列最短全列出。
## pick = 并列里结束最早、再开始最晚的那段（和原来「右端先到、严格更短才换」同一取法）
static func enumerate(result: BattleResult) -> Dictionary:
	var h := hits(result)
	var out := {"loser": h["loser"], "total": h["total"], "hits": (h["hits"] as Array).size(), "cancelled": h["cancelled"], "zero": h["zero"],
		"ties": [], "pick": {}, "why": ""}
	if int(h["loser"]) < 0:
		out["why"] = "no_winner"
		return out
	var rows: Array = h["hits"]
	if rows.is_empty():
		out["why"] = "no_damage"
		return out
	var total := float(h["total"])
	var best := INF
	var ties: Array = []
	for i in rows.size():
		var s := float(rows[i]["t"])
		for k in range(i, rows.size()):
			var e := float(rows[k]["t"])
			var sum := _sum_in(rows, s, e)
			if sum + EPS < SHARE * total:
				continue
			var span := e - s
			if span < best - EPS:
				best = span
				ties = []
			if absf(span - best) <= EPS:
				var row := {"start": s, "end": e, "span": span, "sum": sum, "share": sum / total, "n": _n_in(rows, s, e)}
				if not ties.any(func(x: Dictionary) -> bool: return absf(float(x["start"]) - s) <= EPS and absf(float(x["end"]) - e) <= EPS):
					ties.append(row)
			break     # 右端再往后只会更长
	ties.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["end"]) < float(y["end"]) or (absf(float(x["end"]) - float(y["end"])) <= EPS and float(x["start"]) > float(y["start"])))
	out["ties"] = ties
	out["pick"] = ties[0] if not ties.is_empty() else {}
	return out


static func _sum_in(rows: Array, s: float, e: float) -> float:
	var sum := 0.0
	for r in rows:
		if float(r["t"]) >= s - EPS and float(r["t"]) <= e + EPS:
			sum += float(r["a"])
	return sum


static func _n_in(rows: Array, s: float, e: float) -> int:
	var n := 0
	for r in rows:
		if float(r["t"]) >= s - EPS and float(r["t"]) <= e + EPS:
			n += 1
	return n


## 原 decisive_window 和独立枚举逐项对照：起止、占比（原来按收进来的那几下算；这里另按时刻范围算）、总量
static func compare(result: BattleResult) -> Dictionary:
	var orig := BattleExperience.decisive_window(result)
	var mine := enumerate(result)
	var diffs: Array[String] = []
	var pick: Dictionary = mine["pick"]
	if orig.is_empty() != pick.is_empty():
		diffs.append("empty")
	elif not orig.is_empty():
		if absf(float(orig["start"]) - float(pick["start"])) > EPS:
			diffs.append("start")
		if absf(float(orig["end"]) - float(pick["end"])) > EPS:
			diffs.append("end")
		if absf(float(orig["total"]) - float(mine["total"])) > EPS:
			diffs.append("total")
		if absf(float(orig["share"]) - float(pick["share"])) > EPS:
			diffs.append("share")     # 同刻连击：原来收够一半就停，同刻剩下的几下没算进占比
	var tie_note := ""
	if (mine["ties"] as Array).size() > 1:
		tie_note = "并列最短 %d 段，原结果只报一段" % (mine["ties"] as Array).size()
	return {"orig": orig, "mine": mine, "diffs": diffs, "tie_note": tie_note, "same": diffs.is_empty()}


## 观看记录逐段还原：相邻两件事之间回放从前一件的模拟时刻走到后一件的（倍速取前一件起生效的那个）。
## 后一件是拖动 / 跳过时：记下的模拟时刻是落点，起跳点没记 —— 前一件之后放到哪儿不知道，记成缺段。
static func segments(viewing: Dictionary) -> Dictionary:
	if viewing.is_empty():
		return {"status": "no_record", "segs": [], "gaps": [], "reached": null}
	var ev: Variant = viewing.get("events", null)
	if not (ev is Array) or (ev as Array).is_empty():
		return {"status": "no_events", "segs": [], "gaps": [], "reached": null}
	var list: Array = ev
	var segs: Array = []
	var gaps: Array = []
	var speed: Variant = null
	var reached := 0.0
	for i in list.size():
		var cur := list[i] as Dictionary
		var kind := String(cur.get("kind", ""))
		if kind == ViewingSession.START or kind == ViewingSession.SPEED:
			speed = cur.get("speed", null)
		if i + 1 >= list.size():
			break
		var nxt := list[i + 1] as Dictionary
		var a := float(cur.get("sim", 0.0))
		var b := float(nxt.get("sim", 0.0))
		var nk := String(nxt.get("kind", ""))
		if nk == ViewingSession.SEEK or nk == ViewingSession.SKIP:
			gaps.append({"from": a, "to": b, "kind": nk, "wall": float(nxt.get("wall", 0.0)) - float(cur.get("wall", 0.0))})
			reached = maxf(reached, a)
			continue
		if b > a + EPS:
			segs.append({"from": a, "to": b, "speed": speed, "wall": float(nxt.get("wall", 0.0)) - float(cur.get("wall", 0.0))})
			reached = maxf(reached, b)
	return {"status": "ok", "segs": segs, "gaps": gaps, "reached": reached}


## 时段 [start, end] 在回放里：确定放过的区间与每段倍速、换算的屏上秒数；拖动 / 跳过前后不知道放没放的区间；没走到的区间
static func coverage(window: Dictionary, viewing: Dictionary) -> Dictionary:
	var seg := segments(viewing)
	var out := {"status": seg["status"], "shown": [], "unknown": [], "not_reached": null, "shown_sim": null, "display_sec": null, "speeds": [], "speed_changes": 0}
	if window.is_empty() or String(seg["status"]) != "ok":
		return out
	var s := float(window["start"])
	var e := float(window["end"])
	var shown: Array = []
	var display := 0.0
	var display_known := true
	var speeds: Array = []
	var sim := 0.0
	for r in seg["segs"]:
		var lo := maxf(s, float(r["from"]))
		var hi := minf(e, float(r["to"]))
		var point := absf(e - s) <= EPS     # 同刻连击：时段只有一个时刻，走过它就算放过
		if point and not (float(r["from"]) <= s + EPS and float(r["to"]) >= s - EPS):
			continue
		if not point and hi <= lo + EPS:
			continue
		var piece_len := maxf(0.0, hi - lo)
		shown.append({"from": lo, "to": hi, "speed": r["speed"]})
		sim += piece_len
		if r["speed"] == null or float(r["speed"]) <= 0.0:
			display_known = false
		else:
			display += piece_len / float(r["speed"])
		if not speeds.has(r["speed"]):
			speeds.append(r["speed"])
	var unknown: Array = []
	for g in seg["gaps"]:
		var gl := maxf(s, float(g["from"]))
		if gl <= e + EPS:     # 起跳点没记：从前一件之后到时段末都可能没放；后来确定放过的扣掉
			for piece in _minus(gl, e, shown):
				unknown.append({"from": piece[0], "to": piece[1], "kind": g["kind"]})
	var reached := float(seg["reached"])
	out["shown"] = shown
	out["unknown"] = unknown
	out["not_reached"] = ({"from": maxf(s, reached), "to": e} as Variant) if reached < e - EPS and unknown.is_empty() else null
	out["shown_sim"] = sim
	out["display_sec"] = (display as Variant) if display_known else null
	out["speeds"] = speeds
	out["speed_changes"] = maxi(0, speeds.size() - 1)
	return out


## [lo, hi] 扣掉 [param cut] 里的区间，剩下的段；零长区间（同刻）被覆盖就不剩
static func _minus(lo: float, hi: float, cut: Array) -> Array:
	var left: Array = [[lo, hi]]
	for c in cut:
		var a := float(c["from"])
		var b := float(c["to"])
		var next: Array = []
		for p in left:
			if b < float(p[0]) - EPS or a > float(p[1]) + EPS:
				next.append(p)
				continue
			if a > float(p[0]) + EPS:
				next.append([float(p[0]), a])
			if b < float(p[1]) - EPS:
				next.append([b, float(p[1])])
		left = next
	return left


## 一场的明细：原 analyze 结果照留；独立枚举对照；观看覆盖与原 _shown 对照；可见证据与未知项。关了只回原结果
static func look(result: BattleResult, specs: Array, limit: float, viewing: Dictionary = {}, reproduced: Variant = null, cfg: Mod347Config = null) -> Dictionary:
	var orig := BattleExperience.analyze(result, specs, limit, viewing, [], reproduced)
	var c := cfg if cfg != null else Mod347Config.from({})
	if c.why() != "":
		return {"why": c.why(), "orig": orig}
	var cmp := compare(result)
	var win: Dictionary = (orig["cause"] as Dictionary).get("decisive_window", {})
	var cov := coverage(cmp["mine"]["pick"], viewing)
	var orig_shown: Variant = win.get("shown", null)
	var evidence: Array[String] = []
	var unknowns: Array[String] = []
	var mine: Dictionary = cmp["mine"]
	var pick: Dictionary = mine["pick"]
	match String(mine["why"]):
		"no_winner":
			unknowns.append("没有胜方：不算集中受伤时段")
		"no_damage":
			unknowns.append("败方没有挨到计数的伤害：不算时段")
	if not pick.is_empty():
		evidence.append("败方 %d 挨伤 %.2f，%.2f～%.2f 秒装了 %.0f%%（%d 下）" % [int(mine["loser"]), float(mine["total"]), float(pick["start"]), float(pick["end"]), float(pick["share"]) * 100.0, int(pick["n"])])
		if int(mine["cancelled"]) > 0:
			evidence.append("取消的伤害 %d 下没算" % int(mine["cancelled"]))
		if String(cmp["tie_note"]) != "":
			evidence.append(String(cmp["tie_note"]))
	if not bool(cmp["same"]):
		evidence.append("和原结果不一致：%s" % ",".join(cmp["diffs"]))
	match String(cov["status"]):
		"no_record":
			unknowns.append("没有观看记录：时段在屏上放没放、倍速都不知道")
		"no_events":
			unknowns.append("观看记录没有事件流：只能看原来按开头倍速算的那个数")
	if not (cov["unknown"] as Array).is_empty():
		unknowns.append("时段内有拖动 / 跳过：起跳点没记，那之后放到哪儿不知道")
	if cov["not_reached"] != null:
		unknowns.append("回放没走到时段末")
	if int(cov["speed_changes"]) > 0:
		evidence.append("时段内换过倍速 %d 次（原来只按开头那一档算）" % int(cov["speed_changes"]))
	if reproduced == null:
		unknowns.append("没有和原始结果比对过")
	elif not bool(reproduced):
		unknowns.append("复现不符：整份只作参考")
	return {"why": "", "orig": orig, "compare": cmp, "coverage": cov, "orig_shown": orig_shown,
		"evidence": evidence, "unknowns": unknowns, "claim": CLAIM, "reference_only": reproduced != null and not bool(reproduced)}
