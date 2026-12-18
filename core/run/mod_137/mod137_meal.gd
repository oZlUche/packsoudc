## MOD-137：营地餐食的局内饱腹与负重宽限。从出征时带入的那锅汇总（module_inputs.meal）开始，原 MealModule 的公式一律不改：
## 只在真实首次到达（MapTravel.moved 的 first）扣 1；回头、原地耗时、出生点不扣。归零那一步体力上限、耐力回复与回血立即失效，
## 负重加成留到下一个新点才卸（carry_grace）。本卡按每次到达记一行（走过的点数 | 点）：前后饱腹、宽限、提醒、结束、
## 实际生效的负重加成（从 RunState.buff_context 读）与回血；同一到达被通知两次记为重复（原模块会多扣一次，本卡只记不改）。
## 暂停（原 set_module_enabled）时不扣、不生效；恢复不重吃、不补发。不回写食堂，也不再扣食材。
class_name Mod137Meal
extends RefCounted

const S_OFF := "off"            # 没装（开局关）
const S_NONE := "none"          # 装了但这局没吃饭
const S_PAUSED := "paused"
const S_FED := "fed"
const S_GRACE := "grace"        # 已归零，负重加成还留着
const S_HUNGRY := "hungry"

var run: RunState = null
var save := ""
var book: Dictionary = {}
var _last: Dictionary = {}
var _watching := false


static func fresh_book() -> Dictionary:
	return {"rows": [], "seen": {}, "warns": 0, "ends": 0, "dups": 0, "start": {}}


func _init(p_run: RunState, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	save = p_save
	book = p_book.duplicate(true) if p_book.has("rows") else fresh_book()


func _module() -> MealModule:
	return run.modules.get(MealModule.ID, null) as MealModule if run != null else null


func state() -> String:
	var m := _module()
	if m == null:
		return S_OFF
	if not m.has_meal():
		return S_NONE
	if run.module_paused(MealModule.ID):
		return S_PAUSED
	if m.satiety > 0:
		return S_FED
	return S_GRACE if m.carry_grace else S_HUNGRY


## 只读：饱腹、提醒门槛、状态，以及此刻真正生效的负重加成（读 buff_context，和原算式同一条路）与回血
func read() -> Dictionary:
	var m := _module()
	var out := {"state": state(), "satiety": 0, "warn_at": 0, "warned": false, "grace": false, "count": 0, "ids": {},
		"carry_bonus": 0, "carry_mult": 0, "regen": [0.0, 0.0], "fed": false}
	var ctx := run.buff_context()
	out["carry_bonus"] = ctx.carry_capacity_bonus
	out["carry_mult"] = ctx.carry_capacity_mult
	if m == null:
		return out
	out["satiety"] = m.satiety
	out["warn_at"] = m.warn_at
	out["warned"] = m.warned_once
	out["grace"] = m.carry_grace
	out["count"] = int(m.meal.get("count", 0))
	var ids: Dictionary = m.meal.get("ids", {}) if m.meal.get("ids") is Dictionary else {}
	for id in ids:
		out["ids"][String(id)] = int(ids[id])     # 存档读回来是浮点，按份数取整
	var r := m.regen_hp()
	out["regen"] = [r.x, r.y]
	out["fed"] = m.is_fed()
	return out


func _snap() -> Dictionary:
	var m := _module()
	var rd := read()
	return {"satiety": m.satiety if m != null else 0, "grace": m.carry_grace if m != null else false, "state": rd["state"],
		"carry_bonus": rd["carry_bonus"], "carry_mult": rd["carry_mult"], "regen": rd["regen"]}


## 开始记（装好模块之后；读档后也调）。第一次记下带入时的汇总
func watch() -> void:
	var m := _module()
	if _watching or run.travel == null:
		return
	_watching = true
	if (book["start"] as Dictionary).is_empty() and m != null:
		book["start"] = {"meal": m.meal.duplicate(true), "satiety": m.satiety, "warn_at": m.warn_at}
	if m != null:
		m.warned.connect(_on_warned)
		m.ended.connect(_on_ended)
	run.travel.moved.connect(_on_moved)
	run.travel.waited.connect(_on_waited)
	_last = _snap()


func unwatch() -> void:
	if not _watching:
		return
	var m := _module()
	if m != null:
		m.warned.disconnect(_on_warned)
		m.ended.disconnect(_on_ended)
	run.travel.moved.disconnect(_on_moved)
	run.travel.waited.disconnect(_on_waited)
	_watching = false


func _on_warned(_s: int) -> void:
	book["warns"] = int(book["warns"]) + 1


func _on_ended() -> void:
	book["ends"] = int(book["ends"]) + 1


func arrival_key() -> String:
	return "%d|%d" % [run.travel.history.size(), run.travel.current_id]


func _on_moved(_intent: MoveIntent, first: bool) -> void:
	var k := arrival_key()
	var dup := (book["seen"] as Dictionary).has(k)
	if dup:
		book["dups"] = int(book["dups"]) + 1
	book["seen"][k] = true
	_row("arrive", first, dup)


func _on_waited(actions: int) -> void:
	_row("wait %d" % actions, false, false)


func _row(kind: String, first: bool, dup: bool) -> void:
	var now := _snap()
	book["rows"].append({"key": arrival_key(), "kind": kind, "first": first, "dup": dup, "from": _last.get("satiety", 0), "to": now["satiety"],
		"grace": [_last.get("grace", false), now["grace"]], "state": now["state"], "carry_bonus": now["carry_bonus"], "regen": now["regen"]})
	_last = now


## 带入以来累计扣了几点（按收据，不重算）
func spent() -> int:
	var n := 0
	for r in book["rows"]:
		n += maxi(0, int(r["from"]) - int(r["to"]))
	return n
