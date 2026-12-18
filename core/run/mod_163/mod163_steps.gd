## MOD-163：委托相关各步归哪个键（候选）与原宿主的对照。
##
## 汇入只管本局进度并进局外；告示栏只管首次补位与每趟扣时限 / 补位；
## 自动接剧情单仍归总键；正式撤离数、到来、设施同步是必需，不受这三个键影响。
class_name Mod163Steps
extends RefCounted

const MERGE := "merge"                   # Commissions.merge_run（结算）
const BOARD_REFRESH := "board.refresh"   # NoticeBoard.refresh（结算）
const BOARD_FIRST := "board.first_fill"  # NoticeBoard.first_fill（进营地同步）
const AUTO_TAKE := "auto_take"           # Commissions.auto_take（进营地同步）
const FORMAL := "formal_count"           # 正式撤离数 +1（结算，必需）
const ARRIVE := "arrive"                 # Commissions.arrive（结算，必需）
const FACILITIES := "facilities"         # sync_canteen / sync_nursery（进营地同步，必需）

const WHY_REQUIRED := "required"

## 候选键；空 = 必需。host = 原宿主问的键（都只问总键）
const STEPS: Array[Dictionary] = [
	{"id": MERGE, "phase": "settle", "key": Mod163Keys.MERGE, "host": Mod163Keys.MASTER},
	{"id": FORMAL, "phase": "settle", "key": "", "host": ""},
	{"id": ARRIVE, "phase": "settle", "key": "", "host": ""},
	{"id": BOARD_REFRESH, "phase": "settle", "key": Mod163Keys.BOARD, "host": Mod163Keys.MASTER},
	{"id": AUTO_TAKE, "phase": "camp", "key": Mod163Keys.MASTER, "host": Mod163Keys.MASTER},
	{"id": BOARD_FIRST, "phase": "camp", "key": Mod163Keys.BOARD, "host": Mod163Keys.MASTER},
	{"id": FACILITIES, "phase": "camp", "key": "", "host": ""},
]


static func step(id: String) -> Dictionary:
	for s in STEPS:
		if s["id"] == id:
			return s
	return {}


static func ids(phase: String) -> Array[String]:
	var out: Array[String] = []
	for s in STEPS:
		if s["phase"] == phase:
			out.append(String(s["id"]))
	return out


## 候选决定：{run, why, key}
static func decide(resolved: Dictionary, id: String) -> Dictionary:
	var s := step(id)
	if s.is_empty():
		return {"run": false, "why": "unknown", "key": ""}
	var key := String(s["key"])
	if key == "":
		return {"run": true, "why": WHY_REQUIRED, "key": ""}
	var r: Dictionary = resolved.get(key, {})
	return {"run": bool(r.get("value", true)), "why": String(r.get("why", "")), "key": key}


## 原宿主的决定（只看总键）：{run, key}
static func host(resolved: Dictionary, id: String) -> Dictionary:
	var s := step(id)
	var key := String(s.get("host", ""))
	return {"run": key == "" or Mod163Keys.on(resolved, key), "key": key}


## 候选与原宿主不同的步骤：[{id, candidate, host}]
static func differences(resolved: Dictionary) -> Array:
	var out: Array = []
	for s in STEPS:
		var a := decide(resolved, s["id"])
		var b := host(resolved, s["id"])
		if bool(a["run"]) != bool(b["run"]):
			out.append({"id": s["id"], "candidate": a["run"], "host": b["run"]})
	return out
