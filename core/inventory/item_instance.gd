## 物品的运行时实例：可变，归属于某个 [GridInventory]。
##
## uid 为进程内自增，0 表示「无」。[member origin] 与 [member container_id]
## 由容器在放置时写入，外部不要直接改 —— 它们必须与容器的占用表保持一致。
class_name ItemInstance
extends RefCounted

const NONE := 0

static var _next_uid: int = 1

var uid: int = NONE
var def: ItemDef = null

## 0..3，顺时针。
##
## [b]一切道具都能转。[/b] 曾经有过一个 `can_rotate` 开关，用来「钉死某些装备的朝向」——
## 但一件占两格的东西横着还是竖着，是玩家在棋盘上的空间取舍，
## 不是内容作者该替他做的决定。开关删了，理由见架构文档 3.1。
var rotation: int = 0

## 在所属容器中的锚点（形状规范化后的左上角）。
var origin: Vector2i = Vector2i.ZERO

## 所属容器的 id，0 表示游离态（拖拽途中）。
var container_id: int = 0
## 置入这个容器时盖的序号（[GridInventory.place] 在道具从别的容器进来时盖；同容器内挪位置不变）。
## 信仰重构 A 起信仰不再看它（只在旧档迁移时推一次选择，[method FaithState.legacy_last_placed_tag]）；晶石的装载归属还看它。跟着存档走
var placed_seq: int = 0

## 运行时可变状态：耐久、充能、随机词条等。
## 一切「这一件独有」的数据放这里，不要写回 ItemDef。
var state: Dictionary = {}


static func create(p_def: ItemDef, p_rotation: int = 0) -> ItemInstance:
	var inst := _make(p_def, p_rotation, _next_uid)
	_next_uid += 1
	return inst


## QA-Enemy-Preview-UID：只读预览用的编号从这里往上数，和正式编号（从 1 自增）分开
const PREVIEW_UID_BASE := 1 << 30     # 棋盘占用表是 32 位（GridInventory._occ），留在正数范围内；正式编号到不了这么大


## QA-Enemy-Preview-UID（#1640 裁定 B）：只读预览（看敌情、旧摘要）用的实例 —— 编号 = [constant PREVIEW_UID_BASE] + [param n]，
## 不动全局计数，也不倒拨。[param n] 由调用方在一块预览棋盘内从 1 依次给，保证同盘唯一、顺序稳定。
## 预览实例只拿来编译读数，不进战斗、掉落、存档或交易
static func create_preview(p_def: ItemDef, p_rotation: int, n: int) -> ItemInstance:
	return _make(p_def, p_rotation, PREVIEW_UID_BASE + maxi(n, 1))


static func is_preview_uid(value: int) -> bool:
	return value >= PREVIEW_UID_BASE


static func _make(p_def: ItemDef, p_rotation: int, p_uid: int) -> ItemInstance:
	var inst := ItemInstance.new()
	inst.uid = p_uid
	inst.def = p_def
	inst.rotation = posmod(p_rotation, 4)
	if p_def != null and p_def.wear != null:
		inst.state[WearProfile.CHARGES_KEY] = p_def.wear.max_charges     # 148：新的一件是满的
	return inst


## 开新一局时调用，让 uid 从 1 重新开始。
static func reset_uid_counter() -> void:
	_next_uid = 1


## 读档后调用：保证之后新建的 uid 不会和存档里已有的撞号。
static func reserve_uid_above(value: int) -> void:
	_next_uid = maxi(_next_uid, value + 1)


## 279 补充二：品质 —— 铁匠铺打造用了比配方要求高的材料（旧档里也有砧上锤出来的），高几档记几档（上限 [constant QUALITY_MAX]）；0 不写键（存档逐字节不变）。
## 编译时按它改这一件的数（[method BattleCompiler.apply_quality]），定义不动
const QUALITY_KEY := "quality"
const QUALITY_MAX := 2


func quality() -> int:
	return clampi(int(state.get(QUALITY_KEY, 0)), 0, QUALITY_MAX)


func set_quality(q: int) -> void:
	q = clampi(q, 0, QUALITY_MAX)
	if q > 0:
		state[QUALITY_KEY] = q
	else:
		state.erase(QUALITY_KEY)


## P05-2（Q48）：新品质的版本标记。写了它的品质只是打造结果和词条范围，编译不再按品质加数；
## 没写它的品质是 P05 之前的旧品质，照原样享独立倍率（旧物权益不动，补偿另议）
const QUALITY_V_KEY := "quality_v"
const QUALITY_V_NEW := 2


