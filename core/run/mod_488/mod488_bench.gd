## MOD-488：真实入口台架。真开一局（自由模式，道具库加通用独一定义 m488_u1 / m488_u2 与普通 m488_n），挂局外状态；
## 一个事件第 0 项要 OwnedNowhere(ids)，第 1 项无条件。按来源放实物：仓库、带回棋盘、待领、集市（只写编号）、本局棋盘、本局地上。
## 宿主三问：option_state（条件实际只看局外）、UniqueItems.owned_ids(meta, run)（含当前局的发放预查）、owned_ids(meta, null)。
## 独立账只记自己往哪儿放了什么，分「局外来源」「本局来源」列预期。
class_name Mod488Bench
extends RefCounted

const EID := &"mod488_owned"
const META_SRC := ["warehouse", "meta_board", "pending", "market"]
const RUN_SRC := ["run_board", "run_ground"]

var cfg: Dictionary
var run: RunState = null
var meta: MetaState = null
var items: ItemDatabase = null
var cond: OwnedNowhere
## 独立账：id -> [来源]
var placed: Dictionary = {}
## 放不进去的（来源 -> 原因）
var refused: Array = []


static func _def(id: String, unique: bool) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(["1"])
	var t: Array[StringName] = [&"material"]
	if unique:
		t.append(ItemDef.UNIQUE)
	d.tags = t
	return d


static func make(ids: Array, raw: Variant = {}, with_meta: bool = true, with_items: bool = true) -> Mod488Bench:
	var b := Mod488Bench.new()
	b.cfg = Mod488Keys.resolve(raw)
	b.items = ItemDatabase.new()
	b.items.load_dir()
	for d in [_def("m488_u1", true), _def("m488_u2", true), _def("m488_n", false)]:
		b.items.register(d)
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	for s in range(1, 40):
		b.run = RunState.start(chapter, s, b.items, enemies, null, [&"bag_leather"] as Array[StringName])
		if b.run != null:
			break
	if with_meta:
		b.meta = MetaState.new()
		b.meta.board = GridInventory.new(Vector2i(4, 4), 1)
		b.run.meta = b.meta
	if not with_items:
		b.run.events.items = null
	b.cond = OwnedNowhere.new()
	var typed: Array[StringName] = []
	for id in ids:
		typed.append(StringName(id))
	b.cond.ids = typed
	var def := EventDef.new()
	def.id = EID
	def.title = String(EID)
	var o0 := EventOption.new()
	o0.label = "o"
	o0.requires.append(b.cond)
	var o1 := EventOption.new()
	o1.label = "leave"
	def.options.append(o0)
	def.options.append(o1)
	var entry: int = b.run.map.entry_ids[0]
	var node := b.run.map.get_node(int(b.run.map.neighbors(entry)[0]))
	b.run.events.event_defs[EID] = def
	b.run.events.set_pending(node, def, &"event")
	return b


## 放一件到某处；返回 uid（-1 = 没放进去；集市只写编号返回 0）
func put(id: String, where: String) -> int:
	var ok := false
	var uid := 0
	if where == "market":
		meta.market_stock.append({"id": id})
		ok = true
	else:
		var inst := ItemInstance.create(items.get_def(StringName(id)))
		uid = inst.uid
		match where:
			"warehouse":
				ok = meta.warehouse.try_add(inst)
			"meta_board":
				ok = meta.board.try_add(inst)
			"pending":
				meta.reward_pending.append(inst)
				ok = true
			"run_board":
				ok = run.board.try_add(inst)
			"run_ground":
				ok = run.storage.insert(inst)
	if not ok:
		refused.append([id, where])
		return -1
	if not placed.has(id):
		placed[id] = []
	(placed[id] as Array).append(where)
	return uid


## 全部移出（各处按编号清掉）
func clear_all() -> void:
	for c in [meta.warehouse, meta.board, run.board, run.storage]:
		for i in (c.items() as Array).duplicate():
			if not (i as ItemInstance).def.is_bag:     # 本局开局带的包留着
				c.remove((i as ItemInstance).uid)
	meta.reward_pending.clear()
	meta.market_stock.clear()
	placed.clear()


func host() -> Dictionary:
	var st := run.events.option_state(0)
	var with_run := UniqueItems.owned_ids(meta, run, items)
	var meta_only := UniqueItems.owned_ids(meta, null, items)
	return {"ok": st.ok, "why": st.why,
		"with_run": _keys(with_run), "meta_only": _keys(meta_only),
		"can_give": cond.ids.map(func(id: StringName) -> bool: return UniqueItems.can_give(items.get_def(id), meta, run, items))}


static func _keys(d: Dictionary) -> Array:
	var out: Array = d.keys().map(func(k: Variant) -> String: return String(k))
	out.sort()
	return out


## 独立账：按来源分列的独一编号；条件资格（只看局外）、含本局的资格；明细关为空
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	var m: Array = []
	var r: Array = []
	for id in placed:
		var d := items.get_def(StringName(id))
		if d == null or not d.is_unique():
			continue
		for w in placed[id]:
			if META_SRC.has(w) and not m.has(id):
				m.append(id)
			if RUN_SRC.has(w) and not r.has(id):
				r.append(id)
	m.sort()
	var all: Array = m.duplicate()
	for id in r:
		if not all.has(id):
			all.append(id)
	all.sort()
	var hit_meta := cond.ids.any(func(id: StringName) -> bool: return m.has(String(id)))
	var hit_all := cond.ids.any(func(id: StringName) -> bool: return all.has(String(id)))
	return {"meta": m, "run": r, "all": all, "ok_meta": not hit_meta, "ok_all": not hit_all}


func dispose() -> void:
	if run != null:
		run.dispose()
	run = null
