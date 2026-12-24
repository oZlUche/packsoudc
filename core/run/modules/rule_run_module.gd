## RULE-RUN-01 守规矩的出征（docs/plans/2026-12-24-rule-runs.md）：这一局守着哪一条，守没守住。
## 棋盘上做不到的事在 [BoardVow]；这里管立下、解除、身上没钱，和撤离后的一道刻痕（[RuleMarks]）
class_name RuleRunModule
extends RunModule

const ID := &"rule_run"
## 身上没钱：换成的散货，一件值多少
const GOODS := &"loose_goods"
const GOODS_VALUE := 20

signal updated()

## 守着哪一条；空 = 没立，或者半路放弃了
var rule: StringName = &""
## 身上没钱：还不够换一件的零头
var purse := 0
var _fresh := true


static func of(run: RunState) -> RuleRunModule:
	return run.module(ID) as RuleRunModule if run != null else null


## 这一局还守着的那一条（没有 = 空）
static func rule_of(run: RunState) -> StringName:
	var m := of(run)
	return m.rule if m != null and not m.paused else &""


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


## 哪些图能立规矩：和天候一样，只有随机生成的主图
static func applies(chapter: ChapterDef) -> bool:
	return Weather.applies(chapter)


## 营地里有没有「立个规矩」：打赢过任意一张主图的核心
static func open_for(meta: MetaState) -> bool:
	return meta != null and not meta.core_clears.is_empty() and Pace.open(meta, "rule_run")


func id() -> StringName:
	return ID


func can_pause() -> bool:
	return false


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if _fresh:
		var want := StringName(String(run.module_input(ID).get("rule", "")))
		rule = want if BoardVow.valid(want) else &""
		_fresh = false
		if rule != &"" and run.board != null:
			for it: ItemInstance in run.board.items():
				if BoardVow.holds(rule, BoardVow.ONE_BAG) and it.def.is_bag:
					BoardVow.mark_sole(it)
	_apply(rule != &"" and run.board != null and run.board.vow == null)


## 接到棋盘和钱包上。[param mark] = 头一次，把已经在包里的也记上
func _apply(mark: bool) -> void:
	if _run == null or rule == &"":
		return
	if _run.board != null:
		if _run.board.vow == null or _run.board.vow.rule != rule:
			_run.board.vow = BoardVow.new(rule)
			_run.board.vow.open = not _run.board.items().any(func(it: ItemInstance) -> bool: return it.def.is_bag)     # 空手出门：头一只算
		_run.board.vow.calm = _calm
		if mark:
			for it: ItemInstance in _run.board.items():
				_run.board.vow.note_placed(it)
	if BoardVow.holds(rule, BoardVow.NO_MONEY) and _run.wallet != null:
		_run.wallet.sink = _to_goods
		_run.hooks.register(&"fee_in_goods", _fee_in_goods)


## 能重新摆的地方：休息点、商店。这周的路（DAILY-01）那一身是配好的，迈出第一步之前也能摆
func _calm() -> bool:
	if _run != null and _run.map.layout_meta.has(RoadTrip.KEY) and _run.travel.clock.total == 0:
		return true
	var n := _run.current_node() if _run != null else null
	return n != null and n.type in [&"rest", &"shop"]


## 得到的钱换成散货，落在地上、说一声；零头攒着
func _to_goods(amount: int) -> void:
	purse += amount
	while purse >= GOODS_VALUE and _run != null:
		var def := _run.items.get_def(GOODS)
		if def == null:
			return
		purse -= GOODS_VALUE
		var inst := ItemInstance.create(def)
		_run.storage.insert(inst)
		_run.record_source(inst, "rule")
		var lv := LevelModule.of(_run)
		if lv != null:
			lv.note_gift(inst, true)
	updated.emit()


## 付费的撤离点：钱包空着也走得掉，拿等价的散货抵，地上的先交。返回几件；0 = 不够
func _fee_in_goods(fee: int, pay: bool) -> int:
	if not BoardVow.holds(rule, BoardVow.NO_MONEY) or paused or _run == null:
		return 0
	var need := ceili(fee / float(GOODS_VALUE))
	var have: Array = (_run.storage.items() + _run.board.items()).filter(func(it: ItemInstance) -> bool: return it.def.id == GOODS and not it.is_locked_by_player())
	if have.size() < need:
		return 0
	if pay:
		for it: ItemInstance in have.slice(0, need):
			(_run.storage as ItemContainer if _run.storage.has_item(it.uid) else _run.board as ItemContainer).remove(it.uid)
	return need


## 放弃：马上解除，这趟不留刻痕，别的照旧。当货摆着的包先挪到地上，免得忽然变回包、压着别的东西
func give_up() -> bool:
	if rule == &"" or _run == null:
		return false
	var board := _run.board
	if board != null:
		board.begin_batch()
		if BoardVow.holds(rule, BoardVow.ONE_BAG):
			for it: ItemInstance in board.items():
				if it.def.is_bag and not board.acts_as_bag(it.def):
					board.remove(it.uid)
					_run.storage.insert(it)
		board.vow = null
		for it: ItemInstance in board.items():
			BoardVow.wipe(it)
		board.end_batch()
	for it: ItemInstance in _run.storage.items():
		BoardVow.wipe(it)
	if _run.wallet != null:
		_run.wallet.sink = Callable()
		var left := purse
		purse = 0
		_run.wallet.earn(left, &"rule_end")
	rule = &""
	updated.emit()
	return true


func to_dict() -> Dictionary:
	var out := {"rule": String(rule)}
	if purse > 0:
		out["purse"] = purse
	return out


func restore(d: Dictionary) -> void:
	var was := StringName(String(d.get("rule", "")))
	rule = was if BoardVow.valid(was) else &""
	purse = clampi(int(d.get("purse", 0)), 0, GOODS_VALUE - 1)
	_fresh = false


func dispose() -> void:
	if _run != null and _run.wallet != null:
		_run.wallet.sink = Callable()
	if _run != null and _run.board != null and _run.board.vow != null:
		_run.board.vow.calm = Callable()
	super()
