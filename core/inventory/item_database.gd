## 按 id 索引所有 [ItemDef]，供存档反序列化与掉落抽取使用。
##
## 刻意不做成 autoload：核心逻辑层保持无全局状态，由持有方（RunState、测试）
## 显式创建并传递。
class_name ItemDatabase
extends RefCounted

const DEFAULT_DIR := "res://data/items"

var _defs: Dictionary = {}  # StringName -> ItemDef
## 091：现在锁着的道具（`requires_unlock` 还没解锁）。[GameFlow] 开局前按局外算好设进来；没设 = 都没锁（测试、沙盒照旧）
var _locked: Dictionary = {}
## HOUR-ITEM-01：这一局章节的特产（[member ChapterDef.local_items]）—— 标了「不进随机来源」的，在这里的照样进 [method ids]。
## [RunState] 开局、读档时按章节设，回营地清空（[method GameFlow.finish_result]）。没设 = 没有特产
var _local: Dictionary = {}


## 091：设一批锁着的道具 id（[method ids] 不再给它们）
func set_locked(p_ids: Array) -> void:
	_locked.clear()
	_ids_kept.clear()
	for id in p_ids:
		_locked[StringName(String(id))] = true


## HOUR-ITEM-01：设这一局的章节特产（盖掉上一份；空 = 清掉）
func set_local(p_ids: Array) -> void:
	_local.clear()
	_ids_kept.clear()
	for id in p_ids:
		_local[StringName(String(id))] = true


func is_local(id: StringName) -> bool:
	return _local.has(id)


func is_locked(id: StringName) -> bool:
	return _locked.has(id)


## KIT-01：这一局的地图让某些道具没意义（本图只有一家店时的封蜡秤）—— 由局内模块设、局终清。和 [method set_locked] 分开记，开局重设锁不会冲掉它
var _run_hidden: Dictionary = {}


func set_run_hidden(p_ids: Array) -> void:
	_run_hidden.clear()
	_ids_kept.clear()
	for id in p_ids:
		_run_hidden[StringName(String(id))] = true


## SET-01：这一刻某几件更容易出现（id → 机会乘几）：身上带着一套旧行头里的一件时，同一套的另外几件。
## [RunState] 按背包设，回营地清空。只动同一档里怎么分，不动那一档的总机会
var _favored: Dictionary = {}


func set_favored(p_mults: Dictionary) -> void:
	_favored = p_mults


func favor_of(id: StringName) -> float:
	return float(_favored.get(id, 1.0))


## 091：带解锁要求的道具（不管解没解锁）
func gated_ids() -> Array:
	return ids_where(func(d: ItemDef) -> bool: return d.requires_unlock != &"")


## 095：装完按信仰的赐福模板派生赐福版（[method load_dir] 末尾）
const BlessingsScript := preload("res://core/run/faith/blessings.gd")
const FaithDefScript := preload("res://core/run/faith/faith_def.gd")


## 扫描目录加载全部定义，返回成功登记的条数（含派生出来的赐福版）。
##
## 导出后 .tres 可能被转成 .res 或带上 .remap 后缀，这里一并处理。
func load_dir(dir_path: String = DEFAULT_DIR) -> int:
	if not DirAccess.dir_exists_absolute(dir_path):
		push_warning("ItemDatabase: 无法打开目录 %s" % dir_path)
		return 0
	var count := 0
	for res in ContentPaths.load_resources(dir_path):
		if res is ItemDef:
			if register(res):
				count += 1
		else:
			push_warning("ItemDatabase: %s 不是 ItemDef，已跳过" % res.resource_path.get_file())
	count += BlessingsScript.derive_all(self, FaithDefScript.load_all())     # 095：按信仰的赐福模板派生赐福版
	return count


## 登记一条定义。id 为空、形状非法或 id 重复时拒绝并返回 false。
func register(def: ItemDef) -> bool:
	if def == null or not def.is_valid():
		push_warning("ItemDatabase: 拒绝无效定义 '%s'" % (def.id if def != null else &"<null>"))
		return false
	if _defs.has(def.id):
		push_warning("ItemDatabase: id 重复 '%s'，保留先登记的那条" % def.id)
		return false
	_defs[def.id] = def
	_ids_kept.clear()
	return true


