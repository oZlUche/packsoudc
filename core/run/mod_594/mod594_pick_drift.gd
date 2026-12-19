## MOD-594：普通选牌从「摆出来」到「点确认」之间，牌的资格变了没有。
##
## 只读：[member LevelModule.offer_ids] 是缓存的候选（收起再打开照样是这几张，[method LevelModule.offer] 不重抽），
## [method LevelModule.eligible] 是现在能不能出，[method LevelModule.pick] 是真拿（不再复核）。
## 本类把 eligible 的每道门拆开说原因，给每张缓存候选标「现在还合格吗」，并在副本上做一次确认前复核：
## 只看 offer_ids，不调 offer()（它在空的时候会抽牌、动 draws），不改宿主、不自动重抽。
## 初种（自然之神）与甄选（大地之神）是专用弹窗，不在本类范围里：遇到就标 special。
class_name Mod594PickDrift
extends RefCounted

## eligible 的门，按它的先后
const GATES: Array[String] = ["no_row", "removed", "hidden", "no_buff", "once_taken", "max", "god", "after", "upgrade_of",
	"excludes", "removed_by_taken", "solo", "when", "echo_min", "requires"]
const LABEL := {"no_row": "牌表没有", "removed": "已移除", "hidden": "不进池", "no_buff": "这一局没这张牌", "once_taken": "拿过就不再出",
	"max": "到次数上限", "god": "不是奉的神", "after": "前置牌没拿", "upgrade_of": "原牌没拿", "excludes": "互斥牌已拿",
	"removed_by_taken": "被拿到的牌移出", "solo": "独占牌在", "when": "条件不满足", "echo_min": "回响间隔到下限", "requires": "背包里缺前置道具", "empty": "空位", "special": "专用弹窗"}


## 这张牌现在过不了的门（空 = 合格）。和 [method LevelModule.eligible] 一一对应，只多说原因
static func reasons(lv: LevelModule, cid: StringName) -> Array[String]:
	var out: Array[String] = []
	var r := lv.rules()
	var row := r.card(cid)
	if row.is_empty():
		out.append("no_row")
		return out
	if lv.removed.has(String(cid)):
		out.append("removed")
	if bool(row.get("hidden", false)):
		out.append("hidden")
	var run := lv.run_state()
	if run != null and not run.buff_defs.is_empty() and not run.buff_defs.has(cid):
		out.append("no_buff")
	if (bool(row.get("once", false)) or r.is_qual(cid)) and lv.count_of(cid) > 0:
		out.append("once_taken")
	if int(row.get("max", 0)) > 0 and lv.count_of(cid) >= int(row["max"]):
		out.append("max")
	var g := r.god_of(cid)
	if g != &"" and g != lv.god():
		out.append("god")
	var after := String(row.get("after", ""))
	if after != "" and lv.count_of(StringName(after)) <= 0:
		out.append("after")
	var up := String(row.get("upgrade_of", ""))
	if up != "" and lv.count_of(StringName(up)) <= 0:
		out.append("upgrade_of")
	for x in row.get("excludes", []):
		if lv.count_of(StringName(String(x))) > 0:
			out.append("excludes")
			break
	if lv._removed_by_taken(cid):
		out.append("removed_by_taken")
	if lv.solo_card() != &"" and r.is_qual(cid):
		out.append("solo")
	if not lv._when_met(String(row.get("when", ""))):
		out.append("when")
	if String(row.get("echo", "")) == String(LevelRules.ECHO_FASTER) and lv.echo_seconds() <= r.echo_min_seconds:
		out.append("echo_min")
	if not lv._requires_met(StringName(String(row.get("requires", "")))):
		out.append("requires")
	return out


static func why_text(list: Array) -> String:
	var parts: Array[String] = []
	for k in list:
		parts.append(String(LABEL.get(String(k), String(k))))
	return "、".join(parts)


