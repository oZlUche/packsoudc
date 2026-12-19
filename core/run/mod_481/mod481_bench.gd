## MOD-481：真实入口台架。真开一局（RunState.start，自由模式章节），局外 buff 从开局参数带入，地图 buff 经 RunHooks.grant_map_buff /
## remove_map_buff 给去；挂一个事件，第 0 项要 HasBuffTag、第 1 项要 HasMapBuff、第 2 项无条件，从 NodeEvents.option_state 读资格。
## 独立账只记自己给过 / 去过的编号与定义里的标签，按来源（meta / map）列预期命中，不调 has_buff_tag / has_map_buff。
class_name Mod481Bench
extends RefCounted

const EID := &"mod481_buffs"

var cfg: Dictionary
var run: RunState = null
var node: MapNode = null
var defs: Dictionary = {}
var meta_ids: Array = []
## 独立账：现挂的地图 buff 编号（按给的次序）
var map_ids: Array = []
var tag_cond: HasBuffTag
var map_cond: HasMapBuff


## p_defs：id -> RunBuffDef；p_meta：开局带的局外 buff
static func make(p_defs: Dictionary, p_meta: Array, tag: StringName, buff: StringName, raw: Variant = {}) -> Mod481Bench:
	var b := Mod481Bench.new()
	b.cfg = Mod481Keys.resolve(raw)
	b.defs = p_defs
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var metas: Array[StringName] = []
	for id in p_meta:
		metas.append(StringName(id))
	for s in range(1, 40):
		b.run = RunState.start(chapter, s, items, enemies, null, [] as Array[StringName], p_defs, metas)
		if b.run != null:
			break
	for id in metas:
		var d: RunBuffDef = p_defs.get(id, null)
		if d != null and d.is_meta():
			b.meta_ids.append(String(id))
	var entry: int = b.run.map.entry_ids[0]
	b.node = b.run.map.get_node(int(b.run.map.neighbors(entry)[0]))
	b.tag_cond = HasBuffTag.new()
	b.tag_cond.tag = tag
	b.map_cond = HasMapBuff.new()
	b.map_cond.buff = buff
	var def := EventDef.new()
	def.id = EID
	def.title = String(EID)
	for c in [b.tag_cond, b.map_cond, null]:
		var o := EventOption.new()
		o.label = "o"
		if c != null:
			o.requires.append(c)
		def.options.append(o)
	b.run.events.event_defs[EID] = def
	b.run.events.set_pending(b.node, def, &"event")
	return b


func grant(id: String) -> bool:
	var ok := run.hooks.grant_map_buff(StringName(id))
	var d: RunBuffDef = defs.get(StringName(id), null)
	if d != null and d.is_map() and not map_ids.has(id):
		map_ids.append(id)
	return ok


func remove(id: String) -> bool:
	map_ids.erase(id)
	return run.hooks.remove_map_buff(StringName(id))


## 宿主：钩子直查、两项资格与原因
func host() -> Dictionary:
	var s0 := run.events.option_state(0)
	var s1 := run.events.option_state(1)
	return {"tag": run.hooks.has_buff_tag(tag_cond.tag), "map": run.hooks.has_map_buff(map_cond.buff),
		"ok_tag": s0.ok, "ok_map": s1.ok, "why_tag": s0.why, "why_map": s1.why, "ok_free": run.events.option_state(2).ok}


## 独立账：按来源列命中标签的编号、地图编号是否在挂；明细关时为空
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	var by_meta: Array = meta_ids.filter(func(id: String) -> bool: return _tagged(id))
	var by_map: Array = map_ids.filter(func(id: String) -> bool: return _tagged(id))
	return {"tag_meta": by_meta, "tag_map": by_map, "tag": not (by_meta.is_empty() and by_map.is_empty()),
		"map": map_ids.has(String(map_cond.buff)), "map_ids": map_ids.duplicate()}


func _tagged(id: String) -> bool:
	var d: RunBuffDef = defs.get(StringName(id), null)
	return d != null and d.tags.has(tag_cond.tag)


func dispose() -> void:
	if run != null:
		run.dispose()
	run = null
