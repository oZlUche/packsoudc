## ACH-01：成就要看、别处又没记的几件事 —— 在哪张主图打赢过哪名核心、用哪些角色撤离过、三件一局里做成的事。
##
## 局内先记在 [member RunState.tally]（跟着局内存档走），结算时 [method of_run] 收进 [member RunResult.feats]，
## [method absorb] 并进局外的 [member MetaState.core_kills] / [member MetaState.extracted_faces] / [member MetaState.feats]。
## 教学章一律不记；行商谈判过关不算打赢核心。老存档由 [method backfill] 从已有的记录里补，分不清的不补。
class_name Feats
extends RefCounted

const EMPTY_HANDED := &"empty_handed"     # 背包里一件东西都没有，成功撤离
const LIGHT_ELITE := &"light_elite"       # 开战时背包里只有一件，打赢精英
const BURNED_WORTH := &"burned_worth"     # 火堆里烧掉过的单件最高估价（几金算「烧得起」写在成就的 amount 里）
const ROOT_CLUSTER := &"root_cluster"     # COMM-02：一次拔掉的一片根须最多几格
const ROOTS_KEPT := &"roots_kept"     # COMM-02：长根须的图里从头到尾没拔过，成功撤离
const STEADY_DECK := &"steady_deck"     # COMM-03：船歪着打赢核心首领，背包里一件都没滑
const PIN_FINISH := &"pin_finish"     # COMM-03：最后一击是滑过的系缆棒打的，记它滑了几格
const HOLD_CRATES := &"hold_crates"     # HIDDEN-07：在晃货舱里拿到几只箱子
const LAST_CART := &"last_cart"     # ACH-02：坐货车撤离
const SMOKE_SEEN := &"smoke_seen"     # ACH-02：等到接应撤离
const PAWN_BACK := &"pawn_back"     # ACH-02：押出去的东西同一局赎了回来
const THIRD_DONKEY := &"third_donkey"     # ACH-02：掉队的驴走完第三段
const QUIET_MARKET := &"quiet_market"     # ACH-02：从没有人的集市成功离开，一件都没直接拿
const SECOND_MAP := &"second_map"     # ACH-02：接着走，两张图的首领都打赢了
## 能写进成就 target 的几件（记的都是最高一次的数）
const IDS: Array[StringName] = [EMPTY_HANDED, LIGHT_ELITE, BURNED_WORTH, ROOT_CLUSTER, ROOTS_KEPT, STEADY_DECK, PIN_FINISH, HOLD_CRATES,
	LAST_CART, SMOKE_SEEN, PAWN_BACK, THIRD_DONKEY, QUIET_MARKET, SECOND_MAP]
## 局内计数里记打赢的核心：前缀 + 敌人 id
const CORE_TALLY := "core_won:"
const MERCHANT := &"merchant"
## ACH-02：跨局攒「不同的几样」的三组，记在 [member MetaState.feat_marks]；局内先记成 tally 的 `mark:<组>:<哪样>`
const WEATHERS := &"weathers"     # 哪几种天候下撤离过
const DISHES := &"dishes"     # 吃过哪几道地方菜
const CHESTS := &"chests"     # 打开过哪几种特别的箱子
const SETS: Array[StringName] = [WEATHERS, DISHES, CHESTS]
## 撤离的由头 → 算哪件
const BY_REASON := {WagonModule.REASON: LAST_CART, WagonModule.OLD_REASON: LAST_CART, SignalSmoke.REASON: SMOKE_SEEN}
const MARK_TALLY := "mark:"
## 驴的最后一段：喂过、没喂过各一则。它们只由前两段接出来，走到这里就是三段都走了
const DONKEY_LAST: Array[StringName] = [&"event_donkey_home", &"event_donkey_home_fed"]


#region 局内记
## 背包里有几件自己的东西：背包本身、固定的、借来的、受托的都不算
static func bag_count(run: RunState) -> int:
	var n := 0
	if run == null or run.board == null:
		return n
	for i in run.board.items():
		var inst := i as ItemInstance
		if inst.def.is_bag or BagRack.holds(inst.def) or inst.is_pinned() or inst.is_issued() or run.issued_by_record(inst) \
				or inst.state.has("role_loan") or inst.def.is_commission():
			continue
		n += 1
	return n


## 打赢一场（胜负每场只记一次，[method RunState._tally_battle] 叫）；[param at_start] = 开战那一刻背包里几件
static func on_won(run: RunState, last: Dictionary, at_start: int) -> void:
	match String(last.get("type", "")):
		"core":
			run.tally[CORE_TALLY + String((last.get("content", {}) as Dictionary).get("enemy", ""))] = 1
		"elite":
			if at_start == 1 and not bool(last.get("smite", false)):     # 秒杀不算打了一场
				run.tally[String(LIGHT_ELITE)] = 1