## 旧品质：有品质、没有新版本标记 —— 编译照旧加数，新加工要拦（不让原倍率和新加工叠加）
func legacy_quality() -> bool:
	return quality() > 0 and not state.has(QUALITY_V_KEY)


## 编译按几档加数：旧品质 = 品质档数；新品质 = 0
func quality_power() -> int:
	return 0 if state.has(QUALITY_V_KEY) else quality()


## P05-2：按新体系记品质（打造结果）；0 两个键都不写（存档逐字节不变）
func set_new_quality(q: int) -> void:
	set_quality(q)
	if quality() > 0:
		state[QUALITY_V_KEY] = QUALITY_V_NEW
	else:
		state.erase(QUALITY_V_KEY)


## 281 寂灭（作者 10:47）：法杖记「完整进出局」次数 —— 开局带进去记 [constant RUN_IN_KEY]，回了基地（撤离，或战败时托付出去的
## 带回）有这个记号就 [constant RUNS_KEY] +1、记号摘掉。只有法杖记（[method tracks_runs]），任何品级都算；包里任何格子都算带着；
## 0 不写键（存档逐字节不变）
const RUNS_KEY := "runs"
const RUN_IN_KEY := "run_in"
## 起变色、全黑的次数
const RUNS_TINT_FROM := 10
const RUNS_BLACK := 50


static func tracks_runs(d: ItemDef) -> bool:
	return d != null and d.tags.has(&"staff") and not d.is_unique()


func runs() -> int:
	return maxi(0, int(state.get(RUNS_KEY, 0)))


## 进出了 [constant RUNS_BLACK] 次的法杖（寂灭那条路要的「全黑法杖」）
func is_black_staff() -> bool:
	return tracks_runs(def) and runs() >= RUNS_BLACK


## 开局：带进这一局了
func mark_run_in() -> void:
	if tracks_runs(def):
		state[RUN_IN_KEY] = true


## 回了基地：带进去过的算一次完整进出
func close_run() -> void:
	state.erase(STONE_KEY)     # 基石只在一局里
	HandleShape.drop(self)     # 换柄只管一趟
	state.erase(TempLayers.MARK_KEY)     # P04：临时赐福层只在一局里
	BoardVow.wipe(self)     # RULE-RUN-01：规矩只管这一趟
	for k in ["merit_keep", "merit_seen", "merit_queue"]:     # MARCUS-03：留勋、补发队列只在这一趟（键见 MarcusAward）
		state.erase(k)
	# MOD-471：只有会记次数的法杖、且带入标记确是布尔真才算一次；标记不管什么值都在收尾时摘掉
	var marked: Variant = state.get(RUN_IN_KEY, null)
	state.erase(RUN_IN_KEY)
	if tracks_runs(def) and marked is bool and marked:
		state[RUNS_KEY] = runs() + 1


## 319：本金 —— 这一件进这一局时就算玩家的（带进来的、店里买的）记它那时的价值；合成的成品记两件本金之和。
## 结算的战利分只算「现在值的 − 本金」（[method ItemValue.net_in]），带进带出、买来带出不得分。只在一局里有，回局外时去掉
const BASIS_KEY := "basis"


func has_basis() -> bool:
	return state.has(BASIS_KEY)


func basis() -> int:
	return maxi(0, int(state.get(BASIS_KEY, 0)))


func set_basis(v: int) -> void:
	state[BASIS_KEY] = maxi(0, v)


## 230：玩家锁定（防手滑：锁住的不卖、不丢到地上、不献祭、不进铸炉；可以拖、可以搬）。存在 [member state] 里，没锁不写键（存档逐字节不变）。
## 不是 207 的「扎根」（[method GridInventory.is_locked]）
## QA-Entrust-Gift：这一局配发的东西（值 = 配发来源，如 "trial"）。结算时回收本体，不入账、不能卖
const ISSUED_KEY := "issued"
const LOCKED_KEY := "locked"
## GAMBLER-03：赌徒押在桌上的（还在棋盘上占格计重，但不参战、不能卖、不能用、离不开棋盘）
const STAKED_KEY := "staked"
## FACTION-01：随行救护封存的口粮（占原格，不能吃、不能卖、离不开棋盘）；回营地就摘掉
const RESERVED_KEY := "reserved"


