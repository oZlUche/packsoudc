## FACTION-04 公灶：这一局带着的几份饭（[HearthShelf]）。站在休息点上当场吃一份，一局一次，吃了就换成那份饭的加成（[MealModule.serve]）。
## 局外只在结算时划掉吃过的那份；没吃到、没有休息点都原样留着。进度跟这一局的存档走（`modules.shelf`）
class_name ShelfModule
extends RunModule

const ID := &"shelf"

## [{"n", "meal"}]
var meals: Array = []
## 吃了哪一份（编号，-1 = 还没吃）
var eaten := -1


static func of(run: RunState) -> ShelfModule:
	return run.module(ID) as ShelfModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if meals.is_empty():
		meals = (run.module_input(ID).get("meals", []) as Array).duplicate(true)
	run.hooks.register(&"shelf_ready", ready)
	run.hooks.register(&"shelf_eat", eat)


## 第 [param slot] 份现在能不能吃
func ready(node: MapNode, slot: int) -> bool:
	return not paused and eaten < 0 and slot >= 0 and slot < meals.size() and node != null \
		and NodeEvents.effective_type(node) == &"rest" and MealModule.of(_run) != null


func eat(node: MapNode, slot: int) -> bool:
	if not ready(node, slot):
		return false
	MealModule.of(_run).serve(meals[slot]["meal"])
	GardenerCards.on_eat(_run)     # GARDENER-03
	eaten = int(meals[slot]["n"])
	return true


func title(slot: int) -> String:
	return HearthShelf.title(meals[slot]["meal"], _run.items) if slot < meals.size() else ""


func to_dict() -> Dictionary:
	return {"meals": meals.duplicate(true), "eaten": eaten}


func restore(d: Dictionary) -> void:
	meals = MapGraph.normalize(d.get("meals", []))
	eaten = int(d.get("eaten", -1))
