## MOD-176 候选接线：开局屏「出发」改走本层 open（要弹才弹，续行至多一次），事件屏「知道了」改走 close（同一次出发重复关闭 = 回放）。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。不加战前确认，无新增玩家操作。
class_name Mod176Run
extends RefCounted

const HOST_POINTS := {
	"depart": "SetupScreen.depart: Mod176Run.open(chapter, then) instead of departure_briefing + show_briefing (switch depart.briefing; off / none / seen go straight to then)",
	"close": "EventScreen briefing key: Mod176Run.close() instead of GameFlow.close_briefing (stale after slot switch: no seen, no depart, back to source screen)",
	"config": "module settings: depart.briefing (default on; non-bool stops only this item)",
}

var flow: GameFlow = null
var raw_cfg: Variant = null
var session: Dictionary = {}     # 当前这次出发
var calls: int = 0               # 续行实际调用次数（这次出发）
var _then: Callable = Callable()
var _went: Variant = null


static func attach(p_flow: GameFlow, p_cfg: Variant = null) -> Mod176Run:
	var m := Mod176Run.new()
	m.flow = p_flow
	m.raw_cfg = p_cfg
	return m


func _once() -> Variant:
	if calls > 0:
		return _went
	calls += 1
	_went = _then.call() if _then.is_valid() else null
	return _went


## 出发：要弹就弹（原 show_briefing 一次），否则直接续行
func open(chapter: ChapterDef, then: Callable) -> Dictionary:
	var lk := Mod176Briefing.look(flow, chapter, raw_cfg)
	calls = 0
	_went = null
	_then = then
	session = {"look": lk, "from": flow.screen, "closed": false, "result": {}, "chapter": chapter}
	if not bool(lk["show"]):
		var went: Variant = _once()
		session["closed"] = true
		session["result"] = {"ok": true, "shown": false, "why": lk["why"], "went": went, "calls": calls, "seen_written": false}
		return session["result"]
	flow.show_briefing(flow.event_defs[StringName(String(lk["def"]))], _once)
	return {"ok": true, "shown": true, "def": lk["def"], "alt": lk["alt"], "screen": flow.screen}


## 「知道了」：凭据复核 → 原 close_briefing 一次 → 核对；同一次再关 = 回放
func close() -> Dictionary:
	if session.is_empty():
		return {"ok": false, "why": Mod176Briefing.WHY_BAD}
	if bool(session["closed"]):
		var rec: Dictionary = (session["result"] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var lk: Dictionary = session["look"]
	var chapter_id := String(lk.get("seen_key", ""))
	var now := Mod176Briefing._stamp(flow, session["chapter"], lk["switch"])
	session["closed"] = true
	if String(now["stamp"]) != String((lk["ticket"] as Dictionary)["stamp"]):
		# 切档 / 已读变了：不记已读、不出发，回来源屏
		flow._briefing_then = Callable()
		var back := int(session["from"])
		if flow.screen == GameFlow.Screen.EVENT and back >= 0:
			flow._go(back, {})
		session["result"] = {"ok": false, "why": Mod176Briefing.WHY_STALE, "went": null, "calls": calls, "seen_written": false, "screen": flow.screen}
		return session["result"]
	var seen_before := flow.meta.briefing_seen.size()
	var file_before := Mod176Briefing.meta_file(flow)
	flow.close_briefing()
	var file_after := Mod176Briefing.meta_file(flow)
	var key := StringName(chapter_id)
	var bad: Array = []
	var added := flow.meta.briefing_seen.size() - seen_before
	if added != 1 or not flow.meta.briefing_seen.has(key):
		bad.append({"field": "seen", "added": added})
	if flow.meta.briefing_seen.has(StringName(chapter_id + GameFlow.SKIPPED_SUFFIX)):
		bad.append({"field": "alt_seen_key"})
	if calls != 1:
		bad.append({"field": "calls", "got": calls})
	var went_ok := _went is bool and bool(_went)
	var src := int(session["from"])
	if not went_ok and flow.screen != src:
		bad.append({"field": "screen", "want": src, "got": flow.screen})
	# 已读按盘上实际有没有这一项判断；写失败只撤本次已读（内存里去掉这一项），不重复出发、不再调续行
	var saved := file_after != file_before and Mod176Briefing.disk_has_seen(flow, chapter_id)
	var reverted := false
	if added == 1 and not saved:
		flow.meta.briefing_seen.erase(key)
		reverted = true
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else Mod176Briefing.WHY_CHECK, "shown": true, "def": lk["def"], "alt": lk["alt"],
		"seen_key": chapter_id, "seen_written": added == 1 and saved, "seen_reverted": reverted, "saved": saved, "went": _went, "calls": calls,
		"screen": flow.screen}
	if not bad.is_empty():
		res["check"] = bad
	session["result"] = res
	return res


