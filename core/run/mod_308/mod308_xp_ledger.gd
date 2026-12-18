## MOD-308：探索最深层与胜场经验的入账核对（只读）。沿 [LevelModule] 的原路径：
##   [method move_quote] 照 _on_moved 算「走到这个点该不该给、给几环、原数多少」，不动状态；
##   [method battle_quote] 照 _on_battle 算一场打完按种类该给的原数（输了、秒杀、暂停、经验关掉都不给）；
##   [method resume_depth] 照 pause_changed 算恢复时历史最大层（旧历史里找不到的点单列，不算）；
##   [method snap] / [method settle] 一次入账前后各拍一份，按 gain 的路径分开核：原数（规则里的数）、
##   实际累积（乘难度系数后加进 xp 的数）、历史显示（history 里四舍五入到 0.01 的那一行）、升级次数、余数和来源。
## 不重做信仰、献祭或选牌；不写存档。
class_name Mod308XpLedger
extends RefCounted

const OK := ""
const PAUSED := "mod308:paused"
const OFF := "mod308:off"           # 这一趟普通经验关了（MOD-10 progress.xp）
const NO_RUN := "mod308:no_run"
const NO_NODE := "mod308:no_node"
const SAME := "mod308:same_depth"   # 没到更深一环
const LOST := "mod308:lost"
const SMITE := "mod308:smite"       # 秒杀不算打了一场
const EPS := 0.000001


## 拍一份（只读）：[code]{xp, level, depth, rows, mult, pending, progress}[/code]
static func snap(lv: LevelModule) -> Dictionary:
	return {"xp": lv.xp, "level": lv.level(), "depth": lv.depth_reached, "rows": lv.history.size(), "mult": lv.mult(),
		"pending": lv.pending(), "progress": [lv.progress().x, lv.progress().y], "paused": lv.paused}


## 走到 [param to_id] 时该给的走深经验（照 _on_moved，不动状态）。
## 返回 [code]{pays, why, tier, rings, raw, depth_after, source}[/code]。depth_after 是走完之后的最深层（经验关掉时也会推进）
static func move_quote(lv: LevelModule, run: RunState, to_id: int) -> Dictionary:
	var out := {"pays": false, "why": OK, "tier": -1, "rings": 0, "raw": 0.0, "depth_after": lv.depth_reached, "source": String(LevelModule.SRC_DEPTH)}
	if lv.paused:
		out["why"] = PAUSED
		return out
	if run == null or run.map == null:
		out["why"] = NO_RUN
		return out
	if not run.map.has_node(to_id):
		out["why"] = NO_NODE
		return out
	var tier := run.map.get_node(to_id).tier
	out["tier"] = tier
	if tier <= lv.depth_reached:
		out["why"] = SAME
		return out
	var rings := tier - maxi(0, lv.depth_reached)
	out["rings"] = rings
	out["depth_after"] = tier
	out["raw"] = float(lv.rules().depth * rings)
	if not run.xp_allowed(LevelModule.SRC_DEPTH):
		out["why"] = OFF
		return out
	out["pays"] = out["raw"] > 0.0
	return out


## 一场打完该给的胜场经验（照 _on_battle 的经验那一段，不动状态）。[param last] 是 [member NodeEvents.last_battle]。
## 返回 [code]{pays, why, kind, raw, source}[/code]
static func battle_quote(lv: LevelModule, run: RunState, won: bool, last: Dictionary) -> Dictionary:
	var kind := String(last.get("type", "battle"))
	var out := {"pays": false, "why": OK, "kind": kind, "raw": float(lv.rules().battle_xp(StringName(kind))), "source": String(LevelModule.SRC_BATTLE) + ":" + kind}
	if lv.paused:
		out["why"] = PAUSED
	elif not won:
		out["why"] = LOST
	elif run == null or run.events == null:
		out["why"] = NO_RUN
	elif bool(last.get("smite", false)):
		out["why"] = SMITE
	elif not run.xp_allowed(LevelModule.SRC_BATTLE):
		out["why"] = OFF
	out["pays"] = out["why"] == OK and float(out["raw"]) > 0.0
	return out


## 恢复时的最深层（照 pause_changed）：现有最深层和走过的点里图上还在的那些取最大。
## 返回 [code]{depth, from, missing}[/code]：from = 取到这一层的点（没有更深的 = -1），missing = 历史里图上已经没有的点
static func resume_depth(lv: LevelModule, run: RunState) -> Dictionary:
	var out := {"depth": lv.depth_reached, "from": -1, "missing": []}
	if run == null or run.travel == null or run.map == null:
		return out
	for nid in run.travel.history:
		if not run.map.has_node(nid):
			(out["missing"] as Array).append(nid)
			continue
		var tier := run.map.get_node(nid).tier
		if tier > int(out["depth"]):
			out["depth"] = tier
			out["from"] = nid
	return out


## 一次入账前后对账。[param quote] 是 move_quote / battle_quote 的结果（拍 before 时一起算的）。
## 返回 [code]{ok, first, raw, actual, display, total, levels, remainder, source, rows}[/code]，first 是第一处对不上（没有 = 空）
static func settle(lv: LevelModule, before: Dictionary, quote: Dictionary) -> Dictionary:
	var rows: Array = lv.history.slice(int(before["rows"]))
	var actual := lv.xp - float(before["xp"])
	var out := {"ok": false, "first": {}, "raw": float(quote.get("raw", 0.0)), "actual": actual, "display": null, "total": null,
		"levels": lv.level() - int(before["level"]), "remainder": lv.progress().x, "source": "", "rows": rows.size()}
	if not bool(quote.get("pays", false)):
		if rows.size() != 0 or absf(actual) > EPS:
			out["first"] = {"field": "unpaid", "want": [0, 0.0], "got": [rows.size(), actual]}
		out["ok"] = (out["first"] as Dictionary).is_empty()
		return out
	if rows.size() != 1:
		out["first"] = {"field": "rows", "want": 1, "got": rows.size()}
		return out
	var row: Dictionary = rows[0]
	var want := float(quote["raw"]) * float(before["mult"])
	out["display"] = row.get("gained")
	out["total"] = row.get("total")
	out["source"] = String(row.get("source", ""))
	var checks := [
		["actual", want, actual, absf(actual - want) <= EPS * maxf(1.0, want)],
		["source", String(quote.get("source", "")), out["source"], out["source"] == String(quote.get("source", ""))],
		["display", snappedf(actual, 0.01), row.get("gained"), is_equal_approx(float(row.get("gained", -1.0)), snappedf(actual, 0.01))],
		["total", snappedf(lv.xp, 0.01), row.get("total"), is_equal_approx(float(row.get("total", -1.0)), snappedf(lv.xp, 0.01))],
		["level", lv.rules().level_of(lv.xp), row.get("level"), int(row.get("level", -1)) == lv.rules().level_of(lv.xp)],
	]
	for c in checks:
		if not bool(c[3]):
			out["first"] = {"field": c[0], "want": c[1], "got": c[2]}
			return out
	out["ok"] = true
	return out
