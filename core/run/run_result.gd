## 一局的结算（架构文档 8 节 / 6.4 / 15 节第 4 项，M6）：撤离了背出去什么、值多少；战败了什么都没有。
##
## 只读：从结束了的 [RunState] 里算一份账，不动它。谁保留、谁进仓库是 [MetaState.absorb] 的事（保留规则在那一处）。
##
## **只算棋盘上的。** 地上的道具 = 不存在（3.4）：它是关卡内的临时摆放区，撤离时连同里面的东西一起消失。
## 224：撤离时地上的就没了 —— 不卖、不提示、不记账（092 的「一键出售」撤销）。
class_name RunResult
extends RefCounted

var outcome: StringName = &""       # &"extracted" / &"defeated"
var reason: StringName = &""        # RunState.end_reason：extract / vitality_depleted / boss_lost
var run_seed: int = 0
## PAWN-01：打倒首领直接离开时押台上还有几件没赎（那时没有撤离确认框，结算页说一次）；别的走法、战败都是 0
var pawn_lost := 0
## 319：这一局的 [member RunState.run_id] —— 局外按它认「这一局结算过没有」（空 = 不查重：测试造的局）
var run_id: String = ""
var chapter_id: StringName = &""
var chapter_name: String = ""
## 260：哪个角色、哪档难度、几时结束（unix 秒）—— 基地军功碑的「最佳一局」要写
var character_id: StringName = &""
var difficulty_id: StringName = &""
var ended_at: int = 0
## 261：地图规模（对局记录的详情写）；信力最高的那位神与到达的信力 {id, power}（没信仰空）
var scale_id: StringName = &""
var faith_top: Dictionary = {}
## GIFT-01：这一局改信过（万神院回礼的落款看它，[method FactionGifts.signature]）
var faith_converted := false
## 372：这一局到了第几级、拿了哪些牌 [{id, count}]（结算页列出来；「成长」分按等级算）
var run_level: int = 1
var cards: Array[Dictionary] = []
## 行动点总数、踩过的点数、打赢 / 打输几场
var steps: int = 0
var distance := 0
var discoveries := 0
var exploration := 0
## uid → 来源与最终去向，仅作记录，不作为可领取的物品副本。
var destinations: Dictionary = {}
var visited: int = 0
var battles_won: int = 0
var battles_lost: int = 0
## 224：其中精英 / 首领、翻过的搜索点（同一个点只算一次）、合成几次
var elite_won: int = 0
var boss_won: int = 0
var searches: int = 0
var crafts: int = 0
## 319：机制科技的实际效果 —— 额外奖励掉了几件、换货几次（花了多少）；都是 0 的不进对局记录
var bounty: int = 0
var shop_refreshes: int = 0
var shop_refresh_coins: int = 0
## 305：这一局学到的（[member RunState.lore]），局终并进局外
var lore: Lore = null
## P05-3 蓝档：这一局实际探索发现过的定义 id（[member RunState.found_ids]），撤离、战败都并进局外
var found: Array[String] = []
## P05-3 紫档（Codex 成功带出裁决）：这一局认证「找到并随身带出」的定义 id —— 只在真实结算（[method settle]）的撤离里算，估算不算。
## [method MetaState.absorb] 并进 [member MetaState.extracted_defs]
var extracted_found: Array[String] = []
## 撤离时剩多少钱（战败为 0：钱也没了）
var balance: int = 0
## 作者 11-26 日神【众星】：星辰换的钱，不论胜负都进局外（不算在 [member balance] 里）
var star_funds: int = 0
## LATER-01：撤离时才知道结果的那件事，结算页写的一行；战败时直接进营地钱袋的几金
var later: String = ""
var camp_coins: int = 0
## 作者 11-28（确认台 152 选 B）：这一局掉的券（道具 id → 张数），不论胜负都进局外的券夹
var tickets: Dictionary = {}
## 背出去的：撤离时棋盘上的全部（含包）。战败为空
var carried: Array[ItemInstance] = []
## 归还的随身包（星轨仪、机关匣……）：不归玩家，结算棋盘上照原位摆着，托着里面的东西（[method MetaState.absorb]）。战败为空
var lent_bags: Array[ItemInstance] = []
## 棋盘多大（带回局外时原样重建）
var board_size: Vector2i = Vector2i.ZERO
## carried 的价值之和（6.4）
var value: int = 0
## 091：这一局击败了核心（BOSS）没有 —— 成就的条件看它
var boss_cleared: bool = false
## NIGHT-01：夜里走的，打赢首领时天亮了
var dawn := false
## ROLE-MERCHANT-01：行商付钱谈判过关（不算击败核心；开下一张主图，不推进难度）
var core_negotiated: bool = false
## ACH-01：成就要记的事（[method Feats.of_run]）
var feats: Dictionary = {}
## 092（作者定）：保险箱里的 —— **不管撤离还是战败都带出**；结算屏单独一格画它们（layout 记每件的定义 / 位置 / 朝向）
var safe_items: Array[ItemInstance] = []
var safe_size: Vector2i = Vector2i(3, 3)
var safe_value: int = 0
var safe_layout: Array[Dictionary] = []
## P06-2：战败时生效的牺牲匣里送回的实物（「牺牲」去向）
var sacrifice_items: Array[ItemInstance] = []
## P06-2：战败或丢在地上、包体回包架的旅人的旧背包（「归架」去向）
var homed_items: Array[ItemInstance] = []
## P06-2：战败时消耗掉的那只牺牲匣的定义 id（没有 &""）；空匣也消耗
var box_used: StringName = &""
## P06-3 r2：这一局没保住的实物（destinations 里 target 为 lost 的，按结算顺序）；[P06MapParcels] 再分入包 / 不可保留 / 暂缓
var lost_items: Array[ItemInstance] = []
## P06-3 r2：这次包裹怎么变（[method P06MapParcels.plan]）；不参与为空
var parcel_plan: Dictionary = {}
## P06-3 r2：实际入账结果（[method P06MapParcels.commit] 的 DONE_*）；没动为空
var parcel_done: String = ""
## 104 信力节奏的量尺：这一局每次加点的记录（[member FaithPower.history]）；结算屏一行、开发模式导 CSV
var faith_history: Array = []
## 结算屏那一行（「信力节奏：日神 第 3 步到 1 阶……」）；没攒过信力为空
var faith_pace: String = ""
## 269：总分（[ScoreRules]）与它的三项 {"loot", "battle", "explore", "mult"}；图鉴新点亮那一笔要等 [method MetaState.absorb] 记完再补（[method compute_score]）
var score: int = 0
var score_parts: Dictionary = {}
## 269：难度档（[member DifficultyDef.level]，普通 0）—— 难度系数按它
var difficulty_level: int = 0
## 466：契约难度的总点数（不是契约局 = -1，计分按 [member difficulty_level] 查表）
var difficulty_points: int = -1
## 319：战利分用的「本局新得」价值（[method ItemValue.net_in]：带进来的、买来的扣掉本金）—— 棋盘上带出的 / 保险箱里的。
## [member value] / [member safe_value] 照旧是背出去的全价（账单、军功碑看它）
var loot_net: int = 0
var safe_net: int = 0
## 319：这一局按总分阶梯领了几点见识（[method MetaState.absorb] 发的时候写；试玩切片不发 = 0）
var insight: int = 0
## 320 A9：撤离时清掉了几件道具的侵蚀
var erosion_cleared: int = 0
## ROLE-COLLECTOR-01 闭展（只在收藏家成功撤离时有）：交给收藏家的展品 uid、交付总值、拍卖进营地的金币、收藏家分走的钱。
## 拍卖款不再分账；[member balance] 已是分账后玩家那一半
var exhibit_delivered: Array = []
var exhibit_total: int = 0
var exhibit_auction: int = 0
var collector_cut: int = 0
## LINK-01：接着走的一趟，第一张图的账（[method LinkedTrip.record]）；平常的一局空。上面的步数、点数、场数都是两张图合计
var first: Dictionary = {}


