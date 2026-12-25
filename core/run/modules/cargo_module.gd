## CARGO-01：带着难带的货的那一局（[Cargo]）。棋盘上有接来的货才装，没带的局没有这个模块，存档也没有这一键。
##
## 出生点定下来时挑一个收货点（[method destination]，用自己的随机数）；走到那儿、货在背包里 = 交货。
## 走路的脾气接 [signal RunState.walking]（在猎手动之前），打完一场的接 [signal NodeEvents.battle_finished]，匣子挪没挪看两块容器的改动
class_name CargoModule
extends RunModule

const ID := &"cargo"
## 收货点：和行商的运输单同一类点
const DEST_TYPES := MerchantRoute.DEST_TYPES
const DEST_MIN := 3
## 冰着的鱼要能在十步以内送到，留两步绕路
const DEST_MAX := 8
const DEST_SHORT := 5

## 说一句（碎了、裂了、叫了）
signal said(text: String)
## 收货点定了、送到了、挑完了
signal changed_state()

var cargo: StringName = &""
var uid := ItemInstance.NONE
var to := -1
var steps := 0
## 匣子上一次在哪：[在不在棋盘, x, y, 朝向]
var spot: Array = []
var delivered := false
var tier := 0
## 酬劳第几档，出发时定下（[method Cargo.grade_of]）
var grade := 0
## 送到以后能挑的：[{"id", "n"}]
var pool: Array[Dictionary] = []
## 交货的那张纸还没收起来
var waiting := false


static func of(run: RunState) -> CargoModule:
	return run.module(ID) as CargoModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if cargo == &"":
		_pick_up(run)
	if not run.walking.is_connected(_on_walking):
		run.walking.connect(_on_walking)
		run.stepped.connect(func(at: int, _why: StringName): _arrive(at))
		run.travel.moved.connect(func(i: MoveIntent, _first: bool): _arrive(i.to_id))     # 被猎手拦下、打完才进点的走这一条
		run.phase_changed.connect(_on_phase)
		run.events.battle_finished.connect(_on_battle)
		run.board.changed.connect(_watch_seal)
		run.storage.changed.connect(_watch_seal)
	run.travel.step_waive = _waive


func _pick_up(run: RunState) -> void:
	for inst: ItemInstance in run.board.items():
		if Cargo.is_cargo(inst):
			cargo = inst.def.id
			uid = inst.uid
			if cargo == Cargo.GLASS:
				inst.state[ItemInstance.KEEP_ROT_KEY] = inst.rotation
			spot = _spot_of(inst)
			break
	for row in run.module_input(ID).get("pool", []):
		pool.append(row)
	grade = clampi(int(run.module_input(ID).get("grade", 0)), 0, Cargo.GRADES.size() - 1)


func _on_phase(phase: int, _why: StringName) -> void:
	if phase == RunState.Phase.ON_MAP and to < 0 and cargo != &"":
		to = destination(_run, _run.travel.current_id)
		changed_state.emit()


## 还带着的那件（在背包里或脚下）；交了、不在身边 = null
func item() -> ItemInstance:
	if delivered or _run == null:
		return null
	var on: ItemInstance = _run.board.get_item(uid)
	return on if on != null else _run.storage.get_item(uid)


## 地图上收货点的字
func tags() -> Dictionary:
	return {to: UiText.t("cargo.dest") % Names.of(_run.items.get_def(cargo))} if to >= 0 and not delivered and not paused else {}


