## MAP04-C：沉根矿井的首领 —— 敌池里三名首领（菌床母体、秤砣巨像、提灯的监工）机会一样，由正式投放选一名，写进核心点内容，
## 所以整局固定、读档不变。这里只补入图迹象（和废墟、沙漏同一套核心迹象）。
class_name MineCore
extends RefCounted

const CHAPTER := &"sunken_mine"
const BOSSES: Array[StringName] = [&"mycelium_mother", &"counterweight_colossus", &"lamp_foreman"]     # MINE-BOSS-03


## 仅正式准备页调用。续玩不会经过这里
static func apply(run: RunState, gear: DifficultyDef) -> void:
	stamp_sign(run, gear, CHAPTER, BOSSES)


## 几选一首领的入图迹象：核心点是 [param bosses] 之一，就记下它在哪、是谁（矿井、雷鸣山径共用）
static func stamp_sign(run: RunState, gear: DifficultyDef, chapter: StringName, bosses: Array[StringName]) -> void:
	if run == null or run.chapter == null or run.chapter.id != chapter or run.chapter.profile != &"" or run.map == null:
		return
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"core" or not EnemyKit.has_enemy(n.content):
			continue
		if StringName(String(n.content.get("enemy", ""))) not in bosses:
			continue
		if gear != null and gear.intel_range <= 0:
			run.sign_node = n.id
			run.sign_enemy = String(n.content.enemy)
		return


## 这一局的首领是谁（没有返回空）
static func boss_of(run: RunState) -> StringName:
	return find_boss(run, BOSSES)


static func find_boss(run: RunState, bosses: Array[StringName]) -> StringName:
	if run == null or run.map == null:
		return &""
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"core" and StringName(String(n.content.get("enemy", ""))) in bosses:
			return StringName(String(n.content.enemy))
	return &""
