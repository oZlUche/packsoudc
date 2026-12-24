## MAP06-D：缠根林海的首领 —— 敌池里三名首领（合抱老树、驮蜂巢的熊、数年轮的樵夫）机会一样，由正式投放选一名，写进核心点内容，
## 所以整局固定、读档不变。这里只补入图迹象（和矿井、渡口同一套核心迹象）
class_name WoodCore
extends RefCounted

const CHAPTER := &"tangled_wood"
const BOSSES: Array[StringName] = [BranchSnare.BOSS, HiveSwarm.BOSS, RingCount.BOSS]


## 仅正式准备页调用。续玩不会经过这里
static func apply(run: RunState, gear: DifficultyDef) -> void:
	if run == null or run.chapter == null or run.chapter.id != CHAPTER or run.chapter.profile != &"" or run.map == null:
		return
	var n := core_node(run)
	if n != null and gear != null and gear.intel_range <= 0:
		run.sign_node = n.id
		run.sign_enemy = String(n.content.enemy)


static func core_node(run: RunState) -> MapNode:
	if run == null or run.map == null:
		return null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"core" and EnemyKit.has_enemy(n.content) and StringName(String(n.content.get("enemy", ""))) in BOSSES:
			return n
	return null


## 这一局的首领是谁（没有返回空）
static func boss_of(run: RunState) -> StringName:
	var n := core_node(run)
	return StringName(String(n.content.enemy)) if n != null else &""
