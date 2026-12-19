## MOD-489：真实入口台架。真开一局（自由模式，开局带一只皮包），事件三项：0 = RecipeReady(recipe)，1 = 同配方 missing（退路），2 = 无条件。
## 往棋盘 / 地上放实例、锁定、移走，对照 RecipeReady.ready / check、NodeEvents.option_state 与独立账。
## 独立账按配方 inputs 的重数与原件（blessed_of 回原件，自己读定义字段）列可用实例，另记堆数，不调 FusionResolve 与 RecipeReady。
class_name Mod489Bench
extends RefCounted

const EID := &"mod489_recipe"

var cfg: Dictionary
var run: RunState = null
var recipe_id: StringName
var inputs: Array = []     # 独立读的配方输入（缺配方为空）
var conds: Array = []


static func make(p_recipe: StringName, raw: Variant = {}) -> Mod489Bench:
	var b := Mod489Bench.new()
	b.cfg = Mod489Keys.resolve(raw)
	b.recipe_id = p_recipe
	for r in RecipeDef.load_all():
		if (r as RecipeDef).id == p_recipe:
			b.inputs = Array((r as RecipeDef).inputs).map(func(s: StringName) -> String: return String(s))
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	for s in range(1, 40):
		b.run = RunState.start(chapter, s, items, enemies, null, [&"bag_leather"] as Array[StringName])
		if b.run != null:
			break
	var def := EventDef.new()
	def.id = EID
	def.title = String(EID)
	for miss in [false, true, null]:
		var o := EventOption.new()
		o.label = "o"
		if miss != null:
			var c := RecipeReady.new()
			c.recipe = p_recipe
			c.missing = bool(miss)
			b.conds.append(c)
			o.requires.append(c)
		def.options.append(o)
	var entry: int = b.run.map.entry_ids[0]
	var node := b.run.map.get_node(int(b.run.map.neighbors(entry)[0]))
	b.run.events.event_defs[EID] = def
	b.run.events.set_pending(node, def, &"event")
	return b


## 放一件：where = board / ground；返回实例（放不进 null）
func put(id: String, where: String) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(StringName(id)))
	var ok := run.board.try_add(inst) if where == "board" else run.storage.insert(inst)
	return inst if ok else null


func take(inst: ItemInstance) -> void:
	if run.board.get_item(inst.uid) != null:
		run.board.remove(inst.uid)
	else:
		run.storage.remove(inst.uid)


static func _root(d: ItemDef) -> String:
	if d == null:
		return ""
	return String(d.blessed_of) if d.blessed_of != &"" else String(d.id)


func _pool() -> Array:
	var out: Array = []
	for c in [run.board, run.storage]:
		for i in c.items():
			out.append(i)
	return out


func host() -> Dictionary:
	var ctx: EventContext = run.events.call("_event_ctx", run.events.pending_node())
	var c0 := conds[0] as RecipeReady
	return {"ready": c0.ready(ctx), "ok": run.events.option_state(0).ok, "ok_missing": run.events.option_state(1).ok,
		"why": run.events.option_state(0).why, "why_missing": run.events.option_state(1).why, "count": _pool().size()}


## 独立账：每种原料需要几件、可用实例几件（未锁、原件对得上）、其中堆数合计；明细关为空
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	if inputs.is_empty():
		return {"found": false, "ready": false, "rows": []}
	var need := {}
	for id in inputs:
		need[id] = int(need.get(id, 0)) + 1
	var rows: Array = []
	var ready := true
	var keys := need.keys()
	keys.sort()
	for id in keys:
		var inst_n := 0
		var stack_n := 0
		var locked := 0
		for i in _pool():
			var ii := i as ItemInstance
			if _root(ii.def) != id:
				continue
			if ii.is_locked_by_player():
				locked += 1
				continue
			inst_n += 1
			stack_n += ii.stack_count()
		rows.append({"id": id, "need": need[id], "instances": inst_n, "stacks": stack_n, "locked": locked})
		if inst_n < int(need[id]):
			ready = false
	return {"found": true, "ready": ready, "rows": rows}


func dispose() -> void:
	if run != null:
		run.dispose()
	run = null
