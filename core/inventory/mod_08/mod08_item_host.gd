## MOD-08 A2：物品构筑开关的候选宿主。用真实 [BattleCompiler]、[SetTracker]、[GrowthProfile]、耐久与破碎，
## 按 [Mod08ItemRules] 的视图编译、按增量落账一次。不改编译器与局内模块：关效果时编译一块克隆棋盘（拿掉对应层），
## 原实例的词条、阶段、军功、耐久一律不动。MOD-10 接线时把这里的「先问再交」搬进各唯一写点。
class_name Mod08ItemHost
extends RefCounted

const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const R := preload("res://core/inventory/mod_08/mod08_item_rules.gd")


## 编译用的棋盘：效果键都开就是原棋盘；否则一块克隆，拿掉关掉的层（原棋盘和原实例不动）
static func view_board(board: GridInventory, snap: Dictionary) -> GridInventory:
	var v := R.compile_view(snap)
	if bool(v["affixes"]) and bool(v["growth_stage"]) and bool(v["solo_bags"]):
		return board
	var copy := GridInventory.new(board.size, 0, board.requires_bag)
	copy.growth_locks = board.growth_locks and bool(v["growth_locks"])
	copy.garden = board.garden
	var rows: Array = board.items()
	rows.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var ab := board.acts_as_bag(a.def)
		if ab != board.acts_as_bag(b.def):
			return ab
		return a.uid < b.uid)
	for raw in rows:
		var inst := raw as ItemInstance
		var dup := ItemInstance.new()
		dup.uid = inst.uid
		dup.def = inst.def
		if not bool(v["solo_bags"]) and inst.def.is_bag and not inst.def.bag_solo.is_empty():
			dup.def = inst.def.duplicate()     # 只在编译克隆上拿掉独行层；口袋形状、存量与摆放不变
			dup.def.bag_solo = {}
		dup.rotation = inst.rotation
		dup.state = inst.state.duplicate(true)
		if not bool(v["affixes"]):
			dup.state.erase(ItemAffixes.KEY)
		if not bool(v["growth_stage"]):
			GrowthProfile.reset(dup)
		copy.place(dup, inst.origin, inst.rotation)
	copy.copy_roots(board)
	return copy


## 按本趟开关编译：套装关 → 不给套装修饰与规则；词条 / 阶段关 → 编译克隆棋盘
static func compile(board: GridInventory, snap: Dictionary, tracker: SetTracker = null,
		baseline: CombatantBaseline = null) -> CombatantSpec:
	var mods: Array[StatModifier] = [] as Array[StatModifier]
	var rules: Array[AbilityRule] = [] as Array[AbilityRule]
	var v := R.compile_view(snap)
	if tracker != null and bool(v["set_mods"]):
		mods = tracker.combat_mods()
	if tracker != null and bool(v["set_rules"]):
		rules = tracker.combat_rules()
	return BattleCompiler.compile_board(view_board(board, snap), baseline, mods, rules)


## 一场结束交给规则的事实行（真实棋盘 + 这一场的编译结果）
static func battle_rows(board: GridInventory, spec: CombatantSpec, type: StringName) -> Array:
	var out: Array = []
	var fed: Array = spec.fed_uids if spec != null else []
	for raw in board.items():
		var inst := raw as ItemInstance
		var r := {"uid": inst.uid}
		if inst.def.growth != null:
			r["fuel"] = inst.def.growth.fuel
			if inst.def.growth.runs_on_honor():
				r["honor_pts"] = inst.def.growth.honor_for(type)
		if inst.def.wear != null:
			r["wear"] = true
			r["fed"] = fed.has(inst.uid)
			var bag := ItemWeight.bag_def_of(inst, board)
			r["wear_free"] = bag != null and bag.bag_wear_free
		out.append(r)
	return out


## 落账一场：军功与耐久各按增量提交一次（同一事件号重发不再动）。返回规则给的增量。
## [param on_broken]：耐久扣到 0、又不是用完即消失的那件交给宿主按原规则破碎（局内磨损模块的 shatter），参数 (board, inst)
static func apply_battle(board: GridInventory, snap: Dictionary, f: Dictionary, spec: CombatantSpec,
		applied: Array, on_broken: Callable = Callable()) -> Dictionary:
	var d := R.on_battle(snap, f, battle_rows(board, spec, StringName(String(f.get("type", "battle")))), applied)
	if String(d["why"]) == R.WHY_DUP:
		return d
	for uid in d["honor"]:
		GrowthProfile.add_honor(board.get_item(int(uid)), int(d["honor"][uid]))
	for uid in d["wear"]:
		var inst := board.get_item(int(uid))
		if inst != null and inst.spend_charge(int(d["wear"][uid])) == 0:
			if inst.def.wear.vanish_when_empty:
				board.remove(inst.uid)
			elif on_broken.is_valid():
				on_broken.call(board, inst)
	if String(d["event"]) != "":
		applied.append(String(d["event"]))
	return d


## 走 [param delta] 步：按增量长。资格同原版（走步、不休眠、整件在包里）；[param speed]：uid → 倍率（宿主按育种等给）
static func apply_steps(board: GridInventory, snap: Dictionary, delta: int, p_seed: int = 0, speed: Dictionary = {}) -> Dictionary:
	var dormant := FaithState.dormant_uids(board)
	var rows: Array = []
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst.def.growth != null:
			rows.append({"uid": inst.uid, "fuel": inst.def.growth.fuel, "dormant": dormant.has(inst.uid),
				"in_bag": not board.requires_bag or board.bag_of(inst.uid) != GridInventory.EMPTY_UID, "speed": int(speed.get(inst.uid, 1))})
	var d := R.on_steps(snap, delta, rows)
	for uid in d["grow"]:
		GrowthProfile.grow(board.get_item(int(uid)), int(d["grow"][uid]), p_seed)
	return d


## 守恒核对用的实例快照
static func audit_rows(board: GridInventory) -> Dictionary:
	var out := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		out[inst.uid] = {"lock_slot": int(ItemAffixes.of(inst).get(R.LOCK_KEY, -1)), "hold": inst.state.has(R.HOLD_KEY), "charges": inst.charges() if inst.def.wear != null else -1,
			"affixes": ItemAffixes.of(inst).duplicate(true), "honor": GrowthProfile.honor_of(inst), "stage": GrowthProfile.stage_of(inst)}
	return out
