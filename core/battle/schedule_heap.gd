## 自发型规则的时间轮：二叉最小堆。
##
## [b]每条规则在堆里至多有一个条目 —— 只排下一次触发，不预排整条时间线。[/b]
##
## 堆之所以可行，前提是**排定时刻永不失效**：冷却在出手那一刻按当时的速率算死，
## 后来施加的增益只影响再下一次。若改成「速率变化立刻作用于正在走的冷却」，
## 每次变速都要重排整个堆，堆就不划算了。
##
## 移除的规则（buff 掉了）不从堆里删 —— 堆删任意元素代价高。改用**惰性删除**：
## 弹出时发现规则已不在其所属单位的规则表里，直接丢弃。
class_name ScheduleHeap
extends RefCounted

## 条目：[时刻, 次序键, RuleRuntime]
const T := 0
const ORDER := 1
const RULE := 2

var _items: Array = []
## [method wait_until] 停到几时：那以前道具的规则提前不进来，新排的也不早于它
var _wait := 0
## [method hold_item] 停着的道具：[哪一方, uid] → 停到几时
var _holds: Dictionary = {}


func is_empty() -> bool:
	return _items.is_empty()


func size() -> int:
	return _items.size()


## 堆顶时刻；空堆返回 -1
func peek_time() -> int:
	return -1 if _items.is_empty() else int(_items[0][T])


func push(time: int, rule: RuleRuntime) -> void:
	time = maxi(time, _floor(rule))
	_items.append([time, rule.order, rule])
	var i := _items.size() - 1
	while i > 0:
		var parent := (i - 1) >> 1
		if not _less(_items[i], _items[parent]):
			break
		var tmp: Array = _items[i]
		_items[i] = _items[parent]
		_items[parent] = tmp
		i = parent


## 弹出最小条目；空堆返回空数组
func pop() -> Array:
	if _items.is_empty():
		return []
	var top: Array = _items[0]
	var last: Array = _items.pop_back()
	if not _items.is_empty():
		_items[0] = last
		_sift_down(0)
	return top


## 拿掉某条规则排着的那一条；没排着就什么也不做
func drop(rt: RuleRuntime) -> void:
	var left := _items.filter(func(it: Array) -> bool: return it[RULE] != rt)
	if left.size() == _items.size():
		return
	_items = left
	@warning_ignore("integer_division")
	for i in range(_items.size() / 2 - 1, -1, -1):
		_sift_down(i)


func _sift_down(start: int) -> void:
	var i := start
	var n := _items.size()
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var smallest := i
		if l < n and _less(_items[l], _items[smallest]):
			smallest = l
		if r < n and _less(_items[r], _items[smallest]):
			smallest = r
		if smallest == i:
			return
		var tmp: Array = _items[i]
		_items[i] = _items[smallest]
		_items[smallest] = tmp
		i = smallest


## 某一方某件物品名下已排定的规则全部推后 delta（落雷 [ThunderFall]）；冷却型的就绪时刻一起改。身上状态的规则不算；
## [param given] 真 = 它挂在邻居身上的规则也推后（俯冲 [FeatherSnatch]）
func delay_item(side: int, uid: int, delta: int, given := false) -> void:
	for it: Array in _items:
		var rt := it[RULE] as RuleRuntime
		if rt.owner_side != side or (rt.source_uid != uid and not (given and rt.giver == uid)) or rt.buff != null:
			continue
		it[T] = int(it[T]) + delta
		if rt.state.has(CooldownCadence.READY_AT):
			rt.state[CooldownCadence.READY_AT] = int(rt.state[CooldownCadence.READY_AT]) + delta
	@warning_ignore("integer_division")
	for i in range(_items.size() / 2 - 1, -1, -1):
		_sift_down(i)


static func _waits(rt: RuleRuntime) -> bool:
	return rt.buff == null and rt.source_uid != 0


## 这条规则最早能排在几时（0 = 不管）
func _floor(rt: RuleRuntime) -> int:
	if not _waits(rt):
		return 0
	return maxi(_wait, int(_holds.get([rt.owner_side, rt.source_uid], 0))) if not _holds.is_empty() else _wait


## TERRAIN-01：同 [method wait_until]，只停 [param side] 方的 [param uid] 这一件
func hold_item(side: int, uid: int, at: int) -> void:
	_holds[[side, uid]] = maxi(at, int(_holds.get([side, uid], 0)))
	for it: Array in _items:
		var rt := it[RULE] as RuleRuntime
		if _waits(rt) and rt.owner_side == side and rt.source_uid == uid and int(it[T]) < at:
			it[T] = at
			if rt.state.has(CooldownCadence.READY_AT):
				rt.state[CooldownCadence.READY_AT] = at
	@warning_ignore("integer_division")
	for i in range(_items.size() / 2 - 1, -1, -1):
		_sift_down(i)


## HOUR-BOSS-03：道具的规则在 [param at] 之前到点的，全挪到 [param at]；冷却型的就绪时刻一起改。身上状态的、不属于哪件道具的不动。
## 返回两边各挪了多少：[{uid: 差多少}, {…}]（一件有几条时记最多的）
func wait_until(at: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{}, {}]
	_wait = maxi(_wait, at)
	for it: Array in _items:
		var rt := it[RULE] as RuleRuntime
		if not _waits(rt) or int(it[T]) >= at:
			continue
		var moved := at - int(it[T])
		it[T] = at
		if rt.state.has(CooldownCadence.READY_AT):
			rt.state[CooldownCadence.READY_AT] = at
		var side := out[rt.owner_side]
		side[rt.source_uid] = maxi(moved, int(side.get(rt.source_uid, 0)))
	@warning_ignore("integer_division")
	for i in range(_items.size() / 2 - 1, -1, -1):
		_sift_down(i)
	return out


## 把某条规则已排定的下一次时刻提前 delta。只在已有条目上改，不新增、不复制。
## 剩余时间最低压到 now。返回调整后的新时刻；未排定该规则时返回 -1。
func advance_time(rt: RuleRuntime, delta: int, now: int) -> int:
	var index := -1
	for i in _items.size():
		if _items[i][RULE] == rt:
			index = i
			break
	if index < 0:
		return -1
	var old_time := int(_items[index][T])
	var new_time := maxi(old_time - delta, maxi(now, mini(old_time, _floor(rt))))
	if new_time != old_time:
		_items[index][T] = new_time
		if new_time < old_time:
			var i := index
			while i > 0:
				var parent := (i - 1) >> 1
				if not _less(_items[i], _items[parent]):
					break
				var tmp: Array = _items[i]
				_items[i] = _items[parent]
				_items[parent] = tmp
				i = parent
		else:
			_sift_down(index)
	return new_time


## 先比时刻，再比次序键。
##
## [b]次序键是确定性的唯一保证。[/b] 同刻并列时若靠堆的内部排布决定先后，
## 同一局面就可能因插入历史不同而产生不同结果，回放与批量模拟随之失效。
static func _less(a: Array, b: Array) -> bool:
	if a[T] != b[T]:
		return a[T] < b[T]
	return a[ORDER] < b[ORDER]
