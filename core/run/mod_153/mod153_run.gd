## MOD-153 候选接线：每场开战前记凭据，战后放行与对账一次（同场次号回放）。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。
## 无新增玩家操作；磨损、军功仍由原模块按原规则各写一次，这里只决定放行哪些 uid、报告归属。
class_name Mod153Run
extends RefCounted

const KEY := "mod153"
const BOOK_MAX := 32

const HOST_POINTS := {
	"look": "battle prep screen / bag tooltip: Mod153Origin.look(run) (read-only compile, origin pairs)",
	"begin": "NodeEvents._fight right after hooks.player_spec(): Mod153Run.begin(battle_id, spec) before BattleSim.run",
	"gate": "wear write point (WearModule on battle_finished): iterate Mod153Run.allowed(battle_id) instead of spec.fed_uids",
	"settle": "after battle_finished handlers: Mod153Run.finish(battle_id, events.last_battle); smite and replay write nothing",
	"save": "run save: to_dict under key mod153 (settled receipts only; open tickets are not saved)",
}

var run: RunState = null
var open: Dictionary = {}
var book: Dictionary = {}
var order: Array = []


static func attach(p_run: RunState, saved: Variant = null) -> Mod153Run:
	var m := Mod153Run.new()
	m.run = p_run
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod153Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func look() -> Dictionary:
	return Mod153Origin.look(run)


## 开战：记这一场的凭据（spec = 真打用的那份编译）
func begin(battle_id: String, spec: CombatantSpec) -> Dictionary:
	if battle_id == "" or spec == null:
		return {"ok": false, "why": Mod153Origin.WHY_BAD}
	if book.has(battle_id):
		return {"ok": false, "why": "settled"}
	var tk := Mod153Origin.ticket(run, spec)
	open[battle_id] = {"ticket": tk, "spec": spec}
	return {"ok": true, "stamp": tk["stamp"], "fed": tk["fed"]}


## 放行给磨损写点的 uid（换件 / 未知来源拒写）
func allowed(battle_id: String, spec: CombatantSpec = null) -> Dictionary:
	if not open.has(battle_id):
		return {"allow": [], "refused": [{"uid": 0, "why": Mod153Origin.WHY_STALE}]}
	var o: Dictionary = open[battle_id]
	return Mod153Origin.gate(run, o["ticket"], spec if spec != null else o["spec"])


## 战后对账一次；同场次号回放
func finish(battle_id: String, last: Dictionary) -> Dictionary:
	if book.has(battle_id):
		var rec: Dictionary = (book[battle_id] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	if not open.has(battle_id):
		return {"ok": false, "why": Mod153Origin.WHY_STALE}
	var o: Dictionary = open[battle_id]
	var g := Mod153Origin.gate(run, o["ticket"], o["spec"])
	var res := Mod153Origin.settle(run, o["ticket"], last, g["allow"])
	res["refused"] = g["refused"]
	res["battle"] = battle_id
	open.erase(battle_id)
	book[battle_id] = res.duplicate(true)
	order.append(battle_id)
	while order.size() > BOOK_MAX:
		book.erase(order.pop_front())
	return res


func to_dict() -> Dictionary:
	return {"book": book.duplicate(true), "order": order.duplicate()}


static func _norm(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return int(v)
	if v is Dictionary:
		var o := {}
		for k in v:
			o[k] = _norm(v[k])
		return o
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_norm(x))
		return a
	return v
