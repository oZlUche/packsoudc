## MOD-123 候选接线：一局的开箱交接。开箱、关箱屏带请求号走原入口一次（同号只回放回执）；
## 存档 = 原 [method RunState.to_dict] + 开着的宝箱会话快照 + 回执；读档按快照把第一次生成的收获接回原会话。
## 宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
class_name Mod123Run
extends RefCounted

const KEY := "mod123"
const BOOK_MAX := 16
const WHY_BAD := "bad_request"
const WHY_NO_SESSION := "no_session"

const HOST_POINTS := {
	"look": "chest screen before the lock hold (NodeEvents.chest_hold_seconds / _arrive_chest / offer_chest)",
	"open": "NodeEvents.open_chest — request id from the lock screen; chest table from the chapter's node rules when the rules copy has none",
	"capture": "RunState.to_dict: events.search_haul -> chest session snapshot",
	"restore": "RunState.from_dict: before _offer_loot(search_haul); failed restore falls back to _offer_loot",
	"close": "NodeEvents.pause_search — request id from the chest haul screen",
}

var run: RunState = null
var cfg: Mod06Config = null
## 本章原宝箱表（规则副本上没有时垫用；MOD-06 关普通箱会把副本上的表拿掉）
var table: ChestRules = null
var book: Dictionary = {}
var order: Array = []
var restored: Dictionary = {}


static func attach(p_run: RunState, p_cfg: Mod06Config = null, p_table: ChestRules = null) -> Mod123Run:
	var m := Mod123Run.new()
	m.run = p_run
	m.cfg = p_cfg
	m.table = p_table
	return m


## 本章原宝箱表（按章节 id 读节点规则；读不到 = null）
static func table_of_chapter(chapter: ChapterDef) -> ChestRules:
	var nr := Mod06Run.load_node_rules(chapter)
	return nr.chest if nr != null else null


func look(node: MapNode) -> Dictionary:
	return Mod123Chest.look(run.events, node, cfg, table, run.items if run != null else null)


func open(rid: String, node: MapNode, ticket: Dictionary) -> Dictionary:
	if rid == "" or run == null or run.events == null:
		return {"ok": false, "why": WHY_BAD}
	if book.has(rid):
		return _replay(rid, "open")
	var res := Mod123Chest.open(run.events, node, ticket, cfg, table, run.items)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod123Chest.WHY_CHECK:
		res["op"] = "open"
		_write(rid, res)
	return res


## 关箱屏（原 [method NodeEvents.pause_search]：宝箱关屏就是拿完走人）
func close(rid: String) -> Dictionary:
	if rid == "" or run == null or run.events == null:
		return {"ok": false, "why": WHY_BAD}
	if book.has(rid):
		return _replay(rid, "close")
	var s := run.events.current_search
	if s == null or s.kind != SearchSession.KIND_CHEST or not s.active:
		return {"ok": false, "why": WHY_NO_SESSION}
	var node := s.node
	var haul := Mod123Chest.uids_of(s.haul())
	run.events.pause_search()
	var res := {"ok": run.events.current_search == null, "why": "", "op": "close", "node": node.id, "uids": haul,
		"visited": node.is_visited()}
	_write(rid, res)
	return res


func _write(rid: String, rec: Dictionary) -> void:
	book[rid] = rec.duplicate(true)
	order.append(rid)
	while order.size() > BOOK_MAX:
		book.erase(order.pop_front())


func _replay(rid: String, op: String) -> Dictionary:
	var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
	if String(rec.get("op", "")) != op:
		return {"ok": false, "why": WHY_BAD}
	rec["replay"] = true
	return rec


func save() -> Dictionary:
	return {"run": run.to_dict(), KEY: {"snap": Mod123Chest.capture(run.events), "book": book.duplicate(true), "order": order.duplicate()}}


## 读档：有宝箱快照时收获不交待拾取（接回原会话后还在收获箱）；接不回时照原流程（审查 B1）进待拾取，一件不丢。
## 读回来不重开、不补抽（原 open_chest 见箱已开也不开）
static func load_from(d: Dictionary, chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase,
		defs: Dictionary, p_cfg: Mod06Config, mod06: Dictionary = {}, p_table: ChestRules = null) -> Mod123Run:
	var raw: Dictionary = d.get("run", {}) if d.get("run", {}) is Dictionary else {}
	var mine: Dictionary = d.get(KEY, {}) if d.get(KEY, {}) is Dictionary else {}
	var snap: Dictionary = mine.get("snap", {}) if mine.get("snap", {}) is Dictionary else {}
	var take := not snap.is_empty() and raw.get("events", null) is Dictionary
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
	var m := attach(back, p_cfg, p_table)
	if mine.get("book", null) is Dictionary:
		m.book = Mod123Chest._norm(mine["book"])     # JSON 读回来整数是浮点
	if mine.get("order", null) is Array:
		m.order = (mine["order"] as Array).duplicate()
	if take:
		m.restored = Mod123Chest.restore(back.events, snap, items, back.rehome)
		if not bool(m.restored.get("ok", false)) and back.events.current_search == null and held is Dictionary:
			var lost: Array = []
			var grid := GridInventory.from_dict(held, items, Vector2i.ZERO, lost)
			for inst in lost:
				back.rehome(inst, grid, "search_haul")
			back._offer_loot(grid, false)
			m.restored["fallback"] = "pending_loot"
	else:
		m.restored = {"ok": false, "why": Mod123Chest.WHY_NONE}
	return m
