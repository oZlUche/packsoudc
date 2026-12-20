## MOD-638 隔离副本：饱腹按「本局首次实际到达」扣。宿主 MealModule.step 挂在 MapTravel.moved 的 first_visit 上，
## first_visit = 目的地还没标走过；未结事件（「先回地图」/「不算用掉」）不标走过，所以每次走回来都再扣一点。
## 副本自己记这一局到过的点（出生点算到过，驱逐取消的进点不算到过），只在头一回到达时扣，扣法照抄宿主（归零那一步留负重宽限）。
## 只读宿主的 moved / arrival_cancelled，不改饱腹、不碰行动与事件。换局（run_id 变）从头记。
class_name Mod638Copy
extends RefCounted

const WHY_FIRST := "first_actual"     # 本局头一回到
const WHY_SEEN := "seen"     # 本局到过（含未结事件的点）
const WHY_CANCEL := "cancelled"     # 驱逐取消：不算到过
const WHY_NO_MEAL := "no_meal"
const WHY_PAUSED := "paused"

var run_id := ""
var seen: Dictionary = {}
var has_meal := false
var satiety := 0
var carry_grace := false
var paused := false
## 每一次到达 / 取消：{node, why, counted, satiety, grace}
var rows: Array[Dictionary] = []


## 开局（或换局）：出生点算到过；饱腹照宿主出征那一刻
static func make(p_run_id: String, spawn_id: int, p_has_meal: bool, p_satiety: int) -> Mod638Copy:
	var c := Mod638Copy.new()
	c.run_id = p_run_id
	c.has_meal = p_has_meal
	c.satiety = maxi(0, p_satiety) if p_has_meal else 0
	if spawn_id >= 0:
		c.seen[spawn_id] = true
	return c


func is_fed() -> bool:
	return has_meal and satiety > 0 and not paused


## 一次到达（宿主 moved 之后调）。返回这一行
func arrive(node_id: int) -> Dictionary:
	var first := not seen.has(node_id)
	seen[node_id] = true
	var why := WHY_FIRST if first else WHY_SEEN
	var counted := false
	if first:
		if paused:
			why = WHY_PAUSED
		elif not has_meal:
			why = WHY_NO_MEAL
		else:
			counted = _step()
	var row := {"node": node_id, "why": why, "counted": counted, "satiety": satiety, "grace": carry_grace, "fed": is_fed()}
	rows.append(row)
	return row


## 驱逐取消的进点：不算到过，不扣
func cancel(node_id: int) -> Dictionary:
	var row := {"node": node_id, "why": WHY_CANCEL, "counted": false, "satiety": satiety, "grace": carry_grace, "fed": is_fed()}
	rows.append(row)
	return row


## 照 MealModule.step：减 1；到 0 那一步留负重宽限，下一回头一次到达时卸掉
func _step() -> bool:
	if satiety <= 0:
		if carry_grace:
			carry_grace = false
		return false
	satiety -= 1
	if satiety == 0:
		carry_grace = true
	return true


func to_dict() -> Dictionary:
	var ids: Array = seen.keys()
	ids.sort()
	return {"run_id": run_id, "seen": ids, "has_meal": has_meal, "satiety": satiety, "carry_grace": carry_grace}
