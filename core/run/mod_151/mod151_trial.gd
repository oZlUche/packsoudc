## MOD-151：背包试摆到真实摆放的一次确认（候选，不改宿主、不改 [code]layout_trial.gd[/code] / 格挡修正 / 展示）。
##
## 原规则：[method Mod09Assist.trial] 按 assist.trial 给试算台（关 = null，玩家直接摆真背包）；试算台只在棋盘副本上
## preview / move / undo，measure 用原编译借条件试算（含已合回的格挡修正）；confirm 在原局没变、没开店时
## 一次把副本布局交回真背包（离开的进地上、进来的从地上拿），失败一件不动；演示布局（sandbox）一律拒绝。
## 这里在外面加：
## - [method open]：经 Mod09Assist.trial 开台（关了给原因），记下开台时的档案摘要、真实 UID 集合与最后一次试算。
## - [method look]：只读当前草稿（逐件 UID、格位、朝向、所在包；暂存与将离开的 UID；最后一次试算合计），附凭据。
## - [method confirm]：复核开关（途中关项 = 拒绝旧提交，实物照常能动）、凭据、商店、档案摘要，通过后调原 confirm 一次；
##   失败核真实棋盘与地上逐字没动；成功核 UID 集合不变、格位与朝向 = 草稿、重编译 = 最后一次试算（否则 check）。
class_name Mod151Trial
extends RefCounted

const Trial := preload("res://core/run/layout_trial.gd")

const WHY_DISABLED := "disabled"
const WHY_STALE := "stale"
const WHY_SHOP := "shop_open"
const WHY_DEMO := "demo"
const WHY_BAD := "bad_request"
const WHY_CHECK := "check"
const WHY_PARTIAL := "partial"

var run: RunState = null
var trial: RefCounted = null
var stamp0 := ""
var uids0: Array = []
var last: Dictionary = {}
var demo := false
var done := false


static func archive_of(p_run: RunState) -> String:
	return str(hash(JSON.stringify(p_run.to_dict())))


static func uids_of(p_run: RunState) -> Array:
	var out: Array = []
	for v in p_run.board.items() + p_run.storage.items():
		out.append((v as ItemInstance).uid)
	out.sort()
	return out


## 开台：关了返回 {why, reason}；[param sandbox] = 演示布局（原 sandbox 试算台，确认一律拒绝）
static func open(p_run: RunState, cfg: Mod09Config, sandbox := false) -> Variant:
	if p_run == null or p_run.board == null:
		return {"why": WHY_BAD}
	var t: RefCounted = Trial.new(p_run, true) if sandbox else Mod09Assist.trial(p_run, cfg)
	if t == null:
		return {"why": WHY_DISABLED, "reason": cfg.reasons.get(Mod09Keys.TRIAL, "") if cfg != null else ""}
	var m := Mod151Trial.new()
	m.run = p_run
	m.trial = t
	m.demo = sandbox
	m.stamp0 = "" if sandbox else archive_of(p_run)
	m.uids0 = uids_of(p_run)
	m.last = t.original
	return m


func preview(uid: int, at: Vector2i, rot: int) -> Dictionary:
	var next: GridInventory = trial.preview(uid, at, rot)
	return {"ok": next != null, "why": "" if next != null else String(trial.reason)}


func move(uid: int, at: Vector2i, rot: int) -> Dictionary:
	var ok: bool = trial.move(uid, at, rot)
	if ok:
		last = trial.measure()
	return {"ok": ok, "why": "" if ok else String(trial.reason)}


func undo() -> bool:
	var ok: bool = trial.undo()
	if ok:
		last = trial.measure()
	return ok


func look() -> Dictionary:
	var b: GridInventory = trial.board
	var rows: Array = []
	for v in b.items():
		var inst := v as ItemInstance
		rows.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation, b.bag_of(inst.uid)])
	rows.sort_custom(func(x, y): return int(x[0]) < int(y[0]))
	var bench: Array = trial.bench()
	bench.sort()
	var leaving: Array = trial.outgoing()
	leaving.sort()
	var out := {"rows": rows, "bench": bench, "leaving": leaving, "totals": last.get("totals", {}), "demo": demo}
	out["ticket"] = {"stamp": str(hash(JSON.stringify([rows, bench, stamp0, uids0])))}
	return out


## 一次确认：[param cfg_now] 是此刻的开关（试摆途中关项 = 旧提交拒绝）
func confirm(ticket: Dictionary, cfg_now: Mod09Config) -> Dictionary:
	if not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	if demo:
		trial.confirm()     # 原 sandbox 一律拒绝，原因照原
		return {"ok": false, "why": WHY_DEMO, "reason": String(trial.reason)}
	if cfg_now != null and not cfg_now.on(Mod09Keys.TRIAL):
		return {"ok": false, "why": WHY_DISABLED, "reason": cfg_now.reasons.get(Mod09Keys.TRIAL, "")}
	if done:
		return {"ok": false, "why": WHY_STALE, "reason": "done"}
	var now := look()
	if String((now["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "look": now}
	if run.events != null and run.events.current_shop != null:
		return {"ok": false, "why": WHY_SHOP}
	if archive_of(run) != stamp0:
		return {"ok": false, "why": WHY_STALE, "reason": "archive"}
	var before := JSON.stringify([run.board.to_dict(), run.storage.to_dict()])
	var plan: Array = now["rows"]
	var ok: bool = trial.confirm()
	if not ok:
		var why := String(trial.reason)
		if JSON.stringify([run.board.to_dict(), run.storage.to_dict()]) != before:
			return {"ok": false, "why": WHY_PARTIAL, "reason": why}
		return {"ok": false, "why": WHY_STALE if why == "trial.stale" else why.trim_prefix("trial."), "reason": why}
	done = true
	var bad: Array = []
	if uids_of(run) != uids0:
		bad.append("uids")
	for r in plan:
		var inst := run.board.get_item(int(r[0]))
		if inst == null or inst.origin != Vector2i(int(r[2]), int(r[3])) or inst.rotation != int(r[4]):
			bad.append("place %d" % int(r[0]))
	for uid in now["leaving"]:
		if not run.storage.has_item(int(uid)):
			bad.append("ground %d" % int(uid))
	var after: Dictionary = Trial.new(run, true).original
	if JSON.stringify(after) != JSON.stringify(last):
		bad.append("measure")
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "rows": plan.duplicate(true),
		"leaving": (now["leaving"] as Array).duplicate(), "totals": after.get("totals", {})}
	if not bad.is_empty():
		res["check"] = bad
	return res