## 结束了的一局才算得出账；没结束返回 null
## QA-Entrust-Gift：本局配发、结算时回收的去向
const TARGET_RECLAIMED := "reclaimed"
## 整合 P06：这一局回收的配发本体（target 为 reclaimed 的，按结算顺序）；遗失包裹记成不可保留（试验配发）
var reclaimed_items: Array[ItemInstance] = []

static func settle(state: RunState) -> RunResult:
	if state == null or not state.is_over():
		return null
	var r := _count(state, state.phase == RunState.Phase.EXTRACTED)
	LaterEvents.settle(state, r)     # LATER-01：估分不算它
	StoryLedger.settle(state, r)     # ITEM-STORY-01：真结算才写，估分（[method estimate]）不动身上的东西
	if r.outcome == &"extracted":
		r.extracted_found = certify(state, r)
		r.erosion_cleared = ItemErosion.clear_all(r.carried) + ItemErosion.clear_all(r.safe_items)     # 320 A9：正常撤离，带出来的幸存道具侵蚀清零；战败不清
	GardenerFungus.revert_all(state, [r.carried, r.safe_items, r.sacrifice_items, r.homed_items])     # GARDENER-04：清单定好了再还原
	MovedAffix.revert_all([r.carried, r.safe_items, r.sacrifice_items, r.homed_items])     # SCAV-MOVE-01：离场复原
	r.compute_score()
	return r


