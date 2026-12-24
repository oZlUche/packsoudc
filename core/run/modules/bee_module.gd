## AREA-04：蜂坡。章节写了 [member ChapterDef.bee_rule] 才装。没有行动钟，只有火气。
##
## - **拿**：蜂脾从箱里拿起来加火气，放回去退。界面随便搬，搬完一次叫 [method settle] 对一遍账
## - **走**：离开动过的一箱就算开完了，箱里还压着几块蜂脾就再退几点
## - **跑**：火气到顶，蜂全飞出来，这一趟就到这儿。已经装包的都留着
class_name BeeModule
extends RunModule

const ID := &"bees"
const HIVE := "bee_hive"
## 上一趟道过谢（[member MetaState.flags]）：下一趟烟多一次
const THANKED := &"bee_thanked"

enum Stage { SLOPE, FLED, DONE }

var rule: BeeRule = null
var hives: Array[BeeHive] = []
var fire: int = 0
var smoke: int = 0
var stage: Stage = Stage.SLOPE
## 装了包的（道具编号）
var taken: Array[StringName] = []
## 第七箱那张纸上的名字
var signed: String = ""
## 门口那罐放下了
var thanked := false
var showing := false
var _at: int = 0
var _lifts: int = 0
var _seen: Dictionary = {}
var _loot: Dictionary = {}
var _stored: Dictionary = {}


static func make(p_rule: BeeRule) -> BeeModule:
	var m := BeeModule.new()
	m.rule = p_rule
	return m


static func of(run: RunState) -> BeeModule:
	var m := run.module(ID) as BeeModule if run != null else null
	return m if m != null and not m.paused else null


## 这个点是第几箱；0 = 不是
static func hive_of(node: MapNode) -> int:
	return int(node.content.get(HIVE, 0)) if node != null else 0


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if hives.is_empty():
		if _stored.is_empty():
			_lay_out()
		else:
			_unpack()
	run.hooks.register(&"bee_arrive", arrive)
	if not run.stepped.is_connected(_on_stepped):
		run.stepped.connect(_on_stepped)


func _lay_out() -> void:
	var given: Dictionary = _run.module_input(ID)
	smoke = rule.smoke_thanked if bool(given.get("thanked", false)) else rule.smoke
	signed = String(given.get("signed", ""))
	var exclude: Array[StringName] = _run.economy.shop_exclude_tags if _run.economy != null else [] as Array[StringName]
	var used := {}
	for i in rule.hives.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:bee:%d" % [_run.run_seed, i])
		hives.append(BeeHive.lay(rule, _loot_of(rule.hives[i], exclude, used, rng), rule.over_best[i], rng))


## 最值钱的先摆
func _loot_of(row: String, exclude: Array[StringName], used: Dictionary, rng: RandomNumberGenerator) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for key in row.split(",", false):
		if not key.begins_with("*"):
			out.append(_run.items.get_def(StringName(key)))
			continue
		var rarity := int(key.trim_prefix("*"))
		var pool := LanternRow.stockable(_run.items, exclude, LanternRow.ANY, rarity, rarity).filter(func(d: ItemDef) -> bool:
			return not used.has(d.id) and d.cell_count() <= 6 and d.cells_rotated(0).all(func(c: Vector2i) -> bool: return c.x < 4 and c.y < 4))
		var got := pool[rng.randi_range(0, pool.size() - 1)] as ItemDef
		used[got.id] = true
		out.append(got)
	out.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return a.cell_count() > b.cell_count())
	return out


#region 读
func here() -> int:
	return hive_of(_run.current_node())


## 脚下还能动的那一箱
func hive() -> BeeHive:
	return hives[here() - 1] if here() > 0 and stage == Stage.SLOPE and not hives[here() - 1].closed else null


func at_gate() -> bool:
	return _run.map.entry_ids.has(_run.travel.current_id)


func is_last(n: int = here()) -> bool:
	return n == hives.size()


## 现在再拿一块，火气加几
func lift_cost() -> int:
	if hive() == null or (hive().lifts == 0 and gentle()):
		return 0
	return rule.last_lift if is_last() else rule.lift


func gentle() -> bool:
	return _run.board.items().any(func(i: ItemInstance) -> bool: return rule.gentle.has(i.def.id))


## 现在走开退几点
func calm_on_leave() -> int:
	return mini(fire, hive().combs.item_count()) if hive() != null else 0


## 七箱都动过、火气是 0
func perfect() -> bool:
	return fire == 0 and hives.all(func(h: BeeHive) -> bool: return h.lifts > 0 and (h.closed or h != hive()))


## 屏该不该开着
func open() -> bool:
	return _run.phase == RunState.Phase.ON_MAP and (showing or stage != Stage.SLOPE)


## 脚下有没有能再打开的一屏
func can_show() -> bool:
	return stage != Stage.SLOPE or hive() != null or at_gate()
