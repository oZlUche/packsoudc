## 冰封渡口的首领（MAP05-D 白角鹿王、霜冠；FORD-BOSS-03 冰下的人），三位机会一样，整局固定、读档不变。
## 前两位照旧由敌池各半抽出；第三位另起一条随机数，三分之一的局把抽中的那位换下来 —— 没换的局和以前逐种子一样。
## 之后补入图迹象（和矿井同一套核心迹象）
class_name FordCore
extends RefCounted

const CHAPTER := &"frozen_ford"
const BOSSES: Array[StringName] = [&"white_elk", &"frost_crown", IceTwin.ENEMY]
const DROP := &"clear_ice"


## 仅正式准备页调用。续玩不会经过这里
static func apply(run: RunState, gear: DifficultyDef) -> void:
	if run == null or run.chapter == null or run.chapter.id != CHAPTER or run.chapter.profile != &"" or run.map == null:
		return
	var n := core_node(run)
	if n != null and third(run.run_seed) and run.enemies != null and run.enemies.enemy(IceTwin.ENEMY) != null:
		n.content = reflected(n.content)
	if n != null and gear != null and gear.intel_range <= 0:
		run.sign_node = n.id
		run.sign_enemy = String(n.content.enemy)


## 这个种子轮不轮得到第三位
static func third(run_seed: int) -> bool:
	return posmod(hash([run_seed, "ford_third"]), 3) == 0


## 换成冰下的人：档位、携带品、票照旧，天生武器和首领专属的掉落换掉。它自己的棋盘空着，开战时才照出来
static func reflected(content: Dictionary) -> Dictionary:
	var out := content.duplicate(true)
	out["enemy"] = String(IceTwin.ENEMY)
	out["items"] = (content.get("items", []) as Array).filter(func(e: Dictionary) -> bool: return bool(e.get("carried", false)))
	out["spoils"] = [String(DROP)]
	return out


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