## P07-L1-19：借来的包（这一趟借的，凭这个标记认，不凭定义）；标记写在 [member state]，规则在 core/run/p07
const LOAN_KEY := "p07_loan"


func is_loan() -> bool:
	return String(state.get(LOAN_KEY, "")) != ""
## QA-Entrust-Gift：本局配发的（结算回收、不能卖）
func is_issued() -> bool:
	return String(state.get(ISSUED_KEY, "")) != ""


## ENVOY-02：押在借展厅的那件（留在仓库里，展品还回去才摘）
const PLEDGED_KEY := "pledged"


## 押着的和借来的展品：谁也解不开锁
func is_bonded() -> bool:
	return state.has(PLEDGED_KEY) or String(state.get(ISSUED_KEY, "")) == LoanCase.EXHIBIT


## CARGO-01 一整块玻璃：出发以后不能转方向，记着出发时朝哪边
const KEEP_ROT_KEY := "keep_rot"


## 只能朝哪边放；随便转 = -1
func kept_rotation() -> int:
	return posmod(int(state[KEEP_ROT_KEY]), 4) if state.has(KEEP_ROT_KEY) else -1


func is_staked() -> bool:
	return bool(state.get(STAKED_KEY, false))


func is_reserved() -> bool:
	return bool(state.get(RESERVED_KEY, false))


func set_staked(on: bool) -> void:
	if on:
		state[STAKED_KEY] = true
	else:
		state.erase(STAKED_KEY)


## TECH-LAB-01【备料单】：留给哪张配方（配方 id）。卖、交、别的制作都碰不到；打那一张时照用（[PrepList]）
const PREP_KEY := "prep"
## TECH-LAB-01：用两份替代料抵上的那份材料（只在同一次打造里存在，[CraftSwap]）
const SWAPPED_KEY := "swapped"


func is_prepped() -> bool:
	return state.has(PREP_KEY)


func prep_for() -> StringName:
	return StringName(String(state.get(PREP_KEY, "")))


func is_locked_by_player() -> bool:
	return is_prepped() or is_held()


## 打 [param recipe_id] 这一张时能不能用：给它留着的不算锁
func is_locked_for(recipe_id: StringName) -> bool:
	return is_held() or (is_prepped() and prep_for() != recipe_id)


## 除了备料单以外的各种锁
func is_held() -> bool:
	return bool(state.get(LOCKED_KEY, false)) or is_bonded() or is_staked() or is_reserved() or is_stone() or FoldedGoods.held(self) or state.has(AffixRefresh.HOLD_KEY) or state.has(AffixRefresh.GUARD_KEY)     # P05-4：刷新待选的目标同样保护（玩家解锁解不开）


## 大地之神【基石】：这一件动不了、丢不掉、不能合成（只在这一局里，[method close_run] 去掉）。没成基石不写键
const STONE_KEY := "earth_stone"
## 大地之神【压缩】：可堆叠的道具（[member ItemDef.stackable]）这一摞有几个（没记 = 1）
const STACK_KEY := "stack"
## 大地之神【提炼】：这一件每个多几点重量（价值记在 `value` 上）
const WEIGHT_ADD_KEY := "weight_add"


func stack_count() -> int:
	return maxi(1, int(state.get(STACK_KEY, 1)))


func set_stack(n: int) -> void:
	if n > 1:
		state[STACK_KEY] = n
	else:
		state.erase(STACK_KEY)


func is_stone() -> bool:
	return bool(state.get(STONE_KEY, false))


func set_stone(on: bool) -> void:
	if on:
		state[STONE_KEY] = true
	else:
		state.erase(STONE_KEY)


func set_locked(on: bool) -> void:
	if on:
		state[LOCKED_KEY] = true
	else:
		state.erase(LOCKED_KEY)


## 2026-10-22（作者）：**不参战** —— 东西还在棋盘上（照旧占格、能拖、存档照存），但战斗时不算它。
## 给战前整备用：用不到的装备不必扔到地上散着，右键标一下就不参战，打完不用再捡。
## 和锁定一样，没标不写键（存档逐字节不变）
const BENCHED_KEY := "benched"


## 标了「不参战」吗
func is_benched() -> bool:
	return bool(state.get(BENCHED_KEY, false)) or is_staked() or FoldedGoods.held(self)


## 标 / 取消「不参战」
func set_benched(on: bool) -> void:
	if on:
		state[BENCHED_KEY] = true
	else:
		state.erase(BENCHED_KEY)


