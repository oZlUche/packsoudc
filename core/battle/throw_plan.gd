## THROW-01（设计稿 docs/plans/2026-12-24-throwables.md）：扔出去的东西不在的时候，别的东西差多少。
##
## 算法和雷羽母鹫抓走一件相同（[FeatherSnatch]），多一步：把那几件从棋盘的副本上拿掉再编译一遍，所以它们的格子真的是空格 ——
## 留白扣数到的空格、羊角弓右边空着、矿灯头顶空着都跟着变，不用逐条写。
## 同一种「谁不在」只编译一次；只在战斗里真的出现时才算。战斗里只加减差额，不回头读背包。
##
## 诊断包重跑没有棋盘，用当时算过的那些（[method data]）
class_name ThrowPlan
extends RefCounted

## 「谁不在」（升序 uid 连成一串）→ 差额，见 [method row]
var _rows := {}
## 会被扔包挑中的：uid → 重量（整场没动过的最重一件，[method Throws.heaviest_idle]）
var weights := {}
## 平时不亮、旁边空出来才参战的（矿灯）
var _sleepers: Array[CompiledItem] = []
var _slept := false

var _board: GridInventory = null
var _input: CompileInput = null
var _home: CombatantSpec = null


#region 编译时
## 这一方带着会扔的东西才有；没有 = 不动
static func compile_into(spec: CombatantSpec, board: GridInventory, inp: CompileInput) -> void:
	if board == null:
		return
	for it in spec.items:
		var fx := ThrowOut.of_rules(it.rules)
		if fx == null:
			continue
		_tune(it, fx, board, inp)
		if spec.throws == null and not inp.replanning:
			spec.throws = ThrowPlan.new()
			spec.throws._board = board.layout_copy()     # 开战那一刻会吃掉一件（【玉石俱焚】），留开战前的样子
			spec.throws._input = inp
	_take_turns(spec, inp)


## 三把小斧轮流扔：同名的几把把一整圈（飞 + 冷却）平分，第一次出手依次错开
static func _take_turns(spec: CombatantSpec, inp: CompileInput) -> void:
	if not inp.thrown_ids.is_empty():
		return
	var kin := {}
	for it in spec.items:
		var fx := ThrowOut.of_rules(it.rules)
		if fx != null and fx.air_count > 0:
			(kin.get_or_add(it.def_id, []) as Array).append(it)
	for id: StringName in kin:
		var group: Array = kin[id]
		for i in group.size():
			var it := group[i] as CompiledItem
			for r in it.rules:
				var hz := r.estimated_hz(it.stats) if r != null and ThrowOut.flight_of(r) > 0.0 else 0.0
				if hz > 0.0:
					it.late += StatMath.from_float(float(i) / group.size() / hz)


## 由「现在谁不在」定的伤害：投石索是手边最重那块料的重量 × 几，三把小斧是天上够两把就多打几成
static func _tune(it: CompiledItem, fx: ThrowOut, board: GridInventory, inp: CompileInput) -> void:
	if fx.what == ThrowOut.BESIDE:
		var ammo := ammo_of(board, it.source_uid)
		it.stats.ensure(BattleStats.DAMAGE).base = roundi(ItemWeight.of_in(ammo, board) * fx.per_weight) * StatMath.ONE if ammo != null else 0
	elif fx.air_count > 0 and int(inp.thrown_ids.get(it.def_id, 0)) >= fx.air_count:
		StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, float(fx.air_percent)).apply_to(it.stats, 1)


## 投石索下一块扔什么：紧挨着的矿石、石类材料里最重的（同重取先放的）；没有 = null
static func ammo_of(board: GridInventory, uid: int) -> ItemInstance:
	var best: ItemInstance = null
	var most := 0
	for other in RuleBreakers.touching(board, board.get_item(uid)):
		var inst := board.get_item(other)
		if not is_ammo(inst.def) or inst.is_benched() or Showcase.shown(board, inst):
			continue
		var w := ItemWeight.of_in(inst, board)
		if best == null or w > most:
			best = inst
			most = w
	return best


static func is_ammo(def: ItemDef) -> bool:
	return def != null and def.has_tag(&"material") and (def.has_tag(&"mineral") or def.material == "stone")
#endregion


#region 差额
## [param away]（升序）这几件不在时：`{items: {uid: {属性: [基础差, 加算差, 乘算差]}}, links: {uid: [...]}, loaded: {uid: [...]},
## gone: 跟着不参战的, woken: 变成参战的, lost: {打破规则的键: 哪几件不再受管，空 = 整条没了}, ammo: {投石索 uid: 下一块的 uid}}`
func row(away: Array[int]) -> Dictionary:
	var key := ",".join(away)
	if not _rows.has(key):
		_rows[key] = _build(away) if _board != null else {}
	return _rows[key]