#endregion


#region 走
func arrive(node: MapNode) -> bool:
	if paused or node == null or not (hive_of(node) > 0 or _run.map.entry_ids.has(node.id)):
		return false
	if hive_of(node) > 0:
		_run.events.finish_node(node)
	return true


func _on_stepped(_node_id: int, _reason: StringName) -> void:
	if paused or stage != Stage.SLOPE or here() == _at:
		return
	if _at > 0 and hives[_at - 1].lifts > 0:
		_close(hives[_at - 1])
	_at = here()
	_mark()
	showing = can_show()
	if at_gate() and perfect() and not thanked:
		thanked = true
		var jar := _run.items.get_def(rule.thanks)
		if jar != null:
			_run.storage.admit(ItemInstance.create(jar))


func close() -> void:
	showing = false


## 盖上箱子：这一箱开完了
func shut() -> bool:
	if hive() == null:
		return false
	_close(hive())
	showing = false
	return true


func _close(h: BeeHive) -> void:
	if h.closed:
		return
	fire = maxi(0, fire - h.combs.item_count())
	h.closed = true
#endregion


#region 拿
func _mark() -> void:
	_seen = {}
	_loot = {}
	if hive() == null:
		return
	for i: ItemInstance in hive().combs.items():
		_seen[i.uid] = [i.origin, i.rotation]
	for i: ItemInstance in hive().items.items():
		_loot[i.uid] = i.def.id


## 搬完一次对账：箱里少了的是拿起来，多了的是放回去，换了位置算拿起来又放回去。返回这一下挨蜇掉了几点体力
func settle() -> int:
	var h := hive()
	if h == null:
		return 0
	var hurt := 0
	var before := _seen
	for uid: int in before:
		var now := h.combs.get_item(uid)
		if now == null or [now.origin, now.rotation] != before[uid]:
			hurt += _lift(now if now != null else h.lid.get_item(uid))
	for i: ItemInstance in h.combs.items():
		if not before.has(i.uid) or before[i.uid] != [i.origin, i.rotation]:
			fire = maxi(0, fire - mini(1, int(i.state.get(BeeHive.PAID, 0))))
			i.state.erase(BeeHive.PAID)
	for uid: int in _loot:
		if not h.items.has_item(uid):
			taken.append(_loot[uid])
	_mark()
	return hurt


func _lift(comb: ItemInstance) -> int:
	var h := hive()
	if h == null:
		return 0     # 这一下之前已经跑了
	var hurt := _sting()
	var cost := lift_cost()
	h.lifts += 1
	_lifts += 1
	fire = mini(rule.burst, fire + cost)
	if comb != null and cost > 0:
		comb.state[BeeHive.PAID] = cost
	if fire >= rule.burst:
		_flee()
	return hurt


## 看手伸进去之前的火气。体力只剩一点时蜇不倒人，直接跑
func _sting() -> int:
	if fire < rule.stir:
		return 0
	if fire < rule.angry:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:bee_sting:%d" % [_run.run_seed, _lifts])
		if rng.randf() >= rule.sting:
			return 0
	if _run.vitality.current <= 1:
		fire = rule.burst
		return 0
	return _run.vitality.spend(1, &"bees")


func _flee() -> void:
	hive().closed = true
	stage = Stage.FLED


func puff() -> bool:
	if smoke <= 0 or fire <= 0 or stage != Stage.SLOPE:
		return false
	smoke -= 1
	fire = maxi(0, fire - rule.smoke_calm)
	return true


## 下坡回营地：只带装了包的
func go_home() -> bool:
	if stage == Stage.SLOPE and not at_gate():
		return false
	stage = Stage.DONE
	return _run.leave_early(&"extract")
#endregion


#region 存档
func to_dict() -> Dictionary:
	if hives.is_empty():
		return _stored
	return {"hives": hives.map(func(h: BeeHive) -> Dictionary: return h.to_dict()), "fire": fire, "smoke": smoke, "stage": int(stage),
		"taken": taken.map(func(i: StringName) -> String: return String(i)), "signed": signed, "thanked": thanked, "showing": showing, "at": _at, "lifts": _lifts}


func restore(d: Dictionary) -> void:
	_stored = d.duplicate(true)


func _unpack() -> void:
	for h: Dictionary in _stored.get("hives", []):
		hives.append(BeeHive.from_dict(h, rule, _run.items))
	fire = int(_stored.get("fire", 0))
	smoke = int(_stored.get("smoke", 0))
	stage = int(_stored.get("stage", 0)) as Stage
	for i: String in _stored.get("taken", []):
		taken.append(StringName(i))
	signed = String(_stored.get("signed", ""))
	thanked = bool(_stored.get("thanked", false))
	showing = bool(_stored.get("showing", false))
	_at = int(_stored.get("at", 0))
	_lifts = int(_stored.get("lifts", 0))
	_mark()
#endregion
