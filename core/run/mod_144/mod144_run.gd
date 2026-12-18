## MOD-144 候选接线：一局的负重效果开关与出发 / 锁定回执。预览只读；出发带请求号走一次（同号只回放）；
## 锁定的场次按场次号记下，不再重算。回执随本层存档。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod144Run
extends RefCounted

const KEY := "mod144"
const BOOK_MAX := 32

const HOST_POINTS := {
	"view": "load line on the map / departure screen: Mod144Load.view(run, cfg) (per-source weight and capacity, level, travel mult, free step, opening mods)",
	"depart": "departure confirm (GameFlow.begin after layout) and every load-changing commit: Mod144Run.depart(rid, ticket) instead of calling refresh_encumbrance directly",
	"lock": "battle start (before_battle): Mod144Run.lock(battle_id) once; later switch / layout changes do not recompile that battle",
	"save": "run save: to_dict under key mod144 (cfg + receipts + locked battle summaries); on load attach(run, cfg, saved) then resume() before the first move and the first battle compile (no second departure)",
	"switch": "formal wiring reuses MOD-06 map.encumbrance: load.effects maps to the same effective value (one write point); a switch change calls set_config (silent, UI refresh only)",
}

var run: RunState = null
var cfg: Mod144Config = null
var book: Dictionary = {}
var order: Array = []
## 场次号 → {battle, level, combat, max_stamina}（锁定后不重算）
var locked: Dictionary = {}


static func attach(p_run: RunState, p_cfg: Variant = null, saved: Variant = null) -> Mod144Run:
	var m := Mod144Run.new()
	m.run = p_run
	m.cfg = p_cfg if p_cfg is Mod144Config else Mod144Config.from(p_cfg)
	var d: Dictionary = saved if saved is Dictionary else {}
	if d.get("book", null) is Dictionary:
		m.book = Mod144Run._norm(d["book"])
	if d.get("order", null) is Array:
		m.order = (d["order"] as Array).duplicate()
	if d.get("locked", null) is Dictionary:
		m.locked = Mod144Run._norm(d["locked"])
	return m


func view() -> Dictionary:
	return Mod144Load.view(run, cfg)


## 换开关（宿主在设置里改了）：换快照并当场落地，级别变了只发原信号供界面刷新、不提示；已锁定的场次不动
func set_config(p_cfg: Variant) -> Dictionary:
	cfg = p_cfg if p_cfg is Mod144Config else Mod144Config.from(p_cfg)
	return Mod144Load.apply(run, cfg, Mod144Load.CAUSE_SWITCH)


## 读档续玩：按存下的开关快照落地（首次移动与开战编译之前调），不用再点出发，不提示
func resume() -> Dictionary:
	return Mod144Load.apply(run, cfg, Mod144Load.CAUSE_LOAD)


func depart(rid: String, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "why": Mod144Load.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var res := Mod144Load.depart(run, ticket, cfg)
	if bool(res.get("ok", false)) or String(res.get("why", "")) == Mod144Load.WHY_CHECK:
		book[rid] = res.duplicate(true)
		order.append(rid)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res


## 锁定这一场：同一场次号只编一次，之后原样返回
func lock(battle_id: String) -> Dictionary:
	if locked.has(battle_id):
		var old: Dictionary = (locked[battle_id] as Dictionary).duplicate(true)
		old["replay"] = true
		return old
	var got := Mod144Load.lock(run, cfg)
	var rec := {"battle": battle_id, "level": got["level"], "combat": got["combat"], "max_stamina": got["max_stamina"]}
	locked[battle_id] = rec.duplicate(true)
	return rec


func to_dict() -> Dictionary:
	return {"cfg": cfg.to_dict() if cfg != null else {}, "book": book.duplicate(true), "order": order.duplicate(), "locked": locked.duplicate(true)}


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