#region 收货点
## 收货点：走得到、送到以后还走得到免费撤离点（只有收费的就看收费的）。先挑比最近的免费撤离点近、三到八步的；
## 撤离点就在出生点旁边的图挑三到五步的（顺路送完再出去）；再没有才放宽到一两步
static func destination(run: RunState, from: int) -> int:
	var dist := run.map.spread({from: 0}, [from] as Array[int])
	var exits: Array[int] = []
	for n: int in dist:
		if NodeEvents.effective_type(run.map.get_node(n)) == &"extract" and PaidExtracts.fee_of(run.map.get_node(n)) <= 0:
			exits.append(n)
	if exits.is_empty():     # 只有收费撤离点的图：能从那儿出去就行
		exits.assign(dist.keys().filter(func(n: int) -> bool: return NodeEvents.effective_type(run.map.get_node(n)) == &"extract"))
	var limit := 1 << 20
	for n in exits:
		limit = mini(limit, int(dist[n]))
	var ids := dist.keys()
	ids.sort()
	var near: Array[int] = []
	var mid: Array[int] = []
	var fair: Array[int] = []
	var any: Array[int] = []
	for n: int in ids:
		if n == from or not DEST_TYPES.has(run.map.get_node(n).type):
			continue
		any.append(n)
		if not _leads_out(run, n, exits):
			continue
		var far := int(dist[n])
		if far < limit:
			fair.append(n)
			if far >= DEST_MIN and far <= DEST_MAX:
				near.append(n)
		if far >= DEST_MIN and far <= DEST_SHORT:
			mid.append(n)
	for list: Array[int] in [near, mid, fair, any]:
		if not list.is_empty():
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%d:cargo_dest:%d" % [run.run_seed, from])
			return list[rng.randi_range(0, list.size() - 1)]
	return -1


static func _leads_out(run: RunState, from: int, exits: Array[int]) -> bool:
	var dist := run.map.spread({from: 0}, [from] as Array[int])
	return exits.any(func(n: int) -> bool: return dist.has(n))
#endregion


#region 脾气
func _on_walking(intent: MoveIntent) -> void:
	if paused or delivered or intent == null or intent.kind != MoveIntent.STEP or _run.is_over():
		return
	var inst: ItemInstance = _run.board.get_item(uid)
	for i in intent.passes_through.size() + 1:
		match cargo:
			Cargo.GLASS:
				if inst != null and _beside(inst, func(it: ItemInstance) -> bool: return it.def.has_tag(ItemWeight.METAL)):
					_harm(inst)
			Cargo.FISH:
				_melt(inst)
			Cargo.HOUND:
				if inst != null and not _beside(inst, func(it: ItemInstance) -> bool: return Cargo.likes(Cargo.HOUND, it.def)):
					_wander(inst, i)


func _beside(inst: ItemInstance, what: Callable) -> bool:
	return KitModule.neighbors_of(_run.board, inst).any(func(other: int) -> bool: return what.call(_run.board.get_item(other)))


## 三步化一格；丢在路上的不管它
func _melt(inst: ItemInstance) -> void:
	if inst == null or Cargo.hurt_of(inst) >= Cargo.ICE_COUNT or _beside(inst, func(it: ItemInstance) -> bool: return Cargo.likes(Cargo.FISH, it.def)):
		return
	steps += 1
	if steps < Cargo.MELT_STEPS:
		return
	steps = 0
	inst.state[ItemInstance.WEIGHT_ADD_KEY] = int(inst.state.get(ItemInstance.WEIGHT_ADD_KEY, 0)) - 1
	_harm(inst)


