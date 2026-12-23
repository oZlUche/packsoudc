## 按 id 索引所有 [EnemyDef] 与 [EnemyPool]。和 [ItemDatabase] 同一种做法：
## 不做 autoload，由持有方显式创建并传递。
class_name EnemyDatabase
extends RefCounted

const ENEMY_DIR := "res://data/enemies"
const POOL_DIR := "res://data/enemy_pools"

var _enemies: Dictionary = {}  # StringName -> EnemyDef
var _pools: Dictionary = {}    # StringName -> EnemyPool


## 两个目录都扫，返回登记的条数
func load_all() -> int:
	return load_dir(ENEMY_DIR) + load_dir(POOL_DIR)


func load_dir(dir_path: String) -> int:
	if not DirAccess.dir_exists_absolute(dir_path):
		push_warning("EnemyDatabase: 无法打开目录 %s" % dir_path)
		return 0
	var count := 0
	for res in ContentPaths.load_resources(dir_path):
		if res is EnemyDef:
			if register_enemy(res):
				count += 1
		elif res is EnemyPool:
			if register_pool(res):
				count += 1
		else:
			push_warning("EnemyDatabase: %s 不是 EnemyDef / EnemyPool，已跳过" % res.resource_path.get_file())
	return count


func register_enemy(def: EnemyDef) -> bool:
	if def == null or not def.is_valid():
		push_warning("EnemyDatabase: 拒绝无效敌人 '%s'" % (def.id if def != null else &"<null>"))
		return false
	if _enemies.has(def.id):
		push_warning("EnemyDatabase: 敌人 id 重复 '%s'，保留先登记的那条" % def.id)
		return false
	_enemies[def.id] = def
	return true


func register_pool(p_pool: EnemyPool) -> bool:
	if p_pool == null or p_pool.id == &"":
		push_warning("EnemyDatabase: 拒绝没有 id 的敌人池")
		return false
	if _pools.has(p_pool.id):
		push_warning("EnemyDatabase: 敌人池 id 重复 '%s'，保留先登记的那条" % p_pool.id)
		return false
	_pools[p_pool.id] = p_pool
	return true


## ROLE-TAMER-01：登记过的全部敌人 id（升序）
func enemy_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _enemies.keys():
		out.append(StringName(k))
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out


func enemy(id: StringName) -> EnemyDef:
	return _enemies.get(id, null)


func pool(id: StringName) -> EnemyPool:
	return _pools.get(id, null)


func clear() -> void:
	_enemies.clear()
	_pools.clear()
