## AREA-03：一口旧井。章节写了 [member ChapterDef.well_rule] 才装。
##
## - **下**：地图上一层一个点，只能往下。每层的东西开局就定了，离开那层就没了
## - **带**：自己的包留在井口，手里只有布袋和吊桶。越深布袋越湿，湿的格子放不进新东西
## - **上**：随时能上去，不要钟；钟走完就被绳子拽上去，手里只留得住几格
class_name WellModule
extends RunModule

const ID := &"well"
const LEVEL := "well_level"

enum Stage { DOWN, KEEP, DONE }

var rule: WellRule = null
var levels: Array = []
var sack: GridInventory = null
var pail: GridInventory = null
## 脚下这一层摆着的
var ground: GridInventory = null
## 已经送到井口的（道具编号）
var sent: Array[StringName] = []
var rung: int = 0
## 桶什么时候下来（累计行动点）；-1 = 桶就在手边
var pail_back: int = -1
var stage: Stage = Stage.DOWN
## 钟走完时挑着留下的：[method loose] 里的第几件
var kept: Array[int] = []
## 井屏开着
var showing: bool = true
var _order: Array[Vector2i] = []
var _stored: Dictionary = {}


static func make(p_rule: WellRule) -> WellModule:
	var m := WellModule.new()
	m.rule = p_rule
	return m


static func of(run: RunState) -> WellModule:
	var m := run.module(ID) as WellModule if run != null else null
	return m if m != null and not m.paused else null


## 这个点是井下第几层；0 = 不是
static func level_of(node: MapNode) -> int:
	return int(node.content.get(LEVEL, 0)) if node != null else 0


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if sack == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:well_wet" % run.run_seed)
		_order = WellThings.soak_order(rule.sack, rng)
		if _stored.is_empty():
			_lay_out()
		else:
			_unpack()
	run.hooks.register(&"well_arrive", arrive)
	if not run.stepped.is_connected(_on_stepped):
		run.stepped.connect(_on_stepped)


func _lay_out() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:well" % _run.run_seed)
	var exclude: Array[StringName] = _run.economy.shop_exclude_tags if _run.economy != null else [] as Array[StringName]
	levels = WellThings.draw(rule, _run.items, exclude, rng)
	sack = GridInventory.new(rule.sack, 0, false)
	pail = GridInventory.new(rule.pail, 0, false)
	ground = _floor([])


#region 下
func depth() -> int:
	return level_of(_run.current_node())


func bottom() -> int:
	return rule.level_rarity.size()


func is_dark() -> bool:
	return depth() >= rule.dark_from


## 再往下那一层的点；到底了是 -1
func next_id() -> int:
	for to: int in _run.map.neighbors(_run.travel.current_id):
		if level_of(_run.map.get_node(to)) == depth() + 1:
			return to
	return -1


## 走到一层：摆出这一层的东西，布袋再湿一格。别的点返回 false
func arrive(node: MapNode) -> bool:
	if paused or node == null or not (level_of(node) > 0 or _run.map.entry_ids.has(node.id)):
		return false
	showing = true
	if level_of(node) > 0:
		ground = _floor(levels[level_of(node) - 1])
		_soak(level_of(node))
		_run.events.finish_node(node)
	return true


func _floor(ids: Array) -> GridInventory:
	var out := GridInventory.new(Vector2i(rule.item_side * rule.per_level, rule.item_side), 0, false)
	for i in ids.size():
		out.place(WellThings.make((WellThings.SHADE if is_dark() else "") + String(ids[i]), _run.items), Vector2i(i * rule.item_side, 0), 0)
	return out


## 到第 [param level] 层时湿着的格子
func wet(level: int = depth()) -> Array[Vector2i]:
	return _order.slice(0, clampi(level - rule.wet_from + 1, 0, _order.size()))


func _soak(level: int) -> void:
	for c in wet(level):
		sack.soak(c)


func _on_stepped(_node_id: int, _reason: StringName) -> void:
	_check_clock()


## 原地等一点钟
func wait() -> bool:
	if stage != Stage.DOWN or depth() == 0:
		return false
	_run.wait_in_place(1)
	_check_clock()
	return true


## 收起井屏看地图
func close() -> void:
	showing = false


## 屏该不该开着
func open() -> bool:
	return _run.phase == RunState.Phase.ON_MAP and (showing or stage != Stage.DOWN)
#endregion


#region 桶
func pail_here() -> bool:
	return pail_back < 0 or _now() >= pail_back


