## MOD-126：带入预算与倒计时共用一份步数。开局预览（[method preview]，全走 CountdownModule 的静态算法）与局内对账（[method read] / 流水）。
## 分开记真实带入价值（玩家实际带了多少）和扣步用的有效值（预算关时 MOD-06 交给模块的是 0）；
## 已扣步数按原 spent_at 对累计行动点取整；关门点读图上已标的（读档不重标），另列按当前上限会标在哪。
## 只读计时与关门依据：不改模块、不收钱、不撤离、不判超时（超时仍由原模块结一次）。
class_name Mod126Clock
extends RefCounted

const X_OK := ""
const X_BAD := "bad"
const X_BOUND := "bound"                 # 这一趟已经记过另一个真实带入价值

var run: RunState = null
var cfg: Mod06Config = null
var save := ""
var book: Dictionary = {}
## 局内流水：每走一步 / 原地耗时一次一行；结束一行
var rows: Array = []
var notices := 0
var ends: Array = []


static func fresh_book() -> Dictionary:
	return {"trips": {}}


func _init(p_run: RunState, p_cfg: Mod06Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg
	save = p_save
	book = p_book.duplicate(true) if p_book.has("trips") else fresh_book()


static func _on(c: Mod06Config, key: StringName) -> bool:
	return c == null or c.on(key)


## 开局前：这一章这个规模、玩家要带 [param real] 价值时的倒计时。预算关 → 有效值 0；倒计时关 → 全 0
static func preview(chapter: ChapterDef, scale: StringName, real: int, c: Mod06Config = null) -> Dictionary:
	var counting := _on(c, Mod06Keys.COUNTDOWN)
	var eff := real if _on(c, Mod06Keys.BUDGET) else 0
	var base := CountdownModule.base_limit_for(chapter, scale) if counting else 0
	var limit := CountdownModule.limit_for(chapter, scale, eff) if counting else 0
	@warning_ignore("integer_division")
	var closes := limit / 2 if counting and chapter != null and chapter.closing_extract and limit > 0 else -1
	return {"countdown": counting and base > 0, "real": real, "effective": eff, "budget": CountdownModule.budget_for(chapter, scale) if counting else 0,
		"over": CountdownModule.over_for(chapter, scale, eff) if counting else 0, "penalty": CountdownModule.penalty_for(chapter, scale, eff) if counting else 0,
		"cost": chapter.carry_over_cost if chapter != null else 0, "base": base, "limit": limit, "closes_at": closes}


func trip() -> String:
	return "%s|%d|%s" % [save, run.run_seed, String(run.chapter.id) if run != null and run.chapter != null else ""]


## 开局时记下这一趟的真实带入价值与当时的预览（同一趟只记一次；同值再记 = 回放）
func bind(real: int, preview_row: Dictionary) -> Dictionary:
	if run == null:
		return {"ok": false, "why": X_BAD}
	var trips: Dictionary = book["trips"]
	var k := trip()
	if trips.has(k):
		var old: Dictionary = trips[k]
		return {"ok": int(old["real"]) == real, "why": X_OK if int(old["real"]) == real else X_BOUND, "row": old.duplicate(true)}
	var row := {"real": real, "preview": preview_row.duplicate(true)}
	var b := book.duplicate(true)
	(b["trips"] as Dictionary)[k] = row
	book = b
	return {"ok": true, "why": X_OK, "row": row}


## 局内对账（只读）
func read() -> Dictionary:
	var cd := CountdownModule.of(run)
	var total: int = run.travel.clock.total if run != null and run.travel != null and run.travel.clock != null else 0
	var out := {"installed": cd != null, "countdown": cd != null and cd.has_countdown(), "clock": total, "pct": run.difficulty.countdown_percent if run.difficulty != null else 0,
		"effective": cd.carry_value if cd != null else 0, "real": -1, "limit": 0, "spent": 0, "left": -1, "closing": -1, "closes_at": -1, "would_mark": -1,
		"closed": false, "phase": run.phase, "reason": String(run.end_reason)}
	var bound: Dictionary = (book["trips"] as Dictionary).get(trip(), {})
	if not bound.is_empty():
		out["real"] = int(bound["real"])
	if cd == null:
		return out
	out["limit"] = cd.limit()
	out["spent"] = cd.spent_at(total)
	out["left"] = cd.left()
	var closing := cd.closing_extract_id()
	out["closing"] = closing
	if closing >= 0:
		out["closes_at"] = PaidExtracts.closes_at(run.map.get_node(closing))
		out["closed"] = cd.extract_closed(run.map.get_node(closing))
	@warning_ignore("integer_division")
	out["would_mark"] = cd.limit() / 2 if run.chapter != null and run.chapter.closing_extract and cd.has_countdown() else -1
	return out


## 预览与实况是否一致：{ok, diffs}
func check() -> Dictionary:
	var r := read()
	var bound: Dictionary = (book["trips"] as Dictionary).get(trip(), {})
	var diffs: Array = []
	if not bound.is_empty():
		var p: Dictionary = bound["preview"]
		for k in ["limit", "effective", "closes_at"]:
			if int(p[k]) != int(r[k]):
				diffs.append([k, int(p[k]), int(r[k])])
		if bool(p["countdown"]) != bool(r["countdown"]):
			diffs.append(["countdown", p["countdown"], r["countdown"]])
	return {"ok": diffs.is_empty(), "diffs": diffs, "read": r}


## 开始记流水（走一步、原地耗时、关门提醒、结束）
func watch() -> void:
	if run == null:
		return
	if not run.stepped.is_connected(_on_step):
		run.stepped.connect(_on_step)
	if not run.phase_changed.is_connected(_on_phase):
		run.phase_changed.connect(_on_phase)
	var cd := CountdownModule.of(run)
	if cd != null and not cd.notice.is_connected(_on_notice):
		cd.notice.connect(_on_notice)


func unwatch() -> void:
	if run == null:
		return
	if run.stepped.is_connected(_on_step):
		run.stepped.disconnect(_on_step)
	if run.phase_changed.is_connected(_on_phase):
		run.phase_changed.disconnect(_on_phase)
	var cd := CountdownModule.of(run)
	if cd != null and cd.notice.is_connected(_on_notice):
		cd.notice.disconnect(_on_notice)


func _on_step(node_id: int, reason: StringName) -> void:
	var r := read()
	var prev_left: int = int(rows[-1]["left"]) if not rows.is_empty() else -2
	var crossed := false
	if int(r["closes_at"]) >= 0 and prev_left > int(r["closes_at"]) and int(r["left"]) < int(r["closes_at"]):
		crossed = true     # 一步跨过了关门点（没落在关门那一格上）
	rows.append({"node": node_id, "reason": String(reason), "clock": r["clock"], "spent": r["spent"], "left": r["left"], "closed": r["closed"], "crossed": crossed,
		"phase": r["phase"]})


func _on_phase(p: int, reason: StringName) -> void:
	ends.append([p, String(reason)])


func _on_notice(_text: String) -> void:
	notices += 1
