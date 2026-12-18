## MOD-147：地图侦察范围与已见节点。原 RunState（intel_visible / _reveal_intel / intel_seen）、MapNavigator 一律只读；
## 距离图、难度 intel_range、有档案的章不吃、侦察加成向下取整都照原样。
##
## - 只读：visible(id) 只看已见集合（规则没开 = 全见）；preview(at) 预演站到 [param at] 会新看清哪些点（不写、不揭随机点）；
##   enemy_of(id) 看得见才给敌人内容，看不见只给类型。都不调原 intel_visible（原方法查询时会顺手写已见）。
## - 写：只在真正抵达后——挑定出生点（phase_changed 进 ON_MAP）、旅程 moved（含猎手挂起后续进）——按站的点并进已见，
##   只增不减；同一点不重算（照原 _intel_at），每次记一行：点、用的视野、新看清的、移动序次。
## - intel.scout 关：视野只算难度那一份；intel.display 关：preview 返回空，走图、事件、已见更新照旧。
class_name Mod147Intel
extends RefCounted

var run: RunState = null
var cfg: Mod147Config = null
var save_id: String = ""
var book: Dictionary = {}


static func fresh_book() -> Dictionary:
	return {"rows": [], "at": -2}


func _init(p_run: RunState, p_cfg: Mod147Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg if p_cfg != null else Mod147Config.from({})
	save_id = p_save
	book = p_book if not p_book.is_empty() else fresh_book()


## 这一局有没有视野规则（没有 = 敌情全见）
func active() -> bool:
	var d := run.difficulty
	return d != null and d.intel_range > 0 and not (run.chapter != null and run.chapter.profile != &"")


## 视野步数：难度那一份 + 侦察加成取整（intel.scout 关 = 只算难度）
func reach() -> int:
	if not active():
		return 0
	var bonus := int(floor(run.hooks.run_context().scout_range)) if cfg.on(Mod147Config.SCOUT) else 0
	return run.difficulty.intel_range + bonus


## 站在 [param at] 视野内的点（不写）
func _within(at: int) -> Array:
	var out: Array = []
	if run.map == null or at < 0 or not run.map.has_node(at):
		return out
	var dist := MapNavigator.distance_map(run.map, at)
	var r := reach()
	for id in dist:
		if int(dist[id]) <= r:
			out.append(int(id))
	out.sort()
	return out


func visible(id: int) -> bool:
	return not active() or run.intel_seen.has(id)


## 预演：站到 [param at] 会新看清哪些点（intel.display 关 = 空）
func preview(at: int) -> Array:
	if not cfg.on(Mod147Config.DISPLAY) or not active():
		return []
	return _within(at).filter(func(id: int) -> bool: return not run.intel_seen.has(id))


## 看得见才给敌人内容；看不见只给类型（不泄露）
func enemy_of(id: int) -> Dictionary:
	var n := run.map.get_node(id) if run.map != null and run.map.has_node(id) else null
	if n == null:
		return {}
	var out := {"id": id, "type": String(NodeEvents.effective_type(n)) if n.type != &"random" or n.content.has("resolved_type") else "random"}
	if visible(id) and EnemyKit.has_enemy(n.content):
		for k in ["enemy", "strength"]:
			if n.content.has(k):
				out[k] = n.content[k]
	return out


func watch() -> void:
	if not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)
	if not run.phase_changed.is_connected(_on_phase):
		run.phase_changed.connect(_on_phase)
	sync(&"watch")


func unwatch() -> void:
	if run.travel.moved.is_connected(_on_moved):
		run.travel.moved.disconnect(_on_moved)
	if run.phase_changed.is_connected(_on_phase):
		run.phase_changed.disconnect(_on_phase)


func _on_moved(_i: MoveIntent, _first: bool) -> void:
	sync(&"moved")


func _on_phase(_p: int, _why: StringName) -> void:
	sync(&"phase")


## 真正抵达后：按站的点并进已见（同一点不重算；挂起的进点不算抵达）
func sync(why: StringName) -> Dictionary:
	if not active() or run.travel == null or run.travel.is_holding():
		return {}
	var at := run.travel.current_id
	if at < 0 or run.phase != RunState.Phase.ON_MAP or at == int(book["at"]):
		return {}
	book["at"] = at
	var added: Array = []
	for id in _within(at):
		if not run.intel_seen.has(id):
			run.intel_seen[id] = true
			added.append(id)
	var row := {"at": at, "reach": reach(), "added": added, "seq": run.travel.history.size(), "why": String(why)}
	(book["rows"] as Array).append(row)
	return row