## COMM-03：船歪着打赢了一场（秒杀不算）。开战时哪几件滑了几格是 [method HullModule.note_fight] 记下的
static func on_tilted_win(run: RunState, last: Dictionary, r: BattleResult) -> void:
	var hull := HullModule.of(run)
	if hull == null or hull.fought_low == BoardSlide.FLAT or bool(last.get("smite", false)):
		return
	if String(last.get("type", "")) == "core" and hull.fought_moved.is_empty():
		run.tally[String(STEADY_DECK)] = 1
	var uid: int = load("res://core/meta/gallery_log.gd").last_hit(r)     # 那边引用 RunResult，预载会成环
	var me := last.get("player") as CombatantSpec
	var by := me.board.get_item(uid) if uid > 0 and me != null and me.board != null else null
	if by != null and by.def.slide_damage > 0.0 and hull.fought_moved.has(uid):
		run.tally[String(PIN_FINISH)] = maxi(int(hull.fought_moved[uid]), int(run.tally.get(String(PIN_FINISH), 0)))


## 火堆点着了，[param fuel] 是烧掉的几件。一摞按单件算
static func on_burned(run: RunState, fuel: Array) -> void:
	for i in fuel:
		var inst := i as ItemInstance
		var each := floori(float(ItemValue.of_instance(inst)) / maxi(1, inst.stack_count()))
		run.tally[String(BURNED_WORTH)] = maxi(each, int(run.tally.get(String(BURNED_WORTH), 0)))


## 拔掉了一片 [param cells] 格的根须：手拔、修枝刀自动收、休息点拔光都算；撤离时自动换掉的不算
static func on_pulled(run: RunState, cells: int) -> void:
	run.tally[String(ROOT_CLUSTER)] = maxi(cells, int(run.tally.get(String(ROOT_CLUSTER), 0)))


## 晃货舱里现在一共拿到 [param crates] 只
static func on_crates(run: RunState, crates: int) -> void:
	run.tally[String(HOLD_CRATES)] = maxi(crates, int(run.tally.get(String(HOLD_CRATES), 0)))


## 跨局的一组里添一样（组见 [constant SETS]）：局内计数的键
static func mark_key(group: StringName, what: StringName) -> String:
	return "%s%s:%s" % [MARK_TALLY, group, what]


## 吃下一份：地方菜才记
static func on_ate(run: RunState, def: ItemDef) -> void:
	if DishRoad.is_dish(def):
		run.tally[mark_key(DISHES, def.id)] = 1


## 在 [param node] 的事件里选了一项
static func on_choice(run: RunState, node: MapNode) -> void:
	if node != null and DONKEY_LAST.has(StringName(String(node.content.get("event", "")))):
		run.tally[String(THIRD_DONKEY)] = 1
#endregion


#region 结算
## 这一局有哪些：{core: [敌人 id], face: 角色 id, did: {事 id: 数}, marks: {组: [哪样]}}，没有的不写键
static func of_run(run: RunState, extracted: bool) -> Dictionary:
	var out := {}
	if run == null or run.chapter == null or is_tutorial(run.chapter):
		return out
	if not SideAreas.advances(run.chapter):
		if extracted and kept_quiet(run):
			out["did"] = {String(QUIET_MARKET): 1}
		return out
	var did := {}
	for id in [LIGHT_ELITE, BURNED_WORTH, ROOT_CLUSTER, STEADY_DECK, PIN_FINISH, HOLD_CRATES, PAWN_BACK, THIRD_DONKEY]:
		if int(run.tally.get(String(id), 0)) > 0:
			did[String(id)] = int(run.tally[String(id)])
	if LinkedTrip.second(run) and run.boss_cleared and not run.core_negotiated:     # 打赢了第一张图才接得着走
		did[String(SECOND_MAP)] = 1
	var marks := {}
	for key in run.tally:
		if String(key).begins_with(MARK_TALLY):
			var part := String(key).trim_prefix(MARK_TALLY).split(":")
			marks[part[0]] = marks.get(part[0], []) + [part[1]]
	if extracted:
		if Weather.ALL.has(run.weather):
			marks[String(WEATHERS)] = [String(run.weather)]
		if BY_REASON.has(run.end_reason):
			did[String(BY_REASON[run.end_reason])] = 1
		if bag_count(run) == 0:
			did[String(EMPTY_HANDED)] = 1
		if run.module(RootModule.ID) != null and not run.tally.has(String(ROOT_CLUSTER)):
			did[String(ROOTS_KEPT)] = 1
		if run.character_id != &"":
			out["face"] = String(run.character_id)
	if not did.is_empty():
		out["did"] = did
	if not marks.is_empty():
		out["marks"] = marks
	if run.boss_cleared and run.chapter.main_role != &"":
		out["core"] = cores_won(run)     # 老的局内存档没记是谁：空列表，只算打赢过这张图的核心
	return out


## 这张图上打赢了哪几名核心
static func cores_won(run: RunState) -> Array[String]:
	var out: Array[String] = []
	for key in run.tally:
		var enemy := String(key).trim_prefix(CORE_TALLY)
		if String(key).begins_with(CORE_TALLY) and enemy != "":
			out.append(enemy)
	return out