## 255：【随身之物】（[member CharacterDef.fixed_items]）—— 角色开局就带、钉在棋盘上：拿不下、丢不掉、不进仓库，自带底板（不要包）。
## 存在 [member state] 里跟着这一局的存档走；没钉不写键
const PINNED_KEY := "pinned"


## 256：可以挪的随身之物（[member FixedItem.movable]）多记这一键
const PIN_MOVES_KEY := "pin_moves"


func is_pinned() -> bool:
	return bool(state.get(PINNED_KEY, false))


## 256：钉死不动（随身之物且不许挪）。可以挪的随身之物不算 —— 它照样离不开棋盘（[method is_pinned]），只是能在棋盘上换位置
func is_anchored() -> bool:
	return is_pinned() and not bool(state.get(PIN_MOVES_KEY, false))


func set_pinned(on: bool, movable: bool = false) -> void:
	if on:
		state[PINNED_KEY] = true
		if movable:
			state[PIN_MOVES_KEY] = true
		else:
			state.erase(PIN_MOVES_KEY)
	else:
		state.erase(PINNED_KEY)
		state.erase(PIN_MOVES_KEY)


## 148：还剩几次（[member ItemDef.wear]）。没有耐久的返回 -1；老档里没记的按满算
func charges() -> int:
	if def == null or def.wear == null:
		return -1
	return int(state.get(WearProfile.CHARGES_KEY, def.wear.max_charges))


## 148：用坏了（有耐久且剩 0 次）
func is_broken() -> bool:
	return charges() == 0


## 246 补充二：这一件的稀有度 —— 一般就是定义的；碎了的按 [member WearProfile.broken_rarity_drop] 低几档（不低于 0）。
## 框色、悬浮窗、卖价按它；剩几次不影响（只有碎裂影响）
func rarity() -> int:
	if def == null:
		return 0
	if is_broken():
		return maxi(0, def.rarity - def.wear.broken_rarity_drop)
	return def.rarity


## 148：扣 [param n] 次，不低于 0。返回扣完剩几次（没有耐久的不动，返回 -1）
func spend_charge(n: int = 1) -> int:
	var left := charges()
	if left < 0:
		return -1
	left = maxi(0, left - n)
	state[WearProfile.CHARGES_KEY] = left
	return left


## 当前旋转下的占格集合。返回的数组是 ItemShape 的内部缓存，不得修改。
func cells() -> Array[Vector2i]:
	if def == null:
		return [] as Array[Vector2i]
	return def.cells_rotated(rotation)


## 当前旋转下的包围盒尺寸（格）。
func size() -> Vector2i:
	if def == null or def.shape == null:
		return Vector2i.ZERO
	return def.shape.size_rotated(rotation)


## 一组「相对原点的偏移」在容器里的绝对格坐标，已按当前朝向变换。
##
## 邻接标记格（[AdjacencyProfile]）就是这样一组偏移。抽在这里，是因为
## 编译器要用它算点亮、界面要用它画标记 —— 两边各写一遍的话，
## 迟早出现「界面画在这格、实际生效在那格」这种最难查的错。
func absolute_cells(offsets: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if def == null or def.shape == null:
		return out
	for o in offsets:
		out.append(origin + def.shape.transform_point(o, rotation))
	return out


func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"def": String(def.id) if def != null else "",
		"rot": rotation,
		"origin": [origin.x, origin.y],
		"seq": placed_seq,
		"state": WeaponFold.saved(self),
	}