## 桶还要几点钟才下来
func pail_wait() -> int:
	return 0 if pail_here() else pail_back - _now()


## 脚下这一层的都拿上：桶在手边先装桶，再装布袋。返回拿了几件
func take_all() -> int:
	var n := 0
	for inst: ItemInstance in ground.items().duplicate():
		if (pail_here() and InventoryService.transfer_auto(ground, inst.uid, pail)) or InventoryService.transfer_auto(ground, inst.uid, sack):
			n += 1
	return n


func rings_left() -> int:
	return rule.bell_pulls - rung


func can_ring() -> bool:
	return stage == Stage.DOWN and depth() > 0 and rings_left() > 0 and pail_here() and pail.item_count() > 0


## 拉铃：桶里的先上去，空桶过一会儿下来
func ring() -> bool:
	if not can_ring():
		return false
	for inst in pail.items():
		sent.append(WellThings.real_id(inst.def))
	pail = GridInventory.new(rule.pail, 0, false)
	rung += 1
	pail_back = _now() + rule.ring_time
	return true


func _now() -> int:
	return _run.travel.clock.total
#endregion


#region 上
## 自己上去：手里、桶里的都带走
func go_up() -> bool:
	if stage != Stage.DOWN or depth() == 0:
		return false
	_finish(range(loose().size()))
	return true


func _check_clock() -> void:
	if paused or stage != Stage.DOWN or SideAreaModule.of(_run) == null or not SideAreaModule.of(_run).out_of_time():
		return
	if loose_cells() <= rule.keep_cells:
		_finish(range(loose().size()))
	else:
		stage = Stage.KEEP


## 还没送上去的：布袋里的，加上桶里还没拉走的
func loose() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	out.append_array(sack.items())
	out.append_array(pail.items())
	return out


func loose_cells() -> int:
	return _cells(range(loose().size()))


func _cells(which: Array) -> int:
	var all := loose()
	return which.reduce(func(sum: int, i: int) -> int: return sum + all[i].def.cell_count(), 0)


func keep_left() -> int:
	return rule.keep_cells - _cells(kept)


## 钟走完以后挑第 [param i] 件留下，再挑一次就放手。装不下返回 false
func toggle(i: int) -> bool:
	if stage != Stage.KEEP or i < 0 or i >= loose().size():
		return false
	if kept.has(i):
		kept.erase(i)
		return true
	if loose()[i].def.cell_count() > keep_left():
		return false
	kept.append(i)
	return true


func confirm() -> bool:
	if stage != Stage.KEEP:
		return false
	_finish(kept)
	return true


## 到了井口：影子换回真的，全落在脚下
func _finish(which: Array) -> void:
	var all := loose()
	for i: int in which:
		sent.append(WellThings.real_id(all[i].def))
	stage = Stage.DONE
	for item in sent:
		var def := _run.items.get_def(item)
		if def != null:
			_run.storage.admit(ItemInstance.create(def))
	sack = GridInventory.new(rule.sack, 0, false)
	pail = GridInventory.new(rule.pail, 0, false)
#endregion


#region 存档
func to_dict() -> Dictionary:
	if sack == null:
		return _stored
	return {"levels": levels.map(func(row: Array) -> Array: return row.map(func(i: StringName) -> String: return String(i))),
		"sack": WellThings.pack(sack), "pail": WellThings.pack(pail), "ground": WellThings.pack(ground),
		"sent": sent.map(func(i: StringName) -> String: return String(i)), "rung": rung, "pail_back": pail_back,
		"stage": int(stage), "kept": kept.duplicate(), "showing": showing}


func restore(d: Dictionary) -> void:
	_stored = d.duplicate(true)


func _unpack() -> void:
	levels = _stored.get("levels", []).map(func(row: Array) -> Array: return row.map(func(i: String) -> StringName: return StringName(i)))
	sack = WellThings.unpack(rule.sack, _stored.get("sack", []), _run.items)
	pail = WellThings.unpack(rule.pail, _stored.get("pail", []), _run.items)
	ground = WellThings.unpack(Vector2i(rule.item_side * rule.per_level, rule.item_side), _stored.get("ground", []), _run.items)
	for i: String in _stored.get("sent", []):
		sent.append(StringName(i))
	rung = int(_stored.get("rung", 0))
	pail_back = int(_stored.get("pail_back", -1))
	stage = int(_stored.get("stage", 0)) as Stage
	for i: Variant in _stored.get("kept", []):
		kept.append(int(i))
	showing = bool(_stored.get("showing", false))
	_soak(depth())
#endregion