## LINK-01：接着走的那一刻，第一张图打赢的核心先记下
static func absorb_leg(meta: MetaState, chapter: String, cores: Array) -> void:
	_add_kill(meta, chapter, cores)


## 在没有人的集市里走过，九盏灯一盏都没灭（直接拿走一件，那一摊的灯就灭了）
static func kept_quiet(run: RunState) -> bool:
	return run.travel.clock.total > 0 and LanternRow.laid(run.map) \
			and not run.map.node_ids().any(func(id: int) -> bool: return LanternRow.is_dark(run.map.get_node(id)))


static func absorb(meta: MetaState, result: RunResult) -> void:
	if result.feats.has("core"):
		_add_kill(meta, String(result.chapter_id), result.feats["core"])
	if result.feats.has("face"):
		_add_face(meta, String(result.feats["face"]))
	for id in result.feats.get("did", {}):
		meta.feats[id] = maxi(int(result.feats["did"][id]), int(meta.feats.get(id, 0)))
	var marks: Dictionary = result.feats.get("marks", {})
	for group in marks:
		var list: Array = meta.feat_marks.get(group, [])
		for what in marks[group]:
			if not list.has(what):
				list.append(what)
		meta.feat_marks[group] = list
#endregion


#region 老存档补算
## 幂等，读档后和结算后都叫。有据可查才补：
## - 最近几局里打赢过核心的、撤离过的（角色）；最佳一局的角色；
## - 首胜记录 —— 它也收行商的谈判过关，所以选过行商的存档不用；
## - 核心首领的对话记忆：只认只在一张主图的核心点出现的首领。
static func backfill(meta: MetaState, chapters: Array[ChapterDef], enemies: EnemyDatabase) -> void:
	if meta == null:
		return
	var main := {}
	var teach := {}
	for c in chapters:
		if c != null and c.main_role != &"":
			main[String(c.id)] = c
		elif c != null and is_tutorial(c):
			teach[String(c.id)] = true
	var merchant := meta.bag_grants.has(MERCHANT) or meta.last_character == MERCHANT
	for r in meta.history + [meta.best_run]:
		var row := r as Dictionary
		var at := String(IdAliases.chapter(StringName(String(row.get("chapter", "")))))
		merchant = merchant or String(row.get("character", "")) == String(MERCHANT)
		if main.has(at) and int(row.get("boss_won", 0)) > 0:
			_add_kill(meta, at, [])
		if at != "" and not teach.has(at) and String(row.get("outcome", "")) == "extracted":
			_add_face(meta, String(row.get("character", "")))
			var way: StringName = BY_REASON.get(StringName(String(row.get("reason", ""))), &"")
			if way != &"":
				meta.feats[String(way)] = 1     # ACH-02：搭货车、等接应的，对局记录里写着
	if not merchant:
		for id in meta.core_clears:
			if main.has(String(id)):
				_add_kill(meta, String(id), [])
	if enemies == null or meta.bark_memory.is_empty():
		return
	var homes := _core_homes(main, enemies)
	for id in meta.bark_memory:
		if homes.get(id, "") != "" and not bool((meta.bark_memory[id] as Dictionary).get("won", true)):
			_add_kill(meta, homes[id], [id])


## 只在核心点出现的首领 → 它守的那张主图；守几张的写空串
static func _core_homes(main: Dictionary, enemies: EnemyDatabase) -> Dictionary:
	var out := {}
	for at in main:
		var pool := enemies.pool((main[at] as ChapterDef).enemy_pool)
		if pool == null:
			continue
		for e in pool.entries:
			var id := String(e.enemy)
			out[id] = at if e.node_types == ([&"core"] as Array[StringName]) and out.get(id, at) == at else ""
	return out
#endregion


static func is_tutorial(chapter: ChapterDef) -> bool:
	return chapter.hidden_by_unlock != &""     # 同 [method GameFlow.tutorial_chapters]


## 同一张主图最多打赢过几名不同的首领
static func pair_best(meta: MetaState) -> int:
	var best := 0
	for at in meta.core_kills:
		best = maxi(best, (meta.core_kills[at] as Array).size())
	return best


static func _add_kill(meta: MetaState, chapter: String, who: Array) -> void:
	var list: Array = meta.core_kills.get(chapter, [])
	for id in who:
		if not list.has(String(id)):
			list.append(String(id))
	meta.core_kills[chapter] = list


static func _add_face(meta: MetaState, id: String) -> void:
	if id != "" and not meta.extracted_faces.has(StringName(id)):
		meta.extracted_faces.append(StringName(id))


## 读档：只收认得的形状（ACH-02 的 [member MetaState.feat_marks] 同一个形状）
static func clean_kills(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for at in raw:
			if raw[at] is Array and String(at) != "":
				var list: Array = []
				for id in raw[at]:
					if String(id) != "" and not list.has(String(id)):
						list.append(String(id))
				out[String(at)] = list
	return out