## P05-3 紫档：撤离结算里认证「同一件找到并随身带出」—— 带出清单里的每一件：这一局按件记过发现（[member RunState.found_marks]），
## 记下时的定义和现在一致，去向是 carried，来源是普通搜索或正常战利品（来源记录的定义也一致）。有一条对不上就不认（来源有歧义时拒绝）。定义 id 去重排序
static func certify(state: RunState, r: RunResult) -> Array[String]:
	var out: Array[String] = []
	if state == null or r == null or r.outcome != &"extracted":
		return out
	for inst in r.carried:
		var item := inst as ItemInstance
		var id := String(item.def.id)
		var row: Dictionary = r.destinations.get(item.uid, {})
		if String(state.found_marks.get(str(item.uid), "")) != id or String(row.get("target", "")) != "carried":
			continue
		if not (String(row.get("source", "")) in ["search", "loot"]) or String(row.get("def", "")) != id:
			continue
		if not out.has(id):
			out.append(id)
	out.sort()
	return out


## 319 D：没结束的一局「要是现在撤离」（[param extracted] = false：现在倒下）能拿多少分（校准台用）；不动局面
static func estimate(state: RunState, extracted: bool = true) -> RunResult:
	if state == null:
		return null
	var r := _count(state, extracted)
	r.compute_score()
	return r


## 不进清单的：随身物、委托的东西、店家还没卖出来的
static func _set_aside(state: RunState, inst: ItemInstance) -> bool:
	return inst.def.id == &"scrap_launcher" or inst.is_pinned() or inst.def.is_commission() or state._merchant_owns(inst.uid)


## 配发的本体，结算时回收
static func _on_loan(state: RunState, inst: ItemInstance) -> bool:
	return inst.is_issued() or state.issued_by_record(inst)


