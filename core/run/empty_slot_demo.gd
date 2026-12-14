## P04（A10 前半，P04.md「发现与一次可选体验」）：「试试留空」。新版废墟的普通搜索第一次正常结算后，给一次可跳过的体验入口：
## 在 P03 的试摆里（[LayoutTrial]）摆一套**演示副本** —— 孤王行囊、铆钉挎包、反击小盾、一卷纱布，全是正式定义 —— 玩家亲手加减纱布、换包、旋转、撤销，
## 右边的比较读正式编译（盾的格挡 8 → 4 → 8、换进挎包 6）。
##
## 隔离：演示跑在一份**草稿局**上（[method build]）—— 只借这一局的编译条件（信仰、角色、基线…），棋盘、地上、物品全是新的；
## 草稿局不开新局、不装模块、不进存档，体验结束整份丢掉，演示布局绝不提交到实盘（窗口里没有「应用」）。
## 物品编号从 [constant UID_BASE] 起借用、建完把计数器拨回去：实盘的编号、随机数、时钟、账目一样不动。
##
## 体验状态只记在账号上（[member MetaState.coach_seen] / [member MetaState.coach_done]）：
## 入口关掉（跳过 / 体验完 / 关窗）才记「处理过」，没处理就存读档，下一次合格的搜索还会再给；处理过就再也不主动给，背包窗里留着重看的入口
class_name EmptySlotDemo
extends RefCounted

## 处理过（看过、跳过、关掉都算）
const SEEN := "p04_empty_slot"
## 真摆过（至少动过一次）
const DONE := "p04_empty_slot"
const PACK := &"lone_king_pack"
const SATCHEL := &"studded_satchel"
const SHIELD := &"riposte_buckler"
const FILLER := &"bandage"
## 演示副本的编号从这里借（远在实盘编号之上，建完计数器拨回去）
const UID_BASE := 1_000_000_000
## 编译要借的局内条件（同 [method LayoutTrial.measure]）
const CONTEXT_KEYS: Array[StringName] = [&"run_seed", &"travel", &"items", &"sets", &"chapter", &"difficulty", &"character",
	&"player_baseline", &"encumbrance", &"modules", &"meta_buffs", &"buff_defs", &"selected_faith",
	&"faith_defs", &"faith_power", &"vitality"]


## 这一次搜索会话算不算「新版废墟的普通搜索」：构筑小样新局、普通搜索（不是宝箱 / 发掘 / 资源点）、没脱离节点
static func is_normal_search(run: RunState, node: MapNode, session: SearchSession) -> bool:
	return run != null and run.build_sample and session != null and session.kind == SearchSession.KIND_SEARCH \
		and not session.detached and node != null and not ResourceNodes.is_resource(node)


## 这次结算后要不要给入口：普通搜索、正常结算（自己走 / 搜满走，不是遭遇）、账号上还没处理过、演示用的四件都在
static func should_offer(meta: MetaState, run: RunState, normal: bool, why: StringName) -> bool:
	if meta == null or run == null or not normal or handled(meta):
		return false
	if why != &"left" and why != &"exhausted":
		return false
	return available(run)


static func handled(meta: MetaState) -> bool:
	return meta != null and meta.coach_seen.has(SEEN)


static func done(meta: MetaState) -> bool:
	return meta != null and meta.coach_done.has(DONE)


## 记处理过；[param did] 真 = 真摆过。返回状态有没有变（变了宿主存账号）
static func mark(meta: MetaState, did: bool) -> bool:
	if meta == null:
		return false
	var changed := false
	if not meta.coach_seen.has(SEEN):
		meta.coach_seen.append(SEEN)
		changed = true
	if did and not meta.coach_done.has(DONE):
		meta.coach_done.append(DONE)
		changed = true
	return changed


## 演示要的四件定义都在（内容里删了哪件就不给入口）
static func available(run: RunState) -> bool:
	if run == null or run.items == null or run.board == null:
		return false
	for id in [PACK, SATCHEL, SHIELD, FILLER]:
		if run.items.get_def(id) == null:
			return false
	return true


## 草稿局：借 [param run] 的编译条件，棋盘同尺寸、空的；孤王行囊摆在左上、盾在包里，挎包和纱布在地上（试摆的暂存栏）。
## 不改 [param run] 的任何东西（编号计数器借完拨回）。四件定义缺一件返回 null
static func build(run: RunState) -> RunState:
	if not available(run):
		return null
	var s := RunState.new()
	for key in CONTEXT_KEYS:
		s.set(key, run.get(key))
	s.board = GridInventory.new(run.board.size, RunState.BOARD_ID, true)
	s.storage = ItemStash.new(RunState.STORAGE_ID, 0)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var pack := ItemInstance.create(run.items.get_def(PACK))
	var shield := ItemInstance.create(run.items.get_def(SHIELD))
	var satchel := ItemInstance.create(run.items.get_def(SATCHEL))
	var filler := ItemInstance.create(run.items.get_def(FILLER))
	ItemInstance._next_uid = saved
	s.board.place(pack, Vector2i.ZERO, 0)
	if not s.board.place(shield, Vector2i.ZERO, 0):
		var spot := s.board.find_first_fit(shield.def)
		if spot.get("found", false):
			s.board.place(shield, spot["origin"], int(spot["rotation"]))
	s.storage.admit(satchel)
	s.storage.admit(filler)
	return s


## 草稿局里四件的编号（测试、窗口点名用）：{pack, satchel, shield, filler}
static func uids(scratch: RunState) -> Dictionary:
	var out := {}
	if scratch == null:
		return out
	for inst: ItemInstance in scratch.board.items() + scratch.storage.items():
		match inst.def.id:
			PACK: out["pack"] = inst.uid
			SATCHEL: out["satchel"] = inst.uid
			SHIELD: out["shield"] = inst.uid
			FILLER: out["filler"] = inst.uid
	return out
