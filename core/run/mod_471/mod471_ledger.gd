## MOD-471：独立重建每件物品的跨局进出记录（不调宿主的 tracks_runs / runs / close_run）。
## 只按定义标签与状态键自己推：带入标记、下一局次数、是否全黑。旧档三种情况分开记：缺键、负数、显式假值。
class_name Mod471Ledger
extends RefCounted

const RUNS := "runs"
const RUN_IN := "run_in"
const BLACK := 50

## uid -> {def, tracks, in, runs, raw}
var rows: Dictionary = {}


## 只看定义标签：带 staff 且不带 unique 才记
static func tracks(d: ItemDef) -> bool:
	if d == null:
		return false
	var staff := false
	var uniq := false
	for t in d.tags:
		if String(t) == "staff":
			staff = true
		elif String(t) == "unique":
			uniq = true
	return staff and not uniq


## 旧档状态分类：missing / negative / float / int / bad
static func runs_kind(state: Dictionary) -> String:
	if not state.has(RUNS):
		return "missing"
	var v: Variant = state[RUNS]
	if v is int:
		return "negative" if int(v) < 0 else "int"
	if v is float:
		return "negative" if float(v) < 0.0 else "float"
	return "bad"


## 旧档带入标记分类：missing / true / false / other
static func in_kind(state: Dictionary) -> String:
	if not state.has(RUN_IN):
		return "missing"
	var v: Variant = state[RUN_IN]
	if v is bool:
		return "true" if v else "false"
	return "other"


static func _count(state: Dictionary) -> int:
	var k := runs_kind(state)
	if k == "int" or k == "float":
		return int(state[RUNS])
	return 0


## 记一件（开局前或读档后）：从状态读出起点
func enter(inst: ItemInstance) -> void:
	var st := inst.state
	rows[inst.uid] = {
		"def": String(inst.def.id), "tracks": tracks(inst.def),
		"in": tracks(inst.def) and in_kind(st) == "true", "runs": _count(st),
		"raw_runs": runs_kind(st), "raw_in": in_kind(st),
	}


## 开局带入：只有记次数的件打标记；重复打不累计
func depart(uid: int) -> void:
	var r: Dictionary = rows[uid]
	if bool(r.tracks):
		r["in"] = true


## 途中获得：记一行，不打标记
func gain(inst: ItemInstance) -> void:
	enter(inst)
	(rows[inst.uid] as Dictionary)["in"] = false


## 回营：打过标记的 +1 并摘标记；没打过的不变
func close(uid: int) -> void:
	var r: Dictionary = rows[uid]
	if bool(r["in"]):
		r["in"] = false
		r["runs"] = int(r.runs) + 1


func next_runs(uid: int) -> int:
	return int((rows[uid] as Dictionary).runs)


func black(uid: int) -> bool:
	var r: Dictionary = rows[uid]
	return bool(r.tracks) and int(r.runs) >= BLACK


func marked(uid: int) -> bool:
	return bool((rows[uid] as Dictionary)["in"])