## 背包里现在撤离真能带回营的，和 [method _count] 同一套规矩；借来的箱子不算，封在里面的东西算
static func bringing(state: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in state.board.items():
		if not _set_aside(state, inst) and not _on_loan(state, inst):
			out.append(inst)
		out.append_array(SpecialtyModule.redeem(state, inst))
	return out


static func _count(state: RunState, extracted: bool) -> RunResult:
	var r := RunResult.new()
	r.outcome = &"extracted" if extracted else &"defeated"
	r.reason = state.end_reason
	if extracted and r.reason in [&"boss", &"negotiated"]:
		r.pawn_lost = PawnBoard.left(state)
	r.run_seed = state.run_seed
	r.run_id = state.run_id
	r.chapter_id = state.chapter.id if state.chapter != null else &""
	r.chapter_name = Names.of(state.chapter) if state.chapter != null else ""
	r.character_id = state.character_id
	r.difficulty_id = state.difficulty_id
	r.difficulty_level = state.difficulty.level if state.difficulty != null else 0
	r.difficulty_points = state.difficulty.points if state.difficulty != null and state.difficulty.id == Pact.ID else -1
	r.ended_at = int(Time.get_unix_time_from_system())
	r.steps = state.travel.clock.total if state.travel != null and state.travel.clock != null else 0
	if state.travel != null:
		r.distance = state.travel.distance
		r.discoveries = maxi(0, state.travel.arrivals.size() - 1)
		r.exploration = state.travel.exploration
	r.visited = arrived_count(state)
	if LinkedTrip.second(state):
		r.first = state.link["first"]
		r.steps += int(r.first["steps"])
		r.distance += int(r.first["distance"])
		r.discoveries += int(r.first["discoveries"])
		r.exploration += int(r.first["exploration"])
		r.visited += int(r.first["visited"])
	r.battles_won = int(state.tally.get("battles_won", 0))
	r.battles_lost = int(state.tally.get("battles_lost", 0))
	r.elite_won = int(state.tally.get("elite_won", 0))
	r.boss_won = int(state.tally.get("boss_won", 0))
	r.searches = int(state.tally.get("searches", 0))
	r.crafts = int(state.tally.get("crafts", 0))
	r.bounty = int(state.tally.get("bounty", 0))     # 319
	r.shop_refreshes = int(state.tally.get("shop_refresh", 0))
	r.shop_refresh_coins = int(state.tally.get("shop_refresh_coins", 0))
	for key in state.tally:
		if String(key).begins_with(NodeEvents.TICKET_TALLY) and int(state.tally[key]) > 0:
			r.tickets[String(key).trim_prefix(NodeEvents.TICKET_TALLY)] = int(state.tally[key])
	r.lore = state.lore
	for k in state.found_ids:
		r.found.append(String(k))
	r.found.sort()
	r.board_size = state.board.size if state.board != null else Vector2i.ZERO
	r.boss_cleared = state.boss_cleared
	r.dawn = Night.chosen(state) and not Night.dark(state)
	r.core_negotiated = state.core_negotiated
	r.feats = Feats.of_run(state, extracted)
	r.scale_id = state.scale_id()
	r.faith_converted = state.faith_converted
	var lv := LevelModule.of(state)
	if lv != null:
		r.run_level = lv.level()
		r.star_funds = SunCyclePerk.stars_funds(lv)
		r.cards = lv.taken_list()
		if state.selected_faith != &"":
			r.faith_top = {"id": String(state.selected_faith), "power": int(lv.xp)}
	if state.faith_power != null:
		for id in state.faith_power.points:
			if int(state.faith_power.points[id]) > int(r.faith_top.get("power", 0)):
				r.faith_top = {"id": String(id), "power": int(state.faith_power.points[id])}
		r.faith_history = state.faith_power.history_to_array()
		r.faith_pace = FaithPower.pace_line(r.faith_history, state.faith_defs)
	var safe := state.modules.get(SafeModule.ID) as SafeModule
	var actual := state._owned_now()
	var stored := state.modules.get(NodeStorageModule.ID) as NodeStorageModule
	if stored != null:
		for contents in stored.nodes.values():
			actual.append_array(contents)
	var box := P06Protection.active_box(state.board)     # P06-2：生效的牺牲匣（几只只认编号最小的）
	var boxed := {}
	for uid in P06Protection.boxed(state.board):
		boxed[uid] = true
	var all_home := extracted and r.reason == SideAreaDef.HOME     # AREA-01：灯灭了，放在地上的也一起回营地
	for inst: ItemInstance in actual:
		if _set_aside(state, inst):
			continue
		var target := "lost"
		if _on_loan(state, inst):
			target = TARGET_RECLAIMED     # QA-Entrust-Gift：配发的本体先回收（不入账、不变现、不当遗失），包里的东西各自结算
		elif inst.def.bag_homing and not (extracted and (all_home or state.board.has_item(inst.uid))):
			target = "homed"     # P06-2：旧背包丢在地上或战败，包体回包架
		elif safe != null and safe.is_sealed(inst.uid) and safe.inventory.has_item(inst.uid):
			target = "entrusted"
		elif extracted and (all_home or state.board.has_item(inst.uid)):
			target = "carried"
		elif boxed.has(inst.uid) and MetaState.keeps(inst.def):
			target = "sacrificed"     # P06-2：战败时完整在生效的匣里
		elif box != null and inst == box:
			target = "box_used"     # P06-2：匣子消耗（空匣也一样）
		var record: Dictionary = state.item_sources.get(str(inst.uid), {"source": "found"}).duplicate(true)
		record["target"] = target
		r.destinations[inst.uid] = record
	for inst: ItemInstance in actual:
		match String(r.destinations.get(inst.uid, {}).get("target", "")):
			"sacrificed":
				for unit in preload("res://core/run/scavenger_bundle.gd").unpack(inst):     # CHK-1225-152：打捆的拆回原件
					r.sacrifice_items.append(unit)
					r.destinations[unit.uid] = r.destinations[inst.uid] if unit.uid == inst.uid else state.item_sources.get(str(unit.uid), {"source": "found"}).merged({"target": "sacrificed"}, true)
			"homed":
				r.homed_items.append(inst)
			"box_used":
				r.box_used = inst.def.id
			"lost":
				r.lost_items.append(inst)
			TARGET_RECLAIMED:
				r.reclaimed_items.append(inst)
	preload("res://core/run/scavenger_make.gd").settle(state, r, actual, extracted, boxed)     # SCAV-MAKE-01：拼装成品拆回原件
	if r.outcome == &"extracted":
		r.balance = state.wallet.balance if state.wallet != null else 0
		RoleRun.of(state).closing(state, r)     # 478
		for inst in actual if all_home else state.board.items():
			var item := inst as ItemInstance
			if r.destinations.get(item.uid, {}).get("target") != "carried":
				continue
			for unit in preload("res://core/run/scavenger_bundle.gd").unpack(item):
				r.carried.append(unit)
				if unit.uid != item.uid:
					var source: Dictionary = state.item_sources.get(str(unit.uid), {"source": "found"}).duplicate(true)
					source["target"] = "carried"
					r.destinations[unit.uid] = source
			if not item.def.is_bullion():     # 244：金银是花钱买的，不算搜刮成绩（钱照样回仓库）
				r.value += ItemValue.of_in(item, state.board)     # 209：百宝囊里的按倍率
				r.loot_net += ItemValue.net_in(item, state.board)     # 319：扣掉本金
		_redeem_loans(state, r)
		r.lent_bags = _lent_bags(state)
	if safe != null and safe.inventory != null:
		r.safe_size = safe.inventory.size
		for inst in safe.inventory.items():
			var item := inst as ItemInstance
			if r.destinations.get(item.uid, {}).get("target") != "entrusted":
				continue
			r.safe_items.append_array(preload("res://core/run/scavenger_bundle.gd").unpack(item))
			if not item.def.is_bullion():     # 244：同上
				r.safe_value += ItemValue.of(item.def) * (item.stack_count() if item.state.has("bundle_members") else 1)
				r.safe_net += ItemValue.net_in(item, null)     # 319
			r.safe_layout.append({"def": item.def, "origin": item.origin, "rotation": item.rotation})
	return r


## 要还的包各抄一份，钉在原位；不动这一局的实例
static func _lent_bags(state: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for bag: ItemInstance in state.board.bags():
		if state._merchant_owns(bag.uid) or not (_set_aside(state, bag) or _on_loan(state, bag)):
			continue
		var copy := ItemInstance.create(bag.def, bag.rotation)
		copy.origin = bag.origin
		copy.state = bag.state.duplicate(true)
		copy.state.erase(ItemInstance.BASIS_KEY)
		copy.set_pinned(true)
		out.append(copy)
	return out


## FACTION-01：阵营专精借来的箱子本体回收；还在棋盘上的，封着的东西兑成实物带回（来源账照原编号接）
static func _redeem_loans(state: RunState, r: RunResult) -> void:
	for box: ItemInstance in state.board.items():
		for unit in SpecialtyModule.redeem(state, box):
			var source: Dictionary = state.item_sources.get(str(unit.uid), {"source": "found"}).duplicate(true)
			source["target"] = "carried"
			r.destinations[unit.uid] = source
			r.carried.append(unit)
			r.value += ItemValue.of_in(unit, null) * unit.stack_count()
			r.loot_net += ItemValue.net_in(unit, null)
	for unit in SpecialtyModule.extras(state):     # 采种人、标本研究多得的
		r.destinations[unit.uid] = {"source": "specialty", "def": String(unit.def.id), "target": "carried"}
		r.carried.append(unit)
		r.value += ItemValue.of_in(unit, null)
		r.loot_net += ItemValue.net_in(unit, null)


## 269：按 [ScoreRules] 算总分与三项；[param lit] = 图鉴新点亮几件（[method MetaState.absorb] 记完再调一次，账单拿同一个数）
func compute_score(lit: int = 0, rules: ScoreRules = null) -> int:
	if rules == null:
		rules = ScoreRules.load_rules()
	var loot := 0
	if rules.loot_counts:     # 319：按本局新得的算（带进带出、买来带出不得分）
		loot = safe_net + int(first.get("sent_net", 0)) + (loot_net if is_extracted() else 0)
	var normal := maxi(0, battles_won - elite_won - boss_won)
	var battle := normal * rules.kill_points("normal") + elite_won * rules.kill_points("elite") + boss_won * rules.kill_points("boss")
	var explore := visited * rules.explore_points("visited") + searches * rules.explore_points("search") \
		+ crafts * rules.explore_points("craft") + maxi(0, lit) * rules.explore_points("lit")
	if is_extracted():
		explore += rules.extract_bonus
	var growth := rules.growth_points(run_level)     # 372：等级算进点数，战败也保留
	var mult := Pact.score_mult(difficulty_points) if difficulty_points >= 0 else rules.mult(difficulty_level)     # 466：契约局按点数插值
	score_parts = {"loot": loot, "battle": battle, "explore": explore, "mult": MapGraph.normalize(mult)}     # 1.0 存成 1：存读往返逐字节相同
	if growth > 0:
		score_parts["growth"] = growth     # 没升过级的局字节不变
	score = floori(float(loot + battle + explore + growth) * mult + 0.0001) if difficulty_points >= 0 else rules.total(loot, battle, explore, difficulty_level, growth)
	return score


## 104：把信力记录导成 CSV（`<dir>/faith_history_<seed>.csv`；作者 10-26 起每局结束由 [method CalibrationRecorder.record_run] 写进 calibration/runs_faith/）。返回写到的路径；没记录或写不了返回空
func export_faith_csv(dir: String = "user://") -> String:
	if faith_history.is_empty():
		return ""
	var path := dir.path_join("faith_history_%d.csv" % run_seed)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(FaithPower.history_csv(faith_history))
	f.close()
	return path


func is_extracted() -> bool:
	return outcome == &"extracted"


## 给局外历史记的一行：只写 id（3.1），不写实例
func to_dict() -> Dictionary:
	var ids: Array = []
	for inst in carried:
		ids.append(String(inst.def.id))
	var d := {
		"outcome": String(outcome), "reason": String(reason), "seed": run_seed, "chapter": String(chapter_id),
		"distance": distance, "discoveries": discoveries, "exploration": exploration,
		"steps": steps, "visited": visited, "battles_won": battles_won, "battles_lost": battles_lost,
		"balance": balance, "value": value, "items": ids,
		"safe": safe_items.size(), "safe_value": safe_value,
		"character": String(character_id), "difficulty": String(difficulty_id), "ended_at": ended_at,
		"elite_won": elite_won, "boss_won": boss_won, "searches": searches, "crafts": crafts, "scale": String(scale_id),
		"faith": faith_top, "score": score, "score_parts": score_parts.duplicate(),
		"score_v": ScoreRules.load_rules().version, "insight": insight, "run_id": run_id,     # 319
	}
	if not cards.is_empty():     # 出征记录里「本局选牌」：没拿过牌的局不写
		d["level"] = run_level
		d["cards"] = cards.map(func(c: Dictionary) -> Dictionary: return {"id": String(c["id"]), "count": int(c["count"])})
	if not first.is_empty():
		d["first"] = {"chapter": first["chapter"], "sent": (first["sent"] as Array).size(), "sent_value": first["sent_value"]}     # LINK-01
	if faith_converted:
		d["converted"] = true
	if run_level > 1:
		d["level"] = run_level     # 372
	if difficulty_points >= 0:
		d["pact_points"] = difficulty_points     # 466：老局字节不变
	if not sacrifice_items.is_empty() or box_used != &"":
		d["sacrificed"] = sacrifice_items.size()     # P06-2：没有不写键
	if parcel_done in [P06MapParcels.DONE_CREATED, P06MapParcels.DONE_REPLACED]:
		d["parcel"] = (parcel_plan.get("entries", []) as Array).size()     # P06-3 r2：没有不写键
	if bounty > 0:
		d["bounty"] = bounty
	if shop_refreshes > 0:
		d["shop_refreshes"] = shop_refreshes
		d["shop_refresh_coins"] = shop_refresh_coins
	if not exhibit_delivered.is_empty() or collector_cut > 0:
		d["exhibit"] = {"items": exhibit_delivered.size(), "total": exhibit_total, "auction": exhibit_auction, "collector": collector_cut}
	return d


## 「走过的点」= 这一局到过的不同点（出生点算），按 [member MapTravel.history] 数（测试报告 G02，2026-11-10）。
## 以前数的是 [method MapNode.is_visited] —— 那是「内容用掉了」：没撤的付费出口、没歇的休息点都漏掉。
## 没有走过的记录（老档 / 测试造的局）才退回数用掉的点
static func arrived_count(state: RunState) -> int:
	var seen := {}
	if state.travel != null:
		for id in state.travel.history:
			seen[id] = true
	if not seen.is_empty():
		return seen.size()
	var n := 0
	for id in state.map.node_ids():
		if state.map.get_node(id).is_visited():
			n += 1
	return n
