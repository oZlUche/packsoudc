## MOD-121 候选接线：一局的搜索续接。玩家在搜索事件里的选择（「搜索」「再搜一次」「迎战」「离开」）和关搜索屏
## 都过这里带请求号走一次原入口（[method NodeEvents.choose] / [method NodeEvents.pause_search]）；
## 同一请求号第二次只回放回执，不再搜、不再开打。存档 = 原 [method RunState.to_dict] + 会话快照 + 回执；
## 读档按原待处理事件把会话接回去（[Mod121Resume]）。不替玩家迎战，战中没有新操作。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
class_name Mod121Run
extends RefCounted

const KEY := "mod121"
const BOOK_MAX := 16

const WHY_BAD := "bad_request"
const WHY_STALE := "stale"
const WHY_NO_EVENT := "no_event"
const WHY_REFUSED := "refused"
const WHY_NO_SESSION := "no_session"

const HOST_POINTS := {
	"capture": "RunState.to_dict: events.search_haul -> session snapshot (core/run/run_state.gd)",
	"restore": "RunState.from_dict: after pending / pending_battle, before _offer_loot(search_haul); failed restore falls back to _offer_loot",
	"rng": "NodeEvents.resume_search_rng (P04-5 A3) on for every run, so both search streams are kept in node content",
	"open": "NodeEvents._open_search(node, false) — formal wiring needs a quiet open (no search_shown)",
	"choose": "NodeEvents.choose / pause_search — request id from the event screen and search screen",
}

var run: RunState = null
var cfg: Mod06Config = null
## 请求号 → 回执（最近 [constant BOOK_MAX] 个，跟着存档走）
var book: Dictionary = {}
var order: Array = []
## 最近一次读档接回的结果
var restored: Dictionary = {}


## 接上一局：打开原「搜索随机数接着抽」（只记状态，不多抽）
static func attach(p_run: RunState, p_cfg: Mod06Config = null) -> Mod121Run:
	var m := Mod121Run.new()
	m.run = p_run
	m.cfg = p_cfg
	if p_run != null and p_run.events != null:
		p_run.events.resume_search_rng = true
	return m


## 现在这一屏：哪个事件、能选什么、会话搜了几次还剩几次、收获 UID、随机位置；ticket 交给 [method choose] / [method pause]
func look() -> Dictionary:
	var ev := run.events if run != null else null
	var out := {"event": "", "options": [], "searches": -1, "left": -1, "active": false, "met": false,
		"uids": [], "rng": "", "battle": false}
	if ev == null:
		return out
	var def := ev.pending_event()
	if def != null:
		out["event"] = String(def.id)
		var labels: Array = []
		for o in def.options:
			labels.append((o as EventOption).label)
		out["options"] = labels
	var s := ev.current_search
	if s != null:
		out["searches"] = s.searches_done
		out["left"] = maxi(0, s.max_total() - s.searches_done)
		out["active"] = s.active
		out["met"] = not s.encounter.is_empty()
		out["uids"] = Mod121Resume.uids_of(s.haul())
		out["rng"] = str(s.rng.state)
	out["battle"] = not ev.pending_battle.is_empty()
	out["ticket"] = {"event": out["event"], "node": int(ev.pending.get("node", -1)), "searches": out["searches"],
		"battle": out["battle"], "active": out["active"]}
	return out


## 选当前事件的第 [param i] 项（原 [method NodeEvents.choose] 一次）。同一 [param rid] 再来只回放回执
func choose(rid: String, i: int, ticket: Dictionary) -> Dictionary:
	if rid == "" or run == null or run.events == null:
		return {"ok": false, "why": WHY_BAD}
	if book.has(rid):
		return _replay(rid, "choose")
	var now: Dictionary = look()["ticket"]
	if _key(ticket) != _key(now):
		return {"ok": false, "why": WHY_STALE, "now": now}
	if run.events.pending_event() == null:
		return {"ok": false, "why": WHY_NO_EVENT}
	var before := _state()
	if not run.events.choose(i):
		return {"ok": false, "why": WHY_REFUSED}
	return _write(rid, "choose", before, i)