## 自己挪一格；四边都挪不动就叫，最近的猎手走近一步
func _wander(inst: ItemInstance, nth: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:cargo_hound:%d:%d" % [_run.run_seed, _run.travel.clock.total, nth])
	var ways: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
	while not ways.is_empty():
		if _run.board.shift(inst.uid, ways.pop_at(rng.randi_range(0, ways.size() - 1))):
			_run.board.touch()
			return
	_harm(inst)
	if _run.hunters != null:
		_run.hunters.lure_one()


func _on_battle(_node: MapNode, _result: BattleResult, _won: bool) -> void:
	var inst: ItemInstance = _run.board.get_item(uid)
	if paused or delivered or cargo != Cargo.EGGS or inst == null or bool(_run.events.last_battle.get("smite", false)):
		return
	var n := covered(_run.board, inst)
	if n > 0:
		_harm(inst, n)


## 正上方那一排被压着几格
static func covered(board: GridInventory, inst: ItemInstance) -> int:
	var n := 0
	for x in inst.def.shape.size_rotated(inst.rotation).x:
		var c := inst.origin + Vector2i(x, -1)
		if board.in_bounds(c) and board.cell_uid(c) != GridInventory.EMPTY_UID:
			n += 1
	return n


## 拿起来又放回原处不算挪；放到地上、放回来各算一次
func _watch_seal() -> void:
	if paused or delivered or cargo != Cargo.SEAL:
		return
	var inst := item()
	if inst == null:
		return
	var now := _spot_of(inst)
	if now == spot:
		return
	spot = now
	_harm(inst)


func _spot_of(inst: ItemInstance) -> Array:
	return [true, inst.origin.x, inst.origin.y, inst.rotation] if _run.board.has_item(inst.uid) else [false, 0, 0, 0]


func _harm(inst: ItemInstance, n: int = 1) -> void:
	var was := Cargo.hurt_of(inst)
	var now := mini(was + n, Cargo.most(cargo))
	if now > was:
		inst.state[Cargo.HURT] = now
		if _run.board.has_item(uid) and cargo != Cargo.SEAL:     # 匣子正是在改动里数的，不再发一次
			_run.board.touch()
	if now > was or cargo == Cargo.HOUND:
		said.emit(UiText.t("cargo.said_%s" % String(cargo).trim_prefix("cargo_")))


## 钟在背包最下一排：超重多花的 [param extra] 免一半。单数的零头按付过几步轮着给，预览和真走同一个数
func _waive(extra: int, paid: int) -> int:
	if paused or delivered or cargo != Cargo.BELL or extra <= 0 or not bell_low(_run.board, _run.board.get_item(uid)):
		return 0
	return floori((extra + paid % 2) / 2.0)


static func bell_low(board: GridInventory, inst: ItemInstance) -> bool:
	if board == null or inst == null:
		return false
	var low := -1
	for y in board.size.y:
		for x in board.size.x:
			if board.is_covered(Vector2i(x, y)):
				low = y
	return inst.origin.y + inst.def.shape.size_rotated(inst.rotation).y - 1 == low
#endregion


#region 交货
func _arrive(node_id: int) -> void:
	if paused or delivered or node_id != to or _run.is_over() or _run.travel.is_holding() or not _run.board.has_item(uid):
		return
	tier = Cargo.tier_of(cargo, Cargo.hurt_of(_run.board.get_item(uid)))
	delivered = true
	waiting = true
	if tier >= Cargo.WORST:
		pool.clear()
	_run.board.remove(uid)
	_run.wallet.earn(Cargo.pay_of(tier, grade), &"cargo")
	changed_state.emit()


## 挑第 [param at] 样，放在脚下；没有东西挑时传 -1，只收起那张纸。返回给了哪几件
func pick(at: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not waiting or (not pool.is_empty() and (at < 0 or at >= pool.size())):
		return out
	if not pool.is_empty():
		var def := _run.items.get_def(StringName(String(pool[at]["id"])))
		for i in int(pool[at]["n"]):
			var inst := ItemInstance.create(def)
			if _run.storage.insert(inst, -1):
				out.append(inst)
	waiting = false
	pool.clear()
	changed_state.emit()
	return out
#endregion


func to_dict() -> Dictionary:
	return {"cargo": String(cargo), "uid": uid, "to": to, "steps": steps, "spot": spot.duplicate(), "delivered": delivered,
		"tier": tier, "grade": grade, "pool": pool.duplicate(true), "waiting": waiting}


func restore(d: Dictionary) -> void:
	cargo = StringName(String(d.get("cargo", "")))
	uid = int(d.get("uid", ItemInstance.NONE))
	to = int(d.get("to", -1))
	steps = int(d.get("steps", 0))
	spot = [] if not d.get("spot") is Array or (d["spot"] as Array).size() != 4 \
		else [bool(d["spot"][0]), int(d["spot"][1]), int(d["spot"][2]), int(d["spot"][3])]
	delivered = bool(d.get("delivered", false))
	tier = clampi(int(d.get("tier", 0)), 0, Cargo.WORST)
	grade = clampi(int(d.get("grade", 0)), 0, Cargo.GRADES.size() - 1)
	waiting = bool(d.get("waiting", false))
	pool.clear()
	for row in d.get("pool", []):
		if row is Dictionary:
			pool.append({"id": String(row.get("id", "")), "n": int(row.get("n", 1))})