## 现在摆着的这一批：{ids, qual, special, rows:[{i, id, ok, why, agrees}], valid, skip, reroll, remove, moves}
## agrees = 拆开的门与 eligible 一致。moves = 拒绝失效那张以后还能做的合法操作（选别的合格牌、跳过、刷新、删除）
static func audit(lv: LevelModule) -> Dictionary:
	var rows: Array[Dictionary] = []
	var valid: Array[int] = []
	for i in lv.offer_ids.size():
		var cid := StringName(lv.offer_ids[i])
		var why := reasons(lv, cid)
		var ok := why.is_empty()
		rows.append({"i": i, "id": String(cid), "ok": ok, "why": why, "agrees": ok == lv.eligible(cid)})
		if ok:
			valid.append(i)
	var special := lv.seed_offer() or EarthHeavenPerk.select_offer(lv)
	var cards := not lv.offer_ids.is_empty() and not special
	var out := {"ids": lv.offer_ids.duplicate(), "qual": lv.offer_qual, "special": special, "rows": rows, "valid": valid,
		"skip": cards and lv.skips_left() > 0, "reroll": cards and lv.rerolls_left() > 0, "remove": cards and lv.removals_left() > 0}
	var moves: Array[String] = []
	if not valid.is_empty():
		moves.append("选合格的 %s" % str(valid))
	for k in ["skip", "reroll", "remove"]:
		if bool(out[k]):
			moves.append(k)
	out["moves"] = moves
	return out


## 确认前复核（副本上，只读）：{accept, why, id, moves}。越界（空位）= 不接受，why = ["empty"]
static func confirm(lv: LevelModule, i: int) -> Dictionary:
	var a := audit(lv)
	if bool(a["special"]):
		return {"accept": false, "why": ["special"], "id": "", "moves": a["moves"]}
	if i < 0 or i >= lv.offer_ids.size():
		return {"accept": false, "why": ["empty"], "id": "", "moves": a["moves"]}
	var row: Dictionary = (a["rows"] as Array)[i]
	var rest: Array = (a["moves"] as Array).duplicate()
	var others: Array = (a["valid"] as Array).filter(func(x: int) -> bool: return x != i)
	if not rest.is_empty() and String(rest[0]).begins_with("选合格的"):
		rest.remove_at(0)
		if not others.is_empty():
			rest.push_front("选合格的 %s" % str(others))
	return {"accept": bool(row["ok"]), "why": row["why"], "id": String(row["id"]), "moves": rest}


## 选牌相关的状态（看 pick 前后、重开前后）
static func state(lv: LevelModule) -> Dictionary:
	var run := lv.run_state()
	return {"offer": lv.offer_ids.duplicate(), "offer_qual": lv.offer_qual, "picks_done": lv.picks_done, "qual_done": lv.qual_done,
		"draws": lv.draws, "rerolls_used": lv.rerolls_used, "skips_used": lv.skips_used, "removals_used": lv.removals_used,
		"taken": lv.taken.duplicate(), "removed": lv.removed.duplicate(), "pending_searches": lv.pending_searches,
		"pending": lv.pending(), "vitality_max": run.vitality.maximum if run != null and run.vitality != null else -1}


## 真拿第 [param i] 张并记下：{got, signals, level_changed, before, after, delta}。delta 只列变了的键
static func pick_trace(lv: LevelModule, i: int) -> Dictionary:
	var seen: Array[String] = []
	var changes := [0]
	var on_pick := func(cid: StringName) -> void: seen.append(String(cid))
	var on_change := func() -> void: changes[0] += 1
	lv.picked.connect(on_pick)
	lv.level_changed.connect(on_change)
	var before := state(lv)
	var got := lv.pick(i)
	var after := state(lv)
	lv.picked.disconnect(on_pick)
	lv.level_changed.disconnect(on_change)
	return {"got": String(got), "signals": seen, "level_changed": changes[0], "before": before, "after": after, "delta": diff(before, after)}


static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k in a:
		if str(a[k]) != str(b.get(k)):
			out[k] = [a[k], b.get(k)]
	return out