func sleepers() -> Array[CompiledItem]:
	if _slept or _board == null:
		return _sleepers
	_slept = true
	if not _board.items().any(func(i: ItemInstance) -> bool: return not ClearAbove.lit(_board, i)):
		return _sleepers
	var all: Array[int] = []
	for it in _whole().items:
		var fx := ThrowOut.of_rules(it.rules)
		if fx != null and fx.what == ThrowOut.SELF:
			all.append(it.source_uid)
	all.sort()
	for it in _compile(all).items:
		if _whole().item_of(it.source_uid) == null:
			_sleepers.append(it)
	return _sleepers


## 扔包能挑的：棋盘上除了包、搬货器具、展品以外的每一件（不参战的杂物也行）
func weigh() -> void:
	if _board == null or not weights.is_empty():
		return
	for raw in _board.items():
		var inst := raw as ItemInstance
		if inst.def == null or _board.acts_as_bag(inst.def) or not inst.def.haul.is_empty() or inst.is_benched() or Showcase.shown(_board, inst):
			continue
		weights[inst.uid] = ItemWeight.of_in(inst, _board)


## 打完了：不再重编，只留算过的那些（一局里留着的上一场不拖着整块棋盘）
func close() -> void:
	_board = null
	_input = null
	_home = null


func _whole() -> CombatantSpec:
	if _home == null:
		_home = _compile([] as Array[int])
	return _home


func _compile(away: Array[int]) -> CombatantSpec:
	var left := _board
	var ids := {}
	if not away.is_empty():
		left = _board.layout_copy()
		for uid in away:
			var id := _board.get_item(uid).def.id
			ids[id] = int(ids.get(id, 0)) + 1
			left.remove(uid)
	_input.replanning = true
	_input.thrown_ids = ids
	var out := BattleCompiler.compile(left, _input)
	_input.replanning = false
	_input.thrown_ids = {}
	return out


func _build(away: Array[int]) -> Dictionary:
	var home := _whole()
	var rest := _compile(away)
	var out := {"items": {}, "links": {}, "loaded": {}, "gone": [], "woken": [], "lost": {}, "ammo": {}}
	for it in home.items:
		var uid := it.source_uid
		if away.has(uid):
			continue
		var left := rest.item_of(uid)
		if left == null:
			out["gone"].append(uid)
			continue
		var diff := FeatherSnatch._diff(it.stats, left.stats)
		if not diff.is_empty():
			out["items"][uid] = diff
		if left.linked_uids != it.linked_uids:
			out["links"][uid] = left.linked_uids.duplicate()
		if left.loaded != it.loaded:
			out["loaded"][uid] = left.loaded.duplicate(true)
	for it in rest.items:
		if home.item_of(it.source_uid) == null:
			out["woken"].append(it.source_uid)
		var fx := ThrowOut.of_rules(it.rules)
		if fx != null and fx.what == ThrowOut.BESIDE and rest.board != null:
			var ammo := ammo_of(rest.board, it.source_uid)
			if ammo != null:
				out["ammo"][it.source_uid] = ammo.uid
	out["lost"] = _lost(home.breakers, rest.breakers, away)
	return out


## 靠摆法管着别的东西的那几条（断弦、迟到扣、空心环、手套、反面镜、借命灯）：不在的那件带走了哪些
static func _lost(home: Dictionary, rest: Dictionary, away: Array[int]) -> Dictionary:
	var out := {}
	for key: Variant in Throws.PLACED:
		if not home.has(key):
			continue
		if home[key] is Dictionary:
			var off: Array[int] = []
			for uid: int in home[key]:
				if not away.has(uid) and not (rest.get(key, {}) as Dictionary).has(uid):
					off.append(uid)
			if not off.is_empty():
				out[key] = off
		elif not rest.has(key) and not (key == RuleBreakers.HOLLOW and away.has(int(home[key]))):
			out[key] = []
	return out
#endregion


#region 诊断包
func data() -> Dictionary:
	weigh()
	row([] as Array[int])
	var dark: Array = []
	for it in sleepers():
		dark.append(it.source_uid)
	return {"rows": _rows.duplicate(true), "weights": weights.duplicate(), "dark": dark}


static func from_data(d: Dictionary) -> ThrowPlan:
	var out := ThrowPlan.new()
	out._rows = (d.get("rows", {}) as Dictionary).duplicate(true)
	out.weights = (d.get("weights", {}) as Dictionary).duplicate()
	return out
#endregion