## db 用于把 def id 还原成 ItemDef。返回 null 表示该 def 已不存在（内容被删）或被对账层清空（173）。
static func from_dict(d: Dictionary, db: ItemDatabase) -> ItemInstance:
	var def_id := StringName(d.get("def", ""))
	if def_id == &"":
		return null     # 173：对账层清空的（折了钱 / 按退役表丢了，报告里有记录）—— 不再告警
	var found := db.get_def(def_id)
	if found == null:
		push_warning("ItemInstance.from_dict: 未知的 def id '%s'，该物品被丢弃" % def_id)
		return null
	var inst := ItemInstance.new()
	inst.uid = int(d.get("uid", NONE))
	inst.def = found
	inst.rotation = int(d.get("rot", 0))
	var o: Array = d.get("origin", [0, 0])
	inst.origin = Vector2i(int(o[0]), int(o[1]))
	inst.placed_seq = int(d.get("seq", 0))
	inst.state = (d.get("state", {}) as Dictionary).duplicate(true)
	if inst.state.has(BagFold.KEY):     # TECH-FOLD-01：折过角的包先折好，补丁再贴
		BagFold.restore(inst)
	BagTune.normalize(inst)     # TECH-TUNE-01
	Relics.restore(inst)     # RELIC-01：左右翻过来的
	Stagger.normalize(inst)     # STAGGER-01
	inst.state.erase("bottom")     # 夹层去掉以前装上的：包照原来的定义
	HandleShape.restore(inst)     # 换柄下线以前折短、加长的武器：回营才变回原样
	if inst.state.has("scav_patch_cells") and found.is_bag:
		preload("res://core/inventory/patched_bag.gd").restore(inst)
	if inst.state.has("gear_dims") and found.id == &"gear_case":
		preload("res://core/inventory/bag_geometry.gd").restore(inst)
	if inst.state.has(FungusBag.KEY):     # GARDENER-04：菌袋长出来的格子
		FungusBag.restore(inst)
	LineMarks.normalize(inst)     # LINE-01
	FoldedGoods.restore(inst)     # BAG-PACK-02：折着的还是占一格
	LivingBand.restore(inst)     # MAP06-E：长开的活根环
	OldCharm.restore(inst)     # CHARM-ID-01
	BoardVow.restore(inst)     # RULE-RUN-01：哪只是「那一只包」
	if inst.state.has("case_dims") and found.bag_exhibit:
		preload("res://core/inventory/case_geometry.gd").restore(inst)
	for member in inst.state.get("bundle_members", []):
		reserve_uid_above(int(member))
	LoanCase.reserve_uids(inst)     # FACTION-01：借来的箱子里封着的
	Makeshift.restore(inst)     # SCAV-MAKE-01：拼出来的成品
	WeaponFold.restore(inst)     # 对折着的长武器
	if inst.state.has(WearProfile.CHARGES_KEY):     # 148：JSON 读回来是 3.0，存回去得还是 3（存档逐字节往返）
		inst.state[WearProfile.CHARGES_KEY] = int(inst.state[WearProfile.CHARGES_KEY])
	if inst.state.has(BASIS_KEY):     # 319：本金同理
		inst.state[BASIS_KEY] = int(inst.state[BASIS_KEY])
	GrowthProfile.normalize_state(inst.state)     # 207：生长计数同理
	ItemChange.normalize_state(inst.state)     # TRANSFORM-01
	Cursed.normalize_state(inst.state)     # CURSE-01
	ItemStory.normalize_state(inst.state)     # ITEM-STORY-01
	if inst.state.has(QUALITY_KEY):     # 279：品质同理
		inst.state[QUALITY_KEY] = int(inst.state[QUALITY_KEY])
	if inst.state.has(QUALITY_V_KEY):     # P05-2：新品质版本同理
		inst.state[QUALITY_V_KEY] = int(inst.state[QUALITY_V_KEY])
	_normalize_affixes(inst)     # P04：永久词条读不懂的整份拿掉、值还原成整数
	MovedAffix.normalize(inst)     # SCAV-MOVE-01
	for k in [ItemValue.FIXED_KEY, ItemValue.ADD_KEY]:     # 价值的整数部分同理（倍率本来就是小数）
		if inst.state.has(k):
			inst.state[k] = int(inst.state[k])
	ItemValue.normalize(inst)     # Codex 1dedd42dc：旧档写成整数的价值，认得出的读成 基础 + 加值 × 倍率；认不出的原样保留
	reserve_uid_above(inst.uid)
	return inst


static func _normalize_affixes(inst: ItemInstance) -> void:
	var why := ItemAffixes.sanitize(inst)
	if not why.is_empty():
		push_warning("ItemInstance.from_dict: %s 的词条读不懂（%s），已拿掉（物品保留）" % [inst.def.id, why])
		return
	var data := ItemAffixes.of(inst)
	if data.is_empty():
		return
	for key in ["v", "slots", "miss"]:
		if data.has(key):
			data[key] = int(data[key])
	for row in data.get("rolls", []):
		(row as Dictionary)["value"] = int((row as Dictionary)["value"])


func layout_copy() -> ItemInstance:
	var copy := ItemInstance.new()
	copy.uid = uid
	copy.def = def
	copy.origin = origin
	copy.rotation = rotation
	copy.placed_seq = placed_seq
	copy.container_id = container_id
	copy.state = state.duplicate(true)
	return copy