## 098：找不到就问一次改名表（[IdAliases]）—— 老存档里写的是旧 id，内容改了名不该让仓库里的东西悄悄消失
func get_def(id: StringName) -> ItemDef:
	var d: ItemDef = _defs.get(id, null)
	if d != null:
		return d
	var alias := IdAliases.item(id)
	return _defs.get(alias, null) if alias != id else null


## 173：只按真名查（不问改名表）—— 对账层要分清「真名」与「改过名的旧名」
func has_exact(id: StringName) -> bool:
	return _defs.has(id)


func has_def(id: StringName) -> bool:
	return _defs.has(id) or _defs.has(IdAliases.item(id))


## 能用的道具：**封存的不在里面**（[constant ItemDef.SEALED]）。搜索、掉落、商店、敌人装备、图鉴、编辑器都从这里拿候选 ——
## 封存只在这一处拦，别处不必各查一遍。要全部（导出、存档校对）用 [method all_ids]。
## 091：锁着的（成就还没解锁）也不给；图鉴要连锁着的一起列，传 [param include_locked]（279：只能锻造的也一样）
##
## 结果记着，登记、清空、换锁时重算 —— 开一局要给每个敌人各问几遍，每遍都把全部道具过一次太慢。给出去的是副本，调用方可以随便改
func ids(include_locked: bool = false) -> Array:
	if _ids_of != _defs.size():
		_ids_kept.clear()
		_ids_of = _defs.size()
	if not _ids_kept.has(include_locked):
		_ids_kept[include_locked] = _ids_now(include_locked)
	return (_ids_kept[include_locked] as Array).duplicate()


var _ids_kept: Dictionary = {}     # include_locked → 上次算的
var _ids_of: int = 0     # 上次算的时候有几件


func _ids_now(include_locked: bool) -> Array:
	var out: Array = []
	for id in _defs:
		var d := _defs[id] as ItemDef
		if d.is_sealed() or d.is_keepsake() or d.is_blessed() or d.is_token() or d.is_signature() or d.is_commission() or Relics.is_piece(d):     # RELIC-01：旧物碎块有自己的一页；336：委托物只从委托发；088：特殊道具也不能生成；095：赐福版只从赐福来；175：铸牌只从铸炉来；256：随身之物只从角色来
			continue
		if not include_locked and (_locked.has(id) or _run_hidden.has(id) or (d.is_no_random_source() and not _local.has(id)) or d.is_unique() or d.is_lesser() or d.is_ticket()):     # 279 / 310：不进随机来源的只从合成或打造来；281：红武与劣化版只走专属来路；图鉴（include_locked）照列
			continue
		out.append(id)
	return out


## 095：这件的全部异体（原件 + 各神的赐福版），按 id 升序；传赐福版进来也认原件
func variants_of(base_id: StringName) -> Array:
	var root := base_id
	var d := get_def(base_id)
	if d != null and d.is_blessed():
		root = d.blessed_of
	var out: Array = []
	for id in _defs:
		var def := _defs[id] as ItemDef
		if id == root or (def.is_blessed() and def.blessed_of == root):
			out.append(id)
	Ids.sort(out)     # 按文本排，不是 StringName 的指针序（见 [Ids]）
	return out


## 088：特殊道具（不进背包、不能生成，只在图鉴里点亮）
func keepsake_ids() -> Array:
	return ids_where(func(d: ItemDef) -> bool: return d.is_keepsake())


## 全部，含封存的
func all_ids() -> Array:
	return _defs.keys()


## 满足 [param pred]（收一个 [ItemDef]）的全部 id，封存的、锁着的都在内 —— 「某一类的 id」都从这里筛
func ids_where(pred: Callable) -> Array:
	var out: Array = []
	for id in _defs:
		if pred.call(_defs[id]):
			out.append(id)
	return out


func size() -> int:
	return _defs.size()


func clear() -> void:
	_defs.clear()
	_ids_kept.clear()
