## 按点暂存（087，作者定）：地上是**这个点里的临时区** —— 走出一个点，地上的东西**留在那个点上**，
## 回到那个点它们又回到地上。不是丢掉，所以地图上标得出哪些点存着东西；撤离仍然不带走地上的东西。
##
## 101 第 1 刀：状态（哪个点存着什么）、存档、两处接线全在这里，[RunState] 只管发「走开了 / 到了」。
## 取它用 [method of]。
class_name NodeStorageModule
extends RunModule

const ID := &"node_storage"

## 走出一个点，地上的 [param items] 留在了 [param node_id] 上
signal dropped(node_id: int, items: Array)
## 回到一个点，那里留着的 [param items] 回到了地上
signal restored(node_id: int, items: Array)

## `node_id → [ItemInstance]`
var nodes: Dictionary = {}
## 128：`node_id → {uid: Vector2}` —— 地上每件的落点跟着留在那个点上，回来还在原处
var spots: Dictionary = {}
## 198 补充一：`node_id → {uid: 斜度（弧度）}` —— 斜着躺的回来还斜着（没斜的不记）
var tilts: Dictionary = {}
## 读档拿到的那份，等 install 里有道具库了再装回来
var _saved: Dictionary = {}


## 这一局的按点暂存模块（没装返回 null）
static func of(run: RunState) -> NodeStorageModule:
	return run.module(ID) as NodeStorageModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if nodes.is_empty() and not _saved.is_empty():
		_load(_saved, run.items)
		_saved = {}
	if not run.leaving.is_connected(_on_leaving):
		run.leaving.connect(_on_leaving)
	if not run.arrived.is_connected(_on_arrived):
		run.arrived.connect(_on_arrived)


## 087：某个点上留着的东西（没有就空）
func stored_at(node_id: int) -> Array:
	return (nodes.get(node_id, []) as Array).duplicate()


func to_dict() -> Dictionary:
	var out := {}
	var where := {}
	for key in nodes:
		var list: Array = []
		var at: Array = []
		var node_spots: Dictionary = spots.get(key, {})
		var node_tilts: Dictionary = tilts.get(key, {})
		for inst in nodes[key]:
			list.append((inst as ItemInstance).to_dict())
			var uid := (inst as ItemInstance).uid
			at.append(ItemStash.spot_entry(node_spots.get(uid, ItemStash.NO_SPOT), float(node_tilts.get(uid, 0.0))))
		out[str(key)] = list
		where[str(key)] = at
	return {"nodes": out, "spots": where}     # 128：落点与 nodes 里的道具一一对应；旧档没有就回来时重新铺


func restore(d: Dictionary) -> void:
	_saved = d.duplicate(true)


func _load(d: Dictionary, items: ItemDatabase) -> void:
	var raw: Variant = d.get("nodes", {})
	if not (raw is Dictionary):
		return
	var where: Dictionary = d.get("spots", {}) if d.get("spots", {}) is Dictionary else {}
	for key in (raw as Dictionary):
		var list: Array = []
		var node_spots := {}
		var node_tilts := {}
		var raws: Array = (raw as Dictionary)[key] as Array
		var at: Array = where.get(key, []) as Array
		for i in raws.size():
			var inst := ItemInstance.from_dict(raws[i] as Dictionary, items)
			if inst != null:
				list.append(inst)
				var p := ItemStash.read_spot(at[i] if i < at.size() else null)
				if ItemStash.has_spot_value(p):
					node_spots[inst.uid] = p
				var tilt := ItemStash.read_tilt(at[i] if i < at.size() else null)
				if not is_zero_approx(tilt):
					node_tilts[inst.uid] = tilt
		if not list.is_empty():
			nodes[int(String(key))] = list
			spots[int(String(key))] = node_spots
			tilts[int(String(key))] = node_tilts


## 暂停期间可能已经走回原节点，恢复时无需再走出去绕一圈。
func pause_changed() -> void:
	if not paused and _run != null and _run.travel != null:
		_on_arrived(_run.travel.current_id, false)


## 离开一个点：地上的东西留在那个点上（087：不是丢掉，回来能拿）
func _on_leaving(node_id: int) -> void:
	if paused:
		return
	if _run == null or _run.storage == null or _run.storage.item_count() == 0:
		return
	var leaving_items: Array = _run.storage.items().duplicate()
	var node_spots: Dictionary = spots.get(node_id, {})
	var node_tilts: Dictionary = tilts.get(node_id, {})
	for inst in leaving_items:
		var uid := (inst as ItemInstance).uid
		node_spots[uid] = _run.storage.spot_of(uid)     # 128：落点一起留下
		if not is_zero_approx(_run.storage.tilt_of(uid)):
			node_tilts[uid] = _run.storage.tilt_of(uid)     # 198 补充一：斜度也留下
	_run.storage.clear()
	var kept: Array = nodes.get(node_id, [])
	kept.append_array(leaving_items)
	nodes[node_id] = kept
	spots[node_id] = node_spots
	tilts[node_id] = node_tilts
	dropped.emit(node_id, leaving_items)


## 把几件东西直接送到某个点的地上（HIDDEN-04 矿车）：不带落点，到了那儿自然散开
func stow(node_id: int, items: Array) -> void:
	var kept: Array = nodes.get(node_id, [])
	kept.append_array(items)
	nodes[node_id] = kept


## 从某个点的地上拿走一件（HUNTER-04 收拾的人）。没有返回 null
func pull(node_id: int, uid: int) -> ItemInstance:
	var here: Array = nodes.get(node_id, [])
	for inst: ItemInstance in here:
		if inst.uid == uid:
			here.erase(inst)
			(spots.get(node_id, {}) as Dictionary).erase(uid)
			(tilts.get(node_id, {}) as Dictionary).erase(uid)
			if here.is_empty():
				for book: Dictionary in [nodes, spots, tilts]:
					book.erase(node_id)
			return inst
	return null


## 到了一个点：那里留着的东西回到地上。MOD-07：停用（暂停）时原有暂存仍可取回，只是不再存新的
func _on_arrived(node_id: int, _first_time: bool) -> void:
	if _run == null or _run.storage == null or not nodes.has(node_id):
		return
	var back: Array = nodes[node_id]
	var node_spots: Dictionary = spots.get(node_id, {})
	var node_tilts: Dictionary = tilts.get(node_id, {})
	nodes.erase(node_id)
	spots.erase(node_id)
	tilts.erase(node_id)
	if back.is_empty():
		return
	for inst in back:
		var uid := (inst as ItemInstance).uid
		_run.storage.insert(inst, -1, node_spots.get(uid, ItemStash.NO_SPOT))     # 128：回到原处
		_run.storage.landing_from[uid] = false     # 134：本来就在，不播落地
		if node_tilts.has(uid):
			_run.storage.tilts[uid] = float(node_tilts[uid])     # 198 补充一：还斜着
	restored.emit(node_id, back)
