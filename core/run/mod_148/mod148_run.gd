## MOD-148 候选接线：读档安置的预演与实收回执。同一份存档（按存档摘要）只记一次安置流水：重读同档不再记、
## 写回后再读的新档没东西要安置。开着时才写流水；关着照样恢复合法档。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod148Run
extends RefCounted

const KEY := "mod148"
const BOOK_MAX := 32

const HOST_POINTS := {
	"preview": "load screen / RunSave.read before RunState.from_dict: Mod148Rehome.preview(save_dict, items, report != null) (per-UID home/storage/refund, value, pending: missing_def/conflict/ground_overflow/no_report/no_wallet)",
	"load": "RunSave.read: Mod148Run.restore(save_dict, ticket, ...) instead of calling RunState.from_dict directly; pending -> keep the save file untouched and ask",
	"save": "profile-level ledger: to_dict under key mod148 (cfg + per-save-stamp receipts); never written into the run save itself",
}

var cfg: Mod148Config = null
## 存档摘要 → 回执 {rows, refund, pending, n}（开着才写；同一摘要只一份）
var flows: Dictionary = {}
var order: Array = []


static func attach(p_cfg: Variant = null, saved: Variant = null) -> Mod148Run:
	var m := Mod148Run.new()
	m.cfg = p_cfg if p_cfg is Mod148Config else Mod148Config.from(p_cfg)
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("flows", null) is Dictionary:
		m.flows = Mod148Run._norm(d["flows"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	return m


func set_config(p_cfg: Variant) -> void:
	cfg = p_cfg if p_cfg is Mod148Config else Mod148Config.from(p_cfg)


func restore(d: Dictionary, ticket: Dictionary, chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase = null,
		report: SaveReport = null, accept_pending := false) -> Dictionary:
	var res := Mod148Rehome.restore(d, ticket, chapter, items, enemies, sets, report, accept_pending)
	if not res.has("run"):
		return res
	var key := String(res["stamp"])
	res["first_time"] = not flows.has(key)
	if (cfg == null or cfg.enabled) and not flows.has(key) and not (res["rows"] as Array).is_empty():
		flows[key] = {"rows": (res["rows"] as Array).duplicate(true), "refund": res["refund"], "pending": (res["pending"] as Array).duplicate(true),
			"check": res.get("check", []), "n": order.size() + 1}
		order.append(key)
		while order.size() > BOOK_MAX:
			flows.erase(order.pop_front())
	return res


## 记过的折钱合计（同一存档只算一次）
func refund_total() -> int:
	var n := 0
	for k in flows:
		n += int((flows[k] as Dictionary).get("refund", 0))
	return n


func to_dict() -> Dictionary:
	return {"cfg": cfg.to_dict() if cfg != null else {}, "flows": flows.duplicate(true), "order": order.duplicate()}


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
