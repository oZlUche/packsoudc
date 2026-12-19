## MOD-471：用宿主真实入口走一趟（ItemInstance.mark_run_in / close_run / to_dict / from_dict），
## 同时让 Mod471Ledger 独立记一份，逐件对照状态键、下一局次数与全黑。明细关时只走宿主，不建对照。
class_name Mod471Trip
extends RefCounted

const L := preload("res://core/run/mod_471/mod471_ledger.gd")

var cfg: Dictionary
var ledger: Mod471Ledger = null
var items: Array = []     # ItemInstance
var steps: Array = []


func _init(raw: Variant = {}) -> void:
	cfg = Mod471Keys.resolve(raw)
	if bool(cfg.on):
		ledger = L.new()


func add(inst: ItemInstance) -> void:
	items.append(inst)
	if ledger != null:
		ledger.enter(inst)


func _find(uid: int) -> ItemInstance:
	for i in items:
		if (i as ItemInstance).uid == uid:
			return i
	return null


## 开局：只给带入的 uid 打标记
func depart(uids: Array) -> void:
	for u in uids:
		_find(int(u)).mark_run_in()
		if ledger != null:
			ledger.depart(int(u))
	steps.append("depart %s" % str(uids))


## 途中获得
func gain(inst: ItemInstance) -> void:
	items.append(inst)
	if ledger != null:
		ledger.gain(inst)
	steps.append("gain %d" % inst.uid)


## 途中存读：JSON 文本往返，换成读回来的实例（对照账不动）
func save_load(db: ItemDatabase) -> String:
	var arr: Array = []
	for i in items:
		arr.append((i as ItemInstance).to_dict())
	var text := JSON.stringify(arr)
	var back: Variant = JSON.parse_string(text)
	var out: Array = []
	for d in back:
		out.append(ItemInstance.from_dict(d, db))
	items = out
	steps.append("save_load")
	return text


## 回营：宿主对每件调 close_run（宿主对仓库里的件都调，不看是否带入）
func close() -> void:
	for i in items:
		(i as ItemInstance).close_run()
		if ledger != null:
			ledger.close((i as ItemInstance).uid)
	steps.append("close")


## 逐件对照行；明细关时为空
func rows() -> Array:
	var out: Array = []
	if ledger == null:
		return out
	for i in items:
		var inst := i as ItemInstance
		var keys: Array = inst.state.keys()
		keys.sort()
		out.append({
			"uid": inst.uid, "def": String(inst.def.id),
			"keys": keys, "host_in": inst.state.has(ItemInstance.RUN_IN_KEY),
			"host_runs": inst.runs(), "host_raw": inst.state.get(ItemInstance.RUNS_KEY, null),
			"host_black": inst.is_black_staff(),
			"own_in": ledger.marked(inst.uid), "own_runs": ledger.next_runs(inst.uid),
			"own_black": ledger.black(inst.uid),
			"raw_runs": (ledger.rows[inst.uid] as Dictionary).raw_runs,
			"raw_in": (ledger.rows[inst.uid] as Dictionary).raw_in,
		})
	return out


## 第一处宿主与对照不一致的行；一致返回空
func first_diff() -> Dictionary:
	for r in rows():
		var d: Dictionary = r
		if d.host_in != d.own_in or d.host_runs != d.own_runs or d.host_black != d.own_black:
			return d
	return {}


## 宿主结果（与明细开关无关）：uid -> 状态副本
func host_states() -> Dictionary:
	var out := {}
	for i in items:
		out[(i as ItemInstance).uid] = (i as ItemInstance).state.duplicate(true)
	return out