## 关搜索屏（原 [method NodeEvents.pause_search] 一次）。同一 [param rid] 再来只回放回执
func pause(rid: String) -> Dictionary:
	if rid == "" or run == null or run.events == null:
		return {"ok": false, "why": WHY_BAD}
	if book.has(rid):
		return _replay(rid, "pause")
	var s := run.events.current_search
	if s == null or not s.active:
		return {"ok": false, "why": WHY_NO_SESSION}
	var before := _state()
	if not run.events.pause_search():
		return {"ok": false, "why": WHY_REFUSED}
	return _write(rid, "pause", before, -1)


func _key(t: Dictionary) -> String:
	return JSON.stringify(Mod121Resume._norm(t), "", true)


func _state() -> Dictionary:
	var s := run.events.current_search
	return {"searches": s.searches_done if s != null else -1, "uids": Mod121Resume.uids_of(s.haul()) if s != null else [],
		"rng": str(s.rng.state) if s != null else ""}


func _write(rid: String, op: String, before: Dictionary, i: int) -> Dictionary:
	var after := _state()
	var fresh: Array = []
	for u in after["uids"]:
		if not (before["uids"] as Array).has(u):
			fresh.append(u)
	var s := run.events.current_search
	var rec := {"ok": true, "why": "", "op": op, "option": i, "searches_before": before["searches"],
		"searches_after": after["searches"], "new_uids": fresh, "rng": after["rng"],
		"met": s != null and not s.encounter.is_empty(), "open": s != null,
		"event": String(run.events.pending.get("event", "")), "battle": not run.events.pending_battle.is_empty()}
	book[rid] = rec.duplicate(true)
	order.append(rid)
	while order.size() > BOOK_MAX:
		book.erase(order.pop_front())
	return rec


func _replay(rid: String, op: String) -> Dictionary:
	var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
	if String(rec.get("op", "")) != op:
		return {"ok": false, "why": WHY_BAD}
	rec["replay"] = true
	return rec


## 存档：原存档 + 会话快照 + 回执
func save() -> Dictionary:
	return {"run": run.to_dict(), KEY: {"snap": Mod121Resume.capture(run.events), "book": book.duplicate(true), "order": order.duplicate()}}


## 读档：开关开着且有快照时，收获不交待拾取（会话接回去后还在收获箱里）；关着 / 没快照走原流程（收获进待拾取）。
## [param defs] = 事件表（宿主 GameFlow 照样会设）。[param mod06] = MOD-06 开关快照（读回来再套规则副本）
static func load_from(d: Dictionary, chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase,
		defs: Dictionary, p_cfg: Mod06Config, mod06: Dictionary = {}) -> Mod121Run:
	var raw: Dictionary = d.get("run", {}) if d.get("run", {}) is Dictionary else {}
	var mine: Dictionary = d.get(KEY, {}) if d.get(KEY, {}) is Dictionary else {}
	var snap: Dictionary = mine.get("snap", {}) if mine.get("snap", {}) is Dictionary else {}
	var g := Mod121Resume.gate(p_cfg)
	var take := bool(g["on"]) and not snap.is_empty() and raw.get("events", null) is Dictionary
	var held: Variant = null
	if take:
		raw = raw.duplicate(true)
		var ev: Dictionary = raw["events"]
		held = ev.get("search_haul", null)
		ev["search_haul"] = null
	var back := RunState.from_dict(raw, chapter, items, enemies, sets)
	if back == null:
		return null
	back.event_defs = defs
	if not mod06.is_empty():
		Mod06Run.restore(back, mod06)
	var m := attach(back, p_cfg)
	if mine.get("book", null) is Dictionary:
		m.book = (mine["book"] as Dictionary).duplicate(true)
	if mine.get("order", null) is Array:
		m.order = (mine["order"] as Array).duplicate()
	if take:
		m.restored = Mod121Resume.restore(back.events, snap, p_cfg, items, back.rehome)
		if not bool(m.restored.get("ok", false)) and back.events.current_search == null and held is Dictionary:
			# 接不回去：收获照原流程（审查 B1）进待拾取，不丢
			var lost: Array = []
			var grid := GridInventory.from_dict(held, items, Vector2i.ZERO, lost)
			for inst in lost:
				back.rehome(inst, grid, "search_haul")
			back._offer_loot(grid, false)
			m.restored["fallback"] = "pending_loot"
	else:
		m.restored = {"ok": false, "why": String(g["why"]) if not bool(g["on"]) else Mod121Resume.WHY_NONE}
	return m
